pub const origin = "lustre.build"

/// Resolve a path to its full URL. This is useful for generating the sitemap and
/// RSS feeds.
/// 
pub fn resolve(path: String) -> String {
  let path = case path {
    "" | "/" | "/index" | "index" -> "/"
    "/" <> _ -> path
    other -> "/" <> other
  }

  "https://" <> origin <> path
}
