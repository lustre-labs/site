// IMPORTS ---------------------------------------------------------------------

import gleam/dict.{type Dict}
import gleam/option.{type Option, None, Some}
import gleam/time/calendar.{type Date}
import lustre/element.{type Element, element}
import site
import site/data/date
import site/data/post.{type Post}
import site/route.{type Route}

// CONSTANTS -------------------------------------------------------------------

const xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"

// CONSTRUCTORS ----------------------------------------------------------------

pub fn from_posts(posts: Dict(Route, Post)) -> String {
  let sitemap =
    urlset(
      dict.fold(posts, [], fn(urls, _, post) {
        [url(site.resolve(post.path), post.updated), ..urls]
      }),
    )

  xml <> element.to_readable_string(sitemap)
}

// ELEMENTS --------------------------------------------------------------------

fn urlset(children: List(Element(_))) -> Element(_) {
  element.namespaced(
    "http://www.sitemaps.org/schemas/sitemap/0.9",
    "urlset",
    [],
    children,
  )
}

fn url(loc: String, lastmod: Option(Date)) -> Element(_) {
  element("url", [], [
    element("loc", [], [element.text(loc)]),
    case lastmod {
      None -> element.none()
      Some(date) ->
        element("lastmod", [], [
          element.text(date.to_iso8601(date)),
        ])
    },
  ])
}
