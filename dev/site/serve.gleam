// IMPORTS ---------------------------------------------------------------------

import booklet.{type Booklet}
import ewe.{type Body, type Connection, type SocketAddress, type SseEvent, Bytes}
import filepath
import gleam/bool
import gleam/bytes_tree
import gleam/dict.{type Dict}
import gleam/erlang/process.{type Name}
import gleam/function
import gleam/http/request.{type Request, Request}
import gleam/http/response.{type Response}
import gleam/io
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/otp/static_supervisor
import gleam/otp/supervision.{type ChildSpecification}
import gleam/result
import group_registry.{type Message}
import lustre/element
import lustre/element/html
import marceau
import polly.{type Watcher}
import simplifile
import site/build
import site/data/post.{type Post}
import site/page
import site/route.{type Route}

// MAIN ------------------------------------------------------------------------

pub fn main() -> Nil {
  let assert Ok(_) = build.compile_components()
  let registry = process.new_name("registry")
  let content = booklet.new(build.collect_content())

  let assert Ok(_) =
    static_supervisor.new(static_supervisor.OneForOne)
    |> static_supervisor.add(group_registry.supervised(registry))
    |> static_supervisor.add(watch_assets(registry))
    |> static_supervisor.add(watch_content(registry, content))
    |> static_supervisor.add(watch_source(registry))
    |> static_supervisor.add(serve_site(registry, content))
    |> static_supervisor.start

  process.sleep_forever()
}

// FILE WATCHERS ---------------------------------------------------------------

type Change {
  AssetChanged(String)
  ContentChanged(Route)
  SourceChanged
  ComponentsChanged
}

fn broadcast(registry: Name(Message(Change)), change: Change) -> Nil {
  let registry = group_registry.get_registry(registry)
  let subscribers = group_registry.members(registry, "changes")
  use subscriber <- list.each(subscribers)
  process.send(subscriber, change)
}

fn watch_assets(
  registry: Name(Message(Change)),
) -> ChildSpecification(Watcher) {
  polly.new()
  |> polly.interval(100)
  |> polly.add_dir("assets")
  |> polly.add_callback(fn(event) {
    broadcast(registry, AssetChanged(event.path))
  })
  |> polly.supervised
}

fn watch_content(
  registry: Name(Message(Change)),
  content: Booklet(Dict(Route, Post)),
) -> ChildSpecification(Watcher) {
  polly.new()
  |> polly.interval(100)
  |> polly.add_dir("content")
  |> polly.add_callback(fn(event) {
    let assert "content/" <> path = filepath.strip_extension(event.path)
    let assert Ok(route) = route.parse(path)

    booklet.update(content, case simplifile.read(event.path) {
      Ok(source) ->
        case post.parse(route, source) {
          Ok(post) -> dict.insert(_, route, post)
          Error(_) -> function.identity
        }
      Error(_) -> dict.delete(_, route)
    })

    broadcast(registry, ContentChanged(route))
  })
  |> polly.supervised
}

fn watch_source(
  registry: Name(Message(Change)),
) -> ChildSpecification(Watcher) {
  polly.new()
  |> polly.interval(100)
  |> polly.add_dir("src")
  |> polly.add_dir("components/src")
  |> polly.add_callback(fn(event) {
    let change = case event.path {
      "components/src/" <> _ -> ComponentsChanged
      _ -> SourceChanged
    }

    case rebuild(change) {
      Ok(Nil) -> broadcast(registry, change)
      Error(Nil) -> Nil
    }
  })
  |> polly.supervised
}

fn rebuild(change: Change) -> Result(Nil, Nil) {
  use _ <- result.try(build.compile_site())
  use _ <- result.try(case change {
    ComponentsChanged -> build.compile_components()
    _ -> Ok([])
  })
  reload()
}

fn reload() -> Result(Nil, Nil) {
  use error <- result.try_recover(reload_modified_modules())
  io.println_error(error)
  Error(Nil)
}

@external(erlang, "serve_ffi", "reload_modified_modules")
fn reload_modified_modules() -> Result(Nil, String)

// WEB SERVER ------------------------------------------------------------------

fn serve_site(
  registry: Name(Message(Change)),
  content: Booklet(Dict(Route, Post)),
) -> ChildSpecification(SocketAddress) {
  let server = {
    use request <- ewe.new
    use <- serve_assets(request)
    use <- serve_pages(request, content)
    use <- serve_sse(request, registry, content)

    response.set_body(response.new(404), {
      Bytes(bytes_tree.from_string("not found"))
    })
  }

  server
  |> ewe.listening(1234)
  |> ewe.supervised
}

fn serve_assets(
  request: Request(Connection),
  next: fn() -> Response(Body),
) -> Response(Body) {
  case request.path_segments(request) {
    ["assets", "components", ..path] -> {
      let path = list.fold(path, build.component_dev_dir, filepath.join)
      serve_file(request, path, next)
    }
    ["assets", ..path] -> {
      let path = list.fold(path, "assets", filepath.join)
      serve_file(request, path, next)
    }
    _ -> next()
  }
}

