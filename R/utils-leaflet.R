# Interactive (leaflet) maps ---------------------------------------------------
#
# Placing markers on an interactive leaflet map.

#' make leaflet map from scratch
#' @noRd
make_leaflet_map <-
  function(
    data,
    latitude,
    longitude,
    crs,
    provider,
    d.icon,
    popup,
    label,
    split_col,
    control.collapsed,
    control.position,
    control.autotext,
    alpha
  ) {
    if (control.autotext) {
      textfun <- quickTextHTML
    } else {
      textfun <- identity
    }

    # attach_marker_icons() expects explicit lat/lng columns rather than
    # relying on sf geometry
    data <- as_lnglat(data, latitude, longitude, crs)

    # create map
    map <- leaflet::leaflet(data) |>
      add_basemaps(provider)

    # add markers
    data$.group <- textfun(data[[split_col]])
    map <- attach_marker_icons(
      map = map,
      data = data,
      latitude = latitude,
      longitude = longitude,
      d.icon = d.icon,
      group_col = ".group",
      popup = popup,
      label = label,
      alpha = alpha
    )

    # add layer control menu - only for groups where a plot was created
    map <- add_layer_control(
      map,
      provider = provider,
      groups = textfun(level_order(data[[split_col]][has_plot(data)])),
      position = control.position,
      collapsed = control.collapsed
    )

    return(map)
  }

#' The unique values of `x`, in order
#'
#' Factors keep the order of their levels (e.g., `"Monday"` before `"Tuesday"`
#' when `type = "weekday"`), dropping any unused ones. Anything else is sorted.
#' Used to order the groups of a "layer control" menu.
#' @noRd
level_order <- function(x) {
  if (is.factor(x)) {
    return(levels(droplevels(x)))
  }
  sort(unique(x))
}

#' Name a vector of leaflet providers
#'
#' Any unnamed providers are named after themselves, so users can (partially)
#' label their basemaps, e.g., `c("Default" = "OpenStreetMap", "Esri.WorldGrayCanvas")`.
#' @noRd
name_providers <- function(provider) {
  provider <- provider[!duplicated(provider)]
  nms <- names(provider) %||% rep("", length(provider))
  nms[is.na(nms) | nms == ""] <- provider[is.na(nms) | nms == ""]
  stats::setNames(provider, nms)
}

#' Add one or more provider tiles to a leaflet map
#'
#' Each provider is added as its own group (named via `name_providers()`), so
#' that `add_layer_control()` can switch between them.
#' @noRd
add_basemaps <- function(map, provider) {
  provider <- name_providers(provider)
  for (i in seq_along(provider)) {
    map <- leaflet::addProviderTiles(
      map,
      provider = provider[[i]],
      group = names(provider)[[i]]
    )
  }
  map
}

#' Add a layer control menu to a leaflet map
#'
#' The one place the "layer control" menu is built, so that all openairmaps
#' functions behave the same:
#'
#' - `groups` are the map's own layers (e.g., `type` levels or pollutants).
#'   They are base groups (radio buttons) when `groups_as = "base"`, or overlay
#'   groups (checkboxes) when `groups_as = "overlay"`.
#' - Multiple providers are base groups unless `groups` already are, in which
#'   case they become overlays. Only the first provider is shown initially.
#' - A single base group is never shown, as there is nothing to switch to. If
#'   there is nothing to show at all, no menu is added.
#' @noRd
add_layer_control <- function(
  map,
  provider,
  groups = NULL,
  groups_as = c("base", "overlay"),
  position = "topright",
  collapsed = FALSE
) {
  groups_as <- rlang::arg_match(groups_as)
  provider <- names(name_providers(provider))
  groups <- as.character(groups)

  base_groups <- character(0)
  overlay_groups <- character(0)

  if (groups_as == "base" && length(groups) > 1) {
    base_groups <- groups
    if (length(provider) > 1) {
      overlay_groups <- provider
    }
  } else {
    if (groups_as == "overlay") {
      overlay_groups <- groups
    }
    if (length(provider) > 1) {
      base_groups <- provider
    }
  }

  if (length(base_groups) == 0 && length(overlay_groups) == 0) {
    return(map)
  }

  map <- leaflet::addLayersControl(
    map,
    position = position,
    baseGroups = base_groups,
    overlayGroups = overlay_groups,
    options = leaflet::layersControlOptions(
      collapsed = collapsed,
      autoZIndex = FALSE
    )
  )

  if (length(provider) > 1) {
    map <- leaflet::hideGroup(map, provider[-1])
  }

  map
}
