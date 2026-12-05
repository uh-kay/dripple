import client/component
import client/style
import gleam/dynamic/decode
import gleam/list
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import rsvp

pub type Message {
  UserClickedUnfollowButton(username: String)
  ServerReturnedFollowedUsers(Result(List(String), rsvp.Error(String)))
  SearchMessage(component.UserSearchMessage)
}

pub type Model {
  Model(usernames: List(String), search: component.UserSearchModel)
}

pub fn fetch_followed_users() {
  let url = "/v1/follows"
  let decoder = {
    use followed_users <- decode.field(
      "followed_users",
      decode.list(decode.string),
    )
    decode.success(followed_users)
  }
  let handler = rsvp.expect_json(decoder, ServerReturnedFollowedUsers)

  rsvp.get(url, handler)
}

pub fn view(model: Model) {
  html.div([attribute.class("flex justify-center")], [
    html.div([attribute.class("max-w-2xl w-full min-w-0 mt-2 space-y-6")], [
      component.inline_user_search(model.search)
        |> element.map(SearchMessage),
      html.div([], [
        html.h2(
          [
            attribute.class(
              "text-xs font-semibold uppercase tracking-wider text-dripple-link mb-3",
            ),
          ],
          [html.text("Following")],
        ),
        case model.usernames {
          [] ->
            html.p([attribute.class("text-dripple-muted text-sm")], [
              html.text(
                "You're not following anyone yet. Search above to find users to follow.",
              ),
            ])
          _ -> user_list_view(model.usernames)
        },
      ]),
    ]),
  ])
}

pub fn user_list_view(usernames: List(String)) {
  element.fragment(
    list.map(usernames, fn(username) {
      html.div(
        [
          attribute.class(
            "flex w-full justify-between items-center gap-3 bg-dripple-surface "
            <> "border border-dripple-border rounded-xl px-4 py-3 mb-3",
          ),
        ],
        [
          html.a(
            [
              attribute.class(
                "text-lg sm:text-xl font-medium hover:text-dripple-link transition-colors truncate min-w-0",
              ),
              attribute.href("/users/" <> username),
            ],
            [html.text("@" <> username)],
          ),
          html.button(
            [
              event.on_click(UserClickedUnfollowButton(username)),
              style.dripple_button(),
              attribute.class("shrink-0 mt-0"),
            ],
            [html.text("Unfollow")],
          ),
        ],
      )
    }),
  )
}
