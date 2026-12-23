// IMPORTS ---------------------------------------------------------------------

import frontmatter
import gleam/dynamic/decode
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/regexp
import gleam/result
import gleam/string
import gleam/time/calendar.{type Date}
import jot.{type Document}
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/html
import site
import site/data/date
import site/route.{type Route}
import tom

// TYPES -----------------------------------------------------------------------

pub type Post {
  Post(
    route: Route,
    title: String,
    description: String,
    published: Bool,
    created: Date,
    updated: Option(Date),
    scripts: List(String),
    content: Document,
  )
}

// CONSTRUCTORS ----------------------------------------------------------------

pub fn parse(route: Route, input: String) -> Result(Post, Nil) {
  let djot = frontmatter.extract(input)
  use frontmatter <- result.try(
    djot.frontmatter
    |> option.to_result(tom.Unexpected("", ""))
    |> result.try(tom.parse_to_dynamic)
    |> result.replace_error(Nil),
  )
  case decode.run(frontmatter, post_decoder(route, jot.parse(djot.content))) {
    Ok(post) -> Ok(post)
    Error(_) -> Error(Nil)
  }
}

fn post_decoder(route: Route, content: jot.Document) -> decode.Decoder(Post) {
  let assert Ok(re) = regexp.from_string("\n +")

  use title <- decode.field("title", decode.string)
  use description <- decode.field("description", decode.string)
  use published <- decode.optional_field("published", False, decode.bool)
  use created <- decode.field("created", date.decoder())
  use updated <- decode.optional_field("updated", None, {
    decode.map(date.decoder(), Some)
  })

  use scripts <- decode.optional_field(
    "scripts",
    [],
    decode.list(decode.string),
  )

  decode.success(Post(
    route:,
    title:,
    description: regexp.replace(re, in: description, with: " "),
    created:,
    updated:,
    published:,
    content:,
    scripts:,
  ))
}

// QUERIES ---------------------------------------------------------------------

pub fn meta(post: Post) -> Element(_) {
  let url =
    post.route
    |> route.path
    |> site.resolve

  let is_post = case post.route {
    route.Post(..) -> True
    _ -> False
  }

  let image =
    post.route
    |> route.filename
    |> string.append(".png")
    |> site.resolve

  let properties = [
    #("og:type", case is_post {
      True -> "article"
      False -> "website"
    }),
    #("og:site_name", "Lustre"),
    #("og:url", url),
    #("og:title", post.title),
    #("og:description", post.description),
    #("og:image", image),
    #("og:image:alt", post.title),
    #("og:image:width", "1200"),
    #("og:image:height", "630"),

    #("twitter:card", "summary_large_image"),
    #("twitter:title", post.title),
    #("twitter:description", post.description),
    #("twitter:image", image),
    #("twitter:image:alt", post.title),
    ..case post.route {
      route.Post(_) -> [
        #("article:published_time", date.to_iso8601(post.created)),
        #("article:modified_time", case post.updated {
          Some(date) -> date.to_iso8601(date)
          None -> date.to_iso8601(post.created)
        }),
        #("article:author", "Hayleigh Thompson"),
        #("article:section", "Blog"),
        #("article:tag", "gleam"),
      ]
      _ -> []
    }
  ]

  element.fragment([
    html.meta([
      attribute.name("description"),
      attribute.content(post.description),
    ]),
    html.link([
      attribute.rel("canonical"),
      attribute.href(url),
    ]),
    element.fragment(
      list.map(properties, fn(entry) {
        html.meta([
          attribute("property", entry.0),
          attribute("content", entry.1),
        ])
      }),
    ),
  ])
}
