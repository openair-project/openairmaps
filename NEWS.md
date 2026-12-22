# openairmaps (development version)

* The `polarMap()` family, `addPolarMarkers()` and `addPolarDiffMarkers()` gain `d.dpi`, which sets the resolution of the markers without changing their size or the relative size of their text. The default is 200 dpi, so markers are now much sharper than before (previously fixed at 72 dpi). Use a lower value for smaller files.

* Static maps now credit their basemap provider (e.g., "© OpenStreetMap contributors") in a `{ggplot2}` caption, much like `leaflet::addProviderTiles()` does for dynamic maps. Remove it with `+ ggplot2::labs(caption = NULL)`.

* Polar markers no longer inherit a global theme set with `ggplot2::theme_set()`, which could give them an opaque background. Use the `theme` argument to customise markers instead.

* Static maps no longer error if a global `{ggplot2}` theme sets a `legend.position` they can't use (e.g., `"none"` or `"inside"`), and place the legend on the `"right"` instead. Use `legend = FALSE` to remove the legend.

* Fixed the pairing of some dynamic and static basemap `provider` names. `"opencycle"` now pairs with `"Thunderforest.OpenCycleMap"` (rather than `"CyclOSM"`) and `"osmtransport"` with `"Thunderforest.Transport"` (rather than `"Thunderforest.OpenCycleMap"`), matching the tiles `{ggspatial}` actually draws. `"CyclOSM"` remains available for dynamic maps.

# openairmaps 0.11.0

## Breaking changes

* Several deprecated functions and arguments have been removed:

    * `trajMapStatic()` and `trajLevelMapStatic()`. Use `openair::trajPlot()` and `openair::trajLevel()` instead.
    
    * `searchNetwork()`, which is superseded by `networkMap()` (see below).
    
    * The `control` argument of the `polarMap()` family and `trajMap()`, and the `facet` argument from `polarMapStatic()`. Use `type` instead; the `polarMap()` family now errors with a pointer to `type` if either is used. `control` in `networkMap()` is unaffected.

* `trajMap()` and `trajLevelMap()` now take `latitude` before `longitude`. Both default to `NULL` and are guessed from `data`, in line with the rest of the package.

* `trajMap()` now uses `cols = "turbo"` by default, in line with the rest of the package. It also now errors if `colour` is neither a column of `data` nor a valid colour (e.g., a misspelled column name), rather than passing it on to `{leaflet}`.

* The default `vgm` in `krigingMap()` now has a `range` of 50 rather than 50,000. As the data are in latitude and longitude, `{gstat}` measures this in kilometres, so the previous default was far larger than intended.

* "Layer control" menus now list `type` levels in the order of their factor levels (e.g., "Monday" before "Tuesday"), and multiple pollutants in the order they were given, rather than the order they first appear in the data.

* `buildPopup()` now only applies `quickTextHTML()` to its labels, not its values, as these are the user's data (e.g., a value of "No" was previously shown as "NO").

* `polar_data` now includes the site code, and its columns have been reordered to better match `openair::importUKAQ()`.

## New features

### New functions

* `pointMap()` summarises pollutant data at each site (e.g., the mean concentration) and shows it as coloured circles on a dynamic or static map. It shares its arguments with `krigingMap()` and `voronoiMap()`, but draws no interpolated surface.

* `addTrajLevel()` adds gridded trajectory statistics (from `openair::trajLevel()`) to any `leaflet` map, much like `addTrajPaths()` does for individual trajectories. It offers more control over groups and layer IDs than `trajLevelMap()`, which now uses it internally.

* `breakOpts()` and `colourOpts()` are now re-exported from `{openair}`.

### Directional analysis maps

* `polarMap()` and `annulusMap()` gain `breaks`, in line with `openair::polarPlot()` and `openair::polarAnnulus()`, to bin the colour scale into discrete intervals. This takes a numeric vector of breakpoints, a number of intervals, or `openair::breakOpts()`. A single set of breakpoints is calculated across *all* of the markers so they can share a legend. `breaks` overrides `limits`.

