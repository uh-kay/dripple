import client/api
import client/component
import client/page/activate
import client/page/bookmarks
import client/page/create_post
import client/page/follow
import client/page/home
import client/page/login
import client/page/messages
import client/page/profile
import client/page/register
import client/page/report
import client/page/settings
import client/page/user
import client/page_model
import client/route
import client/theme
import gleam/http/response
import gleam/int
import gleam/javascript/promise
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/uri
import lustre
import lustre/attribute
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import off_topic.{type Subscription}
import plinth/browser/clipboard
import plinth/browser/location
import plinth/browser/window
import rsvp
import shared

pub fn main() -> Nil {
  let app = off_topic.application(init:, update:, subscriptions:, view:)
  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
}

fn ws_url() -> String {
  let current = case
    window.self() |> window.location() |> location.href() |> uri.parse()
  {
    Ok(parsed) -> parsed
    Error(_) -> uri.empty
  }

  let scheme = case current.scheme {
    Some("https") -> "wss"
    _ -> "ws"
  }

  let host = option.unwrap(current.host, "localhost")

  case host, current.port {
    "localhost", Some(1234) | "127.0.0.1", Some(1234) ->
      "ws://localhost:8000/v1/ws"
    _, Some(port) ->
      scheme <> "://" <> host <> ":" <> int.to_string(port) <> "/v1/ws"
    _, None -> scheme <> "://" <> host <> "/v1/ws"
  }
}

fn subscriptions(model: Model) -> Subscription(Message) {
  case model {
    LoggedIn(logged_in) ->
      case logged_in.current_user {
        Some(user) if user.mod_action != Some(shared.Banned) ->
          off_topic.websocket(
            url: ws_url(),
            on_open: WsOpened,
            on_message: WsReceived,
            on_error: WsErrored,
          )
        _ -> off_topic.none()
      }
    Public(_) -> off_topic.none()
  }
}

pub type Model {
  LoggedIn(LoggedInModel)
  Public(PublicModel)
}

pub type SharedState {
  SharedState(
    profile: option.Option(shared.UserProfile),
    pending_share: option.Option(String),
    shared_posts: List(String),
    current_route: route.Route,
    current_page: Int,
    loading_posts: Bool,
    page_model: page_model.PageModel,
    error: option.Option(String),
    theme: theme.Theme,
  )
}

pub type LoggedInModel {
  LoggedInModel(
    shared_state: SharedState,
    pending_repost: option.Option(String),
    reposted_posts: List(String),
    followed_users: List(String),
    posts: List(shared.FollowedUserPost),
    home_pagination: shared.Pagination,
    current_user: option.Option(shared.AuthUser),
    show_report_modal: Bool,
    pending_report: option.Option(String),
    reported_users: List(String),
    deleting_posts: List(String),
    bookmarked_post_ids: List(Int),
    pending_bookmarks: List(Int),
    bookmarks: List(shared.BookmarkedPost),
    bookmarks_pagination: shared.Pagination,
    reports: List(shared.Report),
    navbar_search: component.UserSearchModel,
    following_search: component.UserSearchModel,
    ws_connected: Bool,
    conversations: List(shared.ConversationSummary),
    active_conversation_id: option.Option(Int),
    active_messages: List(shared.DirectMessage),
    loading_conversations: Bool,
    loading_messages: Bool,
    chat_draft: String,
    sending_chat: Bool,
    dm_error: option.Option(String),
    dm_modal_post: option.Option(component.DisplayPost),
    dm_modal_draft: String,
    dm_modal_sending: Bool,
    dm_modal_error: option.Option(String),
    editing_bio: Bool,
    bio_draft: String,
    saving_bio: Bool,
    bio_error: option.Option(String),
  )
}

type SearchTarget {
  NavbarSearch
  FollowingSearch
}

pub type PublicModel {
  PublicModel(shared_state: SharedState, token: option.Option(String))
}

type Message {
  NavbarMessage(component.NavbarMessage)
  // PostActionMessage(component.PostActionMessage)
  ReportMessage(component.ReportMessage)
  DmModalMessage(component.DmModalMessage)

  HomeMessage(home.Message)
  LoginMessage(login.Message)
  RegisterMessage(register.Message)
  CreatePostMessage(create_post.Message)
  UserProfileMessage(user.Message)
  ActivateMessage(activate.Message)
  FollowingMessage(follow.Message)
  ProfileMessage(profile.Message)
  BookmarksMessage(bookmarks.Message)
  ReportPageMessage(report.Message)
  MessagesPageMessage(messages.Message)
  SettingsMessage(settings.Message)

  WsOpened
  WsReceived(off_topic.WebsocketMessage)
  WsErrored(String)

  ServerReturnedConversations(
    Result(List(shared.ConversationSummary), rsvp.Error(String)),
  )
  ServerReturnedConversationMessages(
    conversation_id: Int,
    res: Result(List(shared.DirectMessage), rsvp.Error(String)),
  )
  ServerMarkedConversationRead(
    Result(response.Response(String), rsvp.Error(String)),
  )

  UserClickedShareButton(post_id: String, text: String)
  LinkCopied(Result(Nil, String))

  ServerLoggedOutUser(Result(response.Response(String), rsvp.Error(String)))
  ServerReturnedAuthUser(Result(shared.AuthUser, rsvp.Error(String)))
  ServerReturnedOptionalAuthUser(Result(shared.AuthUser, rsvp.Error(String)))
  ServerReturnedPostList(
    Result(shared.PaginatedPosts, rsvp.Error(String)),
  )
  ServerReturnedUserProfile(Result(shared.UserProfile, rsvp.Error(String)))
  ServerCreatedReport(Result(response.Response(String), rsvp.Error(String)))
  ServerReturnedReportedUsers(Result(List(String), rsvp.Error(String)))
  ServerReturnedBookmarkedPostIds(Result(List(Int), rsvp.Error(String)))
  ServerReturnedBookmarks(
    Result(shared.PaginatedBookmarks, rsvp.Error(String)),
  )
  ServerBookmarkedPost(
    post_id: Int,
    res: Result(response.Response(String), rsvp.Error(String)),
  )
  ServerUnbookmarkedPost(
    post_id: Int,
    res: Result(response.Response(String), rsvp.Error(String)),
  )
  ServerDeletedPost(
    id: String,
    res: Result(response.Response(String), rsvp.Error(String)),
  )
  UserSearchDebounceElapsed(
    target: SearchTarget,
    request_id: Int,
    query: String,
  )
  ServerReturnedUserSearch(
    target: SearchTarget,
    request_id: Int,
    res: Result(List(shared.UserSearchResult), rsvp.Error(String)),
  )
  ServerFollowedFromSearch(
    username: String,
    res: Result(response.Response(String), rsvp.Error(String)),
  )
  ServerUnfollowedFromSearch(
    username: String,
    res: Result(response.Response(String), rsvp.Error(String)),
  )
}

fn init(_) -> #(Model, Effect(Message)) {
  let initial_route = route.get_route()
  let initial_page = route.get_page()
  let initial_theme = load_theme() |> theme.from_string
  let route_effect = case initial_route {
    route.Profile
    | route.Bookmarks
    | route.CreatePost
    | route.Home
    | route.Following
    | route.Report
    | route.Messages(_) -> api.get_auth_user(ServerReturnedAuthUser)
    _ -> api.get_optional_auth_user(ServerReturnedOptionalAuthUser)
  }
  let token = case initial_route {
    route.Activate(token) -> token
    _ -> None
  }

  let model =
    Public(PublicModel(
      shared_state: SharedState(
        pending_share: None,
        shared_posts: [],
        current_route: initial_route,
        current_page: initial_page,
        loading_posts: False,
        error: None,
        page_model: page_model.init(initial_route),
        profile: None,
        theme: initial_theme,
      ),
      token:,
    ))

  #(model, route_effect)
}

fn set_route(model: Model, route: route.Route) -> Model {
  case model {
    LoggedIn(model) ->
      LoggedIn(
        LoggedInModel(
          ..model,
          shared_state: SharedState(..model.shared_state, current_route: route),
        ),
      )
    Public(model) ->
      Public(
        PublicModel(
          ..model,
          shared_state: SharedState(..model.shared_state, current_route: route),
        ),
      )
  }
}

fn empty_state() -> Model {
  let current_theme = load_theme() |> theme.from_string
  let empty_shared_state =
    SharedState(
      pending_share: None,
      shared_posts: [],
      current_route: route.Login,
      current_page: 1,
      loading_posts: False,
      error: None,
      page_model: page_model.init(route.Login),
      profile: None,
      theme: current_theme,
    )

  Public(PublicModel(shared_state: empty_shared_state, token: None))
}

fn set_theme(model: Model, selected: theme.Theme) -> Model {
  case model {
    LoggedIn(model) ->
      LoggedIn(
        LoggedInModel(
          ..model,
          shared_state: SharedState(..model.shared_state, theme: selected),
        ),
      )
    Public(model) ->
      Public(
        PublicModel(
          ..model,
          shared_state: SharedState(..model.shared_state, theme: selected),
        ),
      )
  }
}

fn set_loading_posts(model: Model, loading: Bool) -> Model {
  case model {
    LoggedIn(model) ->
      LoggedIn(
        LoggedInModel(
          ..model,
          shared_state: SharedState(..model.shared_state, loading_posts: loading),
        ),
      )
    Public(model) ->
      Public(
        PublicModel(
          ..model,
          shared_state: SharedState(..model.shared_state, loading_posts: loading),
        ),
      )
  }
}

fn set_error(model: Model, error: String) {
  case model {
    LoggedIn(model) ->
      LoggedIn(
        LoggedInModel(
          ..model,
          shared_state: SharedState(..model.shared_state, error: Some(error)),
        ),
      )
    Public(model) ->
      Public(
        PublicModel(
          ..model,
          shared_state: SharedState(..model.shared_state, error: Some(error)),
        ),
      )
  }
}

