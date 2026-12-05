import client/component
import client/style
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/time/timestamp
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import rsvp
import shared

pub type Model {
  Model(
    profile: option.Option(shared.UserProfile),
    post_action: component.PostActionModel,
    current_user: option.Option(shared.AuthUser),
    loading: Bool,
    editing_bio: Bool,
    bio_draft: String,
    saving_bio: Bool,
    bio_error: option.Option(String),
  )
}

pub type Message {
  PostActionMessage(component.PostActionMessage)
  UserClickedPage(Int)
  UserClickedEditBio
  UserTypedBio(String)
  UserClickedCancelEditBio
  UserSubmittedBio
  ServerReturnedAuthUserProfile(Result(shared.UserProfile, rsvp.Error(String)))
  ServerUpdatedBio(Result(option.Option(String), rsvp.Error(String)))
}

pub fn fetch_auth_user_profile(page: Int) {
  let url =
    "/v1/me/posts?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler =
    rsvp.expect_json(
      shared.user_profile_decoder(),
      ServerReturnedAuthUserProfile,
    )

  rsvp.get(url, handler)
}

pub fn update_bio(bio: String) {
  let url = "/v1/me/bio"
  let body = json.object([#("bio", json.string(bio))])
  let handler = rsvp.expect_json(shared.bio_decoder(), ServerUpdatedBio)

  rsvp.patch(url, body, handler)
}

pub fn view(model: Model) {
  case model.profile {
    Some(profile) ->
      html.div(
        [
          attribute.class(
            "flex flex-col-reverse lg:flex-row justify-center items-center lg:items-start gap-6 pt-2",
          ),
        ],
        [
          html.div([attribute.class("max-w-2xl w-full min-w-0")], [
            component.post_list_view(
              model.current_user,
              list.map(profile.posts, fn(post) {
                component.user_post_to_display_post(
                  post,
                  profile.username,
                  profile.id,
                )
              }),
              model.post_action,
            )
              |> element.map(PostActionMessage),
            component.pagination_view(
              profile.pagination,
              model.loading,
              UserClickedPage,
            ),
          ]),
          profile_sidebar_view(profile, model),
        ],
      )
    None -> element.none()
  }
}

fn profile_sidebar_view(profile: shared.UserProfile, model: Model) {
  let draft_len = string.length(string.trim(model.bio_draft))
  let over_limit = draft_len > shared.bio_max_length

  html.div(
    [
      attribute.class(
        "w-full max-w-2xl lg:w-56 lg:shrink-0 lg:mt-8 "
        <> "bg-dripple-surface border border-dripple-border rounded-xl p-4 "
        <> "lg:bg-transparent lg:border-0 lg:p-0",
      ),
    ],
    [
      html.p([attribute.class("font-bold break-words")], [
        html.text(profile.username),
      ]),
      html.p([attribute.class("mt-1 lg:mt-2 text-sm text-dripple-muted")], [
        html.text(
          shared.format_day(timestamp.from_unix_seconds(profile.created_at)),
        ),
      ]),
      case model.editing_bio {
        True ->
          html.form(
            [
              event.on_submit(fn(_) { UserSubmittedBio }),
              attribute.class("mt-3"),
            ],
            [
              html.label([attribute.class("block text-xs text-dripple-muted mb-1")], [
                html.text("Bio"),
              ]),
              html.textarea(
                [
                  attribute.class(
                    style.dripple_input() <> " text-sm resize-y min-h-24",
                  ),
                  attribute.name("bio"),
                  attribute.rows(4),
                  attribute.maxlength(shared.bio_max_length),
                  attribute.placeholder("Write a short bio..."),
                  attribute.value(model.bio_draft),
                  attribute.disabled(model.saving_bio),
                  event.on_input(UserTypedBio),
                ],
                model.bio_draft,
              ),
              html.div(
                [
                  attribute.class(
                    "mt-1 text-xs text-right "
                    <> case over_limit {
                      True -> "text-dripple-warning"
                      False -> "text-dripple-muted"
                    },
                  ),
                ],
                [
                  html.text(
                    int.to_string(draft_len)
                    <> " / "
                    <> int.to_string(shared.bio_max_length),
                  ),
                ],
              ),
              case model.bio_error {
                Some(err) ->
                  html.p(
                    [attribute.class("mt-1 text-xs text-dripple-warning")],
                    [html.text(err)],
                  )
                None -> element.none()
              },
              html.div([attribute.class("flex items-center gap-2 mt-2")], [
                html.button(
                  [
                    attribute.type_("submit"),
                    attribute.disabled(model.saving_bio || over_limit),
                    style.dripple_button(),
                  ],
                  [
                    html.text(case model.saving_bio {
                      True -> "Saving..."
                      False -> "Save"
                    }),
                  ],
                ),
                html.button(
                  [
                    attribute.type_("button"),
                    attribute.disabled(model.saving_bio),
                    event.on_click(UserClickedCancelEditBio),
                    style.dripple_button_secondary(),
                  ],
                  [html.text("Cancel")],
                ),
              ]),
            ],
          )
        False ->
          html.div([attribute.class("mt-3")], [
            case profile.bio {
              Some(bio) ->
                html.p(
                  [
                    attribute.class(
                      "text-sm text-dripple-text whitespace-pre-wrap break-words",
                    ),
                  ],
                  [html.text(bio)],
                )
              None ->
                html.p([attribute.class("text-sm text-dripple-muted italic")], [
                  html.text("No bio yet."),
                ])
            },
            html.button(
              [
                attribute.type_("button"),
                event.on_click(UserClickedEditBio),
                attribute.class(
                  "mt-3 px-3 py-1.5 text-xs font-semibold rounded-md "
                  <> "bg-dripple-surface border border-dripple-border "
                  <> "text-dripple-text hover:border-dripple-accent "
                  <> "hover:bg-dripple-surface-hover transition-colors cursor-pointer",
                ),
              ],
              [
                html.text(case profile.bio {
                  Some(_) -> "Edit bio"
                  None -> "Add bio"
                }),
              ],
            ),
          ])
      },
    ],
  )
}
