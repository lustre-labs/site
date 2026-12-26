// IMPORTS ---------------------------------------------------------------------

import contour
import ernest
import gleam/dict
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import jot.{
  type Container, type Inline, BlockQuote, BulletList, Code, Codeblock, Delete,
  Div, Emphasis, Footnote, Heading, Image, Insert, Linebreak, Link, Mark,
  MathDisplay, MathInline, NonBreakingSpace, OrderedList, Paragraph, RawBlock,
  Reference, Span, Strong, Subscript, Superscript, Symbol, Text, ThematicBreak,
  Url,
}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import site/embed/actions
import site/embed/component
import site/embed/message_grid
import site/embed/nice_quotes
import site/embed/signature
import site/embed/sponsors
import site/ui/attributes
import tom

// VIEW ------------------------------------------------------------------------

pub fn scripts(blocks: List(Container)) -> List(String) {
  list.unique(list.flat_map(blocks, block_scripts))
}

fn block_scripts(block: Container) -> List(String) {
  case block {
    RawBlock(format: "embed", content:) -> {
      let assert Ok(toml) = tom.parse(content)
      case tom.get_string(toml, ["kind"]) {
        Ok("component") -> component.scripts(toml)
        _ -> []
      }
    }
    BulletList(items:, ..) | OrderedList(items:, ..) ->
      list.flat_map(items, scripts)
    BlockQuote(items:, ..) | Div(items:, ..) -> scripts(items)
    _ -> []
  }
}

pub fn block(element: Container) -> Element(Nil) {
  case element {
    ThematicBreak -> html.hr([])

    Paragraph(attributes:, content:) ->
      html.p(attributes.from_dict(attributes), list.map(content, inline))

    Heading(attributes:, level:, content:) -> {
      let attributes = attributes.from_dict(attributes)
      let children = list.map(content, inline)
      case level {
        1 -> html.h1(attributes, children)
        2 -> html.h2(attributes, children)
        3 -> html.h3(attributes, children)
        4 -> html.h4(attributes, children)
        5 -> html.h5(attributes, children)
        6 -> html.h6(attributes, children)
        _ -> html.div(attributes, children)
      }
    }

    Codeblock(attributes:, language:, content:) -> {
      html.div(
        [attribute.class("snippet"), ..attributes.from_dict(attributes)],
        [code_block(language, content)],
      )
    }

    RawBlock(format: "embed", content:) -> embed(content)

    RawBlock(format: _, content:) ->
      element.unsafe_raw_html("", "!--", [], content)

    BulletList(items:, ..) ->
      html.ul([], {
        list.map(items, fn(item) {
          case item {
            [Paragraph(content:, ..)] -> html.li([], list.map(content, inline))
            _ -> html.li([], list.map(item, block))
          }
        })
      })

    OrderedList(items:, ..) ->
      html.ol([], {
        list.map(items, fn(item) {
          case item {
            [Paragraph(content:, ..)] -> html.li([], list.map(content, inline))
            _ -> html.li([], list.map(item, block))
          }
        })
      })

    BlockQuote(attributes:, items:) ->
      html.blockquote(attributes.from_dict(attributes), list.map(items, block))

    Div(class: _, attributes:, items:) ->
      html.div(attributes.from_dict(attributes), list.map(items, block))
  }
}

fn code_block(language: option.Option(String), content: String) -> Element(_) {
  case language {
    Some("gleam") ->
      html.pre([attribute.data("lang", "gleam")], [
        element.unsafe_raw_html("", "code", [], contour.to_html(content)),
      ])

    Some("gleam-error") ->
      html.pre([attribute.data("lang", "gleam")], [
        element.unsafe_raw_html("", "output", [], {
          // TODO: ernest can't handle multiple error messages in a single
          // input so we do this little hack to split it into separate parts.
          string.split(content, "\n---\n")
          |> list.map(fn(part) {
            case ernest.parse(part) {
              Ok(error) -> ernest.to_html(error)
              Error(_) -> content
            }
          })
          |> string.join("\n\n")
        }),
      ])

    Some("terminal") | Some("discord") ->
      html.pre([], [element.unsafe_raw_html("", "output", [], content)])

    Some(_) -> html.pre([], [element.unsafe_raw_html("", "code", [], content)])

    None -> element.unsafe_raw_html("", "pre", [], content)
  }
}

fn embed(content: String) -> Element(_) {
  let assert Ok(toml) = tom.parse(content)
  let assert Ok(kind) = tom.get_string(toml, ["kind"])

  let values =
    tom.get_table(toml, ["attributes"])
    |> result.unwrap(dict.new())
    |> dict.map_values(fn(_, value) {
      let assert Ok(value) = tom.as_string(value)
      value
    })

  let config =
    tom.get_table(toml, ["config"])
    |> result.unwrap(dict.new())

  case kind {
    "component" -> component.from_embed(values, toml)
    "actions" -> actions.from_embed(values, config)
    "message-grid" -> message_grid.from_embed(values, config)
    "nice-quotes" -> nice_quotes.from_embed(values, config)
    "signature" -> signature.view()
    "sponsors" -> sponsors.from_embed(values, config)
    _ -> element.none()
  }
}

pub fn inline(element: Inline) -> Element(_) {
  case element {
    Linebreak -> html.br([])

    NonBreakingSpace -> html.text(" ")

    Text(string) -> html.text(string)

    Link(attributes: _, content: _, destination: Reference(_)) -> html.text("")

    Link(attributes:, content:, destination: Url(href)) ->
      html.a(
        [attribute.href(href), ..attributes.from_dict(attributes)],
        list.map(content, inline),
      )

    Image(attributes: _, content: _, destination: Reference(_)) -> html.text("")

    Image(attributes:, content: _, destination: Url(src)) ->
      html.img([attribute.src(src), ..attributes.from_dict(attributes)])

    Span(attributes:, content:) ->
      html.span(attributes.from_dict(attributes), list.map(content, inline))

    Emphasis(content:) -> html.em([], list.map(content, inline))

    Strong(content:) -> html.strong([], list.map(content, inline))

    Delete(content:) -> html.del([], list.map(content, inline))

    Insert(content:) -> html.ins([], list.map(content, inline))

    Mark(content:) -> html.mark([], list.map(content, inline))

    Footnote(..) -> element.text("")

    Code(content:) -> html.code([], [html.text(content)])

    MathInline(..) | MathDisplay(..) -> html.text("")

    Superscript(content:) -> html.sup([], list.map(content, inline))

    Subscript(content:) -> html.sub([], list.map(content, inline))

    Symbol(content:) -> html.text(content)
  }
}