fn set_user(model: PublicModel, user: shared.AuthUser) {
  LoggedIn(
    LoggedInModel(
      shared_state: model.shared_state,
      pending_repost: None,
      reposted_posts: [],
      followed_users: [],
      posts: [],
      home_pagination: shared.pagination_from_total(
        model.shared_state.current_page,
        shared.default_page_size,
        0,
      ),
      current_user: Some(user),
      show_report_modal: False,
      pending_report: None,
      reported_users: [],
      deleting_posts: [],
      bookmarked_post_ids: [],
      pending_bookmarks: [],
      bookmarks: [],
      bookmarks_pagination: shared.pagination_from_total(
        model.shared_state.current_page,
        shared.default_page_size,
        0,
      ),
      reports: [],
      navbar_search: component.empty_user_search(),
      following_search: component.empty_user_search(),
      ws_connected: False,
      conversations: [],
      active_conversation_id: case model.shared_state.current_route {
        route.Messages(conv_id) -> conv_id
        _ -> None
      },
      active_messages: [],
      loading_conversations: False,
      loading_messages: False,
      chat_draft: "",
      sending_chat: False,
      dm_error: None,
      dm_modal_post: None,
      dm_modal_draft: "",
      dm_modal_sending: False,
      dm_modal_error: None,
      editing_bio: False,
      bio_draft: "",
      saving_bio: False,
      bio_error: None,
    ),
  )
}

fn handle_share_button(model: Model, post_id: String, text: String) {
  case model {
    LoggedIn(model) -> #(
      LoggedIn(
        LoggedInModel(
          ..model,
          shared_state: SharedState(
            ..model.shared_state,
            pending_share: Some(post_id),
          ),
        ),
      ),
      effect.from(copy_link(_, text)),
    )
    Public(model) -> #(
      Public(
        PublicModel(
          ..model,
          shared_state: SharedState(
            ..model.shared_state,
            pending_share: Some(post_id),
          ),
        ),
      ),
      effect.from(copy_link(_, text)),
    )
  }
}

fn update_create_post_page(
  model: Model,
  updater: fn(create_post.Model) -> #(create_post.Model, Effect(Message)),
) -> #(Model, Effect(Message)) {
  case model {
    LoggedIn(logged_in) -> {
      let current_page = case logged_in.shared_state.page_model {
        page_model.CreatePost(page) -> page
        _ -> create_post.init()
      }
      let #(next_page, eff) = updater(current_page)
      #(
        LoggedIn(
          LoggedInModel(
            ..logged_in,
            shared_state: SharedState(
              ..logged_in.shared_state,
              page_model: page_model.CreatePost(next_page),
            ),
          ),
        ),
        eff,
      )
    }
    Public(_) -> #(model, effect.none())
  }
}

fn handle_open_dm_modal(
  model: Model,
  post: component.DisplayPost,
) -> #(Model, Effect(Message)) {
  case model {
    LoggedIn(logged_in) ->
      case logged_in.current_user {
        Some(shared.AuthUser(mod_action: None, ..)) -> #(
          LoggedIn(
            LoggedInModel(
              ..logged_in,
              dm_modal_post: Some(post),
              dm_modal_draft: "",
              dm_modal_sending: False,
              dm_modal_error: None,
            ),
          ),
          effect.none(),
        )
        _ -> #(model, effect.none())
      }
    Public(_) -> #(model, effect.none())
  }
}

fn upsert_conversation(
  conversations: List(shared.ConversationSummary),
  updated: shared.ConversationSummary,
) -> List(shared.ConversationSummary) {
  let others = list.filter(conversations, fn(c) { c.id != updated.id })
  [updated, ..others]
  |> list.sort(fn(a, b) { int.compare(b.updated_at, a.updated_at) })
}

fn total_unread_dms(conversations: List(shared.ConversationSummary)) -> Int {
  list.fold(conversations, 0, fn(acc, conv) { acc + conv.unread_count })
}

fn send_ws_event(event: shared.WsClientEvent) -> Effect(Message) {
  let payload = shared.ws_client_event_to_json(event) |> json.to_string
  off_topic.websocket_send(url: ws_url(), data: off_topic.TextFrame(payload))
}

fn handle_delete_post(model: Model, id: String) {
  case model {
    LoggedIn(model) ->
      case list.contains(model.deleting_posts, id) {
        True -> #(LoggedIn(model), effect.none())
        False -> #(
          LoggedIn(
            LoggedInModel(
              ..model,
              deleting_posts: list.prepend(model.deleting_posts, id),
            ),
          ),
          api.delete_post(id, ServerDeletedPost(id, _)),
        )
      }
    Public(_) -> #(model, effect.none())
  }
}

fn handle_bookmark_toggle(
  model: Model,
  post_id: Int,
) -> #(Model, Effect(Message)) {
  case model {
    LoggedIn(logged_in) ->
      case list.contains(logged_in.pending_bookmarks, post_id) {
        True -> #(LoggedIn(logged_in), effect.none())
        False -> {
          let is_bookmarked =
            list.contains(logged_in.bookmarked_post_ids, post_id)
          let next_pending = list.prepend(logged_in.pending_bookmarks, post_id)
          case is_bookmarked {
            True -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  bookmarked_post_ids: list.filter(
                    logged_in.bookmarked_post_ids,
                    fn(id) { id != post_id },
                  ),
                  pending_bookmarks: next_pending,
                ),
              ),
              api.unbookmark_post(
                post_id,
                ServerUnbookmarkedPost(post_id:, res: _),
              ),
            )
            False -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  bookmarked_post_ids: list.prepend(
                    logged_in.bookmarked_post_ids,
                    post_id,
                  ),
                  pending_bookmarks: next_pending,
                ),
              ),
              api.bookmark_post(post_id, ServerBookmarkedPost(post_id:, res: _)),
            )
          }
        }
      }
    Public(_) -> #(model, effect.none())
  }
}

fn get_search_model(
  logged_in: LoggedInModel,
  target: SearchTarget,
) -> component.UserSearchModel {
  case target {
    NavbarSearch -> logged_in.navbar_search
    FollowingSearch -> logged_in.following_search
  }
}

fn set_search_model(
  logged_in: LoggedInModel,
  target: SearchTarget,
  search: component.UserSearchModel,
) -> LoggedInModel {
  case target {
    NavbarSearch -> LoggedInModel(..logged_in, navbar_search: search)
    FollowingSearch -> LoggedInModel(..logged_in, following_search: search)
  }
}

fn map_both_searches(
  logged_in: LoggedInModel,
  updater: fn(component.UserSearchModel) -> component.UserSearchModel,
) -> LoggedInModel {
  LoggedInModel(
    ..logged_in,
    navbar_search: updater(logged_in.navbar_search),
    following_search: updater(logged_in.following_search),
  )
}

fn update_search_follow_state(
  search: component.UserSearchModel,
  username: String,
  is_following: Bool,
) -> component.UserSearchModel {
  component.UserSearchModel(
    ..search,
    pending_usernames: list.filter(search.pending_usernames, fn(u) {
      u != username
    }),
    results: list.map(search.results, fn(item) {
      case item.username == username {
        True -> shared.UserSearchResult(..item, is_following:)
        False -> item
      }
    }),
  )
}

fn clear_pending_search_user(
  search: component.UserSearchModel,
  username: String,
) -> component.UserSearchModel {
  component.UserSearchModel(
    ..search,
    pending_usernames: list.filter(search.pending_usernames, fn(u) {
      u != username
    }),
  )
}

fn refresh_after_follow_change(logged_in: LoggedInModel) -> Effect(Message) {
  case logged_in.shared_state.current_route {
    route.Home -> api.fetch_posts(1, ServerReturnedPostList)
    route.Following ->
      api.fetch_followed_users(follow.ServerReturnedFollowedUsers)
      |> effect.map(FollowingMessage)
    _ -> effect.none()
  }
}

fn handle_user_search_message(
  model: Model,
  target: SearchTarget,
  msg: component.UserSearchMessage,
) -> #(Model, Effect(Message)) {
  case model {
    Public(_) -> #(model, effect.none())
    LoggedIn(logged_in) -> {
      let current = get_search_model(logged_in, target)
      case msg {
        component.UserTypedSearch(value) -> {
          let next_id = current.request_id + 1
          let trimmed = string.trim(value)
          case trimmed {
            "" -> {
              let next_search =
                component.UserSearchModel(
                  ..current,
                  query: value,
                  results: [],
                  loading: False,
                  open: False,
                  request_id: next_id,
                )
              #(
                LoggedIn(set_search_model(logged_in, target, next_search)),
                effect.none(),
              )
            }
            _ -> {
              let next_search =
                component.UserSearchModel(
                  ..current,
                  query: value,
                  loading: True,
                  open: True,
                  request_id: next_id,
                )
              #(
                LoggedIn(set_search_model(logged_in, target, next_search)),
                schedule_search_debounce(target, next_id, trimmed),
              )
            }
          }
        }
        component.UserFocusedSearch -> {
          let open = string.trim(current.query) != ""
          let next_search = component.UserSearchModel(..current, open:)
          #(
            LoggedIn(set_search_model(logged_in, target, next_search)),
            effect.none(),
          )
        }
        component.UserClosedSearch -> {
          let next_search = component.UserSearchModel(..current, open: False)
          #(
            LoggedIn(set_search_model(logged_in, target, next_search)),
            effect.none(),
          )
        }
        component.UserClearedSearch -> {
          let next_search =
            component.UserSearchModel(
              ..current,
              query: "",
              results: [],
              loading: False,
              open: False,
              request_id: current.request_id + 1,
            )
          #(
            LoggedIn(set_search_model(logged_in, target, next_search)),
            effect.none(),
          )
        }
        component.UserClickedSearchFollow(username) ->
          case list.contains(current.pending_usernames, username) {
            True -> #(LoggedIn(logged_in), effect.none())
            False -> #(
              LoggedIn(
                map_both_searches(logged_in, fn(search) {
                  component.UserSearchModel(
                    ..search,
                    pending_usernames: list.prepend(
                      search.pending_usernames,
                      username,
                    ),
                  )
                }),
              ),
              api.follow_user(
                username,
                ServerFollowedFromSearch(username:, res: _),
              ),
            )
          }
        component.UserClickedSearchUnfollow(username) ->
          case list.contains(current.pending_usernames, username) {
            True -> #(LoggedIn(logged_in), effect.none())
            False -> #(
              LoggedIn(
                map_both_searches(logged_in, fn(search) {
                  component.UserSearchModel(
                    ..search,
                    pending_usernames: list.prepend(
                      search.pending_usernames,
                      username,
                    ),
                  )
                }),
              ),
              api.unfollow_user(
                username,
                ServerUnfollowedFromSearch(username:, res: _),
              ),
            )
          }
      }
    }
  }
}

