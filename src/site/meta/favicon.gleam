// IMPORTS ---------------------------------------------------------------------

import gleam/list
import lustre/attribute.{attribute}
import lustre/element
import lustre/element/svg
import simplifile.{type FileError}
import site/ui/tokens

// CONSTANTS -------------------------------------------------------------------

const view_box = "0 0 64 64"

const letter_path =
  "M22.54 50Q21.33 50 20.86 49.52Q20.38 49.05 20.38 47.84V16.2Q20.38 15.06 20.89
  14.53Q21.41 14 22.56 14Q22.81 14 23.01 14Q23.22 14 23.38 14Q23.53 14 23.68 14Q23.83
  14 24.01 14Q24.19 14 24.45 14Q25.61 14 26.12 14.53Q26.64 15.06 26.64 16.19V44.48H41.68Q42.7
  44.48 43.16 44.94Q43.62 45.4 43.62 46.39Q43.62 46.65 43.62 46.8Q43.62 46.95 43.62
  47.09Q43.62 47.23 43.62 47.37Q43.62 47.5 43.62 47.67Q43.62 47.84 43.62 48.07Q43.62
  49.08 43.16 49.54Q42.7 50 41.68 50Z"

pub fn generate() -> Result(Nil, FileError) {
  let colour_stops = [
    #("0", tokens.teal300),
    #("0.3", tokens.blue500),
    #("0.7", tokens.red400),
    #("1", tokens.orange400),
  ]

  let icon =
    svg.svg(
      [
        attribute("viewBox", view_box),
        attribute("width", "64"),
        attribute("height", "64"),
      ],
      [
        svg.defs([], [
          svg.linear_gradient(
            [
              attribute("id", "favicon-grad"),
              attribute("x1", "0"),
              attribute("y1", "1"),
              attribute("x2", "1"),
              attribute("y2", "0"),
            ],
            list.map(colour_stops, fn(stop) {
              svg.stop([
                attribute("offset", stop.0),
                attribute("stop-color", stop.1),
              ])
            }),
          ),
        ]),
        svg.rect([
          attribute("width", "64"),
          attribute("height", "64"),
          attribute("rx", "14"),
          attribute("fill", "url(#favicon-grad)"),
        ]),
        svg.path([
          attribute("d", letter_path),
          attribute("fill", "white"),
        ]),
      ],
    )

  element.to_string(icon)
  |> simplifile.write(to: "dist/favicon.svg")
}
