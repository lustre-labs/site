// IMPORTS ---------------------------------------------------------------------

import contour
import ernest
import gleam/dict.{type Dict}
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
import lustre/attribute.{type Attribute, attribute}
import lustre/element.{type Element}
import lustre/element/html
import site/embed/actions
import site/embed/diagram
import site/embed/message_grid
import site/embed/nice_quotes
import site/embed/signature
import tom

// VIEW ------------------------------------------------------------------------

pub fn block(element: Container) -> Element(_) {
  case element {
    ThematicBreak -> html.hr([])

    Paragraph(attributes:, content:) ->
      html.p(to_attributes(attributes), list.map(content, inline))

    Heading(attributes:, level:, content:) -> {
      case level {
        1 -> html.h1(to_attributes(attributes), list.map(content, inline))
        2 -> html.h2(to_attributes(attributes), list.map(content, inline))
        3 -> html.h3(to_attributes(attributes), list.map(content, inline))
        4 -> html.h4(to_attributes(attributes), list.map(content, inline))
        5 -> html.h5(to_attributes(attributes), list.map(content, inline))
        6 -> html.h6(to_attributes(attributes), list.map(content, inline))
        _ -> html.div(to_attributes(attributes), list.map(content, inline))
      }
    }

    Codeblock(attributes:, language:, content:) -> {
      html.div([attribute.class("snippet"), ..to_attributes(attributes)], [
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
            html.pre([], [
              element.unsafe_raw_html("", "output", [], content),
            ])

          Some(_) ->
            html.pre([], [
              element.unsafe_raw_html("", "code", [], content),
            ])

          None -> element.unsafe_raw_html("", "pre", [], content)
        },
      ])
    }

    RawBlock(content:) -> element.unsafe_raw_html("", "!--", [], content)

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
      html.blockquote(to_attributes(attributes), list.map(items, block))

    Div(class:, attributes:, items:) -> {
      let attributes = to_attributes(attributes)

      case class, items {
        Some("embed"), [Codeblock(language: Some("toml"), content:, ..)] -> {
          let assert Ok(toml) = tom.parse(content)
          let assert Ok(kind) = tom.get_string(toml, ["kind"])

          let attributes =
            tom.get_table(toml, ["attributes"])
            |> result.map(
              dict.fold(_, attributes, fn(acc, key, value) {
                let assert Ok(value) = tom.as_string(value)
                [attribute(key, value), ..acc]
              }),
            )
            |> result.unwrap(attributes)

          let config =
            tom.get_table(toml, ["config"])
            |> result.unwrap(dict.new())

          case kind {
            "diagram" -> diagram.from_embed(attributes, config)
            "actions" -> actions.from_embed(attributes, config)
            "message-grid" -> message_grid.from_embed(attributes, config)
            "nice-quotes" -> nice_quotes.from_embed(attributes, config)
            "signature" -> signature.view()

            _ -> html.div(attributes, list.map(items, block))
          }
        }

        _, _ -> html.div(attributes, list.map(items, block))
      }
    }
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
        [attribute.href(href), ..to_attributes(attributes)],
        list.map(content, inline),
      )

    Image(attributes: _, content: _, destination: Reference(_)) -> html.text("")

    Image(attributes:, content: _, destination: Url(src)) ->
      html.img([attribute.src(src), ..to_attributes(attributes)])

    Span(attributes:, content:) ->
      html.span(to_attributes(attributes), list.map(content, inline))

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

// UTILS -----------------------------------------------------------------------

fn to_attributes(attributes: Dict(String, String)) -> List(Attribute(_)) {
  dict.fold(attributes, [], fn(attributes, name, value) {
    [attribute(name, value), ..attributes]
  })
}