fn update(model: Model, message: Message) -> #(Model, Effect(Message)) {
  case message {
    NavbarMessage(message) ->
      case message {
        component.UserClickedLogin -> #(
          set_route(model, route.Login),
          effect.none(),
        )
        component.UserClickedRegister -> #(
          set_route(model, route.Register),
          effect.none(),
        )
        component.UserClickedCreatePost ->
          case model {
            LoggedIn(logged_in) -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  shared_state: SharedState(
                    ..logged_in.shared_state,
                    current_route: route.CreatePost,
                    page_model: page_model.CreatePost(create_post.init()),
                  ),
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(set_route(model, route.CreatePost), effect.none())
          }
        component.UserClickedLogout -> #(
          model,
          api.logout(ServerLoggedOutUser),
        )
        component.SearchMessage(search_msg) ->
          handle_user_search_message(model, NavbarSearch, search_msg)
      }
    SettingsMessage(msg) ->
      case msg {
        settings.UserSelectedTheme(selected) -> #(
          set_theme(model, selected),
          apply_theme_effect(selected),
        )
      }
    HomeMessage(msg) ->
      case msg {
        home.PostActionMessage(component.UserClickedShareButton(post_id:, text:)) ->
          handle_share_button(model, post_id, text)
        home.PostActionMessage(component.UserClickedRepostButton(post:)) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  pending_repost: Some(int.to_string(post.id)),
                ),
              ),
              api.repost(
                post.title,
                post.body,
                post.image_url,
                create_post.ServerSavedRepost,
              )
                |> effect.map(CreatePostMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        home.PostActionMessage(component.UserClickedMessageButton(post:)) ->
          handle_open_dm_modal(model, post)
        home.PostActionMessage(component.UserClickedBookmarkButton(post_id:)) ->
          handle_bookmark_toggle(model, post_id)
        home.PostActionMessage(component.UserClickedReportButton(username:)) -> {
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  pending_report: Some(username),
                  show_report_modal: True,
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        home.PostActionMessage(component.UserClickedDeletePostButton(id:)) ->
          handle_delete_post(model, id)
        home.UserClickedPage(page) ->
          case model {
            LoggedIn(logged_in) -> {
              let next_page = int.max(page, 1)
              update_page_query(next_page)
              scroll_to_top()
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    shared_state: SharedState(
                      ..logged_in.shared_state,
                      current_page: next_page,
                      loading_posts: True,
                    ),
                  ),
                ),
                api.fetch_posts(next_page, ServerReturnedPostList),
              )
            }
            Public(_) -> #(model, effect.none())
          }
      }

    LoginMessage(message) ->
      case message {
        login.UserSubmittedLoginForm(result:) -> {
          case result {
            Ok(login) -> {
              case model {
                LoggedIn(_) -> {
                  #(model, effect.none())
                }
                Public(_) -> #(
                  model,
                  api.login(
                    login.email,
                    login.password,
                    login.ServerReturnedLoginInfo,
                  )
                    |> effect.map(LoginMessage),
                )
              }
            }
            Error(form) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> #(
                  Public(
                    PublicModel(
                      ..model,
                      shared_state: SharedState(
                        ..model.shared_state,
                        page_model: page_model.Login(login.Model(
                          form:,
                          error: None,
                        )),
                      ),
                    ),
                  ),
                  effect.none(),
                )
              }
          }
        }
        login.ServerReturnedLoginInfo(res) ->
          case res {
            Ok(login_info) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> {
                  update_page_query(1)
                  #(
                    set_user(model, login_info.user)
                      |> set_route(route.Home)
                      |> set_loading_posts(True),
                    effect.batch([
                      api.fetch_posts(1, ServerReturnedPostList),
                      api.fetch_bookmarked_post_ids(
                        ServerReturnedBookmarkedPostIds,
                      ),
                      api.fetch_conversations(ServerReturnedConversations),
                    ]),
                  )
                }
              }
            Error(err) -> {
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> #(
                  Public(
                    PublicModel(
                      ..model,
                      shared_state: SharedState(
                        ..model.shared_state,
                        current_route: route.Login,
                        page_model: page_model.Login(login.Model(
                          form: login.login_form(),
                          error: Some(api.error_to_string(err)),
                        )),
                      ),
                    ),
                  ),
                  effect.none(),
                )
              }
            }
          }
      }
    RegisterMessage(message) ->
      case message {
        register.UserSubmittedRegisterForm(result:) ->
          case result {
            Ok(form) -> #(
              model,
              api.register(
                form.username,
                form.email,
                form.password,
                register.ServerCreatedUser,
              )
                |> effect.map(RegisterMessage),
            )
            Error(form) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> #(
                  Public(
                    PublicModel(
                      ..model,
                      shared_state: SharedState(
                        ..model.shared_state,
                        current_route: route.Register,
                        page_model: page_model.Register(register.FormPage(form)),
                      ),
                    ),
                  ),
                  effect.none(),
                )
              }
          }
        register.ServerCreatedUser(res) ->
          case res {
            Ok(_) -> #(model, effect.none())
            Error(_) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(_) -> #(
                  set_error(model, "failed registering user"),
                  effect.none(),
                )
              }
          }
      }
    CreatePostMessage(message) ->
      case message {
        create_post.UserTypedTitle(value) ->
          update_create_post_page(model, fn(page) {
            #(
              create_post.FormPage(..page, title_input: value, form_error: None),
              effect.none(),
            )
          })
        create_post.UserTypedBody(value) ->
          update_create_post_page(model, fn(page) {
            let next_url = shared.extract_first_url(value)
            let #(preview_state, previewed_url) = case
              next_url == page.previewed_url
            {
              True -> #(page.preview_state, page.previewed_url)
              False -> #(create_post.Idle, None)
            }
            #(
              create_post.FormPage(
                ..page,
                body_input: value,
                form_error: None,
                preview_state:,
                previewed_url:,
              ),
              effect.none(),
            )
          })
        create_post.UserSelectedImage(res) ->
          update_create_post_page(model, fn(page) {
            case page.selected_image {
              Some(old) -> create_post.revoke_object_url(old.preview_url)
              None -> Nil
            }
            case res {
              Error(_) -> #(
                create_post.FormPage(
                  ..page,
                  selected_image: None,
                  image_error: None,
                ),
                effect.none(),
              )
              Ok(#(file, name, mime_type, size, preview_url)) ->
                case create_post.is_supported_image_file(name, mime_type) {
                  False -> {
                    create_post.revoke_object_url(preview_url)
                    create_post.clear_file_input(create_post.image_input_id)
                    #(
                      create_post.FormPage(
                        ..page,
                        selected_image: None,
                        image_error: Some(
                          "Only JPG, PNG, and WebP images are supported.",
                        ),
                      ),
                      effect.none(),
                    )
                  }
                  True ->
                    case size > shared.post_image_max_bytes {
                      True -> {
                        create_post.revoke_object_url(preview_url)
                        create_post.clear_file_input(create_post.image_input_id)
                        #(
                          create_post.FormPage(
                            ..page,
                            selected_image: None,
                            image_error: Some(
                              "Image must be 30 MB or smaller.",
                            ),
                          ),
                          effect.none(),
                        )
                      }
                      False -> #(
                        create_post.FormPage(
                          ..page,
                          selected_image: Some(create_post.SelectedImage(
                            file:,
                            name:,
                            preview_url:,
                          )),
                          image_error: None,
                          form_error: None,
                        ),
                        effect.none(),
                      )
                    }
                }
            }
          })
        create_post.UserRemovedImage ->
          update_create_post_page(model, fn(page) {
            case page.selected_image {
              Some(old) -> create_post.revoke_object_url(old.preview_url)
              None -> Nil
            }
            create_post.clear_file_input(create_post.image_input_id)
            #(
              create_post.FormPage(
                ..page,
                selected_image: None,
                image_error: None,
              ),
              effect.none(),
            )
          })
        create_post.UserRequestedPreview ->
          update_create_post_page(model, fn(page) {
            case shared.extract_first_url(page.body_input) {
              Some(url) if page.previewed_url != Some(url) -> #(
                create_post.FormPage(
                  ..page,
                  preview_state: create_post.Loading,
                  previewed_url: Some(url),
                ),
                api.fetch_link_preview(url, create_post.ServerReturnedPreview)
                  |> effect.map(CreatePostMessage),
              )
              _ -> #(page, effect.none())
            }
          })
        create_post.ServerReturnedPreview(res) ->
          update_create_post_page(model, fn(page) {
            let preview_state = case res {
              Ok(preview) -> create_post.Loaded(preview)
              Error(_) ->
                create_post.Failed(
                  "Couldn't load preview — you can still post this link.",
                )
            }
            #(create_post.FormPage(..page, preview_state:), effect.none())
          })
        create_post.UserSubmittedForm ->
          update_create_post_page(model, fn(page) {
            let has_content =
              string.trim(page.body_input) != ""
              || option.is_some(page.selected_image)
            case page.submitting, has_content {
              True, _ -> #(page, effect.none())
              False, False -> #(
                create_post.FormPage(
                  ..page,
                  form_error: Some("Please enter a post body or attach an image."),
                ),
                effect.none(),
              )
              False, True -> #(
                create_post.FormPage(..page, submitting: True, form_error: None),
                api.save_post(
                  page.title_input,
                  page.body_input,
                  option.map(page.selected_image, fn(img) { img.file }),
                  create_post.ServerSavedPost,
                )
                  |> effect.map(CreatePostMessage),
              )
            }
          })
        create_post.ServerSavedPost(res) ->
          case res {
            Ok(_) ->
              case model {
                LoggedIn(logged_in) -> {
                  case logged_in.shared_state.page_model {
                    page_model.CreatePost(create_post.FormPage(
                      selected_image: Some(img),
                      ..,
                    )) -> create_post.revoke_object_url(img.preview_url)
                    _ -> Nil
                  }
                  update_page_query(1)
                  #(
                    LoggedIn(
                      LoggedInModel(
                        ..logged_in,
                        shared_state: SharedState(
                          ..logged_in.shared_state,
                          current_route: route.Home,
                          current_page: 1,
                          loading_posts: True,
                          page_model: page_model.CreatePost(create_post.init()),
                        ),
                      ),
                    ),
                    api.fetch_posts(1, ServerReturnedPostList),
                  )
                }
                Public(_) -> #(model, effect.none())
              }
            Error(err) ->
              update_create_post_page(model, fn(page) {
                #(
                  create_post.FormPage(
                    ..page,
                    submitting: False,
                    form_error: Some(err),
                  ),
                  effect.none(),
                )
              })
          }
        create_post.UserClickedRepost(post:) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  pending_repost: Some(int.to_string(post.id)),
                ),
              ),
              api.repost(
                post.title,
                post.body,
                post.image_url,
                create_post.ServerSavedRepost,
              )
                |> effect.map(CreatePostMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        create_post.ServerSavedRepost(res) ->
          case res {
            Ok(_) ->
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..model,
                      reposted_posts: {
                        case model.pending_repost {
                          Some(post_id) ->
                            list.prepend(model.reposted_posts, post_id)
                          None -> model.reposted_posts
                        }
                      },
                      pending_repost: None,
                    ),
                  ),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }

            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_error(model, "failed reposting post"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
      }
    ServerLoggedOutUser(res) ->
      case res {
        Ok(_) -> #(empty_state(), effect.none())
        Error(err) -> #(
          set_error(model, api.error_to_string(err)),
          effect.none(),
        )
      }
    ServerReturnedAuthUser(res) ->
      case res {
        Ok(user) ->
          case model {
            LoggedIn(_) -> #(model, effect.none())
            Public(model) ->
              case model.shared_state.current_route {
                route.Profile -> #(
                  set_user(model, user)
                    |> set_route(route.Profile)
                    |> set_loading_posts(True),
                  effect.batch([
                    api.fetch_auth_user_profile(
                      model.shared_state.current_page,
                      profile.ServerReturnedAuthUserProfile,
                    )
                      |> effect.map(ProfileMessage),
                    api.fetch_bookmarked_post_ids(
                      ServerReturnedBookmarkedPostIds,
                    ),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                route.Bookmarks -> #(
                  set_user(model, user)
                    |> set_route(route.Bookmarks)
                    |> set_loading_posts(True),
                  effect.batch([
                    api.fetch_bookmarks(
                      model.shared_state.current_page,
                      ServerReturnedBookmarks,
                    ),
                    api.fetch_bookmarked_post_ids(
                      ServerReturnedBookmarkedPostIds,
                    ),
                    api.fetch_reported_users(ServerReturnedReportedUsers),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                route.Following -> #(
                  set_user(model, user) |> set_route(route.Following),
                  effect.batch([
                    api.fetch_followed_users(follow.ServerReturnedFollowedUsers)
                      |> effect.map(FollowingMessage),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                route.Report -> #(
                  set_user(model, user) |> set_route(route.Report),
                  effect.batch([
                    api.fetch_pending_reports(
                      report.ServerReturnedPendingReports,
                    )
                      |> effect.map(ReportPageMessage),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                route.Messages(maybe_conv_id) -> {
                  let base = set_user(model, user)
                  let next_model = case base {
                    LoggedIn(logged_in) ->
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          loading_conversations: True,
                          loading_messages: option.is_some(maybe_conv_id),
                        ),
                      )
                    other -> other
                  }
                  let effects = case maybe_conv_id {
                    Some(conv_id) -> [
                      api.fetch_conversations(ServerReturnedConversations),
                      api.fetch_conversation_messages(
                        conv_id,
                        ServerReturnedConversationMessages(
                          conversation_id: conv_id,
                          res: _,
                        ),
                      ),
                      api.mark_conversation_read(
                        conv_id,
                        ServerMarkedConversationRead,
                      ),
                    ]
                    None -> [
                      api.fetch_conversations(ServerReturnedConversations),
                    ]
                  }
                  #(next_model, effect.batch(effects))
                }
                route.Login | route.Home -> #(
                  set_user(model, user)
                    |> set_route(route.Home)
                    |> set_loading_posts(True),
                  effect.batch([
                    api.fetch_posts(
                      model.shared_state.current_page,
                      ServerReturnedPostList,
                    ),
                    api.fetch_bookmarked_post_ids(
                      ServerReturnedBookmarkedPostIds,
                    ),
                    api.fetch_reported_users(ServerReturnedReportedUsers),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                _ -> #(
                  set_user(model, user),
                  api.fetch_conversations(ServerReturnedConversations),
                )
              }
          }
        Error(err) ->
          case err {
            rsvp.HttpError(response.Response(status: 401, ..)) -> #(
              empty_state(),
              effect.none(),
            )
            _ -> #(
              set_route(model, route.Login)
                |> set_error(api.error_to_string(err)),
              effect.none(),
            )
          }
      }
    ServerReturnedPostList(res) ->
      case res {
        Ok(paginated) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  posts: paginated.posts,
                  home_pagination: paginated.pagination,
                  shared_state: SharedState(
                    ..model.shared_state,
                    current_page: paginated.pagination.page,
                    loading_posts: False,
                  ),
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        Error(_) ->
          case model {
            LoggedIn(_) -> #(
              set_loading_posts(model, False)
                |> set_error("failed to get posts"),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
      }
    ServerReturnedUserProfile(res) ->
      case res {
        Ok(profile) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    profile: Some(profile),
                    current_page: profile.pagination.page,
                    loading_posts: False,
                  ),
                ),
              ),
              effect.none(),
            )
            Public(model) -> #(
              Public(
                PublicModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    profile: Some(profile),
                    current_page: profile.pagination.page,
                    loading_posts: False,
                  ),
                ),
              ),
              effect.none(),
            )
          }
        Error(_) ->
          case model {
            LoggedIn(_) -> #(
              set_loading_posts(model, False)
                |> set_error("failed to get profile"),
              effect.none(),
            )
            Public(_) -> #(
              set_loading_posts(model, False)
                |> set_error("failed to get profile"),
              effect.none(),
            )
          }
      }
    UserProfileMessage(msg) ->
      case msg {
        user.UserClickedFollow(username) -> {
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  followed_users: list.prepend(model.followed_users, username),
                ),
              ),
              api.follow_user(username, user.ServerCreatedFollower)
                |> effect.map(UserProfileMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        user.ServerCreatedFollower(res) ->
          case res {
            Ok(_) -> #(model, effect.none())
            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_error(model, "failed following user"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
        user.UserClickedUnfollow(username) -> #(
          model,
          api.unfollow_user(username, user.ServerDeletedFollower)
            |> effect.map(UserProfileMessage),
        )
        user.UserClickedPage(page) -> {
          let next_page = int.max(page, 1)
          case model {
            LoggedIn(logged_in) ->
              case logged_in.shared_state.current_route {
                route.User(username) -> {
                  update_page_query(next_page)
                  scroll_to_top()
                  #(
                    LoggedIn(
                      LoggedInModel(
                        ..logged_in,
                        shared_state: SharedState(
                          ..logged_in.shared_state,
                          current_page: next_page,
                          loading_posts: True,
                        ),
                      ),
                    ),
                    api.fetch_profile(
                      username,
                      next_page,
                      ServerReturnedUserProfile,
                    ),
                  )
                }
                _ -> #(model, effect.none())
              }
            Public(public) ->
              case public.shared_state.current_route {
                route.User(username) -> {
                  update_page_query(next_page)
                  scroll_to_top()
                  #(
                    Public(
                      PublicModel(
                        ..public,
                        shared_state: SharedState(
                          ..public.shared_state,
                          current_page: next_page,
                          loading_posts: True,
                        ),
                      ),
                    ),
                    api.fetch_profile(
                      username,
                      next_page,
                      ServerReturnedUserProfile,
                    ),
                  )
                }
                _ -> #(model, effect.none())
              }
          }
        }
        user.ServerDeletedFollower(res) ->
          case res {
            Ok(_) -> #(model, effect.none())
            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_error(model, "failed unfollowing user"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
        user.PostActionMessage(msg) ->
          case msg {
            component.UserClickedShareButton(post_id:, text:) ->
              handle_share_button(model, post_id, text)
            component.UserClickedRepostButton(post) -> {
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..model,
                      pending_repost: Some(int.to_string(post.id)),
                    ),
                  ),
                  api.repost(
                post.title,
                post.body,
                post.image_url,
                create_post.ServerSavedRepost,
              )
                |> effect.map(CreatePostMessage),
                )
                Public(_) -> #(model, effect.none())
              }
            }
            component.UserClickedMessageButton(post:) ->
              handle_open_dm_modal(model, post)
            component.UserClickedBookmarkButton(post_id:) ->
              handle_bookmark_toggle(model, post_id)
            component.UserClickedReportButton(username:) ->
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..model,
                      show_report_modal: True,
                      pending_report: Some(username),
                    ),
                  ),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
            component.UserClickedDeletePostButton(id:) ->
              handle_delete_post(model, id)
          }
      }
    ActivateMessage(msg) ->
      case msg {
        activate.UserClickedActivateButton(token:) -> #(
          model,
          api.activate_user(token, activate.ServerActivatedUser)
            |> effect.map(ActivateMessage),
        )
        activate.ServerActivatedUser(res) ->
          case res {
            Ok(_) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> #(
                  Public(PublicModel(..model, token: None)),
                  effect.none(),
                )
              }
            Error(_) ->
              case model {
                LoggedIn(_) -> #(model, effect.none())
                Public(model) -> #(
                  Public(PublicModel(..model, token: None))
                    |> set_error("failed activating user"),
                  effect.none(),
                )
              }
          }
      }
    FollowingMessage(msg) ->
      case msg {
        follow.ServerReturnedFollowedUsers(res) ->
          case res {
            Ok(followed_users) ->
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(LoggedInModel(..model, followed_users:)),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_error(model, "failed getting followed users"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
        follow.UserClickedUnfollowButton(username) -> {
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..map_both_searches(model, fn(search) {
                    update_search_follow_state(search, username, False)
                  }),
                  followed_users: list.filter(model.followed_users, fn(user) {
                    user != username
                  }),
                ),
              ),
              api.unfollow_user(username, user.ServerDeletedFollower)
            |> effect.map(UserProfileMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        follow.SearchMessage(search_msg) ->
          handle_user_search_message(model, FollowingSearch, search_msg)
      }
    ProfileMessage(msg) ->
      case msg {
        profile.ServerReturnedAuthUserProfile(res) ->
          case res {
            Ok(profile) ->
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..model,
                      editing_bio: False,
                      bio_draft: option.unwrap(profile.bio, ""),
                      saving_bio: False,
                      bio_error: None,
                      shared_state: SharedState(
                        ..model.shared_state,
                        profile: Some(profile),
                        current_page: profile.pagination.page,
                        loading_posts: False,
                      ),
                    ),
                  ),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_loading_posts(model, False)
                    |> set_error("failed getting auth user profile"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
        profile.UserClickedEditBio ->
          case model {
            LoggedIn(logged_in) -> {
              let current_bio = case logged_in.shared_state.profile {
                Some(user_profile) -> option.unwrap(user_profile.bio, "")
                None -> ""
              }
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    editing_bio: True,
                    bio_draft: current_bio,
                    bio_error: None,
                  ),
                ),
                effect.none(),
              )
            }
            Public(_) -> #(model, effect.none())
          }
        profile.UserTypedBio(value) ->
          case model {
            LoggedIn(logged_in) -> #(
              LoggedIn(
                LoggedInModel(..logged_in, bio_draft: value, bio_error: None),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        profile.UserClickedCancelEditBio ->
          case model {
            LoggedIn(logged_in) -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  editing_bio: False,
                  bio_error: None,
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        profile.UserSubmittedBio ->
          case model {
            LoggedIn(logged_in) ->
              case logged_in.saving_bio {
                True -> #(LoggedIn(logged_in), effect.none())
                False -> {
                  let trimmed = string.trim(logged_in.bio_draft)
                  case string.length(trimmed) > shared.bio_max_length {
                    True -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          bio_error: Some(
                            "bio must not be more than "
                            <> int.to_string(shared.bio_max_length)
                            <> " characters",
                          ),
                        ),
                      ),
                      effect.none(),
                    )
                    False -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          saving_bio: True,
                          bio_error: None,
                        ),
                      ),
                      api.update_bio(trimmed, profile.ServerUpdatedBio)
                        |> effect.map(ProfileMessage),
                    )
                  }
                }
              }
            Public(_) -> #(model, effect.none())
          }
        profile.ServerUpdatedBio(res) ->
          case model {
            LoggedIn(logged_in) ->
              case res {
                Ok(updated_bio) -> {
                  let next_profile = case logged_in.shared_state.profile {
                    Some(user_profile) ->
                      Some(shared.UserProfile(..user_profile, bio: updated_bio))
                    None -> None
                  }
                  #(
                    LoggedIn(
                      LoggedInModel(
                        ..logged_in,
                        editing_bio: False,
                        bio_draft: option.unwrap(updated_bio, ""),
                        saving_bio: False,
                        bio_error: None,
                        shared_state: SharedState(
                          ..logged_in.shared_state,
                          profile: next_profile,
                        ),
                      ),
                    ),
                    effect.none(),
                  )
                }
                Error(err) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..logged_in,
                      saving_bio: False,
                      bio_error: Some(api.error_to_string(err)),
                    ),
                  ),
                  effect.none(),
                )
              }
            Public(_) -> #(model, effect.none())
          }
        profile.UserClickedPage(page) ->
          case model {
            LoggedIn(logged_in) -> {
              let next_page = int.max(page, 1)
              update_page_query(next_page)
              scroll_to_top()
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    shared_state: SharedState(
                      ..logged_in.shared_state,
                      current_page: next_page,
                      loading_posts: True,
                    ),
                  ),
                ),
                api.fetch_auth_user_profile(
                  next_page,
                  profile.ServerReturnedAuthUserProfile,
                )
                  |> effect.map(ProfileMessage),
              )
            }
            Public(_) -> #(model, effect.none())
          }
        profile.PostActionMessage(msg) ->
          case msg {
            component.UserClickedShareButton(post_id:, text:) ->
              handle_share_button(model, post_id, text)
            component.UserClickedRepostButton(_) -> #(model, effect.none())
            component.UserClickedMessageButton(post:) ->
              handle_open_dm_modal(model, post)
            component.UserClickedBookmarkButton(post_id:) ->
              handle_bookmark_toggle(model, post_id)
            component.UserClickedReportButton(_) -> #(model, effect.none())
            component.UserClickedDeletePostButton(id:) ->
              handle_delete_post(model, id)
          }
      }
    BookmarksMessage(msg) ->
      case msg {
        bookmarks.PostActionMessage(component.UserClickedShareButton(
          post_id:,
          text:,
        )) -> handle_share_button(model, post_id, text)
        bookmarks.PostActionMessage(component.UserClickedRepostButton(post:)) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  pending_repost: Some(int.to_string(post.id)),
                ),
              ),
              api.repost(
                post.title,
                post.body,
                post.image_url,
                create_post.ServerSavedRepost,
              )
                |> effect.map(CreatePostMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        bookmarks.PostActionMessage(component.UserClickedMessageButton(post:)) ->
          handle_open_dm_modal(model, post)
        bookmarks.PostActionMessage(component.UserClickedBookmarkButton(
          post_id:,
        )) -> handle_bookmark_toggle(model, post_id)
        bookmarks.PostActionMessage(component.UserClickedReportButton(
          username:,
        )) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  pending_report: Some(username),
                  show_report_modal: True,
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        bookmarks.PostActionMessage(component.UserClickedDeletePostButton(id:)) ->
          handle_delete_post(model, id)
        bookmarks.UserClickedPage(page) ->
          case model {
            LoggedIn(logged_in) -> {
              let next_page = int.max(page, 1)
              update_page_query(next_page)
              scroll_to_top()
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    shared_state: SharedState(
                      ..logged_in.shared_state,
                      current_page: next_page,
                      loading_posts: True,
                    ),
                  ),
                ),
                api.fetch_bookmarks(next_page, ServerReturnedBookmarks),
              )
            }
            Public(_) -> #(model, effect.none())
          }
      }
    ServerReturnedOptionalAuthUser(res) ->
      case res {
        Ok(user) ->
          case model {
            LoggedIn(_) -> #(model, effect.none())
            Public(model) ->
              case model.shared_state.current_route {
                route.User(username) -> #(
                  set_user(model, user) |> set_loading_posts(True),
                  effect.batch([
                    api.fetch_profile(
                      username,
                      model.shared_state.current_page,
                      ServerReturnedUserProfile,
                    ),
                    api.fetch_bookmarked_post_ids(
                      ServerReturnedBookmarkedPostIds,
                    ),
                    api.fetch_reported_users(ServerReturnedReportedUsers),
                    api.fetch_conversations(ServerReturnedConversations),
                  ]),
                )
                _ -> #(
                  set_user(model, user),
                  api.fetch_conversations(ServerReturnedConversations),
                )
              }
          }
        Error(err) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(LoggedInModel(..model, current_user: None))
                |> set_error(api.error_to_string(err)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
      }
    UserClickedShareButton(post_id:, text:) ->
      handle_share_button(model, post_id, text)
    LinkCopied(res) -> {
      case res {
        Ok(_) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    pending_share: None,
                    shared_posts: case model.shared_state.pending_share {
                      Some(link) ->
                        list.prepend(model.shared_state.shared_posts, link)
                      None -> model.shared_state.shared_posts
                    },
                  ),
                ),
              ),
              effect.none(),
            )
            Public(model) -> #(
              Public(
                PublicModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    pending_share: None,
                    shared_posts: case model.shared_state.pending_share {
                      Some(link) ->
                        list.prepend(model.shared_state.shared_posts, link)
                      None -> model.shared_state.shared_posts
                    },
                  ),
                ),
              ),
              effect.none(),
            )
          }
        Error(_) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    pending_share: None,
                  ),
                ),
              ),
              effect.none(),
            )
            Public(model) -> #(
              Public(
                PublicModel(
                  ..model,
                  shared_state: SharedState(
                    ..model.shared_state,
                    pending_share: None,
                  ),
                ),
              ),
              effect.none(),
            )
          }
      }
    }
    ReportMessage(msg) ->
      case msg {
        component.UserClickedCancel ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(LoggedInModel(..model, pending_report: None)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        component.UserSubmittedReportForm(res) ->
          case res {
            Ok(report) ->
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(LoggedInModel(..model, show_report_modal: False)),
                  api.report_user(
                    report.reportee,
                    report.reason,
                    ServerCreatedReport,
                  ),
                )
                Public(_) -> #(model, effect.none())
              }
            Error(_) ->
              case model {
                LoggedIn(_) -> #(
                  set_error(model, "failed submitting report form"),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
          }
      }
    ServerCreatedReport(res) ->
      case res {
        Ok(_) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(LoggedInModel(..model, pending_report: None)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        Error(err) ->
          case model {
            LoggedIn(_) -> #(
              set_error(model, api.error_to_string(err)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
      }
    ServerReturnedReportedUsers(res) ->
      case res {
        Ok(reported_users) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(LoggedInModel(..model, reported_users:)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        Error(err) -> #(
          set_error(model, api.error_to_string(err)),
          effect.none(),
        )
      }
    ServerReturnedBookmarkedPostIds(res) ->
      case res {
        Ok(bookmarked_post_ids) ->
          case model {
            LoggedIn(logged_in) -> #(
              LoggedIn(LoggedInModel(..logged_in, bookmarked_post_ids:)),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        Error(err) -> #(
          set_error(model, api.error_to_string(err)),
          effect.none(),
        )
      }
    ServerReturnedBookmarks(res) ->
      case res {
        Ok(paginated) ->
          case model {
            LoggedIn(logged_in) -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  bookmarks: paginated.bookmarks,
                  bookmarks_pagination: paginated.pagination,
                  shared_state: SharedState(
                    ..logged_in.shared_state,
                    current_page: paginated.pagination.page,
                    loading_posts: False,
                  ),
                ),
              ),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
        Error(_) ->
          case model {
            LoggedIn(_) -> #(
              set_loading_posts(model, False)
                |> set_error("failed to get bookmarks"),
              effect.none(),
            )
            Public(_) -> #(model, effect.none())
          }
      }
    ServerBookmarkedPost(post_id:, res:) ->
      case model {
        LoggedIn(logged_in) -> {
          let next_pending =
            list.filter(logged_in.pending_bookmarks, fn(id) { id != post_id })
          case res {
            Ok(_) -> #(
              LoggedIn(
                LoggedInModel(..logged_in, pending_bookmarks: next_pending),
              ),
              effect.none(),
            )
            Error(err) -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  pending_bookmarks: next_pending,
                  bookmarked_post_ids: list.filter(
                    logged_in.bookmarked_post_ids,
                    fn(id) { id != post_id },
                  ),
                ),
              )
                |> set_error(api.error_to_string(err)),
              effect.none(),
            )
          }
        }
        Public(_) -> #(model, effect.none())
      }
    ServerUnbookmarkedPost(post_id:, res:) ->
      case model {
        LoggedIn(logged_in) -> {
          let next_pending =
            list.filter(logged_in.pending_bookmarks, fn(id) { id != post_id })
          case res {
            Ok(_) ->
              case logged_in.shared_state.current_route {
                route.Bookmarks -> {
                  let remaining =
                    list.filter(logged_in.bookmarks, fn(b) {
                      b.post_id != post_id
                    })
                  let next_total =
                    int.max(logged_in.bookmarks_pagination.total - 1, 0)
                  let next_pagination =
                    shared.pagination_from_total(
                      logged_in.bookmarks_pagination.page,
                      logged_in.bookmarks_pagination.limit,
                      next_total,
                    )
                  case remaining, logged_in.bookmarks_pagination.page > 1 {
                    [], True -> {
                      let target_page = logged_in.bookmarks_pagination.page - 1
                      update_page_query(target_page)
                      #(
                        LoggedIn(
                          LoggedInModel(
                            ..logged_in,
                            pending_bookmarks: next_pending,
                            bookmarks: [],
                            shared_state: SharedState(
                              ..logged_in.shared_state,
                              current_page: target_page,
                              loading_posts: True,
                            ),
                          ),
                        ),
                        api.fetch_bookmarks(
                          target_page,
                          ServerReturnedBookmarks,
                        ),
                      )
                    }
                    _, _ -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          pending_bookmarks: next_pending,
                          bookmarks: remaining,
                          bookmarks_pagination: next_pagination,
                        ),
                      ),
                      effect.none(),
                    )
                  }
                }
                _ -> #(
                  LoggedIn(
                    LoggedInModel(..logged_in, pending_bookmarks: next_pending),
                  ),
                  effect.none(),
                )
              }
            Error(err) -> {
              let restored_ids = case
                list.contains(logged_in.bookmarked_post_ids, post_id)
              {
                True -> logged_in.bookmarked_post_ids
                False -> list.prepend(logged_in.bookmarked_post_ids, post_id)
              }
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    pending_bookmarks: next_pending,
                    bookmarked_post_ids: restored_ids,
                  ),
                )
                  |> set_error(api.error_to_string(err)),
                effect.none(),
              )
            }
          }
        }
        Public(_) -> #(model, effect.none())
      }
    ReportPageMessage(msg) ->
      case msg {
        report.ServerReturnedPendingReports(res) ->
          case res {
            Ok(reports) -> {
              echo reports
              case model {
                LoggedIn(model) -> #(
                  LoggedIn(LoggedInModel(..model, reports:)),
                  effect.none(),
                )
                Public(_) -> #(model, effect.none())
              }
            }
            Error(err) -> #(
              set_error(model, api.error_to_string(err)),
              effect.none(),
            )
          }
        report.UserClickedMuteButton(username:) -> {
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  reported_users: list.filter(model.reported_users, fn(user) {
                    user != username
                  }),
                ),
              ),
              api.mute_user(username, report.ServerMutedUser)
                |> effect.map(ReportPageMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        report.UserClickedBanButton(username:) -> {
          case model {
            LoggedIn(model) -> #(
              LoggedIn(
                LoggedInModel(
                  ..model,
                  reported_users: list.filter(model.reported_users, fn(user) {
                    user != username
                  }),
                ),
              ),
              api.ban_user(username, report.ServerBannedUser)
                |> effect.map(ReportPageMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        report.UserClickedDismissButton(report_id:) -> {
          case model {
            LoggedIn(_) -> #(
              model,
              api.dismiss_report(report_id, report.ServerDismissedReport)
                |> effect.map(ReportPageMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        report.ServerBannedUser(res) ->
          case res {
            Ok(_) -> #(
              model,
              api.fetch_pending_reports(report.ServerReturnedPendingReports)
                |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, api.error_to_string(err)),
              effect.none(),
            )
          }
        report.ServerMutedUser(res) ->
          case res {
            Ok(_) -> #(
              model,
              api.fetch_pending_reports(report.ServerReturnedPendingReports)
                |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, api.error_to_string(err)),
              effect.none(),
            )
          }
        report.ServerDismissedReport(res) ->
          case res {
            Ok(_) -> #(
              model,
              api.fetch_pending_reports(report.ServerReturnedPendingReports)
                |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, api.error_to_string(err)),
              effect.none(),
            )
          }
      }
    ServerDeletedPost(id, res) -> {
      let model = case model {
        LoggedIn(model) ->
          LoggedIn(
            LoggedInModel(
              ..model,
              deleting_posts: list.filter(model.deleting_posts, fn(post_id) {
                post_id != id
              }),
              bookmarked_post_ids: case int.parse(id) {
                Ok(parsed_id) ->
                  list.filter(model.bookmarked_post_ids, fn(post_id) {
                    post_id != parsed_id
                  })
                Error(_) -> model.bookmarked_post_ids
              },
            ),
          )
        Public(_) -> model
      }
      case res {
        Ok(_) ->
          case model {
            LoggedIn(logged_in) ->
              case logged_in.shared_state.current_route {
                route.Home -> {
                  let target_page = case
                    list.length(logged_in.posts) <= 1
                    && logged_in.home_pagination.page > 1
                  {
                    True -> logged_in.home_pagination.page - 1
                    False -> logged_in.home_pagination.page
                  }
                  update_page_query(target_page)
                  #(
                    set_loading_posts(model, True),
                    api.fetch_posts(target_page, ServerReturnedPostList),
                  )
                }
                route.Profile -> {
                  let target_page = case logged_in.shared_state.profile {
                    Some(p) ->
                      case list.length(p.posts) <= 1 && p.pagination.page > 1 {
                        True -> p.pagination.page - 1
                        False -> p.pagination.page
                      }
                    None -> logged_in.shared_state.current_page
                  }
                  update_page_query(target_page)
                  #(
                    set_loading_posts(model, True),
                    api.fetch_auth_user_profile(
                      target_page,
                      profile.ServerReturnedAuthUserProfile,
                    )
                      |> effect.map(ProfileMessage),
                  )
                }
                route.User(username) -> {
                  let target_page = case logged_in.shared_state.profile {
                    Some(p) ->
                      case list.length(p.posts) <= 1 && p.pagination.page > 1 {
                        True -> p.pagination.page - 1
                        False -> p.pagination.page
                      }
                    None -> logged_in.shared_state.current_page
                  }
                  update_page_query(target_page)
                  #(
                    set_loading_posts(model, True),
                    api.fetch_profile(
                      username,
                      target_page,
                      ServerReturnedUserProfile,
                    ),
                  )
                }
                route.Bookmarks -> {
                  let target_page = case
                    list.length(logged_in.bookmarks) <= 1
                    && logged_in.bookmarks_pagination.page > 1
                  {
                    True -> logged_in.bookmarks_pagination.page - 1
                    False -> logged_in.bookmarks_pagination.page
                  }
                  update_page_query(target_page)
                  #(
                    set_loading_posts(model, True),
                    api.fetch_bookmarks(target_page, ServerReturnedBookmarks),
                  )
                }
                _ -> #(model, effect.none())
              }
            Public(_) -> #(model, effect.none())
          }
        Error(err) -> #(
          set_error(model, api.error_to_string(err)),
          effect.none(),
        )
      }
    }
    UserSearchDebounceElapsed(target:, request_id:, query:) ->
      case model {
        LoggedIn(logged_in) -> {
          let current = get_search_model(logged_in, target)
          case current.request_id == request_id {
            True -> #(
              LoggedIn(logged_in),
              api.search_users(
                query,
                ServerReturnedUserSearch(target:, request_id:, res: _),
              ),
            )
            False -> #(LoggedIn(logged_in), effect.none())
          }
        }
        Public(_) -> #(model, effect.none())
      }
    ServerReturnedUserSearch(target:, request_id:, res:) ->
      case model {
        LoggedIn(logged_in) -> {
          let current = get_search_model(logged_in, target)
          case current.request_id == request_id {
            False -> #(LoggedIn(logged_in), effect.none())
            True ->
              case res {
                Ok(results) -> {
                  let next_search =
                    component.UserSearchModel(
                      ..current,
                      results:,
                      loading: False,
                    )
                  #(
                    LoggedIn(set_search_model(logged_in, target, next_search)),
                    effect.none(),
                  )
                }
                Error(_) -> {
                  let next_search =
                    component.UserSearchModel(..current, loading: False)
                  #(
                    LoggedIn(set_search_model(logged_in, target, next_search)),
                    effect.none(),
                  )
                }
              }
          }
        }
        Public(_) -> #(model, effect.none())
      }
    ServerFollowedFromSearch(username:, res:) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case res {
            Ok(_) -> {
              let next_followed = case
                list.contains(logged_in.followed_users, username)
              {
                True -> logged_in.followed_users
                False -> list.prepend(logged_in.followed_users, username)
              }
              let updated =
                LoggedInModel(
                  ..map_both_searches(logged_in, fn(search) {
                    update_search_follow_state(search, username, True)
                  }),
                  followed_users: next_followed,
                )
              #(LoggedIn(updated), refresh_after_follow_change(updated))
            }
            Error(_) -> #(
              LoggedIn(
                map_both_searches(logged_in, fn(search) {
                  clear_pending_search_user(search, username)
                }),
              )
                |> set_error("failed following user"),
              effect.none(),
            )
          }
      }
    ServerUnfollowedFromSearch(username:, res:) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case res {
            Ok(_) -> {
              let updated =
                LoggedInModel(
                  ..map_both_searches(logged_in, fn(search) {
                    update_search_follow_state(search, username, False)
                  }),
                  followed_users: list.filter(logged_in.followed_users, fn(u) {
                    u != username
                  }),
                )
              #(LoggedIn(updated), refresh_after_follow_change(updated))
            }
            Error(_) -> #(
              LoggedIn(
                map_both_searches(logged_in, fn(search) {
                  clear_pending_search_user(search, username)
                }),
              )
                |> set_error("failed unfollowing user"),
              effect.none(),
            )
          }
      }
    DmModalMessage(msg) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case msg {
            component.UserTypedDmDraft(value) -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  dm_modal_draft: value,
                  dm_modal_error: None,
                ),
              ),
              effect.none(),
            )
            component.UserClickedCancelDm -> #(
              LoggedIn(
                LoggedInModel(
                  ..logged_in,
                  dm_modal_post: None,
                  dm_modal_draft: "",
                  dm_modal_sending: False,
                  dm_modal_error: None,
                ),
              ),
              effect.none(),
            )
            component.UserSubmittedDm ->
              case logged_in.dm_modal_post, logged_in.ws_connected {
                Some(post), True -> {
                  let trimmed = string.trim(logged_in.dm_modal_draft)
                  case trimmed {
                    "" -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          dm_modal_error: Some("Message cannot be empty."),
                        ),
                      ),
                      effect.none(),
                    )
                    body -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          dm_modal_sending: True,
                          dm_modal_error: None,
                        ),
                      ),
                      send_ws_event(shared.SendMessage(
                        recipient_id: post.author_id,
                        body:,
                        post_id: Some(post.id),
                      )),
                    )
                  }
                }
                Some(_), False -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..logged_in,
                      dm_modal_error: Some(
                        "Messaging connection is not ready. Please try again.",
                      ),
                    ),
                  ),
                  effect.none(),
                )
                None, _ -> #(LoggedIn(logged_in), effect.none())
              }
          }
      }
    MessagesPageMessage(msg) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case msg {
            messages.UserSelectedConversation(conversation_id) -> {
              let next_conversations =
                list.map(logged_in.conversations, fn(conv) {
                  case conv.id == conversation_id {
                    True ->
                      shared.ConversationSummary(..conv, unread_count: 0)
                    False -> conv
                  }
                })
              let read_effect = case logged_in.ws_connected {
                True ->
                  send_ws_event(shared.MarkConversationRead(conversation_id:))
                False ->
                  api.mark_conversation_read(
                    conversation_id,
                    ServerMarkedConversationRead,
                  )
              }
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    conversations: next_conversations,
                    active_conversation_id: Some(conversation_id),
                    active_messages: [],
                    loading_messages: True,
                    dm_error: None,
                  ),
                ),
                effect.batch([
                  api.fetch_conversation_messages(
                    conversation_id,
                    ServerReturnedConversationMessages(
                      conversation_id:,
                      res: _,
                    ),
                  ),
                  read_effect,
                ]),
              )
            }
            messages.UserTypedMessage(value) -> #(
              LoggedIn(
                LoggedInModel(..logged_in, chat_draft: value, dm_error: None),
              ),
              effect.none(),
            )
            messages.UserSubmittedMessage ->
              case logged_in.active_conversation_id, logged_in.ws_connected {
                Some(active_id), True -> {
                  let active_conv =
                    list.find(logged_in.conversations, fn(c) {
                      c.id == active_id
                    })
                  let trimmed = string.trim(logged_in.chat_draft)
                  case active_conv, trimmed {
                    Ok(conv), body if body != "" -> #(
                      LoggedIn(
                        LoggedInModel(
                          ..logged_in,
                          sending_chat: True,
                          dm_error: None,
                        ),
                      ),
                      send_ws_event(shared.SendMessage(
                        recipient_id: conv.other_user_id,
                        body:,
                        post_id: None,
                      )),
                    )
                    _, _ -> #(LoggedIn(logged_in), effect.none())
                  }
                }
                _, False -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..logged_in,
                      dm_error: Some(
                        "Messaging connection is not ready. Reconnecting...",
                      ),
                    ),
                  ),
                  effect.none(),
                )
                None, _ -> #(LoggedIn(logged_in), effect.none())
              }
          }
      }
    WsOpened ->
      case model {
        LoggedIn(logged_in) -> #(
          LoggedIn(LoggedInModel(..logged_in, ws_connected: True)),
          api.fetch_conversations(ServerReturnedConversations),
        )
        Public(_) -> #(model, effect.none())
      }
    WsErrored(_) ->
      case model {
        LoggedIn(logged_in) -> #(
          LoggedIn(LoggedInModel(..logged_in, ws_connected: False)),
          effect.none(),
        )
        Public(_) -> #(model, effect.none())
      }
    WsReceived(frame) ->
      case model, frame {
        LoggedIn(logged_in), off_topic.TextFrame(raw) ->
          handle_ws_server_text(logged_in, raw)
        _, _ -> #(model, effect.none())
      }
    ServerReturnedConversations(res) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case res {
            Ok(conversations) -> {
              let next_active = case
                logged_in.active_conversation_id,
                logged_in.shared_state.current_route,
                conversations
              {
                Some(id), _, _ -> Some(id)
                None, route.Messages(_), [first, ..] -> Some(first.id)
                _, _, _ -> None
              }
              let load_effect = case
                logged_in.active_conversation_id,
                next_active,
                logged_in.shared_state.current_route
              {
                None, Some(conv_id), route.Messages(_) ->
                  effect.batch([
                    api.fetch_conversation_messages(
                      conv_id,
                      ServerReturnedConversationMessages(
                        conversation_id: conv_id,
                        res: _,
                      ),
                    ),
                    api.mark_conversation_read(
                      conv_id,
                      ServerMarkedConversationRead,
                    ),
                  ])
                _, _, _ -> effect.none()
              }
              #(
                LoggedIn(
                  LoggedInModel(
                    ..logged_in,
                    conversations:,
                    active_conversation_id: next_active,
                    loading_conversations: False,
                    loading_messages: case
                      logged_in.active_conversation_id,
                      next_active,
                      logged_in.shared_state.current_route
                    {
                      None, Some(_), route.Messages(_) -> True
                      _, _, _ -> logged_in.loading_messages
                    },
                  ),
                ),
                load_effect,
              )
            }
            Error(_) -> #(
              LoggedIn(LoggedInModel(..logged_in, loading_conversations: False)),
              effect.none(),
            )
          }
      }
    ServerReturnedConversationMessages(conversation_id:, res:) ->
      case model {
        Public(_) -> #(model, effect.none())
        LoggedIn(logged_in) ->
          case logged_in.active_conversation_id == Some(conversation_id) {
            False -> #(LoggedIn(logged_in), effect.none())
            True ->
              case res {
                Ok(msgs) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..logged_in,
                      active_messages: msgs,
                      loading_messages: False,
                    ),
                  ),
                  effect.none(),
                )
                Error(err) -> #(
                  LoggedIn(
                    LoggedInModel(
                      ..logged_in,
                      loading_messages: False,
                      dm_error: Some(api.error_to_string(err)),
                    ),
                  ),
                  effect.none(),
                )
              }
          }
      }
    ServerMarkedConversationRead(_) -> #(model, effect.none())
  }
}

