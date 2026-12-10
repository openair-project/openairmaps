# Legends ----------------------------------------------------------------------
#
# Shared legends for maps of many polar markers.

#' Create a legend title
#' @noRd
create_legend_title <- function(
  static,
  legend.title.autotext,
  legend.title,
  str
) {
  legend.title <- legend.title %||% str
  if (!legend.title.autotext) {
    return(legend.title)
  }
  if (static) openair::quickText(legend.title) else quickTextHTML(legend.title)
}

#' Legend specifications for polar marker maps
#'
#' openair polar plots are either *continuous* (a numeric colour scale between
#' `limits`) or *discrete* (binned into labelled intervals using `breaks`).
#' These describe the shared legend for a map of many markers, which
#' `add_polar_legend()` then draws on a leaflet or ggplot2 map.
#'
#' Colours match those openair uses: `openColours(cols)` stretched between the
#' limits for continuous scales, and `openColours(cols, n = <n intervals>)` for
#' discrete ones.
#' @noRd
legend_continuous <- function(limits, cols) {
  list(type = "continuous", limits = limits, cols = cols)
}

#' @rdname legend_continuous
#' @noRd
legend_discrete <- function(labels, cols) {
  list(
    type = "discrete",
    labels = labels,
    colours = openair::openColours(scheme = cols, n = length(labels))
  )
}

#' Work out the shared legend from the markers themselves
#'
#' `column` is the colour variable in the data returned by the openair
#' function for each marker (e.g., `"z"` for `polarPlot()`). If this is a
#' factor, the scale is discrete and a legend can be drawn as long as every
#' marker shares the same intervals. If it is numeric, a legend can only be
#' drawn if a shared set of `limits` has been used. Otherwise, each marker has
#' its own scale so there's no shared legend to draw, and `NULL` is returned.
#'
#' `trans` is the colour scale transform used by openair (e.g., `"log10"`).
#' Continuous legends are drawn on a linear scale, so would be misleading for
#' transformed markers and aren't drawn. Discrete legends are unaffected, as
#' openair bins the untransformed values.
#' @param plots_df The output of `polar_map_markers()`.
#' @noRd
legend_from_markers <- function(
  plots_df,
  column,
  limits = NULL,
  cols,
  trans = FALSE
) {
  values <- lapply(marker_data(plots_df), `[[`, column)
  legend_from_values(values, limits = limits, cols = cols, trans = trans)
}

#' Work out the shared legend of wind/pollution rose markers
#'
#' `windRose()` and `pollutionRose()` return their colour intervals as an
#' attribute of their data, rather than a column, but otherwise work like
#' `legend_from_markers()`.
#' @noRd
legend_from_roses <- function(plots_df, cols) {
  intervals <- lapply(marker_data(plots_df), \(data) {
    intervals <- attr(data, "intervals")
    factor(intervals, intervals)
  })
  legend_from_values(intervals, cols = cols)
}

#' The data of every marker that could be drawn
#' @noRd
marker_data <- function(plots_df) {
  Filter(Negate(is.null), plots_df$plot)
}

#' Work out a shared legend from the colour values of each marker
#' @param values A list, with the colour values of each marker.
#' @inheritParams legend_from_markers
#' @noRd
legend_from_values <- function(values, limits = NULL, cols, trans = FALSE) {
  if (length(values) == 0) {
    return(NULL)
  }

  # discrete scales - a legend can be drawn if every marker has the same bins
  if (all(vapply(values, is.factor, logical(1)))) {
    lvls <- unique(lapply(values, levels))
    if (length(lvls) > 1) {
      return(NULL)
    }
    return(legend_discrete(lvls[[1]], cols))
  }

  # continuous scales - a legend can be drawn if every marker has the same
  # limits
  if (!is.null(limits) && length(limits) == 2 && !anyNA(limits)) {
    if (!isFALSE(trans)) {
      cli::cli_inform(
        c(
          "i" = "No shared legend has been drawn as the colour scale has been transformed using {.arg trans}.",
          "i" = "Set {.code trans = FALSE} or provide {.arg breaks} to draw a shared legend."
        )
      )
      return(NULL)
    }
    return(legend_continuous(limits, cols))
  }

  NULL
}

#' Add a polar marker legend to a leaflet or ggplot2 map
#'
#' The one place shared polar marker legends are drawn, so they look the same
#' across `polarMap()`, `annulusMap()`, etc.
#' @param spec A legend specification, from `legend_continuous()`,
#'   `legend_discrete()`, `legend_from_markers()` or `legend_from_roses()`. If
#'   `NULL`, no legend is drawn.
#' @param plots_df,latitude,longitude,crs Only needed for static maps, which
#'   need some (invisible) data to attach a legend to.
#' @noRd
add_polar_legend <- function(
  map,
  spec,
  static,
  title,
  position,
  alpha = 1,
  plots_df = NULL,
  latitude = NULL,
  longitude = NULL,
  crs = 4326
) {
  if (is.null(spec)) {
    return(map)
  }

  if (!static) {
    if (spec$type == "continuous") {
      return(leaflet::addLegend(
        map,
        title = title,
        position = position,
        opacity = alpha,
        pal = leaflet::colorNumeric(
          palette = openair::openColours(scheme = spec$cols),
          domain = spec$limits
        ),
        values = spec$limits
      ))
    }

    # leaflet legends don't understand 8-digit (transparent) hex codes
    colours <- grDevices::rgb(
      t(grDevices::col2rgb(spec$colours)),
      maxColorValue = 255
    )
    return(leaflet::addLegend(
      map,
      title = title,
      position = position,
      opacity = alpha,
      colors = colours,
      labels = spec$labels
    ))
  }

  # static maps need a layer for the legend to belong to - use invisible points
  # at the marker locations (reprojected, like the markers themselves)
  points <-
    dplyr::distinct(plots_df, .data[[longitude]], .data[[latitude]]) |>
    as_lnglat(latitude, longitude, crs)

  if (spec$type == "continuous") {
    return(
      map +
        ggplot2::geom_point(
          data = points,
          ggplot2::aes(.data[[longitude]], .data[[latitude]], color = 0),
          alpha = 0
        ) +
        ggplot2::scale_color_gradientn(
          limits = spec$limits,
          colours = openair::openColours(scheme = spec$cols)
        ) +
        ggplot2::labs(color = title) +
        ggplot2::theme(legend.position = position)
    )
  }

  intervals <- factor(spec$labels, spec$labels)
  dummy <- tidyr::crossing(points, intervals)

  map +
    ggplot2::geom_point(
      data = dummy,
      ggplot2::aes(
        .data[[longitude]],
        .data[[latitude]],
        color = .data[["intervals"]],
        fill = .data[["intervals"]]
      ),
      size = 0,
      key_glyph = ggplot2::draw_key_rect
    ) +
    ggplot2::scale_color_manual(
      values = stats::setNames(spec$colours, spec$labels),
      drop = FALSE,
      aesthetics = c("color", "fill")
    ) +
    ggplot2::labs(color = title, fill = title) +
    ggplot2::theme(legend.position = position)
}
