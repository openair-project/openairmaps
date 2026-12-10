# Getting started with openairmaps

**openairmaps** puts air quality data on maps. It is part of the openair
toolkit, and takes many of the most useful
[openair](https://openair-project.github.io/openair/) plots, such as
polar plots, wind roses and trajectory plots, and draws them at the
locations where the data were measured. This makes it easy to compare
monitoring sites, and to connect what the data show with what is
actually around each site.

This article is a quick tour. It covers the shape your data need to be
in, the arguments that work the same way across most functions, and a
sample of the maps openairmaps can make. Each section ends with a link
to the relevant chapter of the [openair
book](https://openair-project.github.io/book/) or the function
reference, which cover everything in much more depth.

``` r

library(openairmaps)
```

## Your data

openairmaps works with the same kind of data as openair: a data frame in
which each row is a time and each column is a variable. Data from
several sites are stacked on top of one another, so there is also a
column that says which site each row belongs to, along with that site’s
location:

- `latitude` and `longitude`: the location of each site, in decimal
  degrees. openairmaps will usually work these out for itself from
  columns called something like `lat`/`latitude` and
  `lon`/`lng`/`longitude`; otherwise, use the `latitude` and `longitude`
  arguments. Coordinates in other systems (e.g., British National Grid)
  can be used by setting `crs`.
- `date`: the date-time of each measurement, as in openair.
- `ws` and `wd`: wind speed and wind direction, which are needed by the
  directional analysis maps.

Pollutant concentrations can have any name, and you tell each function
which column(s) to use through its `pollutant` argument.

openairmaps comes with an example dataset, `polar_data`, which contains
hourly measurements from four sites in London in 2009. It is used
throughout this article.

``` r

head(polar_data)
#> # A tibble: 6 × 14
#>   site  code  date                  nox   no2 pm2.5  pm10    wd    ws visibility
#>   <chr> <chr> <dttm>              <dbl> <dbl> <dbl> <dbl> <dbl> <dbl>      <dbl>
#> 1 Lond… CLL2  2009-01-01 00:00:00   113    46    42    46  58.9  2.07      5000 
#> 2 Lond… CLL2  2009-01-01 01:00:00    40    32    45    49  74.5  1.9       4933.
#> 3 Lond… CLL2  2009-01-01 02:00:00    48    36    43    46  30    1.55      5000 
#> 4 Lond… CLL2  2009-01-01 03:00:00    36    29    37    NA  45    2.1       4900 
#> 5 Lond… CLL2  2009-01-01 04:00:00    40    32    36    38  70    1.5       5000 
#> 6 Lond… CLL2  2009-01-01 05:00:00    50    36    33    32  46.6  2.1       6000 
#> # ℹ 4 more variables: air_temp <dbl>, lat <dbl>, lon <dbl>, site_type <chr>
```

### Getting your own data in

If you are interested in UK air quality data,
[`openair::importUKAQ()`](https://openair-project.github.io/openair/reference/importUKAQ.html)
imports data from several hundred monitoring sites. Setting
`meta = TRUE` adds the latitude and longitude of each site, so the data
are ready to map straight away.

``` r

london <- openair::importUKAQ(
  site = c("my1", "kc1", "cll2"),
  year = 2020,
  meta = TRUE
)
```

To find sites to import,
[`networkMap()`](https://openair-project.github.io/openairmaps/reference/networkMap.md)
maps the monitoring networks themselves. Click on a site to see its
code, the pollutants it measures, and when it was running.

``` r

networkMap(source = "aurn")
```

For your own data, any method of reading a file into R works, as long as
each row has a latitude and longitude. If you only know the postcode of
each site,
[`convertPostcode()`](https://openair-project.github.io/openairmaps/reference/convertPostcode.md)
can look up its location.

``` r

convertPostcode("SW1A 1AA")
```

> **Learn more:** [Accessing UK air quality
> data](https://openair-project.github.io/book/sections/data-access/UK-air-quality-data.html)
> and
> [`networkMap()`](https://openair-project.github.io/openairmaps/reference/networkMap.html).

## Dynamic and static maps

Every openairmaps function can draw two kinds of map:

- **Dynamic** maps are the default. They are made with
  [leaflet](https://rstudio.github.io/leaflet/), so they can be panned,
  zoomed and clicked on, and are ideal for exploring data and for
  sharing as web pages.
- **Static** maps are drawn when `static = TRUE`. They are made with
  [ggplot2](https://ggplot2.tidyverse.org/), so they can be saved as
  images and used in reports and academic papers.

Here is the same map drawn both ways.
[`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md)
draws an
[`openair::polarPlot()`](https://openair-project.github.io/openair/reference/polarPlot.html)
at each site:

``` r

polarMap(polar_data, pollutant = "nox")
```

``` r

polarMap(polar_data, pollutant = "nox", static = TRUE, d.icon = 100)
```

![A static map of London with a polar plot of NOx at each of four
sites.](openairmaps_files/figure-html/static-1.png)

Static maps need a few extra packages to draw their basemaps. If any are
missing, openairmaps will offer to install them.

## Common arguments

Most openairmaps functions share a set of arguments that work in the
same way. Learning these once makes the whole package easier to use.

- `pollutant`: the column(s) to map. Several can be given at once, e.g.,
  `pollutant = c("nox", "no2")`.
- `type`: splits the data into groups, as in openair (see below).
- `popup` and `label`: what appears when a marker is clicked or hovered
  over on a dynamic map (see below).
- `provider`: the basemap, e.g., `"OpenStreetMap"` or
  `"Esri.WorldImagery"`. Dynamic maps can use [any leaflet
  provider](https://leaflet-extras.github.io/leaflet-providers/preview/),
  and several at once to give a menu to switch between them.
- `cols`: the colours to use, as in openair. See
  [`openair::openColours()`](https://openair-project.github.io/openair/reference/openColours.html)
  for the options.
- `legend`, `legend.position` and `legend.title`: control the shared
  legend.
- `static`: draw a static map instead of a dynamic one.
- `d.icon`: the size of the markers on directional analysis maps, which
  may need to be smaller on static maps so that nearby markers don’t
  overlap.
- `...`: any other arguments are passed on to the openair function that
  draws each marker, e.g., `statistic` for
  [`openair::polarPlot()`](https://openair-project.github.io/openair/reference/polarPlot.html).

### Several pollutants, and the `type` argument

When several pollutants are given, or data are split with `type`,
openairmaps draws one set of markers for each. On dynamic maps they
become layers that you can switch between using the menu in the top
corner; on static maps, each gets its own panel.

`type` works just as in openair: it can be a time period, such as
`"season"` or `"weekend"`, or any column in your data. For example,
[`percentileMap()`](https://openair-project.github.io/openairmaps/reference/percentileMap.md)
comparing weekdays with weekends:

``` r

percentileMap(polar_data, pollutant = "nox", type = "weekend")
```

### Popups and labels

`popup` and `label` take column names. Labels appear when hovering over
a marker and are best kept short, such as the site name. Popups appear
when a marker is clicked and can show several columns at once:

``` r

polarMap(
  polar_data,
  pollutant = "no2",
  label = "site",
  popup = c("site", "code", "site_type", "Mean NO2" = "no2")
)
```

Numeric columns, such as `no2` above, have many values at each site, so
they are averaged. For more control,
[`buildPopup()`](https://openair-project.github.io/openairmaps/reference/buildPopup.md)
builds a popup column that you can then pass to `popup`.

> **Learn more:** [Building
> popups](https://openair-project.github.io/book/sections/maps/maps-polar.html#building-popups)
> and [Use of
> `type`](https://openair-project.github.io/book/sections/maps/maps-polar.html#use-of-type).

## Directional analysis maps

Directional analysis is one of the most powerful ways of understanding
where pollution comes from, and maps make it even more so. Seeing a
polar plot on top of a map shows whether high concentrations point
towards a road, a port or an industrial site.

There is a map for each of openair’s main directional analysis
functions:

| openairmaps | openair |
|----|----|
| [`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md) | [`openair::polarPlot()`](https://openair-project.github.io/openair/reference/polarPlot.html) |
| [`annulusMap()`](https://openair-project.github.io/openairmaps/reference/annulusMap.md) | [`openair::polarAnnulus()`](https://openair-project.github.io/openair/reference/polarAnnulus.html) |
| [`freqMap()`](https://openair-project.github.io/openairmaps/reference/freqMap.md) | [`openair::polarFreq()`](https://openair-project.github.io/openair/reference/polarFreq.html) |
| [`percentileMap()`](https://openair-project.github.io/openairmaps/reference/percentileMap.md) | [`openair::percentileRose()`](https://openair-project.github.io/openair/reference/percentileRose.html) |
| [`pollroseMap()`](https://openair-project.github.io/openairmaps/reference/pollroseMap.md) | [`openair::pollutionRose()`](https://openair-project.github.io/openair/reference/pollutionRose.html) |
| [`windroseMap()`](https://openair-project.github.io/openairmaps/reference/windroseMap.md) | [`openair::windRose()`](https://openair-project.github.io/openair/reference/windRose.html) |
| [`diffMap()`](https://openair-project.github.io/openairmaps/reference/diffMap.md) | [`openair::polarDiff()`](https://openair-project.github.io/openair/reference/polarDiff.html) |

For example, a wind rose at each site:

``` r

windroseMap(polar_data)
```

### Colour scales

By default, each polar plot has its own colour scale, which shows the
shape of each plot clearly but means the colours can’t be compared
between sites. `limits = "fixed"` gives every marker the same scale, and
adds a shared legend:

``` r

polarMap(polar_data, pollutant = "nox", limits = "fixed")
```

`limits` can also be a pair of numbers, e.g., `limits = c(0, 500)`, and
`breaks` can be used to bin the colours into intervals instead.

### Making maps faster

Each marker is a separate plot, and some (especially
[`polarMap()`](https://openair-project.github.io/openairmaps/reference/polarMap.md)
and
[`annulusMap()`](https://openair-project.github.io/openairmaps/reference/annulusMap.md))
take a while to draw. If the [mirai](https://mirai.r-lib.org/) and
carrier packages are installed, markers can be drawn in parallel by
first starting some background R processes:

``` r

mirai::daemons(4)
polarMap(polar_data, pollutant = c("nox", "no2", "pm2.5", "pm10"))
```

> **Learn more:** [Directional analysis
> maps](https://openair-project.github.io/book/sections/maps/maps-polar.html),
> and, for the plots themselves, [Polar
> plots](https://openair-project.github.io/book/sections/directional-analysis/polar-plots.html)
> and [Wind and pollution
> roses](https://openair-project.github.io/book/sections/directional-analysis/wind-roses.html).

## Trajectory maps

Back trajectories show where the air arriving at a site has come from
over the previous few days. They can be imported with
[`openair::importTraj()`](https://openair-project.github.io/openair/reference/importTraj.html),
and openairmaps comes with a week of example trajectories arriving in
London, `traj_data`.

[`trajMap()`](https://openair-project.github.io/openairmaps/reference/trajMap.md)
draws each trajectory as a path, and works like
[`openair::trajPlot()`](https://openair-project.github.io/openair/reference/trajPlot.html).
Here the paths are coloured by the PM₁₀ concentration measured when the
air arrived:

``` r

trajMap(traj_data, colour = "pm10")
```

[`trajLevelMap()`](https://openair-project.github.io/openairmaps/reference/trajLevelMap.md)
summarises many trajectories on a grid, and works like
[`openair::trajLevel()`](https://openair-project.github.io/openair/reference/trajLevel.html).
By default it shows how often trajectories pass through each grid cell;
other statistics, such as `"pscf"` and `"cwt"`, help to locate the
source regions of a pollutant.

``` r

trajLevelMap(traj_data)
```

> **Learn more:** [Trajectory
> maps](https://openair-project.github.io/book/sections/maps/maps-traj.html)
> and [Trajectory
> analysis](https://openair-project.github.io/book/sections/directional-analysis/trajectory-analysis.html).

## Site averages and interpolation

Not every map needs to be directional.
[`pointMap()`](https://openair-project.github.io/openairmaps/reference/pointMap.md)
shows a summary statistic (the mean, by default) at each site as a
coloured circle:

``` r

pointMap(polar_data, pollutant = "no2", label = "site")
```

[`voronoiMap()`](https://openair-project.github.io/openairmaps/reference/interpolate-map.md)
and
[`krigingMap()`](https://openair-project.github.io/openairmaps/reference/interpolate-map.md)
go further, filling in the space between sites:
[`voronoiMap()`](https://openair-project.github.io/openairmaps/reference/interpolate-map.md)
divides the map into the area closest to each site, and
[`krigingMap()`](https://openair-project.github.io/openairmaps/reference/interpolate-map.md)
estimates a smooth surface. These are most useful with data from many
sites, and need a few extra packages (gstat, stars and terra).

> **Learn more:**
> [`pointMap()`](https://openair-project.github.io/openairmaps/reference/pointMap.html),
> [`voronoiMap()`](https://openair-project.github.io/openairmaps/reference/voronoiMap.html)
> and
> [`krigingMap()`](https://openair-project.github.io/openairmaps/reference/krigingMap.html).

## Building your own maps

The `*Map()` functions are quick to use, but sometimes you need more
control. Each type of marker is also available as a leaflet function, so
you can build up a map layer by layer, alongside any other leaflet
features:

- [`addPolarMarkers()`](https://openair-project.github.io/openairmaps/reference/addPolarMarkers.md)
  adds any openair polar plot as markers, and
  [`addPolarDiffMarkers()`](https://openair-project.github.io/openairmaps/reference/addPolarMarkers.md)
  adds
  [`openair::polarDiff()`](https://openair-project.github.io/openair/reference/polarDiff.html)
  markers.
- [`addTrajPaths()`](https://openair-project.github.io/openairmaps/reference/addTrajPaths.md)
  adds trajectory paths, and
  [`addTrajLevel()`](https://openair-project.github.io/openairmaps/reference/addTrajLevel.md)
  adds gridded trajectory statistics.

For example, wind roses and polar plots on the same map, with a menu to
switch between them:

``` r

library(leaflet)

leaflet(polar_data) |>
  addTiles() |>
  addPolarMarkers("ws", fun = openair::windRose, group = "Wind rose") |>
  addPolarMarkers("nox", fun = openair::polarPlot, group = "NOx polar plot") |>
  addLayersControl(baseGroups = c("Wind rose", "NOx polar plot"))
```

> **Learn more:** [Marker
> functions](https://openair-project.github.io/book/sections/maps/maps-polar.html#marker-function).

## Working with openairmaps output

Dynamic maps are ordinary leaflet maps, so you can keep adding to them
with leaflet functions. For example, to mark a nearby landmark:

``` r

polarMap(polar_data, pollutant = "nox") |>
  addMarkers(lng = -0.1233, lat = 51.5309, label = "King's Cross station")
```

They can be saved as standalone web pages using the htmlwidgets package:

``` r

map <- polarMap(polar_data, pollutant = "nox")
htmlwidgets::saveWidget(map, "polar-map.html")
```

Static maps are ordinary ggplot2 plots, so they can be modified with
ggplot2 functions and saved with
[`ggplot2::ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html):

``` r

static_map <- polarMap(
  polar_data,
  pollutant = "nox",
  limits = "fixed",
  static = TRUE,
  d.icon = 100
)

static_map +
  ggplot2::labs(title = "NOx in central London, 2009")
```

![A static map of London with NOx polar plots, a shared legend and a
custom title.](openairmaps_files/figure-html/static-output-1.png)

``` r

ggplot2::ggsave("polar-map.png", static_map, width = 7, height = 5)
```

> **Learn more:** [Static
> maps](https://openair-project.github.io/book/sections/maps/maps-polar.html#static-maps).

## Where next?

This article only scratches the surface. To go further:

- The [openair book](https://openair-project.github.io/book/) has
  chapters on [directional analysis
  maps](https://openair-project.github.io/book/sections/maps/maps-polar.html)
  and [trajectory
  maps](https://openair-project.github.io/book/sections/maps/maps-traj.html),
  with many more examples.
- The [function
  reference](https://openair-project.github.io/openairmaps/reference/)
  documents every function and argument. In R, use `?` (e.g.,
  [`?polarMap`](https://openair-project.github.io/openairmaps/reference/polarMap.md)).
- The wider openair toolkit includes
  [openair](https://openair-project.github.io/openair/) for analysing
  air quality data,
  [worldmet](https://openair-project.github.io/worldmet/) for
  meteorological data, and
  [deweather](https://openair-project.github.io/deweather/) for removing
  the effect of the weather from air quality data.
- If you get stuck, see [Getting
  help](https://openair-project.github.io/book/sections/appendices/appendix-gethelp.html).
