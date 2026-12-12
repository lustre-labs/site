import filepath

pub const origin = "lustre.build"

pub fn resolve(path: String) -> String {
  let path = case path {
    "/index" | "index" -> "/"
    other -> other
  }

  "https://" <> filepath.join(origin, path)
}