fn handle_ws_server_text(
  logged_in: LoggedInModel,
  raw: String,
) -> #(Model, Effect(Message)) {
  case json.parse(raw, shared.ws_server_event_decoder()) {
    Error(_) -> #(LoggedIn(logged_in), effect.none())
    Ok(shared.WsPong) -> #(LoggedIn(logged_in), effect.none())
    Ok(shared.WsError(message:)) -> #(
      LoggedIn(
        LoggedInModel(
          ..logged_in,
          sending_chat: False,
          dm_error: Some(message),
          dm_modal_sending: False,
          dm_modal_error: case logged_in.dm_modal_post {
            Some(_) -> Some(message)
            None -> logged_in.dm_modal_error
          },
        ),
      ),
      effect.none(),
    )
    Ok(shared.ConversationRead(conversation_id:, reader_id:, read_at:)) -> {
      let is_self = case logged_in.current_user {
        Some(user) -> user.id == reader_id
        None -> False
      }
      let next_conversations = case is_self {
        True ->
          list.map(logged_in.conversations, fn(conv) {
            case conv.id == conversation_id {
              True -> shared.ConversationSummary(..conv, unread_count: 0)
              False -> conv
            }
          })
        False -> logged_in.conversations
      }
      let next_messages = case
        logged_in.active_conversation_id == Some(conversation_id)
      {
        True ->
          list.map(logged_in.active_messages, fn(msg) {
            case msg.sender_id != reader_id && option.is_none(msg.read_at) {
              True -> shared.DirectMessage(..msg, read_at: Some(read_at))
              False -> msg
            }
          })
        False -> logged_in.active_messages
      }
      #(
        LoggedIn(
          LoggedInModel(
            ..logged_in,
            conversations: next_conversations,
            active_messages: next_messages,
          ),
        ),
        effect.none(),
      )
    }
    Ok(shared.NewMessage(message:, conversation:)) -> {
      let is_from_me = case logged_in.current_user {
        Some(user) -> user.id == message.sender_id
        None -> False
      }
      let is_active_open = case
        logged_in.shared_state.current_route,
        logged_in.active_conversation_id
      {
        route.Messages(_), Some(id) -> id == message.conversation_id
        _, _ -> False
      }

      let adjusted_conv = case is_active_open && !is_from_me {
        True -> shared.ConversationSummary(..conversation, unread_count: 0)
        False -> conversation
      }

      let next_conversations =
        upsert_conversation(logged_in.conversations, adjusted_conv)

      let next_messages = case
        logged_in.active_conversation_id == Some(message.conversation_id)
      {
        True -> {
          let already_exists =
            list.any(logged_in.active_messages, fn(m) { m.id == message.id })
          case already_exists {
            True -> logged_in.active_messages
            False -> list.append(logged_in.active_messages, [message])
          }
        }
        False -> logged_in.active_messages
      }

      let #(dm_modal_post, dm_modal_draft, dm_modal_sending, dm_modal_error) = case
        is_from_me && logged_in.dm_modal_sending
      {
        True -> #(None, "", False, None)
        False -> #(
          logged_in.dm_modal_post,
          logged_in.dm_modal_draft,
          logged_in.dm_modal_sending,
          logged_in.dm_modal_error,
        )
      }

      let #(chat_draft, sending_chat) = case
        is_from_me
        && logged_in.sending_chat
        && logged_in.active_conversation_id == Some(message.conversation_id)
      {
        True -> #("", False)
        False -> #(logged_in.chat_draft, logged_in.sending_chat)
      }

      let read_effect = case is_active_open && !is_from_me {
        True ->
          send_ws_event(shared.MarkConversationRead(
            conversation_id: message.conversation_id,
          ))
        False -> effect.none()
      }

      #(
        LoggedIn(
          LoggedInModel(
            ..logged_in,
            conversations: next_conversations,
            active_messages: next_messages,
            chat_draft:,
            sending_chat:,
            dm_modal_post:,
            dm_modal_draft:,
            dm_modal_sending:,
            dm_modal_error:,
          ),
        ),
        read_effect,
      )
    }
  }
}

