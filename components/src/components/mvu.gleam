import lustre
import lustre/attribute.{type Attribute, attribute}
import lustre/component
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/element/svg

const tag = "site-mvu"

pub fn register() -> Nil {
  let assert Ok(_) = lustre.register(component(), tag)
  Nil
}

pub fn prerender(attributes: List(Attribute(Msg))) -> Element(Msg) {
  component.prerender(component(), tag, attributes, [])
}

fn component() -> lustre.App(Nil, Model, Msg) {
  lustre.component(init:, update:, view:, options: [
    component.on_attribute_change("diagram-title", fn(value) {
      Ok(ParentChangedTitle(value))
    }),
    component.on_attribute_change("description", fn(value) {
      Ok(ParentChangedDescription(value))
    }),
  ])
}

type Model {
  Model(title: String, description: String)
}

pub opaque type Msg {
  ParentChangedTitle(String)
  ParentChangedDescription(String)
}

fn init(_: Nil) -> #(Model, Effect(Msg)) {
  #(Model("", ""), effect.none())
}

fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  let model = case msg {
    ParentChangedTitle(title) -> Model(..model, title:)
    ParentChangedDescription(description) -> Model(..model, description:)
  }

  #(model, effect.none())
}

// VIEW ------------------------------------------------------------------------

fn view(model: Model) -> Element(Msg) {
  let Model(title:, description:) = model

  html.svg(
    [
      attribute("viewBox", "0 0 500 300"),
      attribute("role", "img"),
      attribute("aria-labelledby", "title"),
      attribute("aria-describedby", "desc"),
      attribute("fill", "none"),
      attribute.class("diagram"),
    ],
    [
      svg.title([attribute("id", "title")], [html.text(title)]),
      svg.desc([attribute("id", "desc")], [html.text(description)]),

      svg.rect([
        attribute("x", "382"),
        attribute("y", "177"),
        attribute("width", "16"),
        attribute("height", "16"),
        attribute("fill", "currentColor"),
        attribute("stroke", "none"),
        attribute("fill-opacity", "var(--diagram-opacity-highlight, 0.055)"),
        attribute.data("diagram-fill", "highlight"),
      ]),

      svg.g([attribute.data("diagram-role", "primary")], [
        svg.rect([
          attribute("x", "0"),
          attribute("y", "11"),
          attribute("width", "128"),
          attribute("height", "28"),
          attribute("rx", "6"),
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
          attribute("fill-opacity", "0.055"),
        ]),
        svg.rect([
          attribute("x", "0"),
          attribute("y", "49"),
          attribute("width", "128"),
          attribute("height", "28"),
          attribute("rx", "6"),
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
          attribute("fill-opacity", "0.055"),
        ]),
        svg.rect([
          attribute("x", "0"),
          attribute("y", "87"),
          attribute("width", "128"),
          attribute("height", "28"),
          attribute("rx", "6"),
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
          attribute("fill-opacity", "0.055"),
        ]),
        svg.rect([
          attribute("x", "0"),
          attribute("y", "125"),
          attribute("width", "128"),
          attribute("height", "28"),
          attribute("rx", "6"),
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
          attribute("fill-opacity", "0.055"),
        ]),
        svg.rect([
          attribute("x", "332"),
          attribute("y", "1"),
          attribute("width", "167"),
          attribute("height", "208"),
          attribute("rx", "6"),
        ]),
        svg.rect([
          attribute("x", "382"),
          attribute("y", "177"),
          attribute("width", "16"),
          attribute("height", "16"),
          attribute("rx", "2"),
        ]),
        svg.rect([
          attribute("x", "457"),
          attribute("y", "177"),
          attribute("width", "16"),
          attribute("height", "16"),
          attribute("rx", "2"),
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
        ]),
        svg.path([
          attribute("d", "M370 105C386 75 400 121 418 91S448 71 464 89"),
        ]),
        svg.path([attribute("d", "M136 101H166")]),
        svg.path([attribute("d", "M292 101H324")]),
        svg.path([attribute("d", "M320 97L324 101L320 105")]),
        svg.path([
          attribute(
            "d",
            "M418 217V279A16 16 0 0 1 402 295H265M215 295H78A16 16 0 0 1 62 279V199",
          ),
        ]),
        svg.path([attribute("d", "M58 203L62 199L66 203")]),
      ]),

      svg.g([attribute.data("diagram-role", "proposed")], [
        svg.rect([
          attribute("x", "0"),
          attribute("y", "163"),
          attribute("width", "128"),
          attribute("height", "28"),
          attribute("rx", "6"),
        ]),
      ]),

      svg.g([attribute.data("diagram-role", "secondary")], [
        svg.rect([
          attribute("x", "356"),
          attribute("y", "173"),
          attribute("width", "121"),
          attribute("height", "24"),
          attribute("rx", "4"),
        ]),
        svg.rect([
          attribute("x", "360"),
          attribute("y", "177"),
          attribute("width", "16"),
          attribute("height", "16"),
          attribute("rx", "2"),
        ]),
        svg.rect([
          attribute("x", "404"),
          attribute("y", "177"),
          attribute("width", "16"),
          attribute("height", "16"),
          attribute("rx", "2"),
        ]),
        svg.rect([
          attribute("x", "426"),
          attribute("y", "177"),
          attribute("width", "16"),
          attribute("height", "16"),
          attribute("rx", "2"),
        ]),
        svg.path([attribute("d", "M449 177V193")]),
      ]),

      svg.g(
        [
          attribute("fill", "currentColor"),
          attribute("stroke", "none"),
          attribute("font-weight", "400"),
          attribute("font-size", "10"),
          attribute("opacity", "0.72"),
        ],
        [
          svg.text([attribute("x", "8"), attribute("y", "29")], {
            "UserSelectedPen"
          }),
          svg.text([attribute("x", "8"), attribute("y", "67")], {
            "UserPickedColor"
          }),
          svg.text([attribute("x", "8"), attribute("y", "105")], {
            "UserPannedCanvas"
          }),
          svg.text([attribute("x", "8"), attribute("y", "143")], {
            "UserZoomedCanvas"
          }),
          svg.text([attribute("x", "8"), attribute("y", "181")], {
            "UserDrewPath"
          }),
          svg.text(
            [
              attribute("x", "229"),
              attribute("y", "103"),
              attribute("text-anchor", "middle"),
            ],
            "update(model, message)",
          ),
          svg.text(
            [
              attribute("x", "240"),
              attribute("y", "297"),
              attribute("text-anchor", "middle"),
            ],
            "message",
          ),
        ],
      ),
    ],
  )
}
