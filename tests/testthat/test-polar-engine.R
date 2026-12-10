polar_map_funs <- list(
  polarMap = polarMap,
  annulusMap = annulusMap,
  diffMap = diffMap,
  freqMap = freqMap,
  percentileMap = percentileMap,
  pollroseMap = pollroseMap,
  windroseMap = windroseMap
)

# the options every polar *Map() function passes to polar_map_options()
shared_args <- setdiff(
  names(formals(polar_map_options)),
  c("data", "...", "call")
)

test_that("all polar *Map() functions have the shared arguments", {
  for (name in names(polar_map_funs)) {
    missing <- setdiff(shared_args, names(formals(polar_map_funs[[name]])))
    expect(
      length(missing) == 0,
      paste0(name, "() is missing: ", paste(missing, collapse = ", "))
    )
  }
})

# a stand-in for a polar *Map() function, using polarMap()'s defaults
fake_map_fun <- function(data, ...) {
  args <- lapply(formals(polarMap)[shared_args], eval)
  args[names(list(...))] <- list(...)
  rlang::exec(polar_map_options, data, !!!args)
}

test_that("polar_map_options() collects and checks shared arguments", {
  data <- data.frame(lat = 1, lon = 2)
  opts <- suppressMessages(fake_map_fun(data, provider = "osm", alpha = 0.5))
  expect_equal(opts$latitude, "lat")
  expect_equal(opts$longitude, "lon")
  expect_equal(unname(opts$provider), "OpenStreetMap")
  expect_equal(opts$legend.position, "topright")
  expect_equal(opts$alpha, 0.5)
  expect_null(opts$type)

  opts <- suppressMessages(fake_map_fun(data, foo = "bar"))
  expect_equal(opts$dots, list(foo = "bar"))
})

test_that("polar_map_options() errors for removed `control`/`facet`", {
  data <- data.frame(lat = 1, lon = 2)
  expect_error(fake_map_fun(data, control = "site"), "type")
  expect_error(fake_map_fun(data, facet = "site"), "facet")
  expect_snapshot(fake_map_fun(data, control = "site"), error = TRUE)
  expect_snapshot(
    fake_map_fun(data, control = "site", facet = "site"),
    error = TRUE
  )

  # the real functions get there too
  expect_error(polarMap(data, "nox", control = "site"), "type")
})

test_that("polar_map_prep() splits by pollutant or type", {
  data <- data.frame(
    lat = 1,
    lon = 2,
    wd = c(90, 180),
    ws = 1,
    nox = 1:2,
    no2 = 3:4,
    site = c("a", "b")
  )
  init <- function(...) suppressMessages(fake_map_fun(data, ...))

  prepped <- polar_map_prep(init(), data, "nox", c("wd", "ws"))
  expect_equal(prepped$split_col, "pollutant_name")
  expect_equal(prepped$dropcol, "conc")
  expect_true("conc" %in% names(prepped$data))

  prepped <- polar_map_prep(init(type = "site"), data, "nox", c("wd", "ws"))
  expect_equal(prepped$split_col, "site")
  expect_s3_class(prepped$data$site, "factor")

  # pairwise statistics aren't pivoted, and aren't faceted by pollutant
  prepped <- polar_map_prep(
    init(),
    data,
    c("nox", "no2"),
    c("wd", "ws"),
    pairwise = TRUE
  )
  expect_equal(prepped$split_col, "pollutant_name")
  expect_equal(unique(prepped$data$pollutant_name), "DUMMY")
  expect_equal(prepped$dropcol, c("nox", "no2"))
  expect_null(prepped$pollutant)
})

test_that("polar_fun_args() adds shared arguments", {
  opts <- list(
    cols = "viridis",
    theme = "default",
    key.position = "none",
    dots = list(trans = FALSE)
  )
  args <- polar_fun_args(opts, list(pollutant = "conc"))
  expect_equal(args$pollutant, "conc")
  expect_false(args$plot)
  expect_equal(args$cols, "viridis")
  expect_false(args$trans)
  expect_false(args$annotate)

  opts$dots$annotate <- TRUE
  expect_true(polar_fun_args(opts, list())$annotate)
})