fn public_layout(
  _model: PublicModel,
  view: Element(a),
  message: fn(a) -> Message,
) -> Element(Message) {
  element.fragment([
    html.div(
      [
        attribute.class("bg-dripple-base text-dripple-text"),
        attribute.class("min-h-dvh p-4"),
      ],
      [
        component.navbar(None, None) |> element.map(NavbarMessage),
        view |> element.map(message),
      ],
    ),
  ])
}

fn layout(
  model: LoggedInModel,
  view: Element(a),
  message: fn(a) -> Message,
) -> Element(Message) {
  element.fragment([
    html.div(
      [
        attribute.class("bg-dripple-base text-dripple-text"),
        attribute.class("min-h-dvh p-4"),
      ],
      [
        component.navbar(model.current_user, Some(model.navbar_search))
          |> element.map(NavbarMessage),
        html.div(
          [
            attribute.class(
              "mt-4 flex flex-col lg:flex-row lg:items-start gap-4 lg:gap-6",
            ),
          ],
          [
            case model.current_user {
              Some(_) ->
                component.action_list(
                  model.shared_state.current_route,
                  total_unread_dms(model.conversations),
                )
              None -> element.none()
            },
            html.main([attribute.class("flex-1 min-w-0")], [
              view |> element.map(message),
            ]),
          ],
        ),
        case model.show_report_modal {
          True ->
            case model.pending_report {
              Some(username) ->
                component.report_modal(username) |> element.map(ReportMessage)
              None -> element.none()
            }
          False -> element.none()
        },
        case model.dm_modal_post {
          Some(post) ->
            component.dm_modal(
              post,
              model.dm_modal_draft,
              model.dm_modal_sending,
              model.dm_modal_error,
              model.ws_connected,
            )
            |> element.map(DmModalMessage)
          None -> element.none()
        },
      ],
    ),
  ])
}

