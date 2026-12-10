# Trajectories -----------------------------------------------------------------
#
# Helpers shared by the trajectory functions.

#' Identify individual trajectories
#'
#' Trajectories are identified by their arrival `date` and, if present, their
#' `receptor` (as returned by `openair::importTraj()`), so that trajectories
#' arriving at different receptors at the same time aren't joined together.
#' @noRd
traj_id <- function(data) {
  cols <- intersect(c("date", "receptor"), names(data))
  interaction(data[cols], drop = TRUE, lex.order = TRUE)
}

#' Build the default trajectory popup label
#'
#' Shared by [addTrajPaths()] and [trajMap()] so the two don't drift apart.
#' Styled to match the [networkMap()] popups.
#' @param extra Optional name of an additional column to show (e.g., the
#'   pollutant used to colour the trajectories).
#' @param lat,lng The names of the latitude and longitude columns.
#' @noRd
build_traj_labels <- function(data, extra = NULL, lat = "lat", lng = "lon") {
  extra_row <- ""
  if (!is.null(extra)) {
    extra_row <- popup_section(popup_row(quickTextHTML(extra), data[[extra]]))
  }

  data$lab <- popup_card(
    title = format(data$date, "%Y-%m-%d %H:%M"),
    subtitle = "ARRIVAL DATE",
    popup_row("Trajectory date", format(data$date2, "%Y-%m-%d %H:%M")),
    popup_row("Latitude", data[[lat]]),
    popup_row("Longitude", data[[lng]]),
    popup_row("Height", paste(data$height, "m")),
    popup_row("Pressure", paste(data$pressure, "hPa")),
    extra_row
  )

  data
}

#' Build the default gridded trajectory popup label
#'
#' Used by [addTrajLevel()]. Styled to match `build_traj_labels()`.
#' @param data The output of `openair::trajLevel()`, with `label` (the
#'   formatted value) and `gridcount` columns.
#' @param subtitle Description of the statistic shown under the value.
#' @param type Optional name of the conditioning column to show.
#' @noRd
build_traj_level_labels <- function(data, subtitle, type = NULL) {
  count_row <- ifelse(
    is.na(data$gridcount),
    "",
    popup_row("Count", data$gridcount)
  )

  type_row <- ""
  if (!is.null(type)) {
    type_row <- popup_section(popup_row(quickTextHTML(type), data[[type]]))
  }

  popup_card(
    title = data$label,
    subtitle = subtitle,
    popup_row("Latitude", data$ygrid),
    popup_row("Longitude", data$xgrid),
    count_row,
    type_row
  )
}
