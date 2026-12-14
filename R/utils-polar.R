# Polar map engine -------------------------------------------------------------
#
# The directional analysis maps (`polarMap()`, `annulusMap()`, etc.) all follow
# the same five steps, each of which is a function below:
#
# 1. `polar_map_options()` - check the options shared by every polar map.
# 2. `polar_map_prep()`    - tidy the data and split it into one group per
#                            marker.
# 3. `polar_map_markers()` - draw an openair plot for every marker.
# 4. `polar_map_place()`   - put the markers on a leaflet or ggplot2 map.
# 5. `polar_map_legend()`  - add a legend shared by all of the markers.
#
# Anything specific to one function (e.g., working out "fixed" scales so that
# every marker uses the same colours) happens in that function, between these
# steps.

#' Step 1: Check the options shared by all polar `*Map()` functions
#'
#' Every polar `*Map()` function passes its shared arguments (everything other
#' than its data and openair-specific options) through here, so they're
#' checked in one place and can be passed on to the later steps as one object.
#'
#' @param data The data, used to guess the latitude/longitude columns.
#' @param ... The `...` of the calling function, which are passed on to the
#'   openair function.
#' @returns A list of the options, with:
#'   - `latitude`/`longitude` filled in, if they were guessed from `data`.
#'   - `provider` and `legend.position` checked and filled in.
#'   - `dots`, the calling function's `...`.
#' @noRd
polar_map_options <- function(
  data,
  latitude,
  longitude,
  crs,
  type,
  popup,
  label,
  provider,
  cols,
  alpha,
  theme,
  key.position,
  legend,
  legend.position,
  legend.title,
  legend.title.autotext,
  control.collapsed,
  control.position,
  control.autotext,
  d.icon,
  d.fig,
  d.dpi,
  static,
  static.nrow,
  api_key,
  progress,
  control = NULL,
  ...,
  call = rlang::caller_env()
) {
  dots <- rlang::list2(...)

  # `control` and `facet` have been replaced by `type` (and `facet` would
  # otherwise be silently passed on to openair via `...`)
  removed <- c(
    if (!is.null(control)) "control",
    intersect("facet", names(dots))
  )
  if (length(removed) > 0) {
    cli::cli_abort(
      c(
        "x" = "{.arg {removed}} {?has/have} been removed.",
        "i" = "Please use {.arg type} instead."
      ),
      call = call
    )
  }

  if (static) {
    check_installed_static()
  }

  provider <- check_providers(provider, static)
  legend.position <- check_legendposition(legend.position, static)
  latlon <- assume_latlon(data, latitude = latitude, longitude = longitude)

  list(
    latitude = latlon$latitude,
    longitude = latlon$longitude,
    crs = crs,
    type = type,
    popup = popup,
    label = label,
    provider = provider,
    cols = cols,
    alpha = alpha,
    theme = theme,
    key.position = key.position,
    legend = legend,
    legend.position = legend.position,
    legend.title = legend.title,
    legend.title.autotext = legend.title.autotext,
    control.collapsed = control.collapsed,
    control.position = control.position,
    control.autotext = control.autotext,
    d.icon = d.icon,
    d.fig = d.fig,
    d.dpi = d.dpi,
    static = static,
    static.nrow = static.nrow,
    api_key = api_key,
    progress = progress,
    dots = dots
  )
}

#' Step 2: Prepare data for a polar map
#'
#' Splits the data by `type`, builds any popups/labels, keeps only the columns
#' needed for plotting, and works out which column splits the markers into
#' layers (dynamic maps) or panels (static maps).
#'
#' @param opts The output of `polar_map_options()`.
#' @param pollutant The pollutant(s) to plot.
#' @param vars Other columns needed by the openair function (e.g., `"wd"`).
#' @param after Optionally, a second data frame for two-table plots (i.e.,
#'   `diffMap()`). Popups/labels only come from `data`.
#' @param pairwise Is a pairwise statistic being used in `polarMap()`? If so,
#'   the pollutants aren't pivoted, so they make a single marker.
#' @returns A list containing:
#'   - `data` (and `after`): the prepared data, with pollutants pivoted into
#'     `pollutant_name` and `conc` columns (unless `pairwise`).
#'   - `split_col`: the column which splits markers into layers/panels.
#'   - `popup`/`label`: the columns containing popups/labels, which may be
#'     new columns built here.
#'   - `pollutant`: the pollutants to facet static maps by.
#'   - `dropcol`: the column(s) whose missing values should be dropped.
#' @noRd
polar_map_prep <- function(
  opts,
  data,
  pollutant,
  vars,
  after = NULL,
  pairwise = FALSE
) {
  type <- opts$type
  latitude <- opts$latitude
  longitude <- opts$longitude
  popup <- opts$popup
  label <- opts$label

  cut <- function(x) {
    rlang::exec(
      openair::cutData,
      x = x,
      type = type %||% "default",
      !!!opts$dots
    )
  }

  data <- cut(data)

  # numeric columns (e.g., pollutants) have many values per marker, so any
  # shown in a popup/label are averaged at each marker
  is_numeric <- function(x) purrr::map_lgl(x, \(col) is.numeric(data[[col]]))

  if (length(popup) > 1 || any(is_numeric(popup))) {
    data <- quick_popup(
      data = data,
      popup = label_mean_popups(popup, data, latitude, longitude),
      latitude = latitude,
      longitude = longitude,
      control = type
    )
    popup <- ".popup"
  }

  if (any(is_numeric(label))) {
    data <- dplyr::mutate(
      data,
      .label = signif(mean(.data[[label]], na.rm = TRUE), 3),
      .by = dplyr::all_of(c(latitude, longitude, type %||% "default"))
    )
    label <- ".label"
  }

  data <- prepMapData(
    data = data,
    pollutant = pollutant,
    control = type,
    vars,
    latitude,
    longitude,
    popup,
    label,
    .to_narrow = !pairwise,
    .pairwise = pairwise
  )

  if (!is.null(after)) {
    after <- prepMapData(
      data = cut(after),
      pollutant = pollutant,
      control = type,
      vars,
      latitude,
      longitude
    )
  }

  # markers are split into layers/panels by pollutant, unless there's only one
  # pollutant and a `type` has been given
  if (length(pollutant) > 1 && !pairwise) {
    split_col <- "pollutant_name"
  } else if (!is.null(type)) {
    data[type] <- as.factor(data[[type]])
    if (!is.null(after)) {
      after[type] <- as.factor(after[[type]])
    }
    split_col <- type
  } else {
    if (pairwise) {
      data$pollutant_name <- "DUMMY"
    }
    split_col <- "pollutant_name"
  }

  list(
    data = data,
    after = after,
    split_col = split_col,
    popup = popup,
    label = label,
    # pairwise statistics use two pollutants but only make one marker, so
    # shouldn't be faceted by pollutant
    pollutant = if (pairwise) NULL else pollutant,
    dropcol = if (pairwise) pollutant else "conc"
  )
}