fn view_logged_in(model: LoggedInModel) {
  case model.shared_state.current_route {
    route.Home ->
      layout(
        model,
        home.view(home.Model(
          auth_user: model.current_user,
          posts: model.posts,
          pagination: model.home_pagination,
          loading: model.shared_state.loading_posts,
          post_action: component.PostActionModel(
            reposted_posts: model.reposted_posts,
            shared_posts: model.shared_state.shared_posts,
            reported_users: model.reported_users,
            deleting_posts: model.deleting_posts,
            bookmarked_posts: model.bookmarked_post_ids,
            pending_bookmarks: model.pending_bookmarks,
          ),
        )),
        HomeMessage,
      )

    route.CreatePost ->
      layout(
        model,
        create_post.view(case model.shared_state.page_model {
          page_model.CreatePost(page) -> page
          _ -> create_post.init()
        }),
        CreatePostMessage,
      )
    route.Following ->
      layout(
        model,
        follow.view(follow.Model(
          usernames: model.followed_users,
          search: model.following_search,
        )),
        FollowingMessage,
      )
    route.Profile ->
      layout(
        model,
        profile.view(profile.Model(
          profile: model.shared_state.profile,
          post_action: component.PostActionModel(
            reposted_posts: model.reposted_posts,
            shared_posts: model.shared_state.shared_posts,
            reported_users: model.reported_users,
            deleting_posts: model.deleting_posts,
            bookmarked_posts: model.bookmarked_post_ids,
            pending_bookmarks: model.pending_bookmarks,
          ),
          current_user: model.current_user,
          loading: model.shared_state.loading_posts,
          editing_bio: model.editing_bio,
          bio_draft: model.bio_draft,
          saving_bio: model.saving_bio,
          bio_error: model.bio_error,
        )),
        ProfileMessage,
      )
    route.Bookmarks ->
      layout(
        model,
        bookmarks.view(bookmarks.Model(
          auth_user: model.current_user,
          bookmarks: model.bookmarks,
          pagination: model.bookmarks_pagination,
          loading: model.shared_state.loading_posts,
          post_action: component.PostActionModel(
            reposted_posts: model.reposted_posts,
            shared_posts: model.shared_state.shared_posts,
            reported_users: model.reported_users,
            deleting_posts: model.deleting_posts,
            bookmarked_posts: model.bookmarked_post_ids,
            pending_bookmarks: model.pending_bookmarks,
          ),
        )),
        BookmarksMessage,
      )
    route.User(_) ->
      layout(
        model,
        user.view(user.Model(
          profile: model.shared_state.profile,
          current_user: model.current_user,
          post_action: component.PostActionModel(
            reposted_posts: model.reposted_posts,
            shared_posts: model.shared_state.shared_posts,
            reported_users: model.reported_users,
            deleting_posts: model.deleting_posts,
            bookmarked_posts: model.bookmarked_post_ids,
            pending_bookmarks: model.pending_bookmarks,
          ),
          loading: model.shared_state.loading_posts,
        )),
        UserProfileMessage,
      )
    route.Login -> element.none()
    route.Register -> element.none()
    route.Logout -> element.none()
    route.NotFound -> element.none()
    route.Activate(_) -> element.none()
    route.Report ->
      layout(
        model,
        report.view(report.Model(
          current_user: model.current_user,
          reports: model.reports,
        )),
        ReportPageMessage,
      )
    route.Messages(_) ->
      layout(
        model,
        messages.view(messages.Model(
          current_user: model.current_user,
          conversations: model.conversations,
          active_conversation_id: model.active_conversation_id,
          messages: model.active_messages,
          loading_conversations: model.loading_conversations,
          loading_messages: model.loading_messages,
          draft: model.chat_draft,
          sending: model.sending_chat,
          error: model.dm_error,
          ws_connected: model.ws_connected,
        )),
        MessagesPageMessage,
      )
    route.Settings ->
      layout(
        model,
        settings.view(settings.Model(active_theme: model.shared_state.theme)),
        SettingsMessage,
      )
  }
}

