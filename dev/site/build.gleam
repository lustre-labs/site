// IMPORTS ---------------------------------------------------------------------

import child_process.{Output}
import filepath
import gleam/bool
import gleam/dict.{type Dict}
import gleam/io
import gleam/list
import gleam/result
import lustre/element
import simplifile.{type FileError}
import site
import site/data/post.{type Post}
import site/embed/component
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

  let assert Ok(_) = bundle_components()
  let assert Ok(_) = list.try_each(routes, build_route(_, posts))
  let assert Ok(_) = list.try_each(assets, copy_asset)

  let assert Ok(_) =
    rss.from_posts(posts)
    |> simplifile.write(to: "dist/rss.xml")

  let assert Ok(_) =
    sitemap.from_posts(posts)
    |> simplifile.write(to: "dist/sitemap.xml")

  io.println("Built site in dist/")
}

pub fn compile_site() -> Result(Nil, Nil) {
  run_in_directory("gleam", with: ["build"], in: ".")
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

// COMPONENTS ------------------------------------------------------------------

pub const component_dev_dir = "components/build/dev/javascript"

pub fn compile_components() -> Result(List(String), Nil) {
  use _ <- result.try(run_in_directory(
    run: "gleam",
    with: ["build", "--target", "javascript"],
    in: "components",
  ))

  let assert Ok(files) = simplifile.read_directory("components/src/components")

  let names =
    list.filter_map(files, fn(file) {
      case filepath.extension(file) {
        Ok("gleam") -> Ok(filepath.strip_extension(file))
        _ -> Error(Nil)
      }
    })

  let assert Ok(_) =
    list.try_each(names, fn(name) {
      let source_file = "./components/components/" <> name <> ".mjs"
      let entry_source_code =
        "import { register } from '" <> source_file <> "';\nregister();"

      simplifile.write(component_entry_path(name), entry_source_code)
    })

  Ok(list.map(names, component_entry_path))
}

fn bundle_components() -> Result(Nil, Nil) {
  use entries <- result.try(compile_components())

  use <- bool.guard(when: entries == [], return: Ok(Nil))

  run_in_directory("esbuild", in: ".", with: [
    "--bundle",
    "--minify",
    "--splitting",
    "--format=esm",
    "--outdir=" <> filepath.join("dist", component.script_dir),
    ..entries
  ])
}

fn component_entry_path(name: String) -> String {
  filepath.join(component_dev_dir, name <> ".js")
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

fn run_in_directory(
  run command: String,
  with args: List(String),
  in cwd: String,
) -> Result(Nil, Nil) {
  let result = case child_process.exec(command, args, cwd) {
    Ok(Output(status_code: 0, ..)) -> Ok(Nil)
    Ok(Output(output:, ..)) -> Error(output)
    Error(error) -> Error(child_process.describe_start_error(error))
  }

  use error <- result.try_recover(result)
  io.println_error(error)
  Error(Nil)
}
