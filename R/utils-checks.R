# Input checks -----------------------------------------------------------------
#
# Checks of user inputs shared by many `*Map()` functions.

#' Check providers are valid
#' @noRd
check_providers <- function(provider, static) {
  providers_dict <- c(
    "OpenStreetMap" = "osm",
    "Thunderforest.OpenCycleMap" = "opencycle",
    "OpenStreetMap.HOT" = "hotstyle",
    "WaymarkedTrails.hiking" = "loviniahike",
    "WaymarkedTrails.cycling" = "loviniacycle",
    "Stadia.StamenToner" = "stamenbw",
    "Stadia.StamenWatercolor" = "stamenwatercolor",
    "Thunderforest.Transport" = "osmtransport",
    "Thunderforest.Landscape" = "thunderforestlandscape",
    "Thunderforest.Outdoors" = "thunderforestoutdoors",
    "CartoDB.DarkMatter" = "cartodark",
    "CartoDB.Positron" = "cartolight"
  )

  if (static) {
    provider <- provider %||% "osm"
    if (length(provider) > 1) {
      cli::cli_abort(
        c(
          "x" = "Static maps can only use a single {.arg provider}.",
          "i" = "You have provided {length(provider)}: {.val {provider}}."
        ),
        call = NULL
      )
    }
    if (provider %in% names(providers_dict)) {
      provider <- providers_dict[provider]
    }
    rlang::arg_match(provider, unname(providers_dict), multiple = FALSE)
  } else {
    provider <- provider %||% "OpenStreetMap"
    if (any(provider %in% providers_dict)) {
      for (i in seq_along(provider)) {
        if (provider[i] %in% providers_dict) {
          provider[i] <- unname(names(providers_dict)[
            providers_dict == provider[i]
          ])
        }
      }
    }
    rlang::arg_match(provider, names(leaflet::providers), multiple = TRUE)
  }
  return(provider)
}

#' Is `x` a single colour that R (and therefore leaflet) understands?
#' @noRd
is_colour <- function(x) {
  length(x) == 1 &&
    is.character(x) &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
}

#' Check legend positions are valid
#' @noRd
check_legendposition <- function(position, static) {
  if (static) {
    positions <- c("top", "right", "bottom", "left")
    if (is.null(position)) {
      # use the global theme's position, unless it isn't valid here (e.g.,
      # "none" or "inside")
      position <- ggplot2::theme_get()$legend.position
      if (!rlang::is_string(position, positions)) {
        position <- "right"
      }
    }
    rlang::arg_match(position, positions, multiple = FALSE)
  } else {
    position <- position %||% "topright"
    rlang::arg_match(
      position,
      c("topright", "topleft", "bottomright", "bottomleft"),
      multiple = FALSE
    )
  }
  return(position)
}

#' checks if multiple pollutants have been provided with a "fixed" scale
#' @param arg The name of the argument, for the warning.
#' @param warn Warn when falling back to `"free"`? Set to `FALSE` when `"fixed"`
#'   is just the default, rather than something the user asked for.
#' @noRd
check_multipoll <- function(vec, pollutant, arg = "limits", warn = TRUE) {
  if ("fixed" %in% vec && length(pollutant) > 1) {
    if (warn) {
      cli::cli_warn(
        c(
          "!" = "{.code {arg} = 'fixed'} only works with a single {.arg pollutant}.",
          "i" = "Using {.code {arg} = 'free'} instead."
        )
      )
    }
    "free"
  } else {
    vec
  }
}

#' Check a pollutant has been provided
#' @noRd
check_pollutant <- function(pollutant, call = rlang::caller_env()) {
  if (is.null(pollutant)) {
    cli::cli_abort(
      c(
        "x" = "{.code pollutant} is missing with no default.",
        "i" = "Please provide a column of {.code data} which represents the pollutant(s) of interest."
      ),
      call = call
    )
  }
}

#' Check packages are installed for static mapping
#' @noRd
check_installed_static <- function() {
  rlang::check_installed(c(
    "ggspatial",
    "prettymapr",
    "ggtext",
    "png"
  ))
}

#' guess latlon
#' @param quiet Used to silence cli informs
#' @noRd
assume_latlon <- function(data, latitude, longitude, quiet = FALSE) {
  guess_latlon <- function(data, latlon = c("lat", "lon")) {
    x <- names(data)
    if (latlon == "lat") {
      name <- "latitude"
      str <- c("latitude", "latitud", "lat")
    } else if (latlon == "lon") {
      name <- "longitude"
      str <- c("longitude", "longitud", "lon", "long", "lng")
    }
    str <-
      c(str, toupper(str), tolower(str), stringr::str_to_title(str))
    id <- x %in% str
    out <- x[id]
    len <- length(out)
    if (len > 1) {
      cli::cli_abort(
        "Cannot identify {name}: Multiple possible matches ({out})",
        call = NULL
      )
    } else if (len == 0) {
      cli::cli_abort("Cannot identify {name}: No clear match.", call = NULL)
    } else {
      if (!quiet) {
        cli::cli_alert_info("Assuming {name} is '{out}'")
      }
      return(out)
    }
  }

  if (is.null(latitude) || is.null(longitude)) {
    if (is.null(latitude)) {
      latitude <- guess_latlon(data, "lat")
    } else {
      if (!quiet) {
        cli::cli_alert_success("Latitude provided as '{latitude}'")
      }
    }
    if (is.null(longitude)) {
      longitude <- guess_latlon(data, "lon")
    } else {
      if (!quiet) {
        cli::cli_alert_success("Longitude provided as '{longitude}'")
      }
    }
  }

  out <- list(latitude = latitude, longitude = longitude)
}
