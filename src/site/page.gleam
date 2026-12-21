// IMPORTS ---------------------------------------------------------------------

import gleam/list
import jot
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/html
import lustre/element/svg
import site
import site/data/post.{type Post}
import site/ui/djot
import site/ui/icon

// CONSTANTS -------------------------------------------------------------------

const docs = "https://lustre.hexdocs.pm"

const github = "https://github.com/lustre-labs/lustre"

// VIEW ------------------------------------------------------------------------

pub fn view(head: List(Element(_)), post: Post) -> Element(_) {
  html.html([attribute.lang("en")], [
    html.head([], [
      html.meta([attribute.charset("utf-8")]),
      html.meta([
        attribute.name("viewport"),
        attribute.content("width=device-width, initial-scale=1"),
      ]),

      html.title([], post.title),

      post.meta(post),

      html.link([
        attribute.rel("alternate"),
        attribute.type_("application/rss+xml"),
        attribute.title("The Lustre Labs RSS feed"),
        attribute.href(site.resolve("/rss.xml")),
      ]),

      html.link([
        attribute.rel("preload"),
        attribute.crossorigin("anonymous"),
        attribute.as_("font"),
        attribute.href("/assets/font/AlloVariableFriendly.woff2"),
        attribute.type_("font/woff2"),
      ]),
      html.link([
        attribute.rel("stylesheet"),
        attribute.href("/assets/css/base.css"),
      ]),

      element.fragment(
        list.map(post.scripts, fn(src) {
          html.script(
            [
              attribute.src(src),
              attribute.type_("module"),
              attribute("defer", ""),
            ],
            "",
          )
        }),
      ),

      element.fragment(head),
    ]),

    html.body([], [
      view_content(post.title, post.content),
    ]),
  ])
}

pub fn view_content(title: String, document: jot.Document) -> Element(_) {
  element.fragment([
    view_content_header(),

    html.article([], [
      html.h1([], [html.text(title)]),
      element.fragment(list.map(document.content, djot.block)),
    ]),

    view_content_footer(),
  ])
}

fn view_content_header() -> Element(_) {
  html.header([], [
    html.nav([], [
      html.h2([], [
        html.a([attribute.href("/")], [
          html.text("Lustre"),
        ]),
      ]),

      html.ul([attribute.role("list")], [
        html.li([], [
          html.a([attribute.href(docs)], [
            html.text("Docs"),
            icon.external_link([]),
          ]),
        ]),

        html.li([], [
          html.a([attribute.href(github)], [
            html.text("GitHub"),
            icon.external_link([]),
          ]),
        ]),
      ]),
    ]),
  ])
}

fn view_content_footer() -> Element(_) {
  html.footer([], [
    html.svg([attribute.attribute("viewBox", "0 0 123 11")], [
      svg.defs([], [
        svg.linear_gradient(
          [
            attribute.attribute("id", "footer-joyful-grad"),
            attribute.attribute("x1", "0"),
            attribute.attribute("y1", "0"),
            attribute.attribute("x2", "1"),
            attribute.attribute("y2", "0"),
          ],
          [
            svg.stop([
              attribute.attribute("offset", "0"),
              attribute.attribute("stop-color", "var(--colour-blue-500)"),
            ]),
            svg.stop([
              attribute.attribute("offset", "0.3"),
              attribute.attribute("stop-color", "var(--colour-teal-300)"),
            ]),
            svg.stop([
              attribute.attribute("offset", "0.7"),
              attribute.attribute("stop-color", "var(--colour-red-400)"),
            ]),
            svg.stop([
              attribute.attribute("offset", "1"),
              attribute.attribute("stop-color", "var(--colour-orange-400)"),
            ]),
          ],
        ),
      ]),

      svg.text(
        [
          attribute.attribute("x", "0"),
          attribute.attribute("y", "14"),
          attribute.attribute("fill", "url(#footer-joyful-grad)"),
          attribute.attribute("font-family", "var(--font-display)"),
        ],
        "find frontend joyful",
      ),
    ]),
  ])
}
