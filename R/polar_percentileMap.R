#' Percentile roses on dynamic and static maps
#'
#' The [percentileMap()] function creates a map using polar percentile roses as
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
#' @param percentile *The percentile values for the colour scale bin.*
#'
#'  *default:* `c(25, 50, 75, 90, 95)` | *scope:* dynamic & static
#'
#'   The percentile value(s) to plot using [openair::percentileRose()]. Must be
#'   a vector of values between `0` and `100`. If `percentile = NA` then only a
#'   mean line will be shown.
#'
#' @param intervals *Specifier for the percentile rose radial axis intervals.*
#'
#'  *default:* `"fixed"` | *scope:* dynamic & static
#'
#'   One of:
#' - `"fixed"` (the default) which ensures all of the markers use the same radial axis scale.
#' - `"free"` which allows all of the markers to use different radial axis scales.
#' - A numeric vector defining a sequence of numbers to use as the intervals, e.g., `intervals = c(0, 10, 30, 50)`.
#'
#' @inheritDotParams openair::percentileRose
#' @returns Either:
#'
#'  - *Dynamic:* A leaflet object
#'  - *Static:* A `ggplot2` object using [ggplot2::coord_sf()] coordinates with a `ggspatial` basemap
#' @export
#'
#' @seealso [openair::percentileRose()]
#'
#' @examples
#' \dontrun{
#' percentileMap(polar_data,
#'   pollutant = "nox",
#'   provider = "Esri.WorldGrayCanvas"
#' )
#' }
percentileMap <- function(
  data,
  pollutant = NULL,
  percentile = c(25, 50, 75, 90, 95),
  intervals = "fixed",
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

  # work out the radial axis shared by all markers
  # ("fixed" is the default, so only warn if it was asked for)
  intervals <- check_multipoll(
    intervals,
    pollutant,
    arg = "intervals",
    warn = !missing(intervals)
  )

  marker_intervals <- resolve_scale(
    intervals,
    "intervals",
    fixed = pretty(
      fixed_scale_data(
        openair::percentileRose,
        data,
        pollutant = pollutant,
        latitude = opts$latitude,
        longitude = opts$longitude,
        type = type,
        percentile = percentile,
        ...
      )[[pollutant]]
    )
  )

  # 2. Tidy the data, ready to draw one marker per site (and pollutant/type)
  prepped <- polar_map_prep(opts, data, pollutant, vars = "wd")

  # 3. Draw a percentileRose() for every marker
  markers <- polar_map_markers(
    opts,
    prepped,
    openair::percentileRose,
    fun_args = list(
      pollutant = "conc",
      percentile = percentile,
      intervals = marker_intervals
    )
  )

  # 4. Put the markers on a map
  map <- polar_map_place(opts, prepped, markers)

  # 5. Add a legend of the percentile bands
  # (`percentile = NA` only draws the mean, so there are no bands to show)
  if (legend && !anyNA(percentile)) {
    map <- polar_map_legend(
      map,
      opts,
      markers,
      spec = legend_discrete(percentile_labels(percentile), cols),
      title = "Percentile"
    )
  }

  map
}

#' Labels for the bands drawn by openair::percentileRose()
#' @noRd
percentile_labels <- function(percentile) {
  percs <- sort(unique(c(0, percentile)))
  paste(utils::head(percs, -1), percs[-1], sep = " - ")
}
