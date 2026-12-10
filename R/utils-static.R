# Static (ggplot2) maps --------------------------------------------------------
#
# Placing markers on a static ggplot2 map.

#' Create static map
#' @param latitude:facet.nrow inherited from parent
#' @param plots_df `plots_df`
#' @noRd
create_static_map <-
  function(
    plots_df,
    latitude,
    longitude,
    crs,
    provider,
    split_col,
    pollutant,
    d.icon,
    facet,
    facet.nrow,
    api_key,
    alpha
  ) {
    # silence R CMD check
    makebbox <- prettymapr::makebbox(1, 1, 1, 1)

    dims <- marker_dims(d.icon)

    # drop data where no plot was created
    errors <- plots_df$.error
    plots_df <- plots_df[has_plot(plots_df), ]

    if (nrow(plots_df) == 0L) {
      signal_no_markers(errors)
    }

    # don't turn facet levels into chr, keep as fct
    if (length(pollutant) > 1 || !is.null(facet)) {
      levels(plots_df[[split_col]]) <- quickTextHTML(levels(plots_df[[
        split_col
      ]]))
    }

    # turn into sf object
    plots_sf <-
      sf::st_as_sf(
        plots_df,
        coords = c(longitude, latitude),
        crs = crs,
        remove = FALSE
      ) |>
      sf::st_transform(crs = 4326)

    # apply transparency, if requested
    if (alpha < 1) {
      for (x in plots_sf$url) {
        png::writePNG(set_png_alpha(png::readPNG(x), alpha), x)
      }
    }

    # create link to image
    plots_sf$link <- stringr::str_glue(
      "<img src='{plots_sf$url}' width='{dims$width}' height='{dims$height}'/>"
    )

    # work out an approximate bounding box for the plot
    bbox <- estimate_bbox(plots_sf)

    # make plot
    plt <-
      ggplot2::ggplot(plots_sf) +
      ggspatial::annotation_map_tile(
        zoomin = 0,
        cachedir = tempdir(),
        type = provider,
        progress = "none",
        api_key = api_key
      ) +
      geom_sf_richtext(
        data = plots_sf,
        ggplot2::aes(label = .data[["link"]]),
        fill = NA,
        color = NA,
        # the markers are already points, so don't need to be placed "on
        # surface" (which warns for latitude/longitude data)
        fun.geometry = sf::st_zm
      ) +
      theme_static() +
      ggplot2::coord_sf(
        xlim = c(bbox$xmin, bbox$xmax),
        ylim = c(bbox$ymin, bbox$ymax)
      ) +
      ggplot2::labs(x = NULL, y = NULL, caption = static_attribution(provider))

    if (
      length(pollutant) > 1 ||
        !is.null(facet)
    ) {
      plt <-
        plt +
        ggplot2::facet_wrap(
          ggplot2::vars(.data[[split_col]]),
          nrow = facet.nrow
        ) +
        ggplot2::theme(strip.text = ggtext::element_markdown())
    }

    return(plt)
  }

#' theme for static maps
#' @noRd
theme_static <- function() {
  ggplot2::`%+replace%`(
    ggplot2::theme_minimal(),
    ggplot2::theme(
      panel.border = ggplot2::element_rect(fill = NA, color = "black")
    )
  )
}

#' if ggmap is not provided, have a guess
#' @param data `plots_sf` input
#' @noRd
estimate_bbox <-
  function(data) {
    bbox <- sf::st_bbox(data) |> as.list()
    xdiff <- abs(bbox$xmin - bbox$xmax) / 2
    ydiff <- abs(bbox$ymin - bbox$ymax) / 2
    diff <- mean(c(xdiff, ydiff))
    bbox$xmin <- bbox$xmin - diff
    bbox$xmax <- bbox$xmax + diff
    bbox$ymin <- bbox$ymin - diff
    bbox$ymax <- bbox$ymax + diff
    return(bbox)
  }

