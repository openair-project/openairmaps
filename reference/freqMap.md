# Polar frequency plots on dynamic and static maps

The `freqMap()` function creates a map using polar frequency plots as
markers. Any number of pollutants can be specified using the `pollutant`
argument, and multiple layers of markers can be created using `type`. By
default, these maps are dynamic and can be panned, zoomed, and otherwise
interacted with. Using the `static` argument allows for static images to
be produced instead.

## Usage

``` r
freqMap(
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
)
```

## Arguments

- data:

  *Input data table with pollutant, wind, and geo-spatial information.*

  **required** \| *scope:* dynamic & static

  A data frame. The data frame must contain the data to plot the
  directional analysis marker, which includes wind speed (`ws`), wind
  direction (`wd`), and the column representing the concentration of a
  pollutant. In addition, `data` must include a decimal latitude and
  longitude (or X/Y coordinate used in conjunction with `crs`).

- pollutant:

  *Pollutant name(s).*

  **required** \| *scope:* dynamic & static

  The column name(s) of the pollutant(s) to plot. If multiple pollutants
  are specified and a non-pairwise statistic is supplied, the `type`
  argument will no longer be able to be used and:

  - *Dynamic*: The pollutants can be toggled between using a "layer
    control" menu.

  - *Static*: The pollutants will each appear in a different panel.

  Multiple `pollutants` prohibit the use of the `type` argument for
  non-pairwise statistics.

