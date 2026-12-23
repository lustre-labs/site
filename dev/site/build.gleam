// IMPORTS ---------------------------------------------------------------------

import filepath
import gleam/bool
import gleam/dict.{type Dict}
import gleam/io
import gleam/list
import lustre/element
import simplifile.{type FileError}
import site
import site/data/post.{type Post}
import site/meta/favicon
import site/meta/og_image
import site/meta/rss
import site/meta/sitemap
import site/page
import site/route.{type Route}

// MAIN ------------------------------------------------------------------------

pub fn main() -> Nil {
  let posts = collect_content()
  let routes = posts |> dict.keys

  let assert Ok(assets) = simplifile.get_files("assets")
  let assert Ok(_) = simplifile.delete_all(["dist"])
  let assert Ok(_) = simplifile.create_directory("dist")
  let assert Ok(_) = simplifile.write(site.origin <> "\n", to: "dist/CNAME")
  let assert Ok(_) = simplifile.write("", to: "dist/.nojekyll")
  let assert Ok(_) = favicon.generate()

  list.each(routes, build_route(_, posts))
  list.each(assets, copy_asset)

  let assert Ok(_) =
    rss.from_posts(posts)
    |> simplifile.write(to: "dist/rss.xml")

  let assert Ok(_) =
    sitemap.from_posts(posts)
    |> simplifile.write(to: "dist/sitemap.xml")

  io.println("Built site in dist/")
}

fn build_route(
  route: Route,
  posts: Dict(Route, Post),
) -> Result(Nil, FileError) {
  let assert Ok(post) = dict.get(posts, route)
  use <- bool.guard(!post.published, Ok(Nil))
  let html = page.view([], post)
  let path = filepath.join("dist", route.filename(route))

  let assert Ok(_) =
    path
    |> filepath.directory_name
    |> simplifile.create_directory_all

  let assert Ok(_) =
    simplifile.write(path <> ".html", element.to_document_string(html))

  let assert Ok(_) = og_image.generate(route, post.title)

  Ok(Nil)
}

fn copy_asset(asset: String) -> Result(Nil, FileError) {
  let path = filepath.join("dist", asset)

  let assert Ok(_) =
    simplifile.create_directory_all(filepath.directory_name(path))
  let assert Ok(_) = simplifile.copy_file(asset, path)
}

// UTILS -----------------------------------------------------------------------

pub fn collect_content() -> Dict(Route, Post) {
  let assert Ok(files) = simplifile.get_files("content")
  use content, path <- list.fold(files, dict.new())
  let assert "content/" <> name = filepath.strip_extension(path)
  let assert Ok(route) = route.parse(name)
  let assert Ok(input) = simplifile.read(path)
  let assert Ok(post) = post.parse(route, input)

  dict.insert(content, route, post)
}
