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
      html.div([attribute.class("flex justify-center gap-6 pt-4 px-4")], [
        html.div([attribute.class("max-w-2xl w-full")], [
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
  html.div([attribute.class("ml-16")], [
    html.p([attribute.class("font-bold mt-2")], [
      html.text(profile.username),
    ]),
    html.p([attribute.class("mt-2 mb-4")], [
      html.text(
        shared.format_day(timestamp.from_unix_seconds(profile.created_at)),
      ),
    ]),
    case current_user {
      Some(user) -> {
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
        }
      }
      option.None -> element.none()
    },
    // html.text(profile.bio)
  ])
}
