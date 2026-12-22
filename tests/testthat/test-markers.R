test_that("create_polar_markers() makes one marker per location and group", {
  out <- fake_markers()
  expect_equal(nrow(out), 3)
  expect_true(all(c("url", "plot", "data") %in% names(out)))

  # markers that couldn't be plotted are NULL, others are saved
  failed <- vapply(out$plot, is.null, logical(1))
  expect_equal(out$grp[failed], "Group B")
  expect_true(all(file.exists(out$url[!failed])))
  expect_false(any(file.exists(out$url[failed])))

  # default popups/labels
  expect_equal(unique(out$.popup), "NA")
  expect_equal(unique(out$.label), "NA")

  # ...which don't overwrite the user's columns
  data <- fake_marker_data()
  data$label <- paste("Label", data$site)
  out <- fake_markers(data, popup = "label")
  expect_setequal(out$label, paste("Label", c("A", "B", "C")))
  expect_equal(unique(out$.label), "NA")
})

test_that("create_polar_markers() drops missing data", {
  data <- fake_marker_data()
  data$conc[data$site == "A"] <- NA
  out <- fake_markers(data)
  expect_false("Group A" %in% out$grp)
})

test_that("create_polar_markers() errors with multiple popups per marker", {
  data <- fake_marker_data()
  expect_error(fake_markers(data, popup = "conc"), "Multiple popups")
})

test_that("create_polar_markers() pairs up before and after data", {
  data <- fake_marker_data()
  after <- dplyr::filter(data, .data$site != "C")
  expect_warning(
    out <- fake_markers(data, after = after),
    "Not matched"
  )
  expect_true("after" %in% names(out))
  expect_setequal(out$grp, c("Group A", "Group B"))
})

test_that("create_polar_markers() saves each marker to its own file", {
  # groups which aren't valid in file paths
  data <- fake_marker_data()
  data$grp <- c(A = "<b>1/2</b>", B = "x:y?", C = "a b")[data$site]
  out <- fake_markers(data)
  expect_equal(anyDuplicated(out$url), 0)
  expect_true(all(file.exists(out$url[has_plot(out)])))
})

test_that("create_polar_markers() uses `d.dpi` for the marker resolution", {
  marker_width <- function(...) {
    out <- fake_markers(...)
    ncol(png::readPNG(out$url[has_plot(out)][[1]]))
  }
  default <- marker_width()
  expect_equal(marker_width(d.dpi = 200), default)
  expect_equal(marker_width(d.dpi = 400), default * 2, tolerance = 0.02)
})

test_that("markers don't need {carrier} or {mirai} without daemons", {
  # purrr::in_parallel() always requires both, so isn't used
  local_mocked_bindings(
    is_installed = function(...) FALSE,
    .package = "rlang"
  )
  expect_false(use_parallel())
  f <- function(x) x
  expect_identical(maybe_in_parallel(f, y = 1), f)

  out <- fake_markers()
  expect_equal(sum(has_plot(out)), 2)
  expect_equal(out$.error[!has_plot(out)], "Not enough data")
})

test_that("markers are drawn in parallel when daemons are set", {
  skip_on_cran()
  skip_if_not_installed("carrier", "0.3.0")
  skip_if_not_installed("mirai", "2.5.1")
  expect_false(use_parallel())

  mirai::daemons(1)
  withr::defer(mirai::daemons(0))
  expect_true(use_parallel())
  expect_s3_class(maybe_in_parallel(function(x) x), "crate")

  out <- fake_markers()
  expect_equal(sum(has_plot(out)), 2)
  expect_true(all(file.exists(out$url[has_plot(out)])))
  expect_equal(out$.error[!has_plot(out)], "Not enough data")
})

test_that("marker_theme() makes the panel transparent, unless overridden", {
  panel_fill <- \(x) x$panel.background$fill
  expect_true(is.na(panel_fill(marker_theme("default"))))
  expect_true(is.na(panel_fill(marker_theme(NULL))))
  expect_equal(marker_theme("dark"), "dark")

  # the user's theme takes precedence
  user <- ggplot2::theme(panel.background = ggplot2::element_rect(fill = "red"))
  expect_equal(panel_fill(marker_theme(user)), "red")
  # ...but only for what it sets
  user <- ggplot2::theme(axis.text = ggplot2::element_blank())
  expect_true(is.na(panel_fill(marker_theme(user))))
  expect_s3_class(marker_theme(user)$axis.text, "element_blank")
})

