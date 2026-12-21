// IMPORTS ---------------------------------------------------------------------

import gleam/bool
import gleam/dict.{type Dict}
import gleam/option.{type Option, None, Some}
import gleam/time/calendar.{type Date}
import lustre/element.{type Element}
import site
import site/data/date
import site/data/post.{type Post}
import site/route.{type Route}

// CONSTANTS -------------------------------------------------------------------

const xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"

const namespace = "http://www.sitemaps.org/schemas/sitemap/0.9"

// CONSTRUCTORS ----------------------------------------------------------------

pub fn from_posts(posts: Dict(Route, Post)) -> String {
  let sitemap =
    sitemap_urlset({
      use urls, route, post <- dict.fold(posts, [])
      use <- bool.guard(!post.published, urls)
      let url = route |> route.path |> site.resolve

      [sitemap_url(url, post.updated), ..urls]
    })

  xml <> element.to_string(sitemap)
}

// ELEMENTS --------------------------------------------------------------------

fn sitemap_urlset(children: List(Element(_))) -> Element(_) {
  element.namespaced(namespace, "urlset", [], children)
}

fn sitemap_url(loc: String, lastmod: Option(Date)) -> Element(_) {
  element.namespaced(namespace, "url", [], [
    element.namespaced(namespace, "loc", [], [element.text(loc)]),
    case lastmod {
      None -> element.none()
      Some(date) ->
        element.namespaced(namespace, "lastmod", [], [
          element.text(date.to_iso8601(date)),
        ])
    },
  ])
}
