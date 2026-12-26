// IMPORTS ---------------------------------------------------------------------
import gleam/dynamic/decode.{type Decoder}
import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import lustre
import lustre/attribute.{type Attribute}
import lustre/component
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/element/keyed
import lustre/element/svg
import lustre/event

// CONSTANTS -------------------------------------------------------------------

const tag = "site-mvu"

// API -------------------------------------------------------------------------

pub fn register() -> Nil {
  let assert Ok(_) = lustre.register(component(), tag)
  Nil
}

pub fn prerender(attributes: List(Attribute(Message))) -> Element(Message) {
  component.prerender(component(), tag, attributes, [])
}

fn component() -> lustre.App(Nil, Model, Message) {
  lustre.component(init:, update:, view:, options: [
    component.on_attribute_change("diagram-title", fn(value) {
      Ok(ParentChangedTitle(value))
    }),
    component.on_attribute_change("description", fn(value) {
      Ok(ParentChangedDescription(value))
    }),
  ])
}

// MODEL -----------------------------------------------------------------------

type Model {
  Model(
    title: String,
    description: String,
    //
    tool: Tool,
    color: Color,
    strokes: List(Stroke),
    origin: Point,
    zoom: Float,
    drag: Option(Point),
    //
    active: Action,
    message: String,
    step: Int,
  )
}

type Point {
  Point(x: Float, y: Float)
}

type Stroke {
  Stroke(color: Color, path: String)
}

type Action {
  SelectedTool
  PickedColor
  PannedCanvas
  ZoomedCanvas
  DrewPath
}

type Tool {
  Move
  Pen
}

type Color {
  Ink
  Blue
  Red
  Teal
}

fn init(_: Nil) -> #(Model, Effect(Message)) {
  let stroke = Stroke(Ink, "M-45.5 20C-29.5 -10 -15.5 36 2.5 6S32.5 -14 48.5 4")
  let model =
    Model(
      title: "",
      description: "",
      tool: Pen,
      color: Ink,
      strokes: [stroke],
      origin: Point(0.0, 0.0),
      zoom: 1.0,
      drag: None,
      active: DrewPath,
      message: action_to_string(DrewPath),
      step: 0,
    )
  #(model, effect.none())
}

// UPDATE ----------------------------------------------------------------------

pub opaque type Message {
  ParentChangedTitle(String)
  ParentChangedDescription(String)
  UserSelectedTool(Tool)
  UserPickedColor(Color)
  UserZoomedCanvas(Float)
  UserPressedPointer(Point)
  UserMovedPointer(Point)
  UserReleasedPointer
}

fn update(model: Model, msg: Message) -> #(Model, Effect(Message)) {
  let model = case msg {
    ParentChangedTitle(title) -> Model(..model, title:)
    ParentChangedDescription(description) -> Model(..model, description:)
    UserSelectedTool(tool) ->
      Model(..model, tool:) |> highlight(msg, SelectedTool)
    UserPickedColor(color) ->
      Model(..model, color:) |> highlight(msg, PickedColor)
    UserZoomedCanvas(factor) -> {
      let zoom = float.clamp(model.zoom *. factor, 0.5, 4.0)
      let ratio = zoom /. model.zoom
      let origin = Point(model.origin.x *. ratio, model.origin.y *. ratio)
      Model(..model, zoom:, origin:) |> highlight(msg, ZoomedCanvas)
    }
    UserPressedPointer(point) -> {
      let model = Model(..model, drag: Some(point))
      case model.tool {
        Pen -> {
          let path = "M" <> coordinates(model, point) <> "l0 0"
          let strokes = [Stroke(model.color, path), ..model.strokes]
          Model(..model, strokes:) |> highlight(msg, DrewPath)
        }
        Move -> model |> highlight(msg, PannedCanvas)
      }
    }
    UserMovedPointer(point) ->
      case model.drag, model.tool, model.strokes {
        Some(last), Move, _ -> {
          let origin =
            Point(
              model.origin.x +. point.x -. last.x,
              model.origin.y +. point.y -. last.y,
            )
          Model(
            ..model,
            origin:,
            drag: Some(point),
            message: message_to_string(msg),
          )
        }
        Some(_), Pen, [stroke, ..rest] -> {
          let path = stroke.path <> "L" <> coordinates(model, point)
          Model(
            ..model,
            strokes: [Stroke(..stroke, path:), ..rest],
            message: message_to_string(msg),
          )
        }
        _, _, _ -> model
      }
    UserReleasedPointer ->
      case model.drag {
        Some(_) ->
          Model(..model, drag: None, message: action_to_string(model.active))
        None -> model
      }
  }
  #(model, effect.none())
}

