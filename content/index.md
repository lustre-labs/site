---
title = "Frontend is for you, too"
description = """
  Lustre is a frontend library for Gleam: build static HTML, Web Components,
  single-page apps, and real-time server components."""
author = "hayleigh"

created = "2026-12-01"
published = true

scripts = [
  "/assets/js/inclusion.js", 
  "/assets/js/copy-to-clipboard.js",
]
---

``` =embed
kind = "actions"

[attributes]
class = "slim"

[[config.actions]]
kind = "link"
href = "https://lustre.hexdocs.pm/guide/01-quickstart.html"
label = "Quickstart guide"
cta = true

[[config.actions]]
kind = "copy"
label = "gleam add lustre"
```

{.lede}
Lustre is a frontend library for [Gleam](https://gleam.run): build static HTML,
Web Components, single-page apps, and real-time server components.

If you've bounced off frontend in the last few years, who could blame you? There
are classes, hooks, and signals. They said use Webpack, then Parcel, then Esbuild,
Rollup, Rolldown, shake it all around. Is it npm or yarn or pnpm or bun? Should
you format your code with Prettier or Biome or Oxfmt? Which state management
library are we using this month...


``` =embed
kind = "nice-quotes"

[config]
quotes = [
  "Lustre has rekindled my love for the Web.",
  "Lustre is so good it’s worth using Gleam even if you don’t like it.",
  "Lustre is my favourite thing to use for frontend now.",
  "It's the first time I'm enjoying frontend.",
  "Awesome work on Lustre, it feels really fun to use.",
  "Lustre has been really refreshing to work with as a backend-leaning dev.",
  "I feel like I'm recovering from living in a cave without sunlight for years.",
  "Lustre is amazing, even to someone who mostly writes CLI code.",
  "It feels so robust, it fits into my head, and the mental model is so easy to follow.",
  "Lustre is so good it made me enjoy Web dev.",
]
```

We built Lustre because we think it can be simpler: a single library written in Gleam,
with an easy to understand mental model that covers everything from static HTML
to real-time server components.

## Every project should feel familiar

It doesn't matter what language or framework an HTTP server is written in: when
the world wants to speak to your program, it sends an HTTP request and gets an
HTTP response in return. You can always start to understand a project by looking
at its request handlers and tracing what happens.

In Lustre, everything starts with a message: when a user clicks the log-in
button it produces a `UserClickedLogin` message; when the server returns its
response it produces an `ApiReturnedSession` message. Those messages all pass
through an `update` function you define, much like a traditional request router.

``` =embed
kind = "message-grid"

[attributes]
class = ""
role = "img"
title = "Examples of common messages"
aria-label = """
  A list of example messages like 'ApiRateLimitExceeded', 'BrowserResizedWindow',
  and 'UserPannedCanvas'.
"""

[config]
messages = [
  "AnimationCompleted",
  "ApiRateLimitExceeded",
  "ApiReturnedSession",
  "BrowserChangedColorScheme",
  "BrowserChangedUrl",
  "BrowserResizedWindow",
  "TabVisibilityChanged",
  "UploadFailed",
  "UserClickedLogin",
  "UserPannedCanvas",
  "UserSubmittedForm",
  "WebsocketLostConnection",
]
```

We name messages so it's immediately clear what triggered an event and what
happened. It means that when you jump into a new project (or revisit an old one),
you can quickly see what the application does and dig into the parts you need.

## Fancy a cup of TEA?

All Lustre applications follow the Model View Update architecture: a simple 
program loop where events become messages, messages update your program state,
and that state is rendered by your view. This approach was originally made
popular by Elm where it's commonly known as The Elm Architecture, or TEA. Drink 
up! 🫖

``` =embed
kind = "component"
name = "mvu"

[attributes]
diagram-title = "Lustre's core update loop."
description = """
  A diagram illustrating the flow of messages through the model-view-update
  architecture. Messages are passed into an update function, which results in a
  new view. Events from the view are turned into messages and fed back into the
  update loop.
"""
```

When every app follows the architecture, you get to skip the lengthy discussions
over which state management library to use and dive straight into building.
Refactoring in Gleam is a breeze, so it's easy to refine your approach over time.

We're in good company, too. This is the same architecture behind
[SwiftUI](https://developer.apple.com/documentation/swiftui),
[bubbletea](https://github.com/charmbracelet/bubbletea), [iced](https://iced.rs),
[Effect UI](https://ui.effect.website), and plenty more!


## It's just functions

Lustre is written in [Gleam](https://gleam.run), a friendly statically typed
functional programming language. There's no special templating language to learn
or separate build step to run: it's just functions! That means you can use all
the best bits of Gleam like its best-in-class language server, helpful type system,
and powerful pattern matching right in your view functions.

{.embed}
```gleam
fn view_task_list(
  tasks: RemoteData(List(Task)),
  selected: Option(TaskId),
) -> Element(Message) {
  case tasks {
    NotFetched | Loading ->
      html.span([attribute.class("text-muted animate-pulse")], [
        html.text("Loading tasks..."),
      ])

    Failed(message) ->
      html.span([attribute.class("text-red-500")], [
        html.text("Failed to load tasks: " <> message),
      ])

    Ready([]) -> 
      html.span([attribute.class("text-muted")], [
        html.text("All done!"),
      ])

    Ready(tasks) ->
      keyed.ul([attribute.class("space-y-2")], {
        use task <- list.filter_map(tasks)
        use <- bool.guard(task.is_archived, Error(Nil))
        let key = id.to_string(task.id)
        let html = view_task(task:, selected:, on_click: UserToggledTask)

        Ok(#(key, html))
      })
  }
}
```

This can feel a bit odd at first if you're used to working with templating languages
like JSX or HEEx. Think about how much of your code is already functions: event
handlers, API calls, business logic, and much more. It's not so bad, right?

## Isomorphi-fragilistic-expialidocious

Lustre applications are “isomorphic”, meaning the same code can run on both the
client and the server. Server components take this further, allowing you to run
Lustre apps on the backend in real time; streaming events and patches between the
client and your server.

{.embed}
```gleam
let app = lustre.application(init:, update:, view:)

// Start a single-page application
lustre.start(app, "#app", todo as "args...")

// Register a Web Component
lustre.register(app, "my-component")

// Start a supervised server component
lustre.supervised(app, todo as "args...")
```

Because the same application and be started in multiple ways, you can choose the
approach that best fits your needs even as those needs evolve. You can start
with a Web Component embedded in an existing application, and later transition to
a full single-page application when you're ready to go all in.

## Join a passionate community

The best way to get involved is to make something! The more apps and libraries
that are built, the merrier. If you're using Lustre at work, even for something
internal, please consider becoming one of our generous supporters through
[GitHub Sponsors](https://github.com/sponsors/hayleigh-dot-dev).

``` =embed
kind = "sponsors"
```

Lustre is an open-source project without a dedicated funding source, so its
development is made possible thanks to our GitHub sponsors. Thank you!