* Shared legends have been standardised, and now reflect the colour scale `{openair}` actually used to draw the markers:

    * Discrete colour scales (e.g., from `breaks`) now get a legend of labelled colours, as long as all markers share the same intervals.
    
    * Labels and colours now exactly match those used by `{openair}`, and are the same in dynamic and static maps (e.g., `"0 to 50"` rather than `"0 – 50"`).
    
    * Continuous legends are no longer drawn for transformed colour scales (e.g., `trans = "log10"`), as they would be misleading. This includes `freqMap()` by default, as `openair::polarFreq()` uses `trans = "sqrt"`; pass `limits` and `trans = FALSE` via `...` to get a shared continuous legend.
    
    * Dynamic legends now consistently use `alpha` for their opacity.

* `addPolarMarkers()` and `addPolarDiffMarkers()` gain `progress`, in line with the `polarMap()` family, so the progress bar can be turned off.

### Site maps

* `pointMap()`, `krigingMap()` and `voronoiMap()` gain `type`, in line with the `polarMap()` family. Each `type` level is summarised (and interpolated) separately on a shared colour scale. Levels become layers of a dynamic map (switched between using a "layer control" menu, customised using the `control.*` arguments) or panels of a static map (arranged using `static.nrow`). Other arguments can be passed to `openair::cutData()` using `...`.

* `pointMap()`, `krigingMap()` and `voronoiMap()` gain `popup` and `label`, which work like those in `polarMap()`. If either includes the `pollutant`, the site `statistic` is shown and labelled as such (e.g., "NO<sub>2</sub> (max)"). Other numeric columns are averaged at each site.

### Trajectory maps

* `addTrajPaths()` gains `markerColor`, so the points along a trajectory can be coloured independently of its line (e.g., by a pollutant). It is also much faster when `layerId` is used, with unchanged layer IDs.

* `trajLevelMap()` now passes `...` to `openair::cutData()` (e.g., `type = "season", hemisphere = "southern"`), in line with `trajMap()`. Its `pollutant` argument also now defaults to `NULL`.

* Trajectory popups have been restyled to match those in `networkMap()`. Path popups always show the time of the arrival and trajectory dates, and `trajMap()` shows the `colour` variable (e.g., a pollutant) in its own row. Gridded popups lead with the value and statistic, followed by the grid cell location, count and (if used) `type` level.

### Other

* `buildPopup()` popups have been restyled to match those in `networkMap()`, with each column shown as a grey label alongside its value. This also applies to the popups built automatically when several `popup` columns are given to a mapping function. `buildPopup()` also gains `name`, which sets the name of the new column (`"popup"` by default), and now errors if this column already exists rather than returning `popup.x` and `popup.y`.

* `networkMap()` can now take any argument of `openair::importMeta()` via `...`, superseding `searchNetwork()`. It also no longer overrides the default `year`.

* `trajMap()`, `trajLevelMap()`, `krigingMap()` and `voronoiMap()` now accept any number of basemaps through `provider`, which can be named to label them in the layer control menu (e.g., `c("Default" = "OpenStreetMap", "Satellite" = "Esri.WorldImagery")`), in line with `polarMap()` and `networkMap()`.

* The layer control menu now works the same way in all dynamic maps. Only the first basemap is shown initially, and a single basemap is no longer listed, as there is nothing to switch to.

* Static maps gain `api_key`, passed to `ggspatial::annotation_map_tile()`.

## Bug fixes

### Directional analysis maps

* `freqMap(statistic = "frequency")` now shows the number of measurements in each bin. With recent versions of `{openair}`, it instead warned and showed the mean of an internal placeholder column, which also affected `breaks = "fixed"`.

* Markers that `{openair}` can't draw (e.g., due to too little data at a site) are now consistently skipped. Previously, dynamic maps showed a broken image in their place (and listed it in the layer control menu), and static maps errored. If no markers can be drawn at all, the error given by `{openair}` is now passed on.

* `popup` and `label` are more robust:

    * A single numeric column (e.g., `popup = "no2"`) no longer errors. Numeric columns are now averaged at each marker and labelled as such (e.g., "NO<sub>2</sub> (mean)"), whether one or several `popup` columns are given.
    
    * `diffMap()` no longer errors when several `popup` columns are given.
    
    * The latitude and longitude columns, and columns called "popup" or "label", can now be used. Previously, they errored (e.g., `popup = c("site", "lat")`) or were overwritten (e.g., `popup = "label"` showed "NA" in every popup). Internal columns also no longer overwrite columns called "dummy" (in `freqMap()`) or "dummyvar" (in `addPolarMarkers()`).

