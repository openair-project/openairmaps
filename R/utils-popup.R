# Popups and labels ------------------------------------------------------------
#
# Building the popups and labels shown when markers are clicked or hovered.

#' function to quickly combine multiple popups together
#' @param data,popup,latitude,longitude,control inherited from parent. Any
#'   names of `popup` are used as-is; otherwise, they are tidied column names.
#' @param name The name of the new popup column - `".popup"` by default, so it
#'   can't clash with a user's column (e.g., one called `"popup"`).
#' @noRd
quick_popup <- function(
  data,
  popup,
  latitude,
  longitude,
  control,
  name = ".popup"
) {
  nice_popup <-
    stringr::str_replace_all(popup, "\\_|\\.|\\-", " ") |>
    stringr::str_to_title()
  nms <- rlang::names2(popup)
  has_name <- !is.na(nms) & nms != ""
  nice_popup[has_name] <- nms[has_name]

  names <- stats::setNames(popup, nice_popup)

  buildPopup(
    data,
    columns = names,
    latitude = latitude,
    longitude = longitude,
    type = control,
    name = name
  )
}

#' Label numeric popup columns as averages, e.g., `"nox (mean)"`
#'
#' `buildPopup()` averages numeric columns at each marker, so unnamed numeric
#' `popup` columns (other than the coordinates) are named to say so.
#' @returns `popup`, with names added where needed.
#' @noRd
label_mean_popups <- function(popup, data, latitude, longitude) {
  popup <- rlang::set_names(popup, rlang::names2(popup))
  is_mean <- rlang::names2(popup) == "" &
    !popup %in% c(latitude, longitude) &
    purrr::map_lgl(popup, \(x) is.numeric(data[[x]]))
  names(popup)[is_mean] <- paste(popup[is_mean], "(mean)")
  popup
}

#' Error when markers have more than one popup/label
#' @param by The arguments which define a single marker.
#' @noRd
abort_multiple_popups <- function(
  by = c("latitude", "longitude"),
  call = rlang::caller_env()
) {
  by <- paste(by, collapse = "/")
  cli::cli_abort(
    c(
      "x" = "Multiple popups/labels per {.code {by}} combination.",
      "i" = "Have you used a numeric column, e.g., a pollutant concentration?",
      "i" = "Consider using {.fun buildPopup} to easily create distinct popups per marker."
    ),
    call = call
  )
}

#' Format a number as an ordinal, e.g., `"1st"`, `"12th"` or `"95th"`
#' @noRd
ordinal <- function(x) {
  # 11th, 12th & 13th are exceptions to 1st, 2nd & 3rd, and decimals (e.g.,
  # 92.5th) always use "th"
  suffix <- ifelse(
    x %% 100 %in% 11:13 | x %% 1 != 0,
    "th",
    c("th", "st", "nd", "rd", rep("th", 6))[x %% 10 + 1]
  )
  paste0(x, suffix)
}

#' Shared building blocks for popups
#'
#' Used by the trajectory functions, [networkMap()] and [buildPopup()] so their
#' popups look the same. `popup_container()` sets the font and scrolling,
#' `popup_card()` wraps rows in it with a bold title + caption header,
#' `popup_row()` is a single grey-label/value row, and `popup_section()`
#' separates rows from those above with a thin divider. All are vectorised.
#' @param width The width of the card, in pixels.
#' @param colour Optionally, a colour used for a dot next to the title and for
#'   the subtitle (e.g., to identify a monitoring network).
#' @noRd
popup_card <- function(title, subtitle, ..., width = 220, colour = NULL) {
  dot <- ""
  subtitle_colour <- "#303030"
  if (!is.null(colour)) {
    dot <- paste0(
      "<div style='width:14px; height:14px; border-radius:50%; flex-shrink:0; background:",
      colour,
      ";'></div>"
    )
    subtitle_colour <- colour
  }

  popup_container(
    width = width,
    "<div style='display:flex; align-items:center; gap:8px; margin-bottom:10px; padding-bottom:8px; border-bottom:2px solid #ddd;'>",
    dot,
    "<div style='flex:1;'>",
    "<div style='font-size:15px; font-weight:700; color:#222; line-height:1.2;'>",
    title,
    "</div>",
    "<div style='font-size:12px; font-weight:600; color:",
    subtitle_colour,
    "; letter-spacing:0.03em; margin-top:2px;'>",
    subtitle,
    "</div>",
    "</div>",
    "</div>",
    ...
  )
}

#' @rdname popup_card
#' @noRd
popup_container <- function(..., width = NULL) {
  width <- if (!is.null(width)) paste0(" width:", width, "px;") else ""
  paste0(
    "<div style='font-family:sans-serif; font-size:13px; max-height:320px; overflow-y:auto;",
    width,
    " padding-right:4px;'>",
    ...,
    "</div>"
  )
}

#' @rdname popup_card
#' @noRd
popup_row <- function(label, value) {
  paste0(
    "<div style='display:flex; align-items:flex-start; justify-content:space-between; margin-bottom:3px;'>",
    "<span style='color:#888; min-width:100px;'>",
    label,
    "</span>",
    "<span style='font-weight:500; text-align:right;'>",
    value,
    "</span>",
    "</div>"
  )
}

#' @rdname popup_card
#' @noRd
popup_section <- function(...) {
  paste0(
    "<div style='margin-top:6px; padding-top:6px; border-top:1px solid #eee;'>",
    ...,
    "</div>"
  )
}
