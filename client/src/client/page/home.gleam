import client/component
import gleam/list
import gleam/option
import lustre/attribute
import lustre/element
import lustre/element/html
import shared

pub type Model {
  Model(
    auth_user: option.Option(shared.AuthUser),
    posts: List(shared.FollowedUserPost),
    pagination: shared.Pagination,
    loading: Bool,
    post_action: component.PostActionModel,
  )
}

pub type Message {
  PostActionMessage(component.PostActionMessage)
  UserClickedPage(Int)
}

pub fn view(model: Model) {
  html.div([attribute.class("flex justify-center")], [
    html.div([attribute.class("max-w-2xl w-full")], [
      component.post_list_view(
        model.auth_user,
        list.map(model.posts, fn(post) {
          component.followed_post_to_display_post(post)
        }),
        model.post_action,
      )
        |> element.map(PostActionMessage),
      component.pagination_view(
        model.pagination,
        model.loading,
        UserClickedPage,
      ),
    ]),
    html.div([], []),
  ])
}