* Shared scales now better match the markers: `polarMap(limits = "fixed")` uses the same `upper` as the markers, `percentileMap(intervals = "fixed")` uses `percentile` and `...`, and `freqMap(breaks = "fixed")` no longer errors when `trans` is passed via `...`.

* The colours in the dynamic `percentileMap()` legend now match those of the markers.

* `percentileMap()` no longer warns that "fixed" `intervals` only work with a single pollutant unless `intervals = "fixed"` was explicitly set. This warning (also given by `polarMap()`, `annulusMap()` and `freqMap()`) now names the relevant argument.

* `addPolarMarkers()` now drops rows where `pollutant` is missing, rather than where `no2` is missing, and so no longer errors if `data` has no `no2` column.

* `windroseMap()` now gives an informative error if `data` has no `ws` column.

* The `polarMap()` family, `addPolarMarkers()` and `addPolarDiffMarkers()` no longer require `{carrier}` and `{mirai}` to be installed. These are now only needed to plot markers in parallel, after setting up workers with `mirai::daemons()`.

### Site maps

* `krigingMap()` and `voronoiMap()` now give informative errors if `pollutant` is missing, can't be found in `data` or has more than one value, or if `statistic` isn't recognised.

* `krigingMap()` and `voronoiMap()` no longer leave sites or parts of the surface uncoloured:

    * Values outside `limits` now take the colour of the nearest limit, as in `{openair}`.
    
    * When the data fall outside `breaks`, the outermost breaks are expanded to cover them (e.g., `breaks = c(50, 100, 150)` becomes `c(25, 100, 200)` for data ranging from 25 to 200). Values equal to the lowest break are also now included.

* `krigingMap(statistic = "sd")` and `voronoiMap(statistic = "sd")` now treat sites with a single measurement as missing, rather than using the measurement itself.

* Static `krigingMap()` and `voronoiMap()` maps now respect `provider`, rather than always using OpenStreetMap.

### Trajectory maps

* `trajMap()` and `addTrajPaths()` now support data with multiple receptors, as returned by `openair::importTraj()`. Previously, trajectories arriving at different receptors at the same time were joined into a single path.

* `trajLevelMap()` now respects `control.collapsed` and `control.position`. Note that this means its layer control is now expanded by default, in line with `trajMap()`.

* `trajLevelMap(statistic = "difference")` now uses the correct ordinal suffix for `percentile` (e.g., `"11th"` rather than `"11st"`, `"1st"` rather than `"1th"`, and `"92.5th"` rather than `"92.5nd"`).

* `trajLevelMap()` now explains that `{rnaturalearth}` is needed (by `openair::trajLevel()`) if it isn't installed.

* `addTrajPaths()` popups now respect `lng` and `lat`. Previously, the latitude and longitude were blank unless the columns were called "lon" and "lat".

### Other

* `trajMap()`, `trajLevelMap()`, `networkMap()`, `krigingMap()` and `voronoiMap()` now validate `provider` in the same way as the `polarMap()` family, giving an informative error for unrecognised basemaps and accepting the same shorthand names (e.g., `"cartolight"`).

* Dynamic maps now error if more than one `legend.position` or `control.position` is given. `networkMap()` now checks `control.position` even when `control` isn't used.

* Dynamic `krigingMap()`, `voronoiMap()`, `trajMap()` and `trajLevelMap()` legends now use `alpha` for their opacity.

* Fewer noisy messages: `krigingMap()` no longer prints `{gstat}`'s progress for every `type` level (turn it back on with, e.g., `args.idw = list(debug.level = 1)`), `voronoiMap()` no longer warns that "attribute variables are assumed to be spatially constant", and static `polarMap()` family maps no longer warn that "st_point_on_surface may not give correct results".

