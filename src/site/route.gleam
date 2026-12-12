// IMPORTS ---------------------------------------------------------------------

import filepath
import gleam/bool
import gleam/string
import justin

// TYPES -----------------------------------------------------------------------

pub type Route {
  Index
  Post(slug: String)
  Guide(slug: String)
}

// CONSTRUCTORS ----------------------------------------------------------------

pub fn parse(path: String) -> Result(Route, Nil) {
  use <- bool.guard(string.contains(path, "#"), Error(Nil))
  let segments = case path {
    "/" <> rest -> filepath.split(rest)
    _ -> filepath.split(path)
  }

  case segments {
    [] | ["index"] -> Ok(Index)
    ["blog", ..slug] -> Ok(Post(slug: string.join(slug, "/")))
    ["guide", ..slug] -> Ok(Guide(slug: string.join(slug, "/")))
    _ -> Error(Nil)
  }
}

// CONVERSIONS -----------------------------------------------------------------

pub fn filename(route: Route) -> String {
  case route {
    Index -> "index"
    Post(slug:) -> "blog/" <> justin.kebab_case(slug)
    Guide(slug:) -> "guide/" <> justin.kebab_case(slug)
  }
}