fn view_public(model: PublicModel) {
  case model.shared_state.current_route {
    route.Login ->
      public_layout(
        model,
        login.view(case model.shared_state.page_model {
          page_model.Login(model) -> model
          _ -> login.Model(form: login.login_form(), error: None)
        }),
        LoginMessage,
      )
    route.Register ->
      public_layout(
        model,
        register.view(case model.shared_state.page_model {
          page_model.Register(model) -> model
          _ -> register.FormPage(register.register_form())
        }),
        RegisterMessage,
      )
    route.User(_) ->
      public_layout(
        model,
        user.view(user.Model(
          profile: model.shared_state.profile,
          current_user: None,
          post_action: component.PostActionModel(
            reposted_posts: [],
            shared_posts: model.shared_state.shared_posts,
            reported_users: [],
            deleting_posts: [],
            bookmarked_posts: [],
            pending_bookmarks: [],
          ),
          loading: model.shared_state.loading_posts,
        )),
        UserProfileMessage,
      )
    route.Activate(_) ->
      public_layout(
        model,
        activate.view(activate.Model(token: model.token)),
        ActivateMessage,
      )
    route.Settings ->
      public_layout(
        model,
        settings.view(settings.Model(active_theme: model.shared_state.theme)),
        SettingsMessage,
      )
    route.Logout
    | route.Following
    | route.CreatePost
    | route.Home
    | route.Profile
    | route.Bookmarks
    | route.NotFound
    | route.Report
    | route.Messages(_) -> element.none()
  }
}

