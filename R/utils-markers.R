# Polar markers ----------------------------------------------------------------
#
# Drawing an openair plot for every marker and saving it as an image.

#' Give polar markers a transparent panel, unless the user says otherwise
#'
#' Some openair plots have a panel background (e.g., `openair::windRose()`'s
#' is white), which would hide the map behind the marker. This is removed via
#' openair's `theme` argument, rather than after plotting, so that users can
#' still choose a panel background through `theme`:
#'
#' - `"default"` (or `NULL`) becomes a transparent panel.
#' - A `ggplot2::theme()` is added to a transparent panel, so any
#'   `panel.background` it sets takes precedence.
#' - Any other preset (e.g., `"dark"`) is used as-is.
#' @noRd
marker_theme <- function(theme) {
  transparent <- ggplot2::theme(
    panel.background = ggplot2::element_rect(fill = NA)
  )
  theme <- theme %||% "default"
  if (ggplot2::is_theme(theme)) {
    return(transparent + theme)
  }
  if (identical(theme, "default")) {
    return(transparent)
  }
  theme
}

#' Create markers for the static plots
#' @param fun An openair function (e.g., `openair::polarPlot`), called with
#'   `mydata` - or `before` and `after` if `after` is provided - and
#'   `fun_args`.
#' @param fun_args A list of other arguments to pass to `fun`.
#' @param after optionally, a second data frame for two-table plots (i.e.,
#'   `polarDiff()`). `data` is then the "before" case, and provides any
#'   popups/labels.
#' @param latitude,longitude,split_col,d.fig,d.dpi inherited from parent
#' @noRd
create_polar_markers <-
  function(
    fun,
    fun_args,
    data,
    latitude,
    longitude,
    split_col,
    popup = NULL,
    label = NULL,
    d.fig,
    d.dpi = 200,
    dropcol = "conc",
    after = NULL,
    progress = TRUE
  ) {
    # sort out popups/labels - placeholders are dot-prefixed, so they can't
    # overwrite a user's column (e.g., `popup = "label"`)
    if (is.null(popup)) {
      data$.popup <- "NA"
      popup <- ".popup"
    }
    if (is.null(label)) {
      data$.label <- "NA"
      label <- ".label"
    }

    # markers sit on a map, so shouldn't have a panel background
    fun_args$theme <- marker_theme(fun_args$theme)

    # drop missing data
    data <- tidyr::drop_na(data, dplyr::all_of(dropcol))

    # get number of rows
    valid_rows <-
      nrow(dplyr::distinct(
        data,
        .data[[latitude]],
        .data[[longitude]],
        .data[[split_col]]
      ))

    # nest data
    nested_df <- data |>
      tidyr::nest(
        data = -dplyr::all_of(c(
          latitude,
          longitude,
          split_col,
          popup,
          label
        ))
      )

    # check for popup issues
    if (nrow(nested_df) > valid_rows) {
      abort_multiple_popups(by = c("latitude", "longitude", "type"))
    }

    # pair up with "after" data for two-table plots
    if (!is.null(after)) {
      keys <- c(latitude, longitude, split_col)

      after <- tidyr::drop_na(after, dplyr::all_of(dropcol))
      nested_after <- tidyr::nest(after, after = -dplyr::all_of(keys))

      # warn if missing
      unmatched <-
        dplyr::bind_rows(
          dplyr::anti_join(nested_df, nested_after, by = keys),
          dplyr::anti_join(nested_after, nested_df, by = keys)
        )
      if (nrow(unmatched) > 0) {
        warn_df <- unmatched |>
          tidyr::unite("warning", dplyr::all_of(keys), sep = "/") |>
          dplyr::distinct(.data$warning)

        cli::cli_warn(
          c(
            "!" = "Not all {.code latitude}/{.code longitude}/{.code type} combinations in {.code before} matched in {.code after}.",
            "i" = "Not matched: {.field {warn_df$warning}}"
          )
        )
      }

      nested_df <- dplyr::inner_join(nested_df, nested_after, by = keys)
    }

    # unique file for each marker
    plots_df <- nested_df
    plots_df$url <- vapply(
      seq_len(nrow(plots_df)),
      \(i) tempfile("openairmaps_", fileext = ".png"),
      character(1)
    )

    dims <- marker_dims(d.fig)

    # draw and save one marker - markers openair can't draw (e.g., with too
    # little data) are skipped, but their errors are kept to explain an empty
    # map. This must only use `fun`, `fun_args`, `dims` and `d.dpi` from this
    # function, as these are all that are sent to any parallel workers.
    draw_marker <- function(data, url, after = NULL) {
      # ignore any global ggplot2 theme, which openair would otherwise use in
      # place of its own. This must cover saving as well as plotting, as ggplot2
      # also uses the global theme when a plot is drawn.
      old_theme <- ggplot2::theme_set(ggplot2::theme_grey())
      on.exit(ggplot2::theme_set(old_theme), add = TRUE)

      # errors are returned (rather than thrown) so they can be reported
      openair_obj <- tryCatch(
        error = function(cnd) cnd,
        # (not `rlang::exec(!!!)`, as in_parallel() would inject it too early)
        if (is.null(after)) {
          do.call(fun, c(list(mydata = data), fun_args))
        } else {
          do.call(fun, c(list(before = data, after = after), fun_args))
        }
      )

      if (inherits(openair_obj, "error")) {
        return(list(data = NULL, error = conditionMessage(openair_obj)))
      } else if (is.null(openair_obj)) {
        return(list(data = NULL, error = NA_character_))
      } else {
        # save plot
        ggplot2::ggsave(
          plot = openair_obj$plot +
            ggplot2::theme(
              plot.background = ggplot2::element_blank(),
              plot.margin = ggplot2::unit(rep(0, 4), "cm"),
              legend.background = ggplot2::element_blank(),
              legend.title = ggplot2::element_blank()
            ),
          filename = url,
          width = dims$width * 0.75,
          height = dims$height * 0.75,
          dpi = d.dpi,
          bg = "transparent"
        )
        return(list(data = openair_obj$data, error = NA_character_))
      }
    }

    # create and save plots
    results <-
      purrr::pmap(
        .l = dplyr::select(plots_df, dplyr::any_of(c("data", "after", "url"))),
        .f = maybe_in_parallel(
          draw_marker,
          fun = fun,
          fun_args = fun_args,
          dims = dims,
          d.dpi = d.dpi
        ),
        .progress = progress
      )

    plots_df$plot <- lapply(results, `[[`, "data")
    plots_df$.error <- vapply(results, `[[`, character(1), "error")

    return(plots_df)
  }

