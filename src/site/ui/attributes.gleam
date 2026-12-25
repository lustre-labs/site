import gleam/dict.{type Dict}
import lustre/attribute.{type Attribute}

pub fn from_dict(attributes: Dict(String, String)) -> List(Attribute(_)) {
  dict.fold(attributes, [], fn(attributes, name, value) {
    [attribute.attribute(name, value), ..attributes]
  })
}
