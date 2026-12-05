import client/component
import client/style
import gleam/http/response
import gleam/json
import gleam/list
import gleam/option.{Some}
import gleam/time/timestamp
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import rsvp
import shared

pub type Message {
  UserClickedFollow(String)
  UserClickedUnfollow(String)
  UserClickedPage(Int)
  PostActionMessage(component.PostActionMessage)
  ServerCreatedFollower(Result(response.Response(String), rsvp.Error(String)))
  ServerDeletedFollower(Result(response.Response(String), rsvp.Error(String)))
}

pub type Model {
  Model(
    profile: option.Option(shared.UserProfile),
    current_user: option.Option(shared.AuthUser),
    post_action: component.PostActionModel,
    loading: Bool,
  )
}

pub fn follow_user(username: String) {
  let url = "/v1/users/" <> username <> "/followers"
  let handler = rsvp.expect_ok_response(ServerCreatedFollower)

  rsvp.post(url, json.null(), handler)
}

pub fn unfollow_user(username: String) {
  let url = "/v1/users/" <> username <> "/followers"
  let handler = rsvp.expect_ok_response(ServerDeletedFollower)

  rsvp.delete(url, json.null(), handler)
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
            case model.current_user {
              Some(user) -> Some(user)
              option.None -> option.None
            },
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
        profile_list_view(profile, model.current_user),
      ])
    option.None -> element.none()
  }
}

fn profile_list_view(
  profile: shared.UserProfile,
  current_user: option.Option(shared.AuthUser),
) {
  html.div(
    [
      attribute.class(
        "w-full max-w-2xl lg:w-56 lg:shrink-0 lg:mt-8 "
        <> "bg-dripple-surface border border-dripple-border rounded-xl p-4 "
        <> "lg:bg-transparent lg:border-0 lg:p-0",
      ),
    ],
    [
      html.div(
        [attribute.class("flex items-start justify-between gap-4 lg:block")],
        [
          html.div([attribute.class("min-w-0")], [
            html.p([attribute.class("font-bold break-words")], [
              html.text(profile.username),
            ]),
            html.p(
              [
                attribute.class(
                  "mt-1 lg:mt-2 text-sm text-dripple-muted",
                ),
              ],
              [
                html.text(
                  shared.format_day(timestamp.from_unix_seconds(
                    profile.created_at,
                  )),
                ),
              ],
            ),
          ]),
          case current_user {
            Some(user) ->
              html.div([attribute.class("shrink-0 lg:mt-3")], [
                case list.contains(profile.followees, user.id) {
                  True ->
                    html.button(
                      [
                        event.on_click(UserClickedUnfollow(profile.username)),
                        style.dripple_button(),
                      ],
                      [html.text("Unfollow")],
                    )
                  False ->
                    html.button(
                      [
                        event.on_click(UserClickedFollow(profile.username)),
                        style.dripple_button(),
                      ],
                      [html.text("Follow")],
                    )
                },
              ])
            option.None -> element.none()
          },
        ],
      ),
      case profile.bio {
        Some(bio) ->
          html.p(
            [
              attribute.class(
                "mt-3 text-sm text-dripple-text whitespace-pre-wrap break-words",
              ),
            ],
            [html.text(bio)],
          )
        option.None -> element.none()
      },
    ],
  )
}