test_that("create_polar_markers() saves markers with transparent panels", {
  skip_if_not_installed("png")
  # like openair::windRose(), whose default theme fills the panel white, and
  # which adds any user `theme` on top
  white_panel_fun <- function(mydata, theme = "default", ...) {
    plot <- ggplot2::ggplot() +
      ggplot2::theme_void() +
      ggplot2::theme(panel.background = ggplot2::element_rect(fill = "white"))
    if (ggplot2::is_theme(theme)) {
      plot <- plot + theme
    }
    list(plot = plot, data = data.frame(z = 1))
  }
  max_alpha <- function(theme) {
    out <- create_polar_markers(
      fun = white_panel_fun,
      fun_args = list(theme = theme),
      data = fake_marker_data(),
      latitude = "lat",
      longitude = "lon",
      split_col = "grp",
      d.fig = 0.5,
      progress = FALSE
    )
    img <- png::readPNG(out$url[[1]])
    # some devices (e.g., on Linux) drop the alpha channel of fully opaque
    # images, writing RGB or greyscale PNGs instead
    if (length(dim(img)) < 3 || !dim(img)[3] %in% c(2, 4)) {
      return(1)
    }
    max(img[,, dim(img)[3]])
  }
  expect_equal(max_alpha("default"), 0)
  expect_equal(max_alpha(NULL), 0)
  # users can still give markers a panel background
  white <- ggplot2::theme(
    panel.background = ggplot2::element_rect(fill = "white")
  )
  expect_equal(max_alpha(white), 1)
})

test_that("markers ignore any global ggplot2 theme", {
  skip_if_not_installed("png")
  draw <- function(theme) {
    out <- quietly(create_polar_markers(
      fun = openair::windRose,
      fun_args = list(theme = theme),
      data = dplyr::filter(small_polar(), .data$site == "London Bloomsbury"),
      latitude = "lat",
      longitude = "lon",
      split_col = "site",
      dropcol = "ws",
      d.fig = 2,
      d.dpi = 72,
      progress = FALSE
    ))
    expect_true(all(has_plot(out)))
    png::readPNG(out$url[[1]])
  }
  user <- ggplot2::theme(axis.text = ggplot2::element_text(colour = "red"))
  plain <- draw("default")
  dark <- draw("dark")
  custom <- draw(user)

  global <- ggplot2::theme_dark(base_size = 20)
  old <- ggplot2::theme_set(global)
  withr::defer(ggplot2::theme_set(old))
  expect_identical(draw("default"), plain)
  expect_identical(draw("dark"), dark)
  expect_identical(draw(user), custom)

  # the user's global theme is put back, even if a marker fails
  fake_markers()
  expect_identical(ggplot2::theme_get(), global)
})

test_that("marker_dims() expands sizes into width and height", {
  expect_equal(marker_dims(50), list(width = 50, height = 50))
  expect_equal(marker_dims(c(50, 60)), list(width = 50, height = 60))
})

test_that("attach_marker_icons() only adds markers that were plotted", {
  plots_df <- fake_markers()
  plots_df$grp_col <- plots_df$grp
  map <- attach_marker_icons(
    leaflet::leaflet(),
    data = plots_df,
    latitude = "lat",
    longitude = "lon",
    d.icon = c(50, 60),
    group_col = "grp_col",
    popup = ".popup",
    label = ".label",
    alpha = 0.5
  )
  call <- leaflet_calls(map, "addMarkers")[[1]]$args
  expect_equal(call[[1]], c(51, 53))
  expect_equal(call[[5]], c("Group A", "Group C"))
  expect_equal(call[[6]]$opacity, 0.5)
  expect_equal(call[[3]]$iconWidth, 50)
  expect_equal(call[[3]]$iconHeight, 60)
})

test_that("attach_marker_icons() passes single groups/layerIds to leaflet", {
  plots_df <- fake_markers()
  map <- attach_marker_icons(
    leaflet::leaflet(),
    data = plots_df,
    latitude = "lat",
    longitude = "lon",
    d.icon = 50,
    group = "my group",
    layerId = "id"
  )
  call <- leaflet_calls(map, "addMarkers")[[1]]$args
  expect_equal(call[[5]], "my group")
  expect_equal(call[[4]], "id")
})

