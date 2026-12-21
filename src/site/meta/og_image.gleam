import child_process
import filepath
import gleam/bool
import gleam/float
import gleam/int
import gleam/list
import gleam/string
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/svg
import simplifile
import site/route.{type Route}
import site/ui/tokens
import string_width

const width = 1200

const height = 630

pub fn generate(route: Route, title: String) -> Result(Nil, Nil) {
  let path = filepath.join("dist", route.filename(route))
  let viewbox = "0 0 " <> int.to_string(width) <> " " <> int.to_string(height)
  let image =
    svg.svg(
      [
        attribute("viewBox", viewbox),
        attribute("width", int.to_string(width)),
        attribute("height", int.to_string(height)),
        attribute("font-family", tokens.font_display),
        attribute("role", "img"),
      ],
      [
        view_gradient(),
        view_title(title),
        svg.line([
          attribute("x1", "80"),
          attribute("y1", "532"),
          attribute("x2", "1120"),
          attribute("y2", "532"),
          attribute("stroke", tokens.blue600),
          attribute("stroke-width", "1"),
        ]),
        view_tagline(),
        view_wordmark(),
      ],
    )

  let assert Ok(_) = simplifile.write(path <> ".svg", element.to_string(image))

  let assert Ok(_) =
    child_process.exec("rsvg-convert", in: ".", with: [
      path <> ".svg",
      "-o",
      path <> ".png",
      "--background-color",
      "white",
      "-w",
      int.to_string(width),
      "-h",
      int.to_string(height),
      "-d",
      "300",
      "-p",
      "300",
      "-z",
      "4",
      "-u",
    ])

  let assert Ok(_) = simplifile.delete_file(path <> ".svg")

  Ok(Nil)
}

fn view_title(content: String) -> Element(_) {
  let sizes = [
    #(132, 1, 15),
    #(112, 2, 18),
    #(96, 3, 23),
  ]

  let left = 80
  let bottom = 480.0

  let assert Ok(lines) = {
    use config <- list.find_map(sizes)
    let size = string_width.Size(rows: config.1, columns: config.2)
    let text = string_width.limit(content, to: size, ellipsis: "@")
    use <- bool.guard(string.contains(text, "@"), Error(Nil))

    let lines = string.split(text, "\n")
    let line_count = list.length(lines)
    let line_height = int.to_float(config.0)

    let lines =
      list.index_map(lines, fn(line, index) {
        let y =
          float.to_string(
            bottom -. { int.to_float(line_count - index - 1) *. line_height },
          )

        svg.text(
          [
            attribute("x", int.to_string(left)),
            attribute("y", y),
            attribute("font-size", int.to_string(config.0)),
            attribute("font-weight", "600"),
            attribute("letter-spacing", "-2"),
            attribute("fill", tokens.grey900),
          ],
          line,
        )
      })

    Ok(lines)
  }

  element.fragment(lines)
}

fn view_tagline() -> Element(_) {
  element.namespaced(
    svg.namespace,
    "text",
    [
      attribute("x", "80"),
      attribute("y", "586"),
      attribute("font-size", "30"),
      attribute("font-weight", "500"),
      attribute("fill", tokens.grey900),
    ],
    [
      element.text("find frontend "),
      svg.tspan([attribute("fill", "url(#gradient)")], [
        element.text("joyful"),
      ]),
    ],
  )
}

fn view_wordmark() -> Element(a) {
  svg.text(
    [
      attribute("x", "1120"),
      attribute("y", "586"),
      attribute("text-anchor", "end"),
      attribute("font-size", "36"),
      attribute("font-weight", "600"),
      attribute("letter-spacing", "-0.5"),
      attribute("fill", tokens.grey900),
    ],
    "Lustre",
  )
}

fn view_gradient() -> Element(_) {
  let colour_stops = [
    #(0.0, tokens.blue600),
    #(0.38, tokens.teal400),
    #(0.72, tokens.orange400),
    #(1.0, tokens.red500),
  ]

  svg.defs([], [
    svg.linear_gradient(
      [
        attribute("id", "gradient"),
        attribute("gradientUnits", "userSpaceOnUse"),
        attribute("x1", "248"),
        attribute("y1", "0"),
        attribute("x2", "330"),
        attribute("y2", "0"),
      ],
      list.map(colour_stops, fn(stop) {
        svg.stop([
          attribute("offset", float.to_string(stop.0)),
          attribute("stop-color", stop.1),
        ])
      }),
    ),
  ])
}
