// IMPORTS ---------------------------------------------------------------------

import envoy
import gleam/bool
import gleam/dict.{type Dict}
import gleam/dynamic/decode.{type Decoder}
import gleam/http.{Post}
import gleam/http/request
import gleam/httpc
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import lustre/attribute.{type Attribute}
import lustre/element.{type Element}
import lustre/element/html
import site/ui/attributes
import tom.{type Toml}

// CONSTANTS -------------------------------------------------------------------

const token_env = "GH_SPONSOR_TOKEN"

const graphql_endpoint = "https://api.github.com/graphql"

const page_size = 100

const sponsors_query =
  "
  query Sponsors($first: Int!, $after: String) {
    viewer {
      sponsors(first: $first, after: $after) {
        pageInfo {
          hasNextPage
          endCursor
        }
        nodes {
          ... on User {
            login
            name
            url
            avatarUrl
          }
          ... on Organization {
            login
            name
            url
            avatarUrl
          }
        }
      }
    }
  }
"

// TYPES -----------------------------------------------------------------------

pub type Sponsor {
  Sponsor(name: String, avatar: String, url: String)
}

type SponsorsPage {
  SponsorsPage(
    sponsors: List(Sponsor),
    has_next_page: Bool,
    end_cursor: Option(String),
  )
}

// ELEMENTS --------------------------------------------------------------------

/// Render a list of sponsors as a grid of linked GitHub avatars.
///
/// Every avatar links to the sponsor's GitHub profile. The sponsor's name is
/// used as the link's accessible label and tooltip, while the avatar itself is
/// decorative so screen readers don't announce the name twice.
pub fn view(
  attributes: List(Attribute(_)),
  sponsors: List(Sponsor),
) -> Element(_) {
  html.ul(
    [attribute.role("list"), attribute.class("sponsors embed"), ..attributes],
    list.map(sponsors, view_sponsor),
  )
}

fn view_sponsor(sponsor: Sponsor) -> Element(_) {
  html.li([attribute.class("sponsor")], [
    html.a(
      [
        attribute.href(sponsor.url),
        attribute.title(sponsor.name),
        attribute.aria_label(sponsor.name <> " on GitHub"),
      ],
      [
        html.img([
          attribute.class("sponsor-avatar"),
          attribute.src(sponsor.avatar),
          attribute.alt(""),
          attribute.width(64),
          attribute.height(64),
          attribute.attribute("loading", "lazy"),
          attribute.attribute("decoding", "async"),
        ]),
      ],
    ),
  ])
}

// EMBEDS ----------------------------------------------------------------------

pub fn from_embed(
  values: Dict(String, String),
  config: Dict(String, Toml),
) -> Element(a) {
  let count = tom.get_int(config, ["count"]) |> result.unwrap(page_size)

  case fetch_current_sponsors(count) {
    Ok([_, ..] as sponsors) -> view(attributes.from_dict(values), sponsors)
    Ok([]) | Error(_) -> element.none()
  }
}

// QUERIES ---------------------------------------------------------------------

fn fetch_current_sponsors(count: Int) -> Result(List(Sponsor), Nil) {
  use token <- result.try(envoy.get(token_env))
  let token = string.trim(token)

  use <- bool.guard(token == "", Error(Nil))
  use <- bool.guard(count <= 0, Ok([]))

  fetch_sponsors(token, count, None, [])
}

fn fetch_sponsors(
  token: String,
  count: Int,
  cursor: Option(String),
  collected: List(Sponsor),
) -> Result(List(Sponsor), Nil) {
  let remaining = count - list.length(collected)
  use <- bool.guard(remaining <= 0, Ok(list.take(collected, count)))

  use page <- result.try(fetch_sponsors_page(
    token,
    int.min(remaining, page_size),
    cursor,
  ))

  let collected = list.append(collected, page.sponsors)
  let has_more = page.has_next_page && list.length(collected) < count

  case has_more, page.end_cursor {
    True, Some(cursor) -> fetch_sponsors(token, count, Some(cursor), collected)
    _, _ -> Ok(list.take(collected, count))
  }
}

fn fetch_sponsors_page(
  token: String,
  first: Int,
  cursor: Option(String),
) -> Result(SponsorsPage, Nil) {
  use request <- result.try(request.to(graphql_endpoint))

  let variables = [
    #("first", json.int(first)),
    #("after", json.nullable(cursor, json.string)),
  ]

  let body =
    json.object([
      #("query", json.string(sponsors_query)),
      #("variables", json.object(variables)),
    ])
    |> json.to_string

  let request =
    request
    |> request.set_method(Post)
    |> request.set_header("content-type", "application/json")
    |> request.set_header("accept", "application/json")
    |> request.set_header("authorization", "Bearer " <> token)
    |> request.set_header("user-agent", "lustre.build")
    |> request.set_body(body)

  use response <- result.try(httpc.send(request) |> result.replace_error(Nil))
  use <- bool.guard(response.status != 200, Error(Nil))

  response.body
  |> json.parse(sponsors_page_decoder())
  |> result.replace_error(Nil)
}

fn sponsors_page_decoder() -> Decoder(SponsorsPage) {
  use nodes <- decode.then(decode.at(
    ["data", "viewer", "sponsors", "nodes"],
    decode.list(decode.dynamic),
  ))
  use has_next_page <- decode.then(decode.at(
    ["data", "viewer", "sponsors", "pageInfo", "hasNextPage"],
    decode.bool,
  ))
  use end_cursor <- decode.then(decode.at(
    ["data", "viewer", "sponsors", "pageInfo", "endCursor"],
    decode.optional(decode.string),
  ))

  let sponsors =
    list.filter_map(nodes, fn(node) {
      case decode.run(node, sponsor_decoder()) {
        Ok(sponsor) -> Ok(sponsor)
        Error(_) -> Error(Nil)
      }
    })

  decode.success(SponsorsPage(sponsors:, has_next_page:, end_cursor:))
}

fn sponsor_decoder() -> Decoder(Sponsor) {
  use login <- decode.field("login", decode.string)
  use name <- decode.optional_field(
    "name",
    None,
    decode.optional(decode.string),
  )
  use avatar <- decode.field("avatarUrl", decode.string)
  use url <- decode.field("url", decode.string)

  let name = case name {
    Some(name) -> string.trim(name)
    None -> ""
  }
  let name = case string.is_empty(name) {
    True -> login
    False -> name
  }

  decode.success(Sponsor(name:, avatar:, url:))
}