#' Run a function in parallel, but only if mirai daemons have been set
#'
#' [purrr::in_parallel()] always requires `{carrier}` and `{mirai}`, even when
#' no daemons are running (in which case it runs sequentially anyway). As these
#' are only suggested packages, `.f` is used as-is unless the user has set up
#' daemons with [mirai::daemons()].
#' @param .f A function, which may only use variables passed through `...`.
#' @param ... Variables used by `.f`, passed to [purrr::in_parallel()].
#' @noRd
maybe_in_parallel <- function(.f, ...) {
  if (use_parallel()) {
    purrr::in_parallel(.f, ...)
  } else {
    .f
  }
}

#' Have mirai daemons been set (and can purrr use them)?
#' @noRd
use_parallel <- function() {
  # (versions required by purrr::in_parallel())
  rlang::is_installed(c("carrier", "mirai"), version = c("0.3.0", "2.5.1")) &&
    mirai::daemons_set()
}

#' Explain why no polar markers could be drawn
#'
#' Errors (or warns, if `abort = FALSE`), including the first error given by
#' openair (if any).
#' @param errors The `.error` column of `create_polar_markers()`'s output.
#' @noRd
signal_no_markers <- function(
  errors,
  abort = TRUE,
  call = rlang::caller_env()
) {
  errors <- unique(errors[!is.na(errors)])
  msg <- c("!" = "No valid polar markers were created.")
  if (length(errors) > 0) {
    error <- errors[[1]]
    msg <- c(msg, "i" = "{.pkg openair} gave the error: {error}")
  }
  if (abort) {
    cli::cli_abort(msg, call = call)
  } else {
    cli::cli_warn(msg, call = call)
  }
}

