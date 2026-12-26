// IMPORTS ---------------------------------------------------------------------

import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import lustre/element/html
import site/ui/attributes
import tom.{type Toml}

// ELEMENTS --------------------------------------------------------------------

///
///
pub fn view(
  attributes: List(Attribute(_)),
  children: List(Element(_)),
) -> Element(_) {
  html.ul(
    [attribute.role("list"), attribute.class("quotes"), ..attributes],
    children,
  )
}

///
///
pub fn view_quote(content: String, index: Int) -> Element(_) {
  let highlighted = index % 3 == 0
  let mode = case highlighted {
    True -> attribute.data("mode", "bold blue")
    False -> attribute.none()
  }

  let quote = case highlighted {
    True -> html.strong([], [html.text(content)])
    False -> html.text(content)
  }

  let offset = [
    #("--quote-x", int.to_string(int.random(16) - 8) <> "px"),
    #("--quote-y", int.to_string(int.random(8) - 4) <> "px"),
  ]

  let side = case int.random(2) {
    0 -> "left"
    _ -> "right"
  }

  html.li([attribute.styles(offset)], [
    html.blockquote([mode, attribute.class("quote " <> side)], [quote]),
  ])
}

//

pub fn from_embed(
  values: Dict(String, String),
  config: Dict(String, Toml),
) -> Element(a) {
  let assert Ok(quotes) = tom.get_array(config, ["quotes"])
  let quotes =
    quotes
    |> list.filter_map(tom.as_string)
    |> list.index_map(view_quote)

  view(attributes.from_dict(values), quotes)
}