test_that("attach_marker_icons() warns if no markers could be plotted", {
  plots_df <- fake_markers(dplyr::filter(fake_marker_data(), .data$site == "B"))
  expect_warning(
    map <- attach_marker_icons(
      leaflet::leaflet(),
      data = plots_df,
      latitude = "lat",
      longitude = "lon",
      d.icon = 50
    ),
    "No valid polar markers"
  )
  expect_length(leaflet_calls(map, "addMarkers"), 0)

  # openair's reason is passed on
  expect_equal(unique(plots_df$.error), "Not enough data")
  expect_warning(
    attach_marker_icons(
      leaflet::leaflet(),
      data = plots_df,
      latitude = "lat",
      longitude = "lon",
      d.icon = 50
    ),
    "Not enough data"
  )
})

test_that("make_leaflet_map() keeps groups aligned when plots fail", {
  map <- make_leaflet_map(
    fake_markers(),
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "OpenStreetMap",
    d.icon = 50,
    popup = NULL,
    label = NULL,
    split_col = "grp",
    control.collapsed = FALSE,
    control.position = "topright",
    control.autotext = FALSE,
    alpha = 1
  )
  groups <- get_marker_groups(map)
  expect_equal(groups$lat, c(51, 53))
  expect_equal(groups$group, c("Group A", "Group C"))
  # failed markers aren't in the layer control menu
  expect_equal(layer_control(map)$base, c("Group A", "Group C"))
})

test_that("make_leaflet_map() orders the layer control by factor level", {
  plots_df <- fake_markers()
  plots_df$grp <- factor(plots_df$grp, levels = c("Group C", "Group A"))
  map <- make_leaflet_map(
    plots_df,
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "OpenStreetMap",
    d.icon = 50,
    popup = NULL,
    label = NULL,
    split_col = "grp",
    control.collapsed = FALSE,
    control.position = "topright",
    control.autotext = FALSE,
    alpha = 1
  )
  expect_equal(layer_control(map)$base, c("Group C", "Group A"))
})

test_that("make_leaflet_map() reprojects coordinates", {
  data <- fake_marker_data()
  pts <- sf::st_as_sf(data, coords = c("lon", "lat"), crs = 4326) |>
    sf::st_transform(27700) |>
    sf::st_coordinates()
  data$lon <- pts[, "X"]
  data$lat <- pts[, "Y"]

  map <- make_leaflet_map(
    fake_markers(data),
    latitude = "lat",
    longitude = "lon",
    crs = 27700,
    provider = c("OpenStreetMap", "OpenStreetMap.HOT"),
    d.icon = 50,
    popup = NULL,
    label = NULL,
    split_col = "grp",
    control.collapsed = FALSE,
    control.position = "topright",
    control.autotext = TRUE,
    alpha = 1
  )
  expect_equal(get_marker_groups(map)$lat, c(51, 53), tolerance = 1e-6)
  expect_equal(
    leaflet_providers(map),
    c("OpenStreetMap", "OpenStreetMap.HOT")
  )
})

test_that("create_static_map() skips markers that weren't plotted", {
  skip_if_not_installed("ggspatial")
  plots_df <- fake_markers()
  plots_df$grp <- factor(plots_df$grp)
  map <- create_static_map(
    plots_df,
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "osm",
    split_col = "grp",
    pollutant = "nox",
    d.icon = 50,
    facet = NULL,
    facet.nrow = NULL,
    api_key = NULL,
    alpha = 1
  )
  expect_s3_class(map, "ggplot")
  expect_equal(nrow(map$data), 2)
  expect_null(map$facet$params$facets)

  # with facets
  map <- create_static_map(
    plots_df,
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "osm",
    split_col = "grp",
    pollutant = "nox",
    d.icon = c(50, 60),
    facet = "grp",
    facet.nrow = 1,
    api_key = NULL,
    alpha = 1
  )
  expect_s3_class(map$facet, "FacetWrap")
  expect_equal(levels(map$data$grp), c("Group A", "Group B", "Group C"))
})

test_that("create_static_map() errors if no markers could be plotted", {
  skip_if_not_installed("ggspatial")
  plots_df <- fake_markers(dplyr::filter(fake_marker_data(), .data$site == "B"))
  expect_error(
    create_static_map(
      plots_df,
      latitude = "lat",
      longitude = "lon",
      crs = 4326,
      provider = "osm",
      split_col = "grp",
      pollutant = "nox",
      d.icon = 50,
      facet = NULL,
      facet.nrow = NULL,
      api_key = NULL,
      alpha = 1
    ),
    "No valid polar markers(.|\n)*Not enough data"
  )
})

