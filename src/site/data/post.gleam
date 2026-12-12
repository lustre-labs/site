// IMPORTS ---------------------------------------------------------------------

import filepath
import frontmatter
import gleam/dynamic/decode
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/time/calendar.{type Date}
import jot.{type Document}
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/html
import site/data/date
import tom

// TYPES -----------------------------------------------------------------------

pub type Post {
  Post(
    path: String,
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

pub fn parse(path: String, input: String) -> Result(Post, Nil) {
  let djot = frontmatter.extract(input)
  use frontmatter <- result.try(
    djot.frontmatter
    |> option.to_result(tom.Unexpected("", ""))
    |> result.try(tom.parse_to_dynamic)
    |> result.replace_error(Nil),
  )
  case decode.run(frontmatter, post_decoder(path, jot.parse(djot.content))) {
    Ok(post) -> Ok(post)
    Error(_) -> Error(Nil)
  }
}

fn post_decoder(path: String, content: jot.Document) -> decode.Decoder(Post) {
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
    path:,
    title:,
    description:,
    created:,
    updated:,
    published:,
    content:,
    scripts:,
  ))
}

// QUERIES ---------------------------------------------------------------------

pub fn meta(post: Post) -> Element(_) {
  let url = "https://" <> filepath.join("lustre.build", post.path)
  let properties = [
    #("og:type", "article"),
    #("og:site_name", "Lustre"),
    #("og:url", url),
    #("og:title", post.title),
    #("og:description", post.description),
    #("og:image", url <> ".png"),
    #("og:image:width", "1200"),
    #("og:image:height", "630"),

    #("article:published_time", date.to_iso8601(post.created)),
    #("article:modified_time", case post.updated {
      Some(date) -> date.to_iso8601(date)
      None -> date.to_iso8601(post.created)
    }),
    #("article:author", "Hayleigh Thompson"),
    #("article:section", "Blog"),
    #("article:tag", "gleam"),
  ]

  element.fragment(
    list.map(properties, fn(entry) {
      html.meta([
        attribute("property", entry.0),
        attribute("content", entry.1),
      ])
    }),
  )
}
