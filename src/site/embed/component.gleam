import components/mvu
import gleam/dict.{type Dict}
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import site/ui/attributes
import tom.{type Toml}

pub const script_dir = "/assets/components/"

pub fn scripts(toml: Dict(String, Toml)) -> List(String) {
  [script_dir <> component_name(toml) <> ".js"]
}

fn component_name(toml: Dict(String, Toml)) -> String {
  let assert Ok(name) = tom.get_string(toml, ["name"])
  name
}

pub fn from_embed(
  values: Dict(String, String),
  toml: Dict(String, Toml),
) -> Element(Nil) {
  case component_name(toml) {
    "mvu" -> prerender(values, mvu.prerender)
    name -> panic as { "Unknown component: " <> name }
  }
}

fn prerender(
  values: Dict(String, String),
  render: fn(List(Attribute(msg))) -> Element(msg),
) -> Element(Nil) {
  let attributes = [attribute.class("embed"), ..attributes.from_dict(values)]
  element.map(render(attributes), fn(_) { Nil })
}
