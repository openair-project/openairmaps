# Shared scales ----------------------------------------------------------------
#
# Each marker is a separate openair plot, so by default each would have its
# own colour scale. These work out scales that are shared by every marker.

#' Resolve a "fixed"/"free"/numeric colour or axis scale argument
#'
#' Several `*Map()` functions take an argument (e.g., `limits`, `breaks`,
#' `intervals`) which is either `"fixed"` (shared across all markers),
#' `"free"` (each marker has its own) or user-defined numeric values.
#' @param x The user-provided value.
#' @param arg The name of the argument, for error messages.
#' @param fixed The value to use for `"fixed"`. Only evaluated if needed, so
#'   can be an expensive computation (e.g., using `fixed_scale_data()`).
#' @param free The value to use for `"free"`.
#' @param n If the numeric vector must be a certain length, used in error
#'   messages.
#' @noRd
resolve_scale <- function(
  x,
  arg,
  fixed,
  free = NULL,
  n = NULL,
  call = rlang::caller_env()
) {
  if ("fixed" %in% x) {
    fixed
  } else if ("free" %in% x) {
    free
  } else if (is.numeric(x)) {
    x
  } else {
    vec <- if (is.null(n)) {
      "a numeric vector"
    } else {
      "a numeric vector of length {n}"
    }
    cli::cli_abort(
      c(
        "!" = "Do not recognise {.field {arg}} value of {.code {x}}",
        "i" = paste(
          "{.field {arg}} should be one of {.code 'fixed'}, {.code 'free'} or",
          vec
        )
      ),
      call = call
    )
  }
}

#' Run an openair function once over all markers' data
#'
#' Used to work out "fixed" scales: each marker becomes one panel, so the
#' returned data covers every marker and a shared scale can be calculated
#' from it.
#' @param fun An openair function (e.g., `openair::polarPlot`).
#' @param ... Passed to `fun`.
#' @returns The `$data` returned by `fun`.
#' @noRd
fixed_scale_data <- function(
  fun,
  data,
  pollutant,
  latitude,
  longitude,
  type,
  ...,
  call = rlang::caller_env()
) {
  check_pollutant(pollutant, call = call)

  data$latlng <- paste(data[[latitude]], data[[longitude]])

  fun(
    data,
    pollutant = pollutant,
    type = c("latlng", type %||% "default"),
    plot = FALSE,
    ...
  )$data
}

#' Resolve colour `breaks` once, across all polar markers
#'
#' openair works out binned colour scales from each plot's own modelled
#' surface, so markers given e.g. `breaks = 5` would each end up with different
#' intervals and no shared legend could be drawn. This mirrors the approach of
#' `limits = "fixed"`: the openair function is run once on all of the data,
#' with one panel per marker, so that a single set of breakpoints is calculated.
#' These are then returned (alongside any user-defined labels) to be passed to
#' each individual marker, so all markers share identical intervals.
#'
#' openair doesn't return the numeric breakpoints it calculates, so they are
#' parsed from its default interval labels (e.g., `"15 to 64"`). This is why
#' any user-defined labels are left out of the initial run.
#'
#' @param fun The openair function (e.g., `openair::polarPlot`).
#' @param fun_args The arguments used to draw each marker.
#' @param data The prepped data (i.e., the output of `prepMapData()`).
#' @param breaks The user-provided `breaks`; a numeric vector, a single number,
#'   or a list from `openair::breakOpts()`.
#' @param column The colour variable in the data returned by `fun` (e.g.,
#'   `"z"` for `polarPlot()`).
#' @returns A list to pass to the `breaks` argument of `fun`.
#' @noRd
resolve_shared_breaks <- function(
  fun,
  fun_args,
  data,
  breaks,
  column,
  latitude,
  longitude,
  split_col
) {
  opts <- if (is.list(breaks)) breaks else list(breaks = breaks)
  labels <- opts$labels

  # one panel per marker, with default labels so they can be parsed
  data$.marker <- paste(data[[latitude]], data[[longitude]], data[[split_col]])
  args <- fun_args
  args$type <- ".marker"
  args$labels <- NULL
  args$breaks <- utils::modifyList(opts, list(labels = NULL), keep.null = TRUE)

  pooled <- rlang::exec(fun, mydata = data, !!!args)$data
  intervals <- levels(pooled[[column]])

  bounds <- strsplit(intervals, " to ", fixed = TRUE)
  lower <- suppressWarnings(as.numeric(vapply(bounds, `[`, "", 1)))
  upper <- suppressWarnings(as.numeric(vapply(bounds, `[`, "", 2)))

  if (
    is.null(intervals) ||
      anyNA(lower) ||
      anyNA(upper) ||
      any(lengths(bounds) != 2)
  ) {
    cli::cli_abort(
      c(
        "x" = "Could not work out a shared set of {.arg breaks} for all polar markers.",
        "i" = "Try providing a numeric vector of {.arg breaks} instead."
      )
    )
  }

  # the outer breaks are open-ended so that openair never extends them to
  # cover an individual marker's data (which would change that marker's
  # labels), and so the precision of the parsed labels doesn't matter. The
  # labels from the initial run are kept so the true range is still shown.
  opts$breaks <- c(-Inf, lower[-1], Inf)
  opts$labels <- labels %||% intervals
  opts
}

#' get breaks for the "rose" functions
#' @param breaks as given by windrose
#' @param ws.int as given by windrose
#' @param vec the vector to calc max/min/q90
#' @param polrose use pollutionrose method? T/F
#' @noRd
getBreaks <- function(breaks, ws.int, vec, polrose) {
  if (is.numeric(breaks) && length(breaks) == 1 && polrose) {
    breaks <- unique(pretty(
      c(
        min(vec, na.rm = TRUE),
        stats::quantile(vec, probs = 0.9, na.rm = TRUE)
      ),
      breaks
    ))
  }
  if (length(breaks) == 1) {
    breaks <- 0:(breaks - 1) * ws.int
  }
  if (max(breaks) < max(vec, na.rm = TRUE)) {
    breaks <- c(breaks, max(vec, na.rm = TRUE))
  }
  breaks <- unique(breaks)
  breaks <- sort(breaks)
  breaks
}
