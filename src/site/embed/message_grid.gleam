// IMPORTS ---------------------------------------------------------------------

import gleam/dict.{type Dict}
import gleam/list
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import lustre/element/html
import tom.{type Toml}

// ELEMENTS --------------------------------------------------------------------

///
/// 
pub fn view(
  attributes: List(Attribute(_)),
  children: List(Element(_)),
) -> Element(_) {
  html.div([attribute.class("messages embed"), ..attributes], children)
}

///
/// 
pub fn view_message(content: String) -> Element(_) {
  html.code([attribute.class("message")], [html.text(content)])
}

// 

pub fn from_embed(
  attributes: List(Attribute(_)),
  config: Dict(String, Toml),
) -> Element(a) {
  let assert Ok(messages) = tom.get_array(config, ["messages"])
  let messages =
    messages
    |> list.filter_map(tom.as_string)
    |> list.map(view_message)
    |> list.take(12)

  view(attributes, messages)
}
