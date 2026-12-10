# Data preparation -------------------------------------------------------------
#
# Tidying data before it is plotted.

#' Prep data for mapping
#' @noRd
prepMapData <-
  function(
    data,
    pollutant,
    control,
    ...,
    .to_narrow = TRUE,
    .pairwise = FALSE
  ) {
    check_pollutant(pollutant)

    ## extract variables of interest
    vars <- unique(c(pollutant, control, ...))

    # check and select variables - other checks (e.g., of wind data) are done
    # by openair when drawing each marker
    missing <- setdiff(vars, names(data))
    if (length(missing) > 0) {
      cli::cli_abort(
        "Can't find the variable{?s} {.field {missing}} in {.arg data}."
      )
    }
    data <- data[vars]

    # infinite values (e.g., from ratios) would break shared colour scales
    data[pollutant] <- lapply(data[pollutant], \(x) {
      replace(x, is.infinite(x), NA)
    })

    # check if more than one pollutant & is.null split
    if (length(pollutant) > 1 && !is.null(control) && !.pairwise) {
      cli::cli_warn(
        c(
          "!" = "Multiple pollutants {.emph and} {.code type} option specified",
          "i" = "Please only specify multiple pollutants {.emph or} a {.code type} option",
          "i" = "Defaulting to splitting by {.code pollutant}"
        )
      )
    }

    if (.to_narrow) {
      # pollutants to long
      data <-
        tidyr::pivot_longer(
          data = data,
          cols = dplyr::all_of(pollutant),
          names_to = "pollutant_name",
          values_to = "conc"
        )

      # make pollutant names factors, in the order they were given
      # (base R to avoid data masking - a "pollutant" column in `data` would
      # otherwise shadow the `pollutant` argument)
      data$pollutant_name <- factor(data$pollutant_name, levels = pollutant)
    }

    return(data)
  }

#' Reproject latitude/longitude columns to EPSG:4326
#'
#' `latitude` and `longitude` are overwritten with their EPSG:4326
#' coordinates, so data in any `crs` can be placed on a lat/lng map.
#' @noRd
as_lnglat <- function(data, latitude, longitude, crs) {
  coords <-
    sf::st_as_sf(data, coords = c(longitude, latitude), crs = crs) |>
    sf::st_transform(crs = 4326) |>
    sf::st_coordinates()
  data[[longitude]] <- coords[, "X"]
  data[[latitude]] <- coords[, "Y"]
  data
}