fn view(model: Model) -> Element(Message) {
  case model {
    LoggedIn(model) -> view_logged_in(model)
    Public(model) -> view_public(model)
  }
}

fn copy_link(dispatch: fn(Message) -> Nil, link: String) -> Nil {
  clipboard.write_text(link)
  |> promise.map(LinkCopied)
  |> promise.tap(dispatch)

  Nil
}

@external(javascript, "./client.ffi.mjs", "update_page_query")
fn update_page_query(page: Int) -> Nil

@external(javascript, "./client.ffi.mjs", "scroll_to_top")
fn scroll_to_top() -> Nil

@external(javascript, "./client.ffi.mjs", "delay")
fn delay(ms: Int, callback: fn() -> Nil) -> Nil

@external(javascript, "./client.ffi.mjs", "load_theme")
fn load_theme() -> String

@external(javascript, "./client.ffi.mjs", "apply_theme")
fn apply_theme(theme: String) -> Nil

fn apply_theme_effect(selected: theme.Theme) -> Effect(Message) {
  effect.from(fn(_) { apply_theme(theme.to_string(selected)) })
}

fn schedule_search_debounce(
  target: SearchTarget,
  request_id: Int,
  query: String,
) -> Effect(Message) {
  effect.from(fn(dispatch) {
    delay(250, fn() {
      dispatch(UserSearchDebounceElapsed(target:, request_id:, query:))
    })
  })
}
