import client/component
import client/style
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode
import gleam/http/response.{type Response}
import gleam/javascript/promise.{type Promise}
import gleam/json
import gleam/option.{type Option, None, Some}
import gleam/string
import lustre/attribute
import lustre/effect.{type Effect}
import lustre/element
import lustre/element/html
import lustre/event
import rsvp
import shared

pub type JsFile

pub type SelectedImage {
  SelectedImage(file: JsFile, name: String, preview_url: String)
}

pub type PreviewState {
  Idle
  Loading
  Loaded(shared.LinkPreview)
  Failed(String)
}

pub type Model {
  FormPage(
    title_input: String,
    body_input: String,
    selected_image: Option(SelectedImage),
    image_error: Option(String),
    form_error: Option(String),
    submitting: Bool,
    preview_state: PreviewState,
    previewed_url: Option(String),
  )
}

pub type Message {
  UserClickedRepost(post: component.DisplayPost)
  ServerSavedRepost(Result(Response(String), rsvp.Error(String)))
  ServerSavedPost(Result(Nil, String))
  UserTypedTitle(String)
  UserTypedBody(String)
  UserSelectedImage(Result(#(JsFile, String, String, Int, String), Nil))
  UserRemovedImage
  UserRequestedPreview
  ServerReturnedPreview(Result(shared.LinkPreview, rsvp.Error(String)))
  UserSubmittedForm
}

pub const image_input_id = "create-post-image-input"

@external(javascript, "../../client.ffi.mjs", "extract_selected_file")
fn extract_selected_file(
  event: Dynamic,
) -> Result(#(JsFile, String, String, Int, String), Nil)

@external(javascript, "../../client.ffi.mjs", "revoke_object_url")
pub fn revoke_object_url(url: String) -> Nil

@external(javascript, "../../client.ffi.mjs", "clear_file_input")
pub fn clear_file_input(id: String) -> Nil

@external(javascript, "../../client.ffi.mjs", "submit_post_with_image")
fn submit_post_with_image(
  title: String,
  body: String,
  file: JsFile,
) -> Promise(Result(Nil, String))

@external(javascript, "../../client.ffi.mjs", "submit_post_without_image")
fn submit_post_without_image(
  title: String,
  body: String,
) -> Promise(Result(Nil, String))

pub fn init() -> Model {
  FormPage(
    title_input: "",
    body_input: "",
    selected_image: None,
    image_error: None,
    form_error: None,
    submitting: False,
    preview_state: Idle,
    previewed_url: None,
  )
}

pub fn is_supported_image_file(name: String, mime_type: String) -> Bool {
  let lowered_mime = string.lowercase(mime_type)
  let lowered_name = string.lowercase(name)
  case lowered_mime {
    "image/jpeg" | "image/png" | "image/webp" -> True
    "" ->
      string.ends_with(lowered_name, ".jpg")
      || string.ends_with(lowered_name, ".jpeg")
      || string.ends_with(lowered_name, ".png")
      || string.ends_with(lowered_name, ".webp")
    _ -> False
  }
}

pub fn repost(post: component.DisplayPost) -> Effect(Message) {
  let url = "/v1/posts"
  let body =
    json.object([
      #("title", json.nullable(post.title, json.string)),
      #("body", json.string(post.body)),
      #("image_url", json.nullable(post.image_url, json.string)),
    ])

  rsvp.post(url, body, rsvp.expect_ok_response(ServerSavedRepost))
}

pub fn save_post(
  title: String,
  body: String,
  image: Option(SelectedImage),
) -> Effect(Message) {
  effect.from(fn(dispatch) {
    let req = case image {
      Some(img) -> submit_post_with_image(title, body, img.file)
      None -> submit_post_without_image(title, body)
    }

    req
    |> promise.map(ServerSavedPost)
    |> promise.tap(dispatch)

    Nil
  })
}

pub fn fetch_preview(link: String) -> Effect(Message) {
  let url = "/v1/link-preview"
  let body = json.object([#("url", json.string(string.trim(link)))])
  let decoder = {
    use preview <- decode.field("preview", shared.link_preview_decoder())
    decode.success(preview)
  }

  rsvp.post(url, body, rsvp.expect_json(decoder, ServerReturnedPreview))
}

pub fn view(model: Model) {
  case model {
    FormPage(
      title_input:,
      body_input:,
      selected_image:,
      image_error:,
      form_error:,
      submitting:,
      preview_state:,
      ..,
    ) ->
      create_post_view(
        title_input,
        body_input,
        selected_image,
        image_error,
        form_error,
        submitting,
        preview_state,
      )
  }
}

fn create_post_view(
  title_input: String,
  body_input: String,
  selected_image: Option(SelectedImage),
  image_error: Option(String),
  form_error: Option(String),
  submitting: Bool,
  preview_state: PreviewState,
) {
  let detected_url = shared.extract_first_url(body_input)
  let can_submit =
    !submitting
    && { string.trim(body_input) != "" || option.is_some(selected_image) }

  let on_file_change =
    event.on(
      "change",
      decode.map(decode.dynamic, fn(ev) {
        UserSelectedImage(extract_selected_file(ev))
      }),
    )

  html.form(
    [
      event.on_submit(fn(_) { UserSubmittedForm }),
      attribute.method("post"),
      attribute.class("max-w-lg mx-auto"),
    ],
    [
      html.h1([attribute.class("text-xl font-bold my-4")], [
        html.text("Create a New Post"),
      ]),
      case form_error {
        Some(err) ->
          html.p(
            [attribute.class("mb-3 text-sm text-dripple-warning")],
            [html.text(err)],
          )
        None -> element.none()
      },
      html.div([attribute.class("mb-4")], [
        html.label([attribute.class("block mb-2 text-sm")], [
          html.text("Title "),
          html.span([attribute.class("text-dripple-muted")], [
            html.text("(optional)"),
          ]),
        ]),
        html.input([
          attribute.class(style.dripple_input()),
          attribute.name("title"),
          attribute.type_("text"),
          attribute.placeholder("Add a title..."),
          attribute.maxlength(shared.post_title_max_length),
          attribute.value(title_input),
          event.on_input(UserTypedTitle),
        ]),
      ]),
      html.div([attribute.class("mb-3")], [
        html.div([attribute.class("flex items-center justify-between mb-2")], [
          html.label([attribute.class("text-sm")], [html.text("Body")]),
          case detected_url {
            Some(_) ->
              html.button(
                [
                  attribute.type_("button"),
                  attribute.class(
                    "px-2.5 py-1 rounded-md bg-dripple-surface border border-dripple-border text-xs "
                    <> "text-dripple-link hover:border-dripple-accent hover:bg-dripple-surface-hover transition-colors cursor-pointer",
                  ),
                  event.on_click(UserRequestedPreview),
                ],
                [html.text("Preview link")],
              )
            None -> element.none()
          },
        ]),
        html.textarea(
          [
            attribute.class(style.dripple_input() <> " min-h-28 resize-y"),
            attribute.name("body"),
            attribute.rows(4),
            attribute.maxlength(shared.post_body_max_length),
            attribute.placeholder("Write something or paste a link..."),
            event.on_input(UserTypedBody),
            event.on_blur(UserRequestedPreview),
          ],
          body_input,
        ),
      ]),
      preview_section(preview_state),
      html.div([attribute.class("mt-4 mb-4")], [
        html.label([attribute.class("block mb-2 text-sm")], [
          html.text("Image "),
          html.span([attribute.class("text-dripple-muted")], [
            html.text("(optional — JPG, PNG, or WebP, max 30 MB)"),
          ]),
        ]),
        html.input([
          attribute.id(image_input_id),
          attribute.name("image"),
          attribute.type_("file"),
          attribute.accept([
            ".jpg",
            ".jpeg",
            ".png",
            ".webp",
            "image/jpeg",
            "image/png",
            "image/webp",
          ]),
          attribute.class(
            "block w-full text-sm text-dripple-muted file:mr-3 file:py-1.5 file:px-3 file:rounded-md "
            <> "file:border file:border-dripple-border file:bg-dripple-surface file:text-dripple-text "
            <> "file:text-sm file:cursor-pointer hover:file:border-dripple-accent hover:file:bg-dripple-surface-hover file:transition-colors",
          ),
          on_file_change,
        ]),
        case image_error {
          Some(err) ->
            html.p(
              [attribute.class("mt-2 text-sm text-dripple-warning")],
              [html.text(err)],
            )
          None -> element.none()
        },
        case selected_image {
          Some(img) ->
            html.div(
              [
                attribute.class(
                  "mt-3 rounded-xl bg-dripple-surface border border-dripple-border p-2 space-y-2",
                ),
              ],
              [
                html.img([
                  attribute.src(img.preview_url),
                  attribute.alt(img.name),
                  attribute.class(
                    "max-h-72 w-full object-contain rounded-lg bg-dripple-base/60",
                  ),
                ]),
                html.div(
                  [attribute.class("flex items-center justify-between text-xs")],
                  [
                    html.span(
                      [attribute.class("truncate text-dripple-muted")],
                      [html.text(img.name)],
                    ),
                    html.button(
                      [
                        attribute.type_("button"),
                        attribute.class(
                          "text-dripple-warning hover:underline shrink-0 ml-2 cursor-pointer",
                        ),
                        event.on_click(UserRemovedImage),
                      ],
                      [html.text("Remove")],
                    ),
                  ],
                ),
              ],
            )
          None -> element.none()
        },
      ]),
      html.div([attribute.class("mt-4")], [
        html.button(
          [
            attribute.type_("submit"),
            attribute.disabled(!can_submit),
            style.dripple_button(),
          ],
          [
            html.text(case submitting {
              True -> "Submitting..."
              False -> "Submit"
            }),
          ],
        ),
      ]),
    ],
  )
}

fn preview_section(preview_state: PreviewState) {
  case preview_state {
    Idle -> element.none()
    Loading ->
      html.div(
        [
          attribute.class(
            "rounded-xl bg-dripple-surface border border-dripple-border p-3 flex items-center gap-3 animate-pulse",
          ),
        ],
        [
          html.div(
            [attribute.class("w-20 h-20 rounded-lg bg-dripple-border/50 shrink-0")],
            [],
          ),
          html.div([attribute.class("flex-1 space-y-2")], [
            html.div([attribute.class("h-3 w-24 rounded bg-dripple-border/50")], []),
            html.div([attribute.class("h-4 w-3/4 rounded bg-dripple-border/70")], []),
            html.div([attribute.class("h-3 w-full rounded bg-dripple-border/50")], []),
          ]),
        ],
      )
    Loaded(preview) -> component.link_preview_card(preview.url, Some(preview))
    Failed(reason) ->
      html.p([attribute.class("text-sm text-dripple-warning")], [
        html.text(reason),
      ])
  }
}