* `buildPopup()` now shows columns in the order given in `columns`, summarises `Date` columns (using `fun.dttm`) and logical columns (using `fun.character`), and shows the latitude and longitude columns as-is. Previously, columns were ordered by type, `Date` and logical columns errored, and latitude/longitude columns either errored (if named) or were left out.

* `quickTextHTML()` now correctly formats `"m/s2"`.

# openairmaps 0.10.1

## New features

* The entire `polarMap()` family now defaults to `annotate = FALSE`, which removes many of the "captions" added automatically since `{openair}` v.3.1.0. These can be restored by passing `annotate = TRUE` to `...`.

* `trajLevelMap()` has gained `breaks` in line with `openair::trajLevel()`.

* `trajMapStatic()` and `trajLevelMapStatic()` now call `openair::trajMap()` and `openair::trajLevel()`, respectively. This is an advancement towards complete removal, which will happen in a future version of `openairmaps`.

# openairmaps 0.10.0

## Breaking Changes

* `{openairmaps}` now depends on a minimum R version of 4.1.0 and no longer exports the `{magrittr}` pipe (`%>%`). Users are encouraged to use the base R pipe (`|>`) instead. In most cases, this is a drop-in replacement.

* `{openairmaps}` now requires a a minimum `{openair}` version of 3.0.0. Polar markers are therefore now produced using `ggplot2`. This has allowed the `theme` argument to be added to the `polarMap()` family, which allows for extensive customisation of polar markers. This has included the following changes:

    * `key` has been replaced with `key.position`, in line with deprecations in `{openair}`.
    
    * Polar markers will inherit any styling set using `ggplot2::theme_set()`. This may be unfavourable, but can be partially overriden using the new `theme` argument.

* The `polarMapStatic()` family have been removed. The `trajMapStatic()` family are still exported but have been deprecated.

## New features

* The `polarMap()` gains the `theme` argument for customising the `ggplot2` theme of the markers.

* Added a new 'spatial interpolation' family of functions, which rely on the suggested `{stars}`, `{terra}` and `{gstat}` packages. These functions are most useful for dense air quality networks, and can be useful for identifying spatial patterns and hotspots of air pollution.

    * `krigingMap()` allows for smooth spatial interpolation, either using simple inverse distance weighting or full point kriging.
    
    * `voronoiMap()` uses `terra::voronoi` to create a polygonal map of 'closest observations'.

* Polar marker functions (both the `polarMap()` family and `addPolarMarkers()`) can now be run asynchronously if the user sets `mirai::daemons()`. Internally, this uses `purrr::in_parallel()`.

* The progress bar shown when `progress = TRUE` now better reflects the actual time until function completion.

* `networkMap()` can now use `source = 'imperial'`, in line with updates to `{openair}`.

## Refactoring

This release includes several changes to make `{openairmaps}` more lightweight.

* `{ggspatial}`, `{prettymapr}` and `{ggtext}`, the packages which support static mapping, have been moved to `Suggests` from `Imports`. This gives the package a smaller size for users who only use `{openairmaps}` for interactive mapping. On first trying to use a static mapping function, users will be prompted to install these packages.

* `{mgcv}` has been moved to `Suggests` as it is only used in one place (`trajLevelMap(smooth = TRUE)`)

* `convertPostcode()` now uses `{curl}` over `{httr}`.

* Removed dependency on `{forcats}`.

* Removed suggested dependency on `{worldmet}`.

# openairmaps 0.9.1

## New features