fn next_color(color: Color) -> Color {
  case color {
    Ink -> Blue
    Blue -> Red
    Red -> Teal
    Teal -> Ink
  }
}

fn highlight(model: Model, msg: Message, active: Action) -> Model {
  Model(..model, active:, message: message_to_string(msg), step: model.step + 1)
}

fn message_to_string(message: Message) -> String {
  case message {
    UserSelectedTool(Move) -> "UserSelectedTool(Move)"
    UserSelectedTool(Pen) -> "UserSelectedTool(Pen)"
    UserPickedColor(Ink) -> "UserPickedColor(Ink)"
    UserPickedColor(Blue) -> "UserPickedColor(Blue)"
    UserPickedColor(Red) -> "UserPickedColor(Red)"
    UserPickedColor(Teal) -> "UserPickedColor(Teal)"
    UserZoomedCanvas(factor) ->
      "UserZoomedCanvas(" <> float.to_string(factor) <> ")"
    UserPressedPointer(point) ->
      "UserPressedPointer(" <> point_to_string(point) <> ")"
    UserMovedPointer(point) ->
      "UserMovedPointer(" <> point_to_string(point) <> ")"
    UserReleasedPointer -> "UserReleasedPointer"

    ParentChangedTitle(_) | ParentChangedDescription(_) -> "message"
  }
}

fn point_to_string(point: Point) -> String {
  "Point(x: "
  <> float.to_string(float.to_precision(point.x, 2))
  <> ", y: "
  <> float.to_string(float.to_precision(point.y, 2))
  <> ")"
}

fn coordinates(model: Model, point: Point) -> String {
  let x = { point.x -. model.origin.x } /. model.zoom
  let y = { point.y -. model.origin.y } /. model.zoom
  float.to_string(float.to_precision(x, 2))
  <> " "
  <> float.to_string(float.to_precision(y, 2))
}

// VIEW ------------------------------------------------------------------------

fn view(model: Model) -> Element(Message) {
  html.svg(
    [
      attribute.view_box(0.0, 0.0, 500.0, 300.0),
      attribute.role("group"),
      attribute.aria_labelledby("title"),
      attribute.aria_describedby("desc"),
      attribute.fill("none"),
      attribute.class("diagram"),
    ],
    [
      svg.title([attribute.id("title")], [html.text(model.title)]),
      svg.desc([attribute.id("desc")], [html.text(model.description)]),

      tool_outline(360, model.tool == Move),
      tool_outline(382, model.tool == Pen),

      svg.g([attribute.data("diagram-role", "primary")], [
        svg.rect([
          attribute.x("332"),
          attribute.y("1"),
          attribute.width(167),
          attribute.height(208),
          attribute.rx("6"),
        ]),
        view_canvas(model, x: 333, y: 2, width: 165, height: 166),
        view_loop(model),
      ]),

      svg.g([attribute.data("diagram-role", "secondary")], [
        svg.rect([
          attribute.x("356"),
          attribute.y("173"),
          attribute.width(121),
          attribute.height(24),
          attribute.rx("4"),
        ]),
        svg.rect([
          attribute.x("404"),
          attribute.y("177"),
          attribute.width(16),
          attribute.height(16),
          attribute.rx("2"),
        ]),
        svg.rect([
          attribute.x("426"),
          attribute.y("177"),
          attribute.width(16),
          attribute.height(16),
          attribute.rx("2"),
        ]),
        svg.path([attribute.d("M449 177V193")]),
      ]),

      view_action(model, 11, SelectedTool),
      view_action(model, 49, PickedColor),
      view_action(model, 87, PannedCanvas),
      view_action(model, 125, ZoomedCanvas),
      view_action(model, 163, DrewPath),
      svg.text(
        [
          attribute.x("240"),
          attribute.y("286"),
          attribute.text_anchor("middle"),
          attribute.fill("currentColor"),
          attribute.stroke("none"),
          attribute.font_size("10"),
          attribute.opacity(0.72),
        ],
        model.message,
      ),
      view_button(368, "Move canvas", UserSelectedTool(Move), [move_icon()]),
      view_button(390, "Select pen", UserSelectedTool(Pen), [pen_icon()]),
      view_button(412, "Zoom out", UserZoomedCanvas(0.8), [zoom_out_icon()]),
      view_button(434, "Zoom in", UserZoomedCanvas(1.25), [zoom_in_icon()]),
      view_button(
        465,
        "Change pen color",
        UserPickedColor(next_color(model.color)),
        [
          color_icon(model.color),
        ],
      ),
    ],
  )
}

