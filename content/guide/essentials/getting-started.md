---
title = "Getting started with Lustre"
description = ""
created = "2026-10-31"
author = "hayleigh"
---

Welcome to the Lustre guide! These pages will walk you through everything you
need to know to build all kinds of applications using Gleam and Lustre. But first,
what _is_ Lustre?

Lustre is a library for building frontend applications in a number of diverse
ways. You might use Lustre to render static HTML pages on your server, produce
Web Components, or even build interactive server-rendered components. The most
common use case, however, is to take over an element on the page and dynamically
render content on the client.

Every kind of interactive Lustre application starts by creating a new [`App`](https://hexdocs.pm/lustre/lustre.html#App)
instance using a function like [`lustre.application`](https://hexdocs.pm/lustre/lustre.html#application).

```gleam
import lustre

pub fn main() -> Nil {
  let app = lustre.application(init:, update:, view:)

  // ..
}
```

## Application lifecycle functions

All Lustre applications are built around three lifecycle functions that form the
main interactive loop of an application:

- An `init` function that is called when the application starts. It is used to
  set up the initial state of the application.

- A `view` function that takes the current state of the application and returns
  the HTML to be rendered. This function is called whenever the state of the
  application changes.

- An `update` function that is called whenever an external event occurs, such as
  a user interaction or a network request. It receives a message describing the
  event and the current state of the application, and returns a new state to be
  rendered by `view`.

These three building blocks make up the **Model-View-Update** (MVU) architecture.
To see how they come together, let's put together a quick counter application.

The `init` function will set the initial count value to `0`:

```gleam
import lustre/effect.{type Effect}

type Model =
  Int

// Sometimes an app will take a start argument and use that to initialise its
// state, but for now we can ignore that parameter and always return `0`.
fn init(_) -> #(Model, Effect(Message)) {
  #(0, effect.none())
}
```

Next we'll look at the `update` function, which will receive a messsage whenever
an event happens and update the program state accordingly:

```gleam
type Message {
  UserClickedIncrement
  UserClickedDecrement
  UserClickedReset
}

fn update(model: Model, message: Message) -> #(Model, Effect(Message)) {
  case message {
    // We'll learn more about effects later on in the guide. For now our counter
    // app doesn't need to speak to the outside world so we always return
    // `effect.none()`.
    UserClickedIncremenet -> #(model + 1, effect.none())
    UserClickedDecrement -> #(model - 1, effect.none())
    UserClickedReset -> #(0, effect.none())
  }
}
```

Finally, the `view` function takes our model and turns it into HTML. Lustre's
runtime will take care of calling this function automatically after every update.

```gleam
import lustre/element.{type Element}
import lustre/element/html

fn view(model: Model) -> Element(Message) {
  html.div([], [
    html.p([], [html.text("The count is: "), html.text(int.to_string(model))]),
    html.div([], [
      html.button([event.on_click(UserClickedDecrement)], [html.text("-")]),
      html.button([event.on_click(UserClickedIncrement)], [html.text("+")]),
      html.button([event.on_click(UserClickedReset)], [html.text("Reset")]),
    ])
  ])
}
```

## Starting the app

Creating an `App` instance assembles all the pieces into a blueprint that can
be instantiated multiple times, but until we _start_ the application we won't see
anything happen in the browser!

To start an application we need to call the [`lustre.start`](https://hexdocs.pm/lustre/lustre.html#start)
function, passing in the `App` instance we created and two additional arguments:

```gleam
import lustre

pub fn main() {
  let app = lustre.application(init:, update:, view:)
  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
}
```

- The second argument passed in to [`lustre.start`](https://hexdocs.pm/lustre/lustre.html#start)
  is a [CSS selector](https://developer.mozilla.org/en-US/docs/Web/API/Document/querySelector)
  Lustre uses to locate the element in the DOM that your application should mount
  on to.

- The third argument is the _start argument_ passed to your app's `init` function.
  This lets us use the same `App` multiple times with different initial values,
  or gives us the opportunity to grab data from places like local storage and use
  that to initialise an app.

If you just try and run the program now using `gleam run` you might notice nothing
happens, or even worse it might crash! Why is that? These kinds of Lustre applications
need to be run in the browser, but Gleam doesn't know anything about that.

To view your application in the browser, you'll need a _development server_. With
some configuration just about any JavaScript tooling such as [vite](https://vite.dev)
will do. If you're new to frontend and/or would rather not work with tooling outside
of Gleam, you can add the `lustre_dev_tools` package as a dev dependency to your
project and use its built-in development server:

```sh
$ gleam add --dev lustre_dev_tools
$ gleam run -m lustre/dev start
```

## Multiple app instances

The `App` instance is a _blueprint_ we can instantiate many times with multiple
calls to [`lustre.start`](https://hexdocs.pm/lustre/lustre.html#start). Each call
lets us mount the application to a different element on the page and choose
different start arguments to pass to the app.

```gleam
import lustre

pub fn main() {
  let app = lustre.application(init:, update:, view:)
  let assert Ok(_) = lustre.start(app, "#wibble", 0)
  let assert Ok(_) = lustre.start(app, "#wobble", 1234)

  Nil
}

fn init(starting_count: Int) -> #(Model, Effect(Message)) {
  #(starting_count, effect.none())
}
```

To try this yourself, you'll need to modify the basic HTML document that
`lustre_dev_tools` serves by including the following config in your `gleam.toml`:

```toml
[tools.lustre.html]
body = """
  <div id="wibble"></div>
  <div id="wobble"></div>
"""
```

The above Gleam application would start two independent instances of the same
Lustre app, one mounted to the DOM element with the id `wibble` and the other
mounted to the element with the id `wobble`.

Being able to start multiple instances of the same application is particularly
useful if you're incrementally adopting Lustre in an existing app, or if you only
want islands of interactivity in an otherwise static page.

## Where next?

The remaining chapters in this part of the guide will teach you everything you
need to make real interactive applications with Lustre. Where to go next will
depend on your experience and what you hope to get out of Lustre. If you...

- are **brand new** to frontend Web development we recommend you continue working
  through the guide in order, starting with the next chapter on Lustre's
  [main update loop]().

- have some experience with other frontend frameworks like **React** or **Vue**
  you might want to read the next chapter on Lustre's [main update loop]()
  and then skip ahead to the chapter on [performing side effects]() to understand
  how Lustre differentiates itself from other frameworks.

- just want to know about using Lustre for **HTML templating** you can jump over
  to the chapter on [server-side rendering]().