* Pairwise statistics (e.g., `"robust_slope"`) are now supported by `polarMap()`. (#72)

* The `polarMap()` family has gained the `progress` argument, allowing users to switch the progress bar on and off.

* `trajMapStatic()` has gained the `size` and `linewidth` arguments, which directly map onto the arguments in `ggplot2::geom_point()` and `ggplot2::geom_path()`, respectively. These can either be a column of the data (like `colour`), or can be an absolute value (e.g., `2L`). Note that, by default, `linewidth` takes the value of `size`, but both can be set independently.

## Bug fixes

* Vectors greater than length 1 passed to `popup` in the `polarMap()` argument will no longer error when `type = NULL`.

* `...` will successfully pass to `openair::cutData()` in the `polarMap()` and `trajMap()` families of functions.

* The default `diffMap()` colour scale will no longer appear inverted compared to `openair::polarDiff()`.

* Fixed an issue in which `quickTextHTML()` would incorrectly format non breaking spaces when doing, e.g., `quickTextHTML("ug/m3")`.

* The order in which `trajMapStatic()` draws points and paths has been tweaked, which should ensure that markers are drawn on top of their respective path, rather than on top of all paths.

* `buildPopup()` will now work correctly if no `type` is provided.

# openairmaps 0.9.0

## Breaking changes

* BREAKING: The `polarMapStatic()` family is now powered by `{ggspatial}` rather than `{ggmap}` as it does not require an API key. This means the `ggmap` argument has been removed and the `provider` argument has been added. Other benefits of this switch include a greater number of available base maps (see: `rosm::osm.types()`) and the ability to simply change the extent of the map axes using `ggplot2::coord_sf()`. (#52)

* BREAKING: The `control` and `facet` arguments have been deprecated in favour of `type` in all functions. These arguments will eventually be removed, but as of this version of `{openairmaps}` users will be warned away from their use. This brings `{openairmaps}` in-line with the `{openair}` package.

* BREAKING: The `names` and `cols` arguments of `buildPopup()` have been coalesced into a single `columns` argument for less verbose function usage.

* BREAKING: The `collapse.control` argument has been renamed to `control.collapsed` and the `draw.legend` argument to `legend`. This is to allow these options to sit more nicely with their new argument family members - `legend.title`, `legend.title.autotext`, `legend.position`, and so on.

## New features

* The `polarMapStatic()` family of functions have been combined with the `polarMap()` family, with static maps available to be accessed using the `static` argument. (#59) The `polarMapStatic()` family are therefore deprecated, and will later be removed from `{openairmaps}`. The justification for this is as follows:

    * The combined functions allows for a more simple, consistent API for users (e.g., avoiding needing to switch between `facet` and `control`).
    
    * The use of the `static` argument allows for simple switching between dynamic and static maps. For example, a researcher may wish to use the dynamic maps for data exploration, but then switch to a static map for placement into a PDF report.

    * Recent developments have meant that the arguments and capability of these functions have started to align regardless (e.g., `provider`, `crs`).

    * Combining these functions has reduced repetition in the source code of `{openairmaps}`, reducing the likelihood of oversights and bugs, and allowing for more rapid development.

* The `crs` argument has been added to the `polarMap()` and `polarMapStatic()` families and to `searchNetwork()`. This argument allows for users to specify that their data is using an alternative coordinate system to the standard longitude/latitude (e.g., the British National Grid CRS). Alternate CRS will be re-projected to longitude/latitude for plotting as this is expected by `{leaflet}` / `{ggspatial}`. (#56)

* Users now have greater control over the positions of legends and layer control menus, and the titles of legends, throughout `{openairmaps}` functions, including the `polarMap()` family, `trajMap()` family, and `networkMap()`. 

* Popups for the dynamic `polarMap()` family will now be near the top of the plot rather than the centre. This will obscure less of the plot itself while the marker is visible. (#55)

* `quickTextHTML()`'s lookup table has gained new pollutants and units, and ignores the input case of `text` more consistently.

* Two examples of the use of `{openairmaps}` with `{shiny}` have been added to the package. Run `shiny::runExample(package = "openairmaps")` to view these. (#60)

## Bug fixes

* Legends drawn by the `polarMapStatic()` function should now render using more recent versions of `{ggplot2}`.

* The `addTrajPaths()` `layerId` argument is now implemented in a sensible way to ensure each geometry has a unique `layerId` and can therefore be interacted with in a `{shiny}` context. 

    * `layerId` is now the base on which the actual layerId is built, with each real layerId in the form BASE-LN-PN where LN is the line number and PN is the point number. For example, if `layerId = "traj"`, the first point of the first line has the ID `"traj-1-1"`, the second point of the first line has ID `"traj-1-2"`, the first point of the second line has ID `"traj-2-1"`, and so on.

* "illegal" file path characters can now be used in the columns provided to the `type` argument of the `polarMap()` family. Most relevant to most users is that this will allow them to provide their own custom HTML tags - e.g., for formatting superscripts, subscripts, and so on. (#63)

* The colours in the legend of `networkMap()` now better align with the actual colours of the markers, and the layer control menu when `control = "variable"` is now presented in a nicer order with clearer labels.

# openairmaps 0.8.1

This is a minor release of `{openairmaps}`, released mainly to fix an issue with `{ggmap}` but also adding some new functionality for polar marker maps.

## Breaking changes

* BREAKING: The arguments of `addPolarMarkers()` have been rejigged to move "data" after "pollutant", owing to the new use of `leaflet::getMapData()`. (#45)

* BREAKING: The default arguments of some `polarMap()`-family functions have changed from, e.g., `NULL` to `"free"` or `"fixed"`. (#34)

* BREAKING: Due to changes in `{ggmap}`, all static polar plotting functions now require users to provide their own `ggmap` object. The `zoom` argument has also been removed. This is specifically related to the partnership of Stamen and Stadia which has put the stamen tiles behind an API. See <https://maps.stamen.com/stadia-partnership/> and <https://github.com/dkahle/ggmap/issues/353> for more information. (#52)

## New features

* Several "limit" arguments can now take one of three options: "fixed" (which forces all markers to share scales), "free" (which allows them to use different scales), or a numeric vector to define the scales. (#34) These arguments and their defaults include:

  * `polarMap()`: `upper` (fixed); `limits` (free)
  * `annulusMap()`: `limits` (free)
  * `freqMap()`: `breaks` (free)
  * `percentileMap()`: `intervals` (fixed)

* Added `searchNetwork()`, which allows users to find local air quality monitoring sites by specifying a target latitude and longitude. Function arguments allow the site metadata to be subset (for example, by site type, pollutants measured, or distance from the target).

* Added `convertPostcode()`, which converts a valid UK postcode to a latitude/longitude pair. This is intended to be used with `searchNetwork()`.

* The "data" argument of `addPolarMarkers()` and `addTrajPaths()` and both the "before" and "after" arguments of `addPolarDiffMarkers()` now default to `leaflet::getMapData(map)`. This makes their use less verbose when creating multiple polar plots with the same underlying data, which will likely be a common use-case. (#45)

* `networkMap()` popups now contain links to the associated network websites. For example, the popup for London Marylebone Road in `networkMap("aurn")` now contains a link to <https://uk-air.defra.gov.uk/networks/site-info?site_id=MY1>. All networks are supported with the exception of "europe". (#39)

* `addPolarMarkers()` and `addPolarDiffMarkers()` now have all of the "options" arguments of `leaflet::addMarkers()`. This means that, for example, polar markers can be clustered (<https://leafletjs.com/reference.html#marker>). (#38)

* The `polarMap()` family and `networkMap()` `provider` argument can now take a named vector. The names will be used in the layer control menu, if `length(provider) > 1`. (#42)

# openairmaps 0.8.0

This is a minor release adding a range of quality of life features, adding two new experimental functions, and fixing a few bugs.

## New features

* `trajMapStatic()` and `trajLevelMapStatic()` have been added as two new *experimental* functions to provide `{ggplot2}` equivalents of `openair::trajPlot()` and `openair::trajLevel()`. (#28)

  * These are experimental as the long term place for these functions is uncertain; there will definitely be need for a `{ggplot2}` incarnation of the trajectory plotting functions, but whether they will sit in `{openair}`, `{ggopenair}` or `{openairmaps}` and what they will be named is not clear.

* The `control` and `facet` arguments of all polar marker mapping functions (static and interactive) and trajectory mapping functions are now passed to `openair::cutData()`.

* The `popup` argument of all interactive polar marker mapping functions can now take a vector of column names. If more than one column is provided, it is automatically passed to `buildPopup()` using its default values.

* `trajLevelMap()` now has the `control` argument, which maps directly onto the `type` argument of `openair::trajLevel()`. Like other `control` arguments elsewhere in `{openairmaps}`, this creates a "layer control" menu.

* `networkMap()` now uses different coloured markers for different networks. If more than one network is specified, and `draw.legend` is set to `TRUE`, a legend will also be drawn for quick identification of different data sources. (#30)

* Deprecations are now managed by the `{lifecycle}` package. This currently only applies to the `type` argument.

## Bug fixes

* Fixed issues where multiple `addPolarMarkers()` chained together would all show the same plot.

* Fixed issue where `...` and `pollutant` weren't being passed to `addPolarMarkers()`. (#27)

* Fixed issue in `trajMap()` caused by recent updates to `{dplyr}` and `{forcats}`.

* Fixed issue where `polarMapStatic()` and others would turn factor facet levels into characters. 

  * Specifically, this meant that, for example, months of the year would be in alphabetical order. Now factor levels, including those resulting from a pass to `cutData()`, will now be honoured by the `facet` argument. (#31)

* Fixed issue where `polarMapStatic()` and others would error when trying to draw a legend.

# openairmaps 0.7.0

This is a minor release containing several important new features that expand the scope of the package. This also comes with several minor breaking changes to improve consistency within `{openairmaps}` and with `{openair}`.

## Breaking changes

* BREAKING: The `fig.width`, `fig.height`, `iconHeight` and `iconWidth` arguments have been replaced with `d.fig` and `d.icon`. There are two main justifications behind this:

  * This ensures consistency across all of `{openairmaps}`, making it easier to switch between the static and HTML map types.
  
  * Polar markers are almost always going to be circular (i.e., width = height) so  having one argument will streamline things. If users wish to have non-circular markers, a vector of length two in the form `c(width, height)` will provide the same functionality.

* BREAKING: The arguments in `addPolarMarkers()` have been put in a more sensible order, leading with `data`, `pollutant` and `fun`.

* BREAKING: The `date` argument from `networkMap()` has been replaced by `year`. (#26)

## New features

* Added "static" equivalents of all of the polar marker maps written in `{ggplot2}`. While interactive HTML maps are preferred, the static equivalents may be more appropriate for, e.g., academic publications. (#19)

  * The `{ggplot2}` functions can be identified by "Static" being appended to the function name. For example, `polarMap()` is the `{leaflet}` polar plot map, whereas `polarMapStatic()` is the `{ggplot2}` equivalent.
  
  * Currently, "static" versions of the trajectory maps are served by `openair::trajPlot()` and `openair::trajLevel()`, but there may be space in future to have `ggmap` equivalents of these in `openairmaps`.

* Added `diffMap()` and `diffMapStatic()` which are to `openair::polarDiff()` what `polarMap()` and `polarMapStatic()` are to `openair::polarPlot()` (#17). Also added `addPolarDiffMarkers()`, which is the equivalent of `addPolarMarkers()`. (#25)

* Added `alpha` as an argument to all of the directional analysis polar mapping functions, not just `polarMap()`. (#14)

* Fixed `alpha` to work on both Windows and MacOS by forcing the use of the "cairo" device to save plots. (#14)

* Polar marker maps and `addPolarMarkers()` now show a progress bar when creating the markers takes more than a few seconds (most commonly in `polarMap()` and `annulusMap()`, particularly with multiple pollutants/control groups).

* `networkMap()` can now pass the new `year` option to `importMeta()`.



# openairmaps 0.6.1

This is a patch release primarily to fix a few bugs in `{openairmaps}`, and implement a new default colour scheme after a recent `{openair}` update.

## New features

* Functions now use the `"turbo"` colour palette rather than `"jet"` by default, which is still a rainbow palette but with more perceptually uniform colours.

## Bug fixes

* Fixed issue with polar marker maps (e.g., `polarMap()`) and the generic `addPolarMarkers()` function where lat/lon info in the Southern Hemisphere would misalign markers. Hat tip to Deanna Tuxford and James for noticing this issue. (#18)

* Fixed an issue with `networkMap()` where `control = "variable"` would fail to show all pollutants.



# openairmaps 0.6.0

This is a minor release, mainly focusing on enhancing the ability for polar markers to have shared colour scales, but also incorporating new features for network visualisation.

## New features

* All directional analysis maps can now have their limits provided (can be "limits", "breaks", "percentiles", etc., depending on function). This was always possible through `...`, but it is now explicitly listed as an option. (#12)

* If limits are defined in a directional analysis function, a shared legend will now be drawn at the top-right of the map. This functionality can be disabled by setting `draw.legend` to FALSE. (#12)

* Added the `buildPopup()` function, which allows users to easily construct HTML popups for use with the "popup" argument of directional analysis maps (or `leaflet` maps more widely).

* The default options for fig.width and fig.height are now `3.5` rather than `4`. This appears to remove some visual artefacts and makes the axis labels more legible.

* `networkMap()` now supports multiple sources. For example, using `source = c("aurn", "saqn")` will show both the AURN and SAQN on one map. This may be useful if users are interested in air quality in a specific region of the UK (e.g., users may wish to locate AURN, AQE *and* locally managed sites near to a given urban centre). (#16)

* `networkMap()` now supports `source = "local"`.

* Multiple basemap providers can now be used with `networkMap()`.

* `networkMap()`, `trajMap()` and all polar directional analysis maps have gained the `collapse.control` argument, which controls whether the control menu starts collapsed or not. It defaults to `FALSE`, which means the control menu is not collapsed.

* All documentation has been improved; function parameters are more consistent between functions and arguments passed to `openair` via `...` are now explicitly listed.

## Bug fixes

* The "alpha" option has been removed for all directional analysis functions except `polarMap()` as it only ever worked for `polarMap()`.



# openairmaps 0.5.1

This is a patch release designed to fix a major bug in v0.5.0.

## Bug fixes

* Fixed an issue causing markers to be duplicated when pollutant information is missing for certain sites.



# openairmaps 0.5.0

This is a minor release centred around the addition of the `control` argument, which allows for arbitrary columns to be used in "layer control" menus.

## Breaking changes

* All functions now use latitude and longitude to distinguish between site types. Therefore, "type" is now deprecated. Maps using the old system will still render, but popups will not be displayed. For most users, to restore previous site labels simply rewrite `type = "site"` as `popup = "site"`. (#10)

* The default values for "pollutant" have all been removed. Any users relying on this default should update their code to explicitly state `pollutant = "nox"`.

## New features

* All functions now possess the "control" argument, which allows users to create a "layer control" menu with any arbitrary column. Appropriate columns may be those produced using `openair::cutData()`, `openair::splitByDate()`, or a user-defined `dplyr::case_when()`/`dplyr::if_else()` column transformation. (#9)

* All functions now possess the "popup" and "label" arguments, which control pop-up and hover-over labels, respectively. This allows users to define *any* popup or label column, even non-unique ones. For example, multiple sites can be labelled with identical site types. (#10)

* All functions now try to guess the latitude/longitude column if not provided, similar to `{leaflet}`. (#10)

* Updated many error messages and warnings to use `{cli}` and be broadly more descriptive.

## Bug fixes

* `trajMap()` can now be coloured by date.

* Fixed issue with `trajMap()` that would cause user-defined colours not to work.



# openairmaps 0.4.3

This is a patch release adding a small number of refinements.

## Breaking changes

* `polar_data` column names changed from "latitude" to "longitude" to "lat" and "lon" to reflect the defaults of the `polarMap()` family.

* `trajMap()` and `trajLevelMap()` now use the argument names "latitude" and "longitude" to match those of the `polarMap()` family.

## New features

* `trajLevelMap()` now contains the `lat.inc` and `lon.inc` arguments.



# openairmaps 0.4.2

This is a patch release to fix a bug with `trajLevelMap()`.

## Bug fixes

* `trajLevelMap()` now works where `statistic = "frequency"` without a "pollutant".



# openairmaps 0.4.1

This is the first CRAN release of `{openairmaps}`.

## Features

* There are currently three streams of functionality in `openairmaps`:

  * `networkMap()` visualises any of the `openair::importMeta()` networks.

  * `polarMap()` and family allow for any of the `openair` directional analysis plots to be used as leaflet markers. 

  * `trajMap()` and family are leaflet equivalents to `openair::trajPlot()` and `openair::trajMap()`.

* There are two main classes of functions:

  * `*Map()` functions are easy-to-use functions which create leaflet maps from the ground-up. These are the most similar to `openair` functions.
  
  * `add*()` functions are more flexible and allow users to add layers to existing leaflet maps. These are designed to be similar to the `leaflet` "add" functions like `addMarkers()`.