#' Attribution for a static basemap provider
#'
#' A plain-text equivalent of the attribution `leaflet::addProviderTiles()`
#' adds to dynamic maps, used as a `{ggplot2}` caption. Credits the tiles
#' `{ggspatial}` (via `{rosm}`) actually fetches for each `type`.
#' @param provider A static provider, as returned by `check_providers()`.
#' @noRd
static_attribution <- function(provider) {
  osm <- "\u00a9 OpenStreetMap contributors"
  thunderforest <- paste("\u00a9 Thunderforest,", osm)
  waymarked <- paste(
    "Map data:",
    osm,
    "| Map style: \u00a9 waymarkedtrails.org (CC-BY-SA)"
  )
  stamen <- paste(
    "\u00a9 Stadia Maps \u00a9 Stamen Design \u00a9 OpenMapTiles",
    osm
  )
  carto <- paste(osm, "\u00a9 CARTO")

  switch(
    unname(provider),
    "osm" = osm,
    "opencycle" = thunderforest,
    "hotstyle" = paste(
      osm,
      "| Tiles style by Humanitarian OpenStreetMap Team",
      "hosted by OpenStreetMap France"
    ),
    "loviniahike" = waymarked,
    "loviniacycle" = waymarked,
    "stamenbw" = stamen,
    "stamenwatercolor" = stamen,
    "osmtransport" = thunderforest,
    "thunderforestlandscape" = thunderforest,
    "thunderforestoutdoors" = thunderforest,
    "cartodark" = carto,
    "cartolight" = carto,
    NULL
  )
}

#' Multiply the opacity of an image by `alpha`
#'
#' @param img An image array, as returned by [png::readPNG()]: greyscale
#'   (a matrix), greyscale + alpha, RGB or RGBA. Any image without an alpha
#'   channel is given one.
#' @returns An image array with an alpha channel as its last channel.
#' @noRd
set_png_alpha <- function(img, alpha) {
  # greyscale images are matrices, rather than arrays with one channel
  if (length(dim(img)) == 2) {
    img <- array(img, dim = c(dim(img), 1))
  }

  # greyscale/RGB images have no alpha channel, so add an opaque one
  channels <- dim(img)[3]
  if (channels %in% c(1, 3)) {
    opaque <- array(1, dim = c(dim(img)[1:2], channels + 1))
    opaque[,, seq_len(channels)] <- img
    img <- opaque
  }

  n <- dim(img)[3]
  img[,, n] <- img[,, n] * alpha
  img
}

#' a combination of geom_sf and geom_richtext
#'
#' @author StuieT85 on GitHub
#' @source https://github.com/wilkelab/ggtext/issues/76#issuecomment-1011166509
#' @noRd
geom_sf_richtext <-
  function(
    mapping = ggplot2::aes(),
    data = NULL,
    stat = "sf_coordinates",
    position = "identity",
    ...,
    parse = FALSE,
    nudge_x = 0,
    nudge_y = 0,
    label.padding = ggplot2::unit(0.25, "lines"),
    label.r = ggplot2::unit(
      0.15,
      "lines"
    ),
    label.size = 0.25,
    na.rm = FALSE,
    show.legend = NA,
    inherit.aes = TRUE,
    fun.geometry = NULL
  ) {
    if (!missing(nudge_x) || !missing(nudge_y)) {
      if (!missing(position)) {
        cli::cli_abort(
          "Specify either {.arg position} or {.arg nudge_x}/{.arg nudge_y}"
        )
      }
      position <- ggplot2::position_nudge(nudge_x, nudge_y)
    }
    ggplot2::layer_sf(
      data = data,
      mapping = mapping,
      stat = stat,
      geom = ggtext::GeomRichText,
      position = position,
      show.legend = show.legend,
      inherit.aes = inherit.aes,
      params = list(
        label.padding = label.padding,
        label.r = label.r,
        label.size = label.size,
        na.rm = na.rm,
        fun.geometry = fun.geometry,
        ...
      )
    )
  }
