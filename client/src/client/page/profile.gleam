import client/component
import gleam/int
import gleam/list
import gleam/option
import lustre/attribute
import lustre/element
import lustre/element/html
import rsvp
import shared

pub type Model {
  Model(
    profile: option.Option(shared.UserProfile),
    post_action: component.PostActionModel,
    current_user: option.Option(shared.AuthUser),
    loading: Bool,
  )
}

pub type Message {
  PostActionMessage(component.PostActionMessage)
  UserClickedPage(Int)
  ServerReturnedAuthUserProfile(Result(shared.UserProfile, rsvp.Error(String)))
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

pub fn view(model: Model) {
  case model.profile {
    option.Some(profile) ->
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
          component.profile_list_view(profile),
        ],
      )
    option.None -> element.none()
  }
}
