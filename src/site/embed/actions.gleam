// IMPORTS ---------------------------------------------------------------------

import gleam/dict.{type Dict}
import gleam/list
import gleam/result
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import lustre/element/html
import site/ui/attributes
import site/ui/icon
import tom.{type Toml}

// TYPES -----------------------------------------------------------------------

pub type Action {
  Link(cta: Bool, label: String, href: String)
  Copy(cta: Bool, label: String)
}

// ELEMENTS --------------------------------------------------------------------

pub fn view(
  attributes: List(Attribute(_)),
  actions: List(Action),
) -> Element(_) {
  html.div([attribute.class("actions"), ..attributes], {
    list.map(actions, view_action)
  })
}

fn view_action(action: Action) -> Element(_) {
  let mode = case action.cta {
    True -> attribute.data("mode", "cta")
    False -> attribute.none()
  }

  case action {
    Link(label:, href:, ..) ->
      html.a(
        [
          attribute.class("action"),
          mode,
          attribute.href(href),
        ],
        [
          html.text(label),
          icon.external_link([attribute.aria_hidden(True)]),
        ],
      )

    Copy(label:, ..) ->
      html.button(
        [
          attribute.class("action"),
          mode,
          attribute.type_("button"),
          attribute.attribute("data-copy", label),
          attribute.title("Copy to clipboard"),
          attribute.attribute(
            "aria-label",
            "Copy `" <> label <> "` to clipboard",
          ),
        ],
        [
          html.code([], [html.text(label)]),
          icon.copy([
            attribute.class("copy"),
            attribute.aria_hidden(True),
          ]),
          icon.check([
            attribute.class("check"),
            attribute.style("display", "none"),
            attribute.aria_hidden(True),
          ]),
        ],
      )
  }
}

//

pub fn from_embed(
  values: Dict(String, String),
  config: Dict(String, Toml),
) -> Element(a) {
  let assert Ok(entries) = tom.get_array(config, ["actions"])
  let actions = list.map(entries, action_from_embed)

  view(attributes.from_dict(values), actions)
}

fn action_from_embed(toml: Toml) -> Action {
  let assert Ok(options) = tom.as_table(toml)
  let assert Ok(kind) = tom.get_string(options, ["kind"])

  case kind {
    "link" -> {
      let assert Ok(label) = tom.get_string(options, ["label"])
      let assert Ok(href) = tom.get_string(options, ["href"])
      let cta = tom.get_bool(options, ["cta"]) |> result.unwrap(False)

      Link(cta:, label:, href:)
    }

    "copy" -> {
      let assert Ok(label) = tom.get_string(options, ["label"])
      let cta = tom.get_bool(options, ["cta"]) |> result.unwrap(False)

      Copy(cta:, label:)
    }

    _ -> panic as { "Unknown action kind: " <> kind }
  }
}