fn view_loop(model: Model) -> Element(Message) {
  let svg =
    svg.g([attribute.classes([#("pulse", model.step > 0)])], [
      svg.g([attribute.class("forward")], [
        svg.path([attribute.d("M136 101H166")]),
        svg.path([attribute.d("M292 101H324")]),
        svg.path([attribute.d("M320 97L324 101L320 105")]),
      ]),
      svg.g([attribute.class("feedback")], [
        svg.path([
          attribute.d(
            "M418 217V279A16 16 0 0 1 402 295H78A16 16 0 0 1 62 279V199",
          ),
        ]),
        svg.path([attribute.d("M58 203L62 199L66 203")]),
      ]),

      svg.text(
        [
          attribute.x("229"),
          attribute.y("103"),
          attribute.text_anchor("middle"),
          attribute.fill("currentColor"),
          attribute.stroke("none"),
          attribute.font_size("10"),
          attribute.opacity(0.72),
        ],
        "update(model, message)",
      ),
    ])

  // Keyed Fragment to re-render the pulse whenever model.step changes
  keyed.fragment([#(int.to_string(model.step), svg)])
}

fn action_to_string(action: Action) -> String {
  case action {
    SelectedTool -> "UserSelectedTool"
    PickedColor -> "UserPickedColor"
    PannedCanvas -> "UserPannedCanvas"
    ZoomedCanvas -> "UserZoomedCanvas"
    DrewPath -> "UserDrewPath"
  }
}

fn view_action(model: Model, y: Int, action: Action) -> Element(Message) {
  svg.g([attribute.transform("translate(0 " <> int.to_string(y) <> ")")], [
    svg.rect([
      attribute.width(128),
      attribute.height(28),
      attribute.rx("6"),
      attribute.class(case model.active == action {
        True -> "active"
        False -> "message-background"
      }),
    ]),
    svg.text(
      [
        attribute.x("8"),
        attribute.y("18"),
        attribute.fill("currentColor"),
        attribute.stroke("none"),
        attribute.font_size("10"),
        attribute.opacity(0.72),
      ],
      action_to_string(action),
    ),
  ])
}

fn view_canvas(
  model: Model,
  x x: Int,
  y y: Int,
  width width: Int,
  height height: Int,
) -> Element(Message) {
  let center =
    Point(
      int.to_float(x) +. int.to_float(width) /. 2.0,
      int.to_float(y) +. int.to_float(height) /. 2.0,
    )

  let transform =
    "translate("
    <> float.to_string(center.x +. model.origin.x)
    <> " "
    <> float.to_string(center.y +. model.origin.y)
    <> ") scale("
    <> float.to_string(model.zoom)
    <> ")"

  let strokes =
    list.fold(model.strokes, [], fn(paths, stroke) {
      let path =
        svg.path([
          attribute.d(stroke.path),
          attribute.stroke(color_to_css(stroke.color)),
          attribute.stroke_linecap("round"),
          attribute.stroke_linejoin("round"),
        ])
      [path, ..paths]
    })

  let bounds = [
    attribute.x(int.to_string(x)),
    attribute.y(int.to_string(y)),
    attribute.width(width),
    attribute.height(height),
  ]

  let cursor = case model.tool, model.drag {
    Pen, _ -> "crosshair"
    Move, None -> "grab"
    Move, Some(_) -> "grabbing"
  }

  svg.g([attribute.clip_path("url(#paper)")], [
    svg.clip_path([attribute.id("paper")], [svg.rect(bounds)]),
    svg.g([attribute.transform(transform)], strokes),
    svg.rect([
      attribute.fill("transparent"),
      attribute.stroke("none"),
      attribute.cursor(cursor),
      attribute.class("canvas"),
      on_pointer_down(center, UserPressedPointer),
      on_pointer_move(center, UserMovedPointer),
      event.on("pointerup", decode.success(UserReleasedPointer)),
      event.on("pointerleave", decode.success(UserReleasedPointer)),
      event.on("pointercancel", decode.success(UserReleasedPointer)),
      ..bounds
    ]),
  ])
}

fn tool_outline(x: Int, selected: Bool) -> Element(Message) {
  let style = case selected {
    True -> [
      attribute.data("diagram-role", "primary"),
      attribute.fill("currentColor"),
      attribute.fill_opacity("var(--diagram-opacity-highlight, 0.055)"),
    ]
    False -> [attribute.data("diagram-role", "secondary")]
  }

  svg.rect([
    attribute.x(int.to_string(x)),
    attribute.y("177"),
    attribute.width(16),
    attribute.height(16),
    attribute.rx("2"),
    ..style
  ])
}

fn view_button(
  x: Int,
  label: String,
  message: Message,
  children: List(Element(Message)),
) -> Element(Message) {
  svg.g(
    [
      attribute.class("tool"),
      attribute.transform("translate(" <> int.to_string(x) <> " 185)"),
      attribute.role("button"),
      attribute.tabindex(0),
      attribute.aria_label(label),
      event.on_click(message),
    ],
    [
      svg.title([], [html.text(label)]),
      svg.rect([
        attribute.x("-11"),
        attribute.y("-12"),
        attribute.width(22),
        attribute.height(24),
        attribute.fill("transparent"),
        attribute.stroke("none"),
      ]),
      ..children
    ],
  )
}

// ICONS -----------------------------------------------------------------------

fn move_icon() -> Element(Message) {
  svg.path([
    attribute.d(
      "M-5 0H5M0 -5V5M-3 -2L-5 0L-3 2M3 -2L5 0L3 2M-2 -3L0 -5L2 -3M-2 3L0 5L2 3",
    ),
  ])
}

fn pen_icon() -> Element(Message) {
  svg.path([attribute.d("M-4 4L-3 1L2 -4L4 -2L-1 3Z")])
}

fn zoom_out_icon() -> Element(Message) {
  svg.path([attribute.d("M-4 0H4")])
}

fn zoom_in_icon() -> Element(Message) {
  svg.path([attribute.d("M-4 0H4M0 -4V4")])
}

fn color_to_css(color: Color) -> String {
  case color {
    Ink -> "var(--diagram-ink)"
    Blue -> "var(--syntax-variant-text)"
    Red -> "var(--colour-red-500)"
    Teal -> "var(--colour-teal-500)"
  }
}

fn color_icon(color: Color) -> Element(Message) {
  svg.rect([
    attribute.x("-8"),
    attribute.y("-8"),
    attribute.width(16),
    attribute.height(16),
    attribute.rx("2"),
    attribute.fill(color_to_css(color)),
    attribute.stroke("none"),
  ])
}

// EVENT HANDLERS --------------------------------------------------------------

fn on_pointer_down(
  center: Point,
  handle_point: fn(Point) -> message,
) -> Attribute(message) {
  event.on("pointerdown", decode_point(center, handle_point))
}

fn on_pointer_move(
  center: Point,
  handle_point: fn(Point) -> message,
) -> Attribute(message) {
  event.on("pointermove", decode_point(center, handle_point))
}

fn decode_point(
  center: Point,
  handle_point: fn(Point) -> message,
) -> Decoder(message) {
  use x <- decode.field("offsetX", decode.float)
  use y <- decode.field("offsetY", decode.float)
  use width <- decode.subfield(
    ["currentTarget", "ownerSVGElement", "clientWidth"],
    decode.float,
  )
  use view_box_width <- decode.subfield(
    ["currentTarget", "ownerSVGElement", "viewBox", "baseVal", "width"],
    decode.float,
  )
  let scale = view_box_width /. width
  decode.success(
    handle_point(Point(x *. scale -. center.x, y *. scale -. center.y)),
  )
}