#' Complete the arguments for an openair function
#'
#' Adds the arguments shared by all polar `*Map()` functions (`plot`, `cols`,
#' etc.) and the user's `...` to those specific to one function.
#' @param opts The output of `polar_map_options()`.
#' @param fun_args Arguments specific to one openair function.
#' @noRd
polar_fun_args <- function(opts, fun_args) {
  dots <- opts$dots
  dots$annotate <- dots$annotate %||% FALSE
  c(
    fun_args,
    list(
      plot = FALSE,
      cols = opts$cols,
      theme = opts$theme,
      key.position = opts$key.position
    ),
    dots
  )
}

#' Step 3: Draw an openair plot for every marker
#'
#' @param opts The output of `polar_map_options()`.
#' @param prepped The output of `polar_map_prep()`.
#' @param fun The openair function (e.g., `openair::polarPlot`).
#' @param fun_args Arguments specific to `fun`, which are completed by
#'   `polar_fun_args()`.
#' @returns A data frame with one row per marker, with the image of each
#'   marker saved at `url` and the data openair used to draw it in `plot`.
#' @noRd
polar_map_markers <- function(opts, prepped, fun, fun_args) {
  create_polar_markers(
    fun = fun,
    fun_args = polar_fun_args(opts, fun_args),
    data = prepped$data,
    after = prepped$after,
    latitude = opts$latitude,
    longitude = opts$longitude,
    split_col = prepped$split_col,
    d.fig = opts$d.fig,
    d.dpi = opts$d.dpi,
    popup = prepped$popup,
    label = prepped$label,
    dropcol = prepped$dropcol,
    progress = opts$progress
  )
}

#' Step 4: Put the markers on a map
#'
#' @param opts The output of `polar_map_options()`.
#' @param prepped The output of `polar_map_prep()`.
#' @param markers The output of `polar_map_markers()`.
#' @returns A leaflet map or, if `opts$static`, a ggplot2 map.
#' @noRd
polar_map_place <- function(opts, prepped, markers) {
  if (opts$static) {
    create_static_map(
      plots_df = markers,
      latitude = opts$latitude,
      longitude = opts$longitude,
      split_col = prepped$split_col,
      pollutant = prepped$pollutant,
      facet = opts$type,
      facet.nrow = opts$static.nrow,
      api_key = opts$api_key,
      d.icon = opts$d.icon,
      crs = opts$crs,
      provider = opts$provider,
      alpha = opts$alpha
    )
  } else {
    make_leaflet_map(
      markers,
      latitude = opts$latitude,
      longitude = opts$longitude,
      crs = opts$crs,
      provider = opts$provider,
      d.icon = opts$d.icon,
      popup = prepped$popup,
      label = prepped$label,
      split_col = prepped$split_col,
      control.collapsed = opts$control.collapsed,
      control.position = opts$control.position,
      control.autotext = opts$control.autotext,
      alpha = opts$alpha
    )
  }
}

#' Step 5: Add a legend shared by all of the markers
#'
#' @param map The output of `polar_map_place()`.
#' @param opts The output of `polar_map_options()`.
#' @param markers The output of `polar_map_markers()`.
#' @param spec A legend specification, from `legend_continuous()`,
#'   `legend_discrete()`, `legend_from_markers()` or `legend_from_roses()`. If
#'   `NULL` (e.g., when each marker has its own colour scale), no legend is
#'   drawn.
#' @param title The legend title, used unless the user gave `legend.title`.
#' @returns `map`, with a legend.
#' @noRd
polar_map_legend <- function(map, opts, markers, spec, title) {
  add_polar_legend(
    map,
    spec = spec,
    static = opts$static,
    title = create_legend_title(
      static = opts$static,
      legend.title.autotext = opts$legend.title.autotext,
      legend.title = opts$legend.title,
      str = paste(title, collapse = if (opts$static) ", " else ",<br>")
    ),
    position = opts$legend.position,
    alpha = opts$alpha,
    plots_df = markers,
    latitude = opts$latitude,
    longitude = opts$longitude,
    crs = opts$crs
  )
}
