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
    bookmarks: List(shared.BookmarkedPost),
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
    html.div([attribute.class("max-w-2xl w-full min-w-0")], [
      html.h1(
        [attribute.class("text-xl font-bold text-dripple-text mt-4 mb-2")],
        [html.text("Bookmarks")],
      ),
      component.post_list_view_with_empty_message(
        model.auth_user,
        list.map(model.bookmarks, fn(post) {
          component.bookmarked_post_to_display_post(post)
        }),
        model.post_action,
        "You haven't bookmarked any posts yet.",
      )
        |> element.map(PostActionMessage),
      component.pagination_view(
        model.pagination,
        model.loading,
        UserClickedPage,
      ),
    ]),
  ])
}
