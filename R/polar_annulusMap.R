#' Polar annulus plots on dynamic and static maps
#'
#' The [annulusMap()] function creates a map using polar annulus plots as
#' markers. Any number of pollutants can be specified using the `pollutant`
#' argument, and multiple layers of markers can be created using `type`. By
#' default, these maps are dynamic and can be panned, zoomed, and otherwise
#' interacted with. Using the `static` argument allows for static images to be
#' produced instead.
#'
#' @inheritSection polarMap Parallel processing with mirai
#' @inheritSection polarMap Customisation of static maps using ggplot2
#' @family directional analysis maps
#'
#' @inheritParams polarMap
#' @param period *Temporal period for radial axis.*
#'
#'   *default:* `"hour"` | *scope:* dynamic & static
#'
#'   Options are "hour" (the default, to plot diurnal variations), "season" to
#'   plot variation throughout the year, "weekday" to plot day of the week
#'   variation and "trend" to plot the trend by wind direction.
#' @inheritDotParams openair::polarAnnulus
#' @returns Either:
#'
#'  - *Dynamic:* A leaflet object
#'  - *Static:* A `ggplot2` object using [ggplot2::coord_sf()] coordinates with a `ggspatial` basemap
#' @export
#'
#' @seealso [openair::polarAnnulus()]
#'
#' @examples
#' \dontrun{
#' annulusMap(polar_data,
#'   pollutant = "nox",
#'   period = "hour",
#'   provider = "Esri.WorldGrayCanvas"
#' )
#' }
annulusMap <- function(
  data,
  pollutant = NULL,
  period = "hour",
  limits = "free",
  breaks = NULL,
  latitude = NULL,
  longitude = NULL,
  crs = 4326,
  type = NULL,
  popup = NULL,
  label = NULL,
  provider = "OpenStreetMap",
  cols = "turbo",
  alpha = 1,
  theme = "default",
  key.position = "none",
  legend = TRUE,
  legend.position = NULL,
  legend.title = NULL,
  legend.title.autotext = TRUE,
  control.collapsed = FALSE,
  control.position = "topright",
  control.autotext = TRUE,
  d.icon = 200,
  d.fig = 3.5,
  d.dpi = 200,
  static = FALSE,
  static.nrow = NULL,
  api_key = NULL,
  progress = TRUE,
  ...,
  control = NULL
) {
  # 1. Check the options shared by all polar maps
  opts <- polar_map_options(
    data,
    latitude = latitude,
    longitude = longitude,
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
    control = control,
    ...
  )

  # work out the colour scale shared by all markers (`breaks` override
  # `limits`, and are dealt with below)
  limits <- check_multipoll(limits, pollutant)

  if (!is.null(breaks)) {
    marker_limits <- NA
  } else {
    marker_limits <- resolve_scale(
      limits,
      "limits",
      fixed = range(
        fixed_scale_data(
          openair::polarAnnulus,
          data,
          pollutant = pollutant,
          latitude = opts$latitude,
          longitude = opts$longitude,
          type = type,
          period = period,
          ...
        )$pred,
        na.rm = TRUE
      ),
      n = 2
    )
  }

  # 2. Tidy the data, ready to draw one marker per site (and pollutant/type)
  prepped <- polar_map_prep(opts, data, pollutant, vars = c("wd", "date"))

  fun_args <- list(pollutant = "conc", period = period, limits = marker_limits)

  # work out one set of breaks for all markers, so they share a legend
  if (!is.null(breaks)) {
    fun_args$breaks <- resolve_shared_breaks(
      fun = openair::polarAnnulus,
      fun_args = polar_fun_args(opts, fun_args),
      data = prepped$data,
      breaks = breaks,
      column = "pred",
      latitude = opts$latitude,
      longitude = opts$longitude,
      split_col = prepped$split_col
    )
  }

  # 3. Draw a polarAnnulus() for every marker
  markers <- polar_map_markers(opts, prepped, openair::polarAnnulus, fun_args)

  # 4. Put the markers on a map
  map <- polar_map_place(opts, prepped, markers)

  # 5. Add a legend, if all of the markers share a colour scale
  if (legend) {
    map <- polar_map_legend(
      map,
      opts,
      markers,
      spec = legend_from_markers(
        markers,
        column = "pred",
        limits = marker_limits,
        cols = cols,
        trans = opts$dots$trans %||% formals(openair::polarAnnulus)$trans
      ),
      title = pollutant
    )
  }

  map
}
