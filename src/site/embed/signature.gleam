import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

pub fn view() -> Element(_) {
  html.div([attribute.class("signature")], [
    html.img([
      attribute.src("/assets/img/signature.png"),
    ]),
  ])
}