#' Attach rendered marker icons to a leaflet map
#'
#' This is the single implementation of "what an openair marker looks like on
#' a leaflet map" (icon sizing, anchoring, popups/labels, alpha, dropping rows
#' where no plot could be rendered). `addPolarMarkers()`/`addPolarDiffMarkers()`
#' (the low-level, user-facing entry point) and `make_leaflet_map()` (used
#' internally by the high-level `*Map()` family) both call this rather than
#' each re-implementing marker assembly - keeping a single source of truth so
#' the two public entry points can't drift apart.
#'
#' @param data A data frame as produced by `create_polar_markers()` - must
#'   contain a `url` column (and `plot`, used to drop rows where rendering
#'   failed).
#' @param group_col Optionally, a column of `data` giving each marker's group,
#'   used instead of `group`. Unlike a vector passed to `group`, this stays
#'   aligned with the markers when rows without a plot are dropped.
#' @param latitude,longitude,d.icon,group,layerId,popup,popupOptions,label,
#'   labelOptions,options,clusterOptions,clusterId,alpha as in
#'   `addPolarMarkers()`/[leaflet::addMarkers()].
#' @noRd
attach_marker_icons <-
  function(
    map,
    data,
    latitude,
    longitude,
    d.icon,
    group = NULL,
    group_col = NULL,
    layerId = NULL,
    popup = NULL,
    popupOptions = NULL,
    label = NULL,
    labelOptions = NULL,
    options = leaflet::markerOptions(),
    clusterOptions = NULL,
    clusterId = NULL,
    alpha = 1
  ) {
    dims <- marker_dims(d.icon)

    # handle alpha
    options$opacity <- alpha

    # drop data where no plot was created
    errors <- data$.error
    data <- data[has_plot(data), ]

    if (nrow(data) == 0L) {
      signal_no_markers(errors, abort = FALSE)
      return(map)
    }

    # get marker arguments
    marker_arg <- list(
      map = map,
      lat = data[[latitude]],
      lng = data[[longitude]],
      icon = leaflet::makeIcon(
        iconUrl = data$url,
        iconHeight = dims$height,
        iconWidth = dims$width,
        iconAnchorX = dims$width / 2,
        iconAnchorY = dims$height / 2,
        popupAnchorX = -.Machine$double.eps,
        popupAnchorY = -(dims$height / 2) * 0.7
      ),
      group = if (!is.null(group_col)) data[[group_col]] else group,
      layerId = layerId,
      popupOptions = popupOptions,
      labelOptions = labelOptions,
      options = options,
      clusterOptions = clusterOptions,
      clusterId = clusterId
    )

    # deal w/ popups/labels
    if (!is.null(popup)) {
      marker_arg <- append(marker_arg, list(popup = data[[popup]]))
    }
    if (!is.null(label)) {
      marker_arg <- append(marker_arg, list(label = data[[label]]))
    }

    # add markers to map
    rlang::exec(leaflet::addMarkers, !!!marker_arg)
  }

#' Expand a `d.icon`/`d.fig` value into a width and height
#'
#' A single value is used for both; otherwise, `c(width, height)`.
#' @noRd
marker_dims <- function(d) {
  d <- rep_len(d, 2)
  list(width = d[[1]], height = d[[2]])
}

#' Which markers were successfully plotted?
#'
#' `create_polar_markers()` leaves `plot` as `NULL` where openair couldn't draw
#' a marker (e.g., there wasn't enough data).
#' @noRd
has_plot <- function(plots_df) {
  !vapply(plots_df$plot, is.null, logical(1))
}
