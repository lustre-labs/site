// IMPORTS ---------------------------------------------------------------------

import gleam/list
import jot
import lustre/attribute.{attribute}
import lustre/element.{type Element}
import lustre/element/html
import site
import site/data/post.{type Post}
import site/ui/djot
import site/ui/icon

// CONSTANTS -------------------------------------------------------------------

const docs = "https://lustre.hexdocs.pm"

const github = "https://github.com/lustre-labs/lustre"

const discord = "https://discord.gg/Fm8Pwmy"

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
        attribute.rel("icon"),
        attribute.type_("image/svg+xml"),
        attribute.href("/favicon.svg"),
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

    html.main([], [
      html.article([], [
        html.h1([], [html.text(title)]),
        element.fragment(list.map(document.content, djot.block)),
      ]),
    ]),

    view_content_footer(),
  ])
}

fn view_content_header() -> Element(_) {
  html.header([], [
    html.nav([attribute.aria_label("Primary")], [
      html.a([attribute.class("brand"), attribute.href("/")], [
        html.text("Lustre"),
      ]),

      html.ul([attribute.role("list")], [
        html.li([], [
          html.a([attribute.href(docs)], [
            html.text("Docs"),
            icon.external_link([attribute.aria_hidden(True)]),
          ]),
        ]),

        html.li([], [
          html.a([attribute.href(github)], [
            html.text("GitHub"),
            icon.external_link([attribute.aria_hidden(True)]),
          ]),
        ]),
      ]),
    ]),
  ])
}

fn view_content_footer() -> Element(_) {
  html.footer([], [
    html.div([attribute.class("inner")], [
      html.div([attribute.class("row")], [
        html.p([attribute.class("byline")], [
          html.text("Lustre Labs"),
        ]),

        html.ul([attribute.class("links"), attribute.role("list")], [
          view_content_footer_link("Docs", docs),
          view_content_footer_link("Quickstart", {
            "https://lustre.hexdocs.pm/guide/01-quickstart.html"
          }),
          view_content_footer_link("GitHub", github),
          view_content_footer_link("Discord", discord),
          view_content_footer_link("RSS", site.resolve("/rss.xml")),
        ]),
      ]),

      view_content_footer_slogan(),
    ]),
  ])
}

fn view_content_footer_link(label: String, href: String) -> Element(_) {
  html.li([], [html.a([attribute.href(href)], [html.text(label)])])
}

fn view_content_footer_slogan() -> Element(_) {
  html.div([attribute.class("slogan")], [
    html.img([
      attribute.src("/assets/img/footer.png"),
    ]),
  ])
}