test_that("create_static_map() applies alpha to markers", {
  skip_if_not_installed("ggspatial")
  skip_if_not_installed("png")
  plots_df <- fake_markers()
  ok <- !vapply(plots_df$plot, is.null, logical(1))

  # one RGB image, one RGBA image
  urls <- plots_df$url[ok]
  png::writePNG(array(0.5, c(4, 4, 3)), urls[[1]])
  png::writePNG(array(1, c(4, 4, 4)), urls[[2]])

  create_static_map(
    plots_df,
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "osm",
    split_col = "grp",
    pollutant = "nox",
    d.icon = 50,
    facet = NULL,
    facet.nrow = NULL,
    api_key = NULL,
    alpha = 0.4
  )
  for (url in urls) {
    img <- png::readPNG(url)
    expect_equal(dim(img)[3], 4)
    expect_equal(unique(as.vector(img[,, 4])), 0.4, tolerance = 1 / 255)
  }
})

test_that("create_static_map() leaves markers alone when alpha = 1", {
  skip_if_not_installed("ggspatial")
  skip_if_not_installed("png")
  plots_df <- fake_markers()
  ok <- !vapply(plots_df$plot, is.null, logical(1))

  url <- plots_df$url[ok][[1]]
  png::writePNG(array(0.5, c(4, 4, 3)), url)

  create_static_map(
    plots_df,
    latitude = "lat",
    longitude = "lon",
    crs = 4326,
    provider = "osm",
    split_col = "grp",
    pollutant = "nox",
    d.icon = 50,
    facet = NULL,
    facet.nrow = NULL,
    api_key = NULL,
    alpha = 1
  )
  expect_equal(dim(png::readPNG(url))[3], 3)
})

test_that("set_png_alpha() handles every type of PNG", {
  grey <- matrix(0.5, 4, 4)
  grey_alpha <- array(c(rep(0.5, 16), rep(0.5, 16)), c(4, 4, 2))
  rgb <- array(0.5, c(4, 4, 3))
  rgba <- array(c(rep(0.5, 48), rep(0.5, 16)), c(4, 4, 4))

  # images without an alpha channel are given one
  expect_equal(dim(set_png_alpha(grey, 0.4)), c(4, 4, 2))
  expect_equal(dim(set_png_alpha(rgb, 0.4)), c(4, 4, 4))
  expect_equal(unique(as.vector(set_png_alpha(grey, 0.4)[,, 2])), 0.4)
  expect_equal(unique(as.vector(set_png_alpha(rgb, 0.4)[,, 4])), 0.4)
  expect_equal(set_png_alpha(rgb, 0.4)[,, 1:3], rgb)

  # existing alpha channels are multiplied
  expect_equal(unique(as.vector(set_png_alpha(grey_alpha, 0.4)[,, 2])), 0.2)
  expect_equal(unique(as.vector(set_png_alpha(rgba, 0.4)[,, 4])), 0.2)
  expect_equal(set_png_alpha(rgba, 0.4)[,, 1:3], rgba[,, 1:3])
})

test_that("resolve_shared_breaks() parses openair's intervals", {
  fake_fun <- function(mydata, type, breaks, ...) {
    expect_equal(type, ".marker")
    expect_null(breaks$labels)
    levels <- c("0 to 10", "10 to 20.5", "20.5 to 40")
    list(data = data.frame(z = factor(levels, levels)))
  }
  data <- data.frame(lat = 1, lon = 2, grp = "a")
  out <- resolve_shared_breaks(
    fake_fun,
    list(),
    data,
    breaks = 3,
    column = "z",
    latitude = "lat",
    longitude = "lon",
    split_col = "grp"
  )
  expect_equal(out$breaks, c(-Inf, 10, 20.5, Inf))
  expect_equal(out$labels, c("0 to 10", "10 to 20.5", "20.5 to 40"))

  # user labels are kept
  out <- resolve_shared_breaks(
    fake_fun,
    list(),
    data,
    breaks = list(breaks = 3, labels = c("lo", "mid", "hi")),
    column = "z",
    latitude = "lat",
    longitude = "lon",
    split_col = "grp"
  )
  expect_equal(out$labels, c("lo", "mid", "hi"))
})

test_that("resolve_shared_breaks() errors if intervals can't be parsed", {
  fake_fun <- function(mydata, ...) {
    list(data = data.frame(z = factor(c("low", "high"))))
  }
  expect_error(
    resolve_shared_breaks(
      fake_fun,
      list(),
      data.frame(lat = 1, lon = 2, grp = "a"),
      breaks = 3,
      column = "z",
      latitude = "lat",
      longitude = "lon",
      split_col = "grp"
    ),
    "shared set of"
  )
})
