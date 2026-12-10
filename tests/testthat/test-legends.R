plots_with <- function(...) {
  data.frame(plot = I(list(...)))
}

test_that("create_legend_title() formats titles", {
  expect_equal(
    create_legend_title(FALSE, TRUE, NULL, "no2"),
    "NO<sub>2</sub>"
  )
  expect_equal(create_legend_title(FALSE, FALSE, NULL, "no2"), "no2")
  expect_equal(create_legend_title(FALSE, TRUE, "my title", "no2"), "my title")
  expect_type(create_legend_title(TRUE, TRUE, NULL, "no2"), "expression")
})

test_that("legend_from_markers() finds shared discrete scales", {
  lvls <- c("0 to 10", "10 to 20")
  plots_df <- plots_with(
    data.frame(z = factor(lvls[1], lvls)),
    NULL,
    data.frame(z = factor(lvls[2], lvls))
  )
  out <- legend_from_markers(plots_df, "z", cols = "turbo")
  expect_equal(out$type, "discrete")
  expect_equal(out$labels, lvls)
  expect_length(out$colours, 2)

  # different intervals - no shared legend
  plots_df <- plots_with(
    data.frame(z = factor("a")),
    data.frame(z = factor("b"))
  )
  expect_null(legend_from_markers(plots_df, "z", cols = "turbo"))
})

test_that("legend_from_markers() needs shared limits for continuous scales", {
  plots_df <- plots_with(data.frame(z = 1:2), data.frame(z = 3:4))

  expect_null(legend_from_markers(plots_df, "z", cols = "turbo"))
  expect_null(legend_from_markers(plots_df, "z", NA, cols = "turbo"))

  out <- legend_from_markers(plots_df, "z", c(0, 10), cols = "turbo")
  expect_equal(out, legend_continuous(c(0, 10), "turbo"))

  # no legend for transformed scales
  expect_message(
    out <- legend_from_markers(
      plots_df,
      "z",
      c(0, 10),
      cols = "turbo",
      trans = "log10"
    ),
    "trans"
  )
  expect_null(out)
})

test_that("legend_from_markers() returns NULL when nothing was plotted", {
  expect_null(
    legend_from_markers(plots_with(NULL, NULL), "z", cols = "turbo")
  )
})

test_that("add_polar_legend() adds leaflet legends", {
  map <- leaflet::leaflet()
  expect_identical(add_polar_legend(map, NULL, FALSE, "t", "topright"), map)

  out <- add_polar_legend(
    map,
    legend_continuous(c(0, 10), "turbo"),
    static = FALSE,
    title = "NOx",
    position = "bottomleft",
    alpha = 0.5
  )
  legend <- leaflet_legends(out)[[1]]
  expect_equal(legend$title, "NOx")
  expect_equal(legend$position, "bottomleft")
  expect_equal(legend$opacity, 0.5)

  out <- add_polar_legend(
    map,
    legend_discrete(c("a", "b", "c"), "turbo"),
    static = FALSE,
    title = "NOx",
    position = "topright"
  )
  legend <- leaflet_legends(out)[[1]]
  expect_equal(as.character(legend$labels), c("a", "b", "c"))
  # 6-digit hex codes only
  expect_true(all(nchar(legend$colors) == 7))
})

test_that("add_polar_legend() adds ggplot2 legends", {
  plots_df <- data.frame(lat = c(1, 2), lon = c(3, 4))
  map <- ggplot2::ggplot()

  out <- add_polar_legend(
    map,
    legend_continuous(c(0, 10), "turbo"),
    static = TRUE,
    title = "NOx",
    position = "right",
    plots_df = plots_df,
    latitude = "lat",
    longitude = "lon"
  )
  expect_s3_class(out, "ggplot")
  expect_equal(out$scales$get_scales("colour")$limits, c(0, 10))
  expect_equal(out$labels$colour, "NOx")

  out <- add_polar_legend(
    map,
    legend_discrete(c("a", "b"), "turbo"),
    static = TRUE,
    title = "NOx",
    position = "bottom",
    plots_df = plots_df,
    latitude = "lat",
    longitude = "lon"
  )
  expect_equal(nrow(out$layers[[1]]$data), 4)
  expect_equal(out$theme$legend.position, "bottom")
})

test_that("add_polar_legend() reprojects static legend data", {
  # two points in the British National Grid
  plots_df <- data.frame(y = c(182039, 182015), x = c(530119, 528126))

  out <- add_polar_legend(
    ggplot2::ggplot(),
    legend_continuous(c(0, 10), "turbo"),
    static = TRUE,
    title = "NOx",
    position = "right",
    plots_df = plots_df,
    latitude = "y",
    longitude = "x",
    crs = 27700
  )
  points <- out$layers[[1]]$data
  expect_equal(points$x, c(-0.126, -0.155), tolerance = 0.01)
  expect_equal(points$y, c(51.52, 51.52), tolerance = 0.01)
})

test_that("legend_from_roses() reads intervals from the data's attribute", {
  rose <- function(intervals) {
    structure(data.frame(x = 1), intervals = intervals)
  }

  out <- legend_from_roses(plots_with(rose(c("0 to 2", "2 to 4"))), "turbo")
  expect_equal(out$type, "discrete")
  expect_equal(out$labels, c("0 to 2", "2 to 4"))

  # different intervals - no shared legend
  plots_df <- plots_with(rose(c("0 to 2", "2 to 4")), rose("0 to 4"))
  expect_null(legend_from_roses(plots_df, "turbo"))
})
