#' Polar frequency plots on dynamic and static maps
#'
#' The [freqMap()] function creates a map using polar frequency plots as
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
#' @param statistic *The statistic that should be applied to each wind
#'  speed/direction bin.*
#'
#'  *default:* `"mean"` | *scope:* dynamic & static
#'
#'  Can be "frequency", "mean", "median", "max" (maximum), "stdev" (standard
#'  deviation) or "weighted.mean". The option "frequency" is the simplest and
#'  plots the frequency of wind speed/direction in different bins. The scale
#'  therefore shows the counts in each bin. The option "mean" (the default) will
#'  plot the mean concentration of a pollutant (see next point) in wind
#'  speed/direction bins, and so on.  Finally, "weighted.mean" will plot the
#'  concentration of a pollutant weighted by wind speed/direction. Each segment
#'  therefore provides the percentage overall contribution to the total
#'  concentration. Note that for options other than "frequency", it is necessary
#'  to also provide the name of a pollutant. See function [openair::cutData()]
#'  for further details.
#'
#' @param breaks *Specifier for the breaks of the plot colour scale.*
#'
#'   *default:* `"free"` | *scope:* dynamic & static
#'
#'   One of:
#' - `"fixed"` which ensures all of the markers use the same colour scale.
#' - `"free"` (the default) which allows all of the markers to use different
#'   colour scales.
#' - A numeric vector defining a sequence of numbers to use as the breaks. The
#'   sequence could represent one with equal spacing, e.g., `breaks = seq(0,
#'   100, 10)` - a scale from 0-10 in intervals of 10, or a more flexible
#'   sequence, e.g., `breaks = c(0, 1, 5, 7, 10)`, which may be useful for some
#'   situations.
#' @inheritDotParams openair::polarFreq
#' @returns Either:
#'
#'  - *Dynamic:* A leaflet object
#'  - *Static:* A `ggplot2` object using [ggplot2::coord_sf()] coordinates with a `ggspatial` basemap
#' @export
#'
#' @seealso [openair::polarFreq()]
#'
#' @examples
#' \dontrun{
#' freqMap(polar_data,
#'   pollutant = "nox",
#'   statistic = "mean",
#'   provider = "Esri.WorldGrayCanvas"
#' )
#' }
freqMap <- function(
  data,
  pollutant = NULL,
  statistic = "mean",
  breaks = "free",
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

  # allow no pollutant when statistic = "frequency" - the rest of the package
  # needs a column to reshape and split the markers by, but this placeholder
  # must not be passed to openair (see `polar_freq_count()`)
  fun <- openair::polarFreq
  if (statistic == "frequency") {
    data$.frequency <- 1L
    legend_title <- "Frequency"
    pollutant <- ".frequency"
    fun <- polar_freq_count
  } else {
    legend_title <- pollutant
  }

  # work out the colour scale shared by all markers
  breaks <- check_multipoll(breaks, pollutant, arg = "breaks")

  # (breaks are always calculated on untransformed weights, so override any
  # `trans` given in `...`)
  fixed_args <- opts$dots
  fixed_args$trans <- FALSE

  marker_breaks <- resolve_scale(
    breaks,
    "breaks",
    fixed = pretty(
      rlang::exec(
        fixed_scale_data,
        fun,
        data,
        pollutant = pollutant,
        latitude = opts$latitude,
        longitude = opts$longitude,
        type = type,
        statistic = statistic,
        !!!fixed_args
      )$weights,
      n = 10
    )
  )

  # 2. Tidy the data, ready to draw one marker per site (and pollutant/type)
  prepped <- polar_map_prep(opts, data, pollutant, vars = c("wd", "ws"))

  # 3. Draw a polarFreq() for every marker
  markers <- polar_map_markers(
    opts,
    prepped,
    fun,
    fun_args = list(
      pollutant = "conc",
      breaks = marker_breaks,
      statistic = statistic
    )
  )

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
        column = "weights",
        limits = opts$dots$limits,
        cols = cols,
        trans = opts$dots$trans %||% formals(openair::polarFreq)$trans
      ),
      title = legend_title
    )
  }

  map
}

#' `openair::polarFreq()`, without a pollutant
#'
#' openair counts the measurements in each bin itself when `statistic =
#' "frequency"`, and errors (or, with a warning, switches to `statistic =
#' "mean"`) if a `pollutant` is given. `freqMap()` still needs a placeholder
#' pollutant column for its own data preparation, so this drops it before
#' calling openair. Defined at the top level (rather than inside `freqMap()`)
#' so it can be sent to parallel workers without the calling environment.
#' @noRd
polar_freq_count <- function(mydata, pollutant = NULL, ...) {
  openair::polarFreq(mydata, ...)
}