fn serve_file(
  request: Request(Connection),
  path: String,
  next: fn() -> Response(Body),
) -> Response(Body) {
  case ewe.file(request.body, path, offset: None, limit: None) {
    Error(_) -> next()
    Ok(file) -> {
      let ext = filepath.extension(path) |> result.unwrap("")
      let mime = marceau.extension_to_mime_type(ext)

      response.new(200)
      |> response.set_body(file)
      |> response.set_header("content-type", mime)
    }
  }
}

fn serve_pages(
  request: Request(Connection),
  content: Booklet(Dict(Route, Post)),
  next: fn() -> Response(Body),
) -> Response(Body) {
  let request = Request(..request, path: filepath.strip_extension(request.path))

  case route.parse(request.path) {
    Ok(route) -> {
      let head = [
        html.script([], {
          "
            const page = window.location.pathname;
            const eventSource = new EventSource(`/.dev/sse?path=${page}`);

            eventSource.onmessage = event => {
              console.log('Received unknown event:', event);
            }

            eventSource.addEventListener('asset-change', (event) => {
              console.log('Asset changed:', event.data);
              const path = event.data;
              const timestamp = Date.now();
              const roots = [document];
              document.querySelectorAll('.embed').forEach(el => {
                if (el.shadowRoot) roots.push(el.shadowRoot);
              });
              const findAll = selector => roots.flatMap(root => [...root.querySelectorAll(selector)]);

              findAll('[href]').forEach((el) => {
                const url = new URL(el.href, location.href);
                if (url.pathname === path) {
                  url.searchParams.set('t', timestamp);
                  el.href = url.toString();
                }
              });

              findAll('[src]').forEach((el) => {
                const url = new URL(el.src, location.href);
                if (url.pathname === path) {
                  url.searchParams.set('t', timestamp);
                  el.src = url.toString();
                }
              });

              findAll('link[rel=\"stylesheet\"]').forEach((el) => {
                try {
                  for (const rule of el.sheet?.cssRules ?? []) {
                    if (rule instanceof CSSImportRule) {
                      const importUrl = new URL(rule.href, el.href);

                      if (importUrl.pathname === path) {
                        const url = new URL(el.href, location.href);
                        url.searchParams.set('t', timestamp);
                        el.href = url.toString();

                        break;
                      }
                    }
                  }
                } catch (_) {}
              });
            });

            eventSource.addEventListener('reload', () => location.reload());
            eventSource.addEventListener('content-change', (event) => {
              console.log('Content changed:', event.data);
              const { html, scripts } = JSON.parse(event.data);
              document.body.setHTMLUnsafe(html);
              scripts.forEach(src => import(src));
            })
          "
        }),
      ]

      let assert Ok(post) = booklet.get(content) |> dict.get(route)
      let html = page.view(head, post)
      let body =
        Bytes({
          html
          |> element.to_document_string
          |> bytes_tree.from_string
        })

      response.new(200)
      |> response.set_body(body)
      |> response.set_header("content-type", "text/html; charset=utf-8")
    }

    Error(_) -> next()
  }
}

// HOT ASSET REPLACEMENT -------------------------------------------------------

fn serve_sse(
  request: Request(Connection),
  registry: Name(Message(Change)),
  content: Booklet(Dict(Route, Post)),
  next: fn() -> Response(Body),
) -> Response(Body) {
  use <- bool.lazy_guard(request.path != "/.dev/sse", next)

  let route =
    request.get_query(request)
    |> result.try(list.key_find(_, "path"))
    |> result.map(filepath.strip_extension)
    |> result.try(route.parse)

  use _, selector <-
    ewe.sse(
      response.new(200),
      on_init: _,
      handler: fn(connection, _, message) {
        case message {
          Some(event) ->
            case ewe.send_event(connection, event) {
              Ok(_) -> ewe.continue(Nil)
              Error(_) -> ewe.stop()
            }

          None -> ewe.continue(Nil)
        }
      },
      on_close: fn(_) { Nil },
    )

  let registry = group_registry.get_registry(registry)
  let subject = group_registry.join(registry, "changes", process.self())
  let selector = {
    use change <- process.select_map(selector, subject)
    case change, route {
      AssetChanged(path), _ ->
        Some(ewe.event("/" <> path) |> ewe.event_name("asset-change"))
      _, Error(_) -> None
      ContentChanged(changed), Ok(route) if changed != route -> None
      ContentChanged(_), Ok(route) | SourceChanged, Ok(route) ->
        content_changed(route, booklet.get(content))
      ComponentsChanged, Ok(_) ->
        Some(ewe.event("") |> ewe.event_name("reload"))
    }
  }

  #(Nil, selector)
}

fn content_changed(
  route: Route,
  documents: Dict(Route, Post),
) -> Option(SseEvent) {
  case dict.get(documents, route) {
    Ok(post) -> {
      let html = page.view_content(post.title, post.content)
      json.object([
        #("html", json.string(element.to_string(html))),
        #("scripts", json.array(page.scripts(post), json.string)),
      ])
      |> json.to_string
      |> ewe.event
      |> ewe.event_name("content-change")
      |> Some
    }

    Error(_) -> None
  }
}
