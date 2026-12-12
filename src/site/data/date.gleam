// IMPORTS ---------------------------------------------------------------------

import gleam/dynamic/decode
import gleam/int
import gleam/pair
import gleam/result
import gleam/string
import gleam/time/calendar.{type Date, Date}
import gleam/time/duration
import gleam/time/timestamp
import lustre/attribute.{type Attribute, attribute}
import lustre/element.{type Element}
import lustre/element/html

// CONSTRUCTORS ----------------------------------------------------------------

pub fn now() -> Date {
  timestamp.system_time()
  |> timestamp.to_calendar(duration.seconds(0))
  |> pair.first
}

pub fn parse(input: String) -> Result(Date, Nil) {
  case string.split(input, "-") {
    [year, month, day] -> {
      let month = string.remove_prefix(month, "0")
      let day = string.remove_prefix(day, "0")
      use year <- result.try(int.parse(year))
      use month <- result.try(int.parse(month))
      use month <- result.try(calendar.month_from_int(month))
      use day <- result.try(int.parse(day))

      Ok(Date(year:, month:, day:))
    }
    _ -> Error(Nil)
  }
}

pub fn decoder() -> decode.Decoder(Date) {
  use date_string <- decode.then(decode.string)

  case parse(date_string) {
    Ok(date) -> decode.success(date)
    Error(_) ->
      decode.failure(Date(year: 0, month: calendar.January, day: 0), "Date")
  }
}

// CONVERSIONS -----------------------------------------------------------------

pub fn to_iso8601(date: Date) -> String {
  "year-month-day"
  |> string.replace("year", int.to_string(date.year))
  |> string.replace("month", pad(calendar.month_to_int(date.month)))
  |> string.replace("day", pad(date.day))
}

pub fn to_rfc822(date: Date) -> String {
  let month = case date.month {
    calendar.January -> "Jan"
    calendar.February -> "Feb"
    calendar.March -> "Mar"
    calendar.April -> "Apr"
    calendar.May -> "May"
    calendar.June -> "Jun"
    calendar.July -> "Jul"
    calendar.August -> "Aug"
    calendar.September -> "Sep"
    calendar.October -> "Oct"
    calendar.November -> "Nov"
    calendar.December -> "Dec"
  }

  "day month year 00:00:00 GMT"
  |> string.replace("day", int.to_string(date.day))
  |> string.replace("month", month)
  |> string.replace("year", int.to_string(date.year))
}

pub fn to_human_readable(date: Date) -> String {
  "day month, year"
  |> string.replace("day", int.to_string(date.day))
  |> string.replace("month", calendar.month_to_string(date.month))
  |> string.replace("year", int.to_string(date.year))
}

fn pad(int: Int) -> String {
  string.pad_start(int.to_string(int), 2, "0")
}

// VIEW ------------------------------------------------------------------------

pub fn view(attributes: List(Attribute(_)), date: Date) -> Element(_) {
  let datetime = to_iso8601(date)
  let text = to_human_readable(date)

  html.time([attribute("datetime", datetime), ..attributes], [html.text(text)])
}
