// IMPORTS ---------------------------------------------------------------------

import gleam/dict.{type Dict}
import lustre/attribute.{attribute}
import lustre/element.{type Element, element}
import site
import site/data/date
import site/data/post.{type Post}
import site/route.{type Route}

// CONSTANTS -------------------------------------------------------------------

const xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"

// CONSTRUCTORS ----------------------------------------------------------------

pub fn from_posts(posts: Dict(Route, Post)) -> String {
  let rss =
    rss(
      "Lustre Labs",
      "This blog is the source for updates and announcements about Lustre, new
      guides, and other content related to frontend development in Gleam.",
      dict.fold(posts, [], fn(items, route, post) {
        case route, post.published {
          route.Post(_), True -> [item(post), ..items]
          _, _ -> items
        }
      }),
    )

  xml <> element.to_string(rss)
}

// ELEMENTS --------------------------------------------------------------------

fn rss(
  title: String,
  description: String,
  children: List(Element(_)),
) -> Element(_) {
  element("rss", [attribute("version", "2.0")], [
    element("channel", [], [
      element("title", [], [element.text(title)]),
      element.advanced(
        "",
        "link",
        [],
        [element.text(site.resolve("/"))],
        False,
        False,
      ),
      element.namespaced(
        "http://www.w3.org/2005/Atom",
        "link",
        [attribute.rel("self"), attribute.href(site.resolve("/rss.xml"))],
        [],
      ),
      element("description", [], [element.text(description)]),
      element.fragment(children),
    ]),
  ])
}

fn item(post: Post) -> Element(_) {
  let url = post.route |> route.path |> site.resolve

  element("item", [], [
    element("guid", [], [element.text(url)]),
    element("title", [], [element.text(post.title)]),
    element("description", [], [element.text(post.description)]),
    element.advanced("", "link", [], [element.text(url)], False, False),
    element("pubDate", [], [element.text(date.to_rfc822(post.created))]),
  ])
}