- statistic:

  *The statistic that should be applied to each wind speed/direction
  bin.*

  *default:* `"mean"` \| *scope:* dynamic & static

  Can be "frequency", "mean", "median", "max" (maximum), "stdev"
  (standard deviation) or "weighted.mean". The option "frequency" is the
  simplest and plots the frequency of wind speed/direction in different
  bins. The scale therefore shows the counts in each bin. The option
  "mean" (the default) will plot the mean concentration of a pollutant
  (see next point) in wind speed/direction bins, and so on. Finally,
  "weighted.mean" will plot the concentration of a pollutant weighted by
  wind speed/direction. Each segment therefore provides the percentage
  overall contribution to the total concentration. Note that for options
  other than "frequency", it is necessary to also provide the name of a
  pollutant. See function
  [`openair::cutData()`](https://openair-project.github.io/openair/reference/cutData.html)
  for further details.

- breaks:

  *Specifier for the breaks of the plot colour scale.*

  *default:* `"free"` \| *scope:* dynamic & static

  One of:

  - `"fixed"` which ensures all of the markers use the same colour
    scale.

  - `"free"` (the default) which allows all of the markers to use
    different colour scales.

  - A numeric vector defining a sequence of numbers to use as the
    breaks. The sequence could represent one with equal spacing, e.g.,
    `breaks = seq(0, 100, 10)` - a scale from 0-10 in intervals of 10,
    or a more flexible sequence, e.g., `breaks = c(0, 1, 5, 7, 10)`,
    which may be useful for some situations.

- latitude, longitude:

  *The decimal latitude(Y)/longitude(X).*

  *default:* `NULL` \| *scope:* dynamic & static

  Column names representing the decimal latitude and longitude (or other
  Y/X coordinate if using a different `crs`). If not provided, will be
  automatically inferred from data by looking for a column named
  "lat"/"latitude" or "lon"/"lng"/"long"/"longitude"
  (case-insensitively).

- crs:

  *The coordinate reference system (CRS).*

  *default:* `4326` \| *scope:* dynamic & static

  The coordinate reference system (CRS) of the data, passed to
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html).
  By default this is [EPSG:4326](https://epsg.io/4326), the CRS
  associated with the commonly used latitude and longitude coordinates.
  Different coordinate systems can be specified using `crs` (e.g.,
  `crs = 27700` for the [British National Grid](https://epsg.io/27700)).
  Note that non-lat/lng coordinate systems will be re-projected to
  EPSG:4326 for plotting on the map.

- type:

  *A method to condition the `data` for separate plotting.*

  *default:* `NULL` \| *scope:* dynamic & static

  Used for splitting the input data into different groups, passed to the
  `type` argument of
  [`openair::cutData()`](https://openair-project.github.io/openair/reference/cutData.html).
  When `type` is specified:

  - *Dynamic*: The different data splits can be toggled between using a
    "layer control" menu.

  - *Static*: The data splits will each appear in a different panel.

  `type` cannot be used if multiple `pollutant` columns have been
  provided.

- popup:

  *Content for marker popups on dynamic maps.*

  *default:* `NULL` \| *scope:* dynamic

  Columns to be used as the HTML content for marker popups on dynamic
  maps. Popups may be useful to show information about the individual
  sites (e.g., site names, codes, types, etc.). If a vector of column
  names are provided they are passed to
  [`buildPopup()`](https://openair-project.github.io/openairmaps/reference/buildPopup.md)
  using its default values.

  Numeric columns (e.g., pollutant concentrations) have many values at
  each marker, so are averaged and labelled as such (e.g., "NO₂
  (mean)"). Names given to `popup` (e.g., `c("Mean NOx" = "nox")`) are
  used instead of these labels.

- label:

  *Content for marker hover-over on dynamic maps.*

  *default:* `NULL` \| *scope:* dynamic

  Column to be used as the HTML content for hover-over labels. Labels
  are useful for the same reasons as popups, though are typically
  shorter. As with `popup`, numeric columns are averaged at each marker.

- provider:

  *The basemap(s) to be used.*

  *default:* `"OpenStreetMap"` \| *scope:* dynamic & static

  The base map(s) to be used for the map. If not provided, will default
  to `"OpenStreetMap"`/`"osm"` for both dynamic and static maps.

  - *Dynamic*: Any number of
    [leaflet::providers](https://rstudio.github.io/leaflet/reference/providers.html).
    See <http://leaflet-extras.github.io/leaflet-providers/preview/> for
    a list of all base maps that can be used. If multiple base maps are
    provided, they can be toggled between using a "layer control"
    interface. By default, the interface will use the provider names as
    labels, but users can define their own using a named vector (e.g.,
    `c("Default" = "OpenStreetMap", "Satellite" = "Esri.WorldImagery")`)

  - *Static*: One of the options listed in
    [`rosm::osm.types()`](https://rdrr.io/pkg/rosm/man/deprecated.html)
    (for example, `"osm"`, `"cartodark"`, `"cartolight"`, etc.).

  There is some overlap in static and dynamic providers. For example,
  `{ggspatial}` uses "osm" to specify "OpenStreetMap". When static
  providers are provided to dynamic maps or vice versa, `{openairmaps}`
  will attempt to substitute the correct provider string.

- cols:

  *Colours to use for plotting.*

  *default:* `"turbo"` \| *scope:* dynamic & static

  The colours used for plotting, passed to
  [`openair::openColours()`](https://openair-project.github.io/openair/reference/openColours.html).
  The default, `"turbo"`, is a rainbow palette with relatively
  perceptually uniform colours.

- alpha:

  *Transparency value for polar markers.*

  *default:* `1` \| *scope:* dynamic & static

  A value between 0 (fully transparent) and 1 (fully opaque).

- theme:

  *Custom ggplot2 theme for the polar markers.*

  *default:* `"default"` \| *scope:* dynamic & static

  A custom `ggplot2` theme to add to the polar markers. This should
  ideally be a partial theme (i.e.,
  [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html))
  over a complete theme (e.g.,
  [`ggplot2::theme_bw()`](https://ggplot2.tidyverse.org/reference/ggtheme.html))
  as other arguments like `key` interact with the plot theme *before*
  custom themes are set, so would be overridden by a complete theme.

- key.position:

  *Legend position for individual marker legends.*

  *default:* `"none"` \| *scope:* dynamic & static

  When `key.position` is not `"none"`, a key will be drawn for each
  individual marker. Potentially useful when `limits = "free"`, but of
  limited use otherwise.

- legend:

  *Draw a shared legend?*

  *default:* `TRUE` \| *scope:* dynamic & static

  When all markers share the same colour scale, should a shared legend
  be created at the side of the map? This is the case for:

  - *Continuous* colour scales, when all markers share the same `limits`
    (e.g., when `limits != "free"` in
    [`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md)),
    which are shown as a colour bar. This legend is not drawn if the
    colour scale has been transformed using `trans` (e.g.,
    `trans = "log10"`), as it would be misleading.

  - *Discrete* colour scales, when all markers are binned into the same
    intervals (e.g., when `breaks` are passed to
    [`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md),
    or in
    [`windroseMap()`](https://openair-project.github.io/openairmaps/reference/windroseMap.md)),
    which are shown as a set of labelled colours.

- legend.position:

  *Position of the shared legend.*

  *default:* `NULL` \| *scope:* dynamic & static

  When `legend = TRUE`, where should the legend be placed?

  - *Dynamic*: One of "topright", "topleft", "bottomleft" or
    "bottomright". Passed to the `position` argument of
    [`leaflet::addLegend()`](https://rstudio.github.io/leaflet/reference/addLegend.html).

  - *Static*: One of "top", "right", "bottom" or "left". Passed to the
    `legend.position` argument of
    [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html).

- legend.title:

  *Title of the legend.*

  *default:* `NULL` \| *scope:* dynamic & static

  By default, when `legend.title = NULL`, the function will attempt to
  provide a sensible legend title. `legend.title` allows users to
  overwrite this - for example, to include units or other contextual
  information. For *dynamic* maps, users may wish to use HTML tags to
  format the title.

- legend.title.autotext:

  *Automatically format the title of the legend?*

  *default:* `TRUE` \| *scope:* dynamic & static

  When `legend.title.autotext = TRUE`, `legend.title` will be first run
  through
  [`quickTextHTML()`](https://openair-project.github.io/openairmaps/reference/quickTextHTML.md)
  (*dynamic*) or
  [`openair::quickText()`](https://openair-project.github.io/openair/reference/quickText.html)
  (*static*).

- control.collapsed:

  *Show the layer control as a collapsed?*

  *default:* `FALSE` \| *scope:* dynamic

  For *dynamic* maps, should the "layer control" interface be collapsed?
  If `TRUE`, users will have to hover over an icon to view the options.

- control.position:

  *Position of the layer control menu*

  *default:* `"topright"` \| *scope:* dynamic

  When `type != NULL`, or multiple pollutants are specified, where
  should the "layer control" interface be placed? One of "topleft",
  "topright", "bottomleft" or "bottomright". Passed to the `position`
  argument of
  [`leaflet::addLayersControl()`](https://rstudio.github.io/leaflet/reference/addLayersControl.html).

- control.autotext:

  *Automatically format the content of the layer control menu?*

  *default:* `TRUE` \| *scope:* dynamic

  When `control.autotext = TRUE`, the content of the "layer control"
  interface will be first run through
  [`quickTextHTML()`](https://openair-project.github.io/openairmaps/reference/quickTextHTML.md).

- d.icon:

  *The diameter of the plot on the map in pixels.*

  *default:* `200` \| *scope:* dynamic & static

  This will affect the size of the individual polar markers.
  Alternatively, a vector in the form `c(width, height)` can be provided
  if a non-circular marker is desired.

- d.fig:

  *The diameter of the plots to be produced using `{openair}` in
  inches.*

  *default:* `3.5` \| *scope:* dynamic & static

  This will affect the relative size of the text and lines in the
  markers; larger values make these smaller compared to the rest of the
  marker. To change the resolution of the markers, use `d.dpi`.
  Alternatively, a vector in the form `c(width, height)` can be provided
  if a non-circular marker is desired.

- d.dpi:

  *The resolution of the plots to be produced using `{openair}` in dots
  per inch.*

  *default:* `200` \| *scope:* dynamic & static

  Higher values give sharper markers, without changing their size on the
  map or the relative size of their text and lines, but increase the
  file size of the map.

- static:

  *Produce a static map?*

  *default:* `FALSE`

  This controls whether a *dynamic* or *static* map is produced. The
  former is the default and is broadly more useful, but the latter may
  be preferable for DOCX or PDF outputs (e.g., academic papers).

- static.nrow:

  *Number of rows in a static map.*

  *default:* `NULL` \| *scope:* static

  Controls the number of rows of panels on a static map when multiple
  `pollutant`s or `type` are specified; passed to the `nrow` argument of
  [`ggplot2::facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html).
  The default, `NULL`, results in a roughly square grid of panels.

- api_key:

  *API key for certain 'static' base map providers.*

  *default:* `NULL` \| *scope:* static

  Passed to the `api_key` argument of
  [`ggspatial::annotation_map_tile()`](https://paleolimbot.github.io/ggspatial/reference/annotation_map_tile.html).
  Needed for certain `providers` (e.g., `"cartolight"`).

- progress:

  *Show a progress bar?*

  *default:* `TRUE` \| *scope:* dynamic & static

  By default, a progress bar is shown to visualise the function's
  progress creating individual polar markers. This option allows this to
  be turned off, if desired.

- ...:

  Arguments passed on to
  [`openair::polarFreq`](https://openair-project.github.io/openair/reference/polarFreq.html)

  `mydata`

  :   A data frame minimally containing a wind speed, a decimal wind
      direction, and `date`.

  `ws`

  :   The name of the column in `mydata` representing the wind speed.
      Defaults to `"ws"`.

  `wd`

  :   The name of the column in `mydata` representing the decimal wind
      direction, 0 to 360 where 0/360 are North and 180 is South.
      Defaults to `"wd"`.

  `ws.int`

  :   Wind speed interval assumed. In some cases e.g. a low met mast, an
      interval of 0.5 may be more appropriate.

  `wd.nint`

  :   Number of intervals of wind direction.

  `grid.line`

  :   Radial spacing of grid lines.

  `limits`

  :   The limits of the colour scale, in the form `c(lower, upper)`. For
      example, `limits = c(0, 100)` will set the colour scale to be
      between `0` and `100`. Values greater than `100` will be coloured
      as if they were `100`, and those lower than `0` will be coloured
      as if they were `0`. `limits` can be wider than the range of the
      data, which can be useful for ensuring multiple plots share the
      same colour scale.

  `trans`

  :   Should a transformation be applied to the colour scale? If the
      distribution of data is skewed, the default scale may be dominated
      by a few high values, so a log or square-root transform may mean
      the whole colour scale is better presented on the plot. Can be:

      - `FALSE`, which performs no transform.

      - `TRUE`, which uses an appropriate transform for the plot type
        (usually `"log10"`).

      - A `scales` 'transform' object (e.g.,
        [`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html)).

      - A character string corresponding to a `scales` transform
        function. Useful options include `"sqrt"`, `"log10"`, `"log2"`,
        `"log1p"`, `"pseudo_log"` and `"reverse"`.

  `min.bin`

  :   The minimum number of points allowed in a wind speed/wind
      direction bin. The default is 1. A value of two requires at least
      2 valid records in each bin an so on; bins with less than 2 valid
      records are set to NA. Care should be taken when using a value \>
      1 because of the risk of removing real data points. It is
      recommended to consider your data with care. Also, the `polarFreq`
      function can be of use in such circumstances.

  `ws.upper`

  :   A user-defined upper wind speed to use. This is useful for
      ensuring a consistent scale between different plots. For example,
      to always ensure that wind speeds are displayed between 1-10, set
      `ws.int = 10`.

  `angle.scale`

  :   In radial plots (e.g.,
      [`polarPlot()`](https://openair-project.github.io/openair/reference/polarPlot.html)),
      the radial scale is drawn directly on the plot itself. While
      suitable defaults have been chosen, sometimes the placement of the
      scale may interfere with an interesting feature. `angle.scale` can
      take any value between `0` and `360` to place the scale at a
      different angle, or `FALSE` to move it to the side of the plots.

  `compass.points`

  :   In radial plots (e.g.,
      [`polarPlot()`](https://openair-project.github.io/openair/reference/polarPlot.html)),
      the number of compass directions to label and draw gridlines for.
      The default, `4`, shows N/E/S/W. `8` adds the intercardinal
      directions (NE/SE/SW/NW) and `16` further adds the secondary
      intercardinal directions (NNE/ENE/ESE/etc.). `0` displays no
      gridlines.

  `offset`

  :   `offset` controls the size of the 'hole' in the middle and is
      expressed on a scale of `0` to `100`, where `0` is no hole and
      `100` is a hole that takes up the entire plotting area.

  `border.col`

  :   The colour of the boundary of each wind speed/direction bin. The
      default is transparent. Another useful choice sometimes is
      "white".

  `key.title`

  :   Used to set the title of the legend. The legend title is passed to
      [`quickText()`](https://openair-project.github.io/openair/reference/quickText.html)
      if `auto.text = TRUE`.

  `key.columns,key.rows`

  :   Number of columns or rows to be used in a categorical legend. With
      many categories a single column or row can make the key fit poorly
      in the plot. The user can thus choose to use several columns by
      setting `key.columns` to be less than the number of categories.

  `auto.text`

  :   Either `TRUE` (default) or `FALSE`. If `TRUE` titles and axis
      labels will automatically try and format pollutant names and units
      properly, e.g., by subscripting the "2" in "NO2". Passed to
      [`quickText()`](https://openair-project.github.io/openair/reference/quickText.html).

  `plot`

  :   When `openair` plots are created they are automatically printed to
      the active graphics device. `plot = FALSE` deactivates this
      behaviour. This may be useful when the plot *data* is of more
      interest, or the plot is required to appear later (e.g., later in
      a Quarto document, or to be saved to a file).

  `key`

  :   Deprecated; please use `key.position`. If `FALSE`, sets
      `key.position` to `"none"`.

- control:

  **Removed.** Please use `type`.

## Value

Either:

- *Dynamic:* A leaflet object

- *Static:* A `ggplot2` object using
  [`ggplot2::coord_sf()`](https://ggplot2.tidyverse.org/reference/ggsf.html)
  coordinates with a `ggspatial` basemap

## Parallel processing with mirai

Creating a directional analysis map can take a lot of time; each polar
marker needs to be plot individually, and many of these require some
expensive computations. `openairmaps` supports parallel processing with
`{mirai}` to speed these computations up. Users may create workers by
running
[`mirai::daemons()`](https://mirai.r-lib.org/reference/daemons.html) in
their R session. This requires the `{mirai}` and `{carrier}` packages,
which are otherwise not needed; without daemons, markers are plotted one
at a time.

    mirai::daemons(4)
    polarMap(polar_data, "no2")

Typically, spawning one fewer daemons than your number of available
cores is a useful rule of thumb. Parallel processing will be most useful
for the most computationally intensive plotting functions - i.e.,
[`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md)
and
[`annulusMap()`](https://openair-project.github.io/openairmaps/reference/annulusMap.md).

## Customisation of static maps using ggplot2

As all static plots functions are `ggplot2` figures, further
customisation is possible using functions such as
[`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html),
[`ggplot2::guides()`](https://ggplot2.tidyverse.org/reference/guides.html)
and
[`ggplot2::labs()`](https://ggplot2.tidyverse.org/reference/labs.html).

Subscripting pollutants (e.g., the "x" in "NOx") is achieved using the
[ggtext](https://wilkelab.org/ggtext/reference/ggtext.html) package.
Therefore if you choose to override the plot theme, it is recommended to
use `[ggplot2::theme()]` and `[ggtext::element_markdown()]` to define
the `strip.text` parameter.

Legends can be removed using `ggplot2::theme(legend.position = "none")`,
or further customised using
[`ggplot2::guides()`](https://ggplot2.tidyverse.org/reference/guides.html)
and either `color = ggplot2::guide_colourbar()` for continuous legends
or `color = ggplot2::guide_legend()` for discrete legends.

The extent of a map can be adjusted using the `xlim` and `ylim`
arguments of
[`ggplot2::coord_sf()`](https://ggplot2.tidyverse.org/reference/ggsf.html).

    polarMap(polar_data, "no2", static = TRUE) +
        ggplot2::coord_sf(
            xlim = c(-0.3, 0.2),
            ylim = c(51.2, 51.8)
        )

## See also

[`openair::polarFreq()`](https://openair-project.github.io/openair/reference/polarFreq.html)

Other directional analysis maps:
[`annulusMap()`](https://openair-project.github.io/openairmaps/reference/annulusMap.md),
[`diffMap()`](https://openair-project.github.io/openairmaps/reference/diffMap.md),
[`percentileMap()`](https://openair-project.github.io/openairmaps/reference/percentileMap.md),
[`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md),
[`pollroseMap()`](https://openair-project.github.io/openairmaps/reference/pollroseMap.md),
[`windroseMap()`](https://openair-project.github.io/openairmaps/reference/windroseMap.md)

## Examples

``` r
if (FALSE) { # \dontrun{
freqMap(polar_data,
  pollutant = "nox",
  statistic = "mean",
  provider = "Esri.WorldGrayCanvas"
)
} # }
```
