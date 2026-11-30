import client/component
import client/page/activate
import client/page/create_post
import client/page/follow
import client/page/home
import client/page/login
import client/page/profile
import client/page/register
import client/page/report
import client/page/user
import client/page_model
import client/route
import gleam/dynamic/decode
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
import plinth/browser/clipboard
import rsvp
import shared

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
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
    reports: List(shared.Report),
    navbar_search: component.UserSearchModel,
    following_search: component.UserSearchModel,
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

  HomeMessage(home.Message)
  LoginMessage(login.Message)
  RegisterMessage(register.Message)
  CreatePostMessage(create_post.Message)
  UserProfileMessage(user.Message)
  ActivateMessage(activate.Message)
  FollowingMessage(follow.Message)
  ProfileMessage(profile.Message)
  ReportPageMessage(report.Message)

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
  let route_effect = case initial_route {
    route.Profile
    | route.CreatePost
    | route.Home
    | route.Following
    | route.Report -> get_auth_user()
    _ -> get_optional_auth_user()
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
    )

  Public(PublicModel(shared_state: empty_shared_state, token: None))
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
      reports: [],
      navbar_search: component.empty_user_search(),
      following_search: component.empty_user_search(),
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
          delete_post(id),
        )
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
    route.Home -> fetch_posts(1)
    route.Following ->
      follow.fetch_followed_users() |> effect.map(FollowingMessage)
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
              follow_user_from_search(username),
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
              unfollow_user_from_search(username),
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
        component.UserClickedLogout -> #(model, logout())
        component.SearchMessage(search_msg) ->
          handle_user_search_message(model, NavbarSearch, search_msg)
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
              create_post.repost(post) |> effect.map(CreatePostMessage),
            )
            Public(_) -> #(model, effect.none())
          }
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
                fetch_posts(next_page),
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
                Public(_) -> {
                  #(model, login.do_login(login) |> effect.map(LoginMessage))
                }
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
                    fetch_posts(1),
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
                          error: Some(rsvp_error_to_string(err)),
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
              register.register(form) |> effect.map(RegisterMessage),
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
                create_post.fetch_preview(url)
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
                create_post.save_post(
                  page.title_input,
                  page.body_input,
                  page.selected_image,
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
                    fetch_posts(1),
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
              create_post.repost(post) |> effect.map(CreatePostMessage),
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
          set_error(model, rsvp_error_to_string(err)),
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
                  profile.fetch_auth_user_profile(
                    model.shared_state.current_page,
                  )
                    |> effect.map(ProfileMessage),
                )
                route.Following -> #(
                  set_user(model, user) |> set_route(route.Following),
                  follow.fetch_followed_users() |> effect.map(FollowingMessage),
                )
                route.Report -> #(
                  set_user(model, user) |> set_route(route.Report),
                  report.fetch_pending_reports()
                    |> effect.map(ReportPageMessage),
                )
                route.Login | route.Home -> #(
                  set_user(model, user)
                    |> set_route(route.Home)
                    |> set_loading_posts(True),
                  effect.batch([
                    fetch_posts(model.shared_state.current_page),
                    fetch_reported_users(),
                  ]),
                )
                _ -> #(set_user(model, user), effect.none())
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
                |> set_error(rsvp_error_to_string(err)),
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
              user.follow_user(username) |> effect.map(UserProfileMessage),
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
          user.unfollow_user(username) |> effect.map(UserProfileMessage),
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
                    fetch_profile(username, next_page),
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
                    fetch_profile(username, next_page),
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
                  create_post.repost(post) |> effect.map(CreatePostMessage),
                )
                Public(_) -> #(model, effect.none())
              }
            }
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
          activate.activate_user(token) |> effect.map(ActivateMessage),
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
              user.unfollow_user(username) |> effect.map(UserProfileMessage),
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
                profile.fetch_auth_user_profile(next_page)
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
            component.UserClickedReportButton(_) -> #(model, effect.none())
            component.UserClickedDeletePostButton(id:) ->
              handle_delete_post(model, id)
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
                    fetch_profile(username, model.shared_state.current_page),
                    fetch_reported_users(),
                  ]),
                )
                _ -> #(set_user(model, user), effect.none())
              }
          }
        Error(err) ->
          case model {
            LoggedIn(model) -> #(
              LoggedIn(LoggedInModel(..model, current_user: None))
                |> set_error(rsvp_error_to_string(err)),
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
                  report_user(report.reportee, report.reason),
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
              set_error(model, rsvp_error_to_string(err)),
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
          set_error(model, rsvp_error_to_string(err)),
          effect.none(),
        )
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
              set_error(model, rsvp_error_to_string(err)),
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
              report.mute_user(username) |> effect.map(ReportPageMessage),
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
              report.ban_user(username) |> effect.map(ReportPageMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        report.UserClickedDismissButton(report_id:) -> {
          case model {
            LoggedIn(_) -> #(
              model,
              report.dismiss_report(report_id) |> effect.map(ReportPageMessage),
            )
            Public(_) -> #(model, effect.none())
          }
        }
        report.ServerBannedUser(res) ->
          case res {
            Ok(_) -> #(
              model,
              report.fetch_pending_reports() |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, rsvp_error_to_string(err)),
              effect.none(),
            )
          }
        report.ServerMutedUser(res) ->
          case res {
            Ok(_) -> #(
              model,
              report.fetch_pending_reports() |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, rsvp_error_to_string(err)),
              effect.none(),
            )
          }
        report.ServerDismissedReport(res) ->
          case res {
            Ok(_) -> #(
              model,
              report.fetch_pending_reports() |> effect.map(ReportPageMessage),
            )
            Error(err) -> #(
              set_error(model, rsvp_error_to_string(err)),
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
                  #(set_loading_posts(model, True), fetch_posts(target_page))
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
                    profile.fetch_auth_user_profile(target_page)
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
                    fetch_profile(username, target_page),
                  )
                }
                _ -> #(model, effect.none())
              }
            Public(_) -> #(model, effect.none())
          }
        Error(err) -> #(
          set_error(model, rsvp_error_to_string(err)),
          effect.none(),
        )
      }
    }
    UserSearchDebounceElapsed(target:, request_id:, query:) ->
      case model {
        LoggedIn(logged_in) -> {
          let current = get_search_model(logged_in, target)
          case current.request_id == request_id {
            True -> #(LoggedIn(logged_in), search_users(target, request_id, query))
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
        case model.current_user {
          Some(_) -> component.action_list(model.shared_state.current_route)
          None -> element.none()
        },
        view |> element.map(message),
        case model.show_report_modal {
          True ->
            case model.pending_report {
              Some(username) ->
                component.report_modal(username) |> element.map(ReportMessage)
              None -> element.none()
            }
          False -> element.none()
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
          ),
          current_user: model.current_user,
          loading: model.shared_state.loading_posts,
        )),
        ProfileMessage,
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
    route.Logout
    | route.Following
    | route.CreatePost
    | route.Home
    | route.Profile
    | route.NotFound
    | route.Report -> element.none()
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

fn get_optional_auth_user() -> Effect(Message) {
  let url = "/v1/session"
  let decoder = {
    use user <- decode.field("user", shared.auth_user_decoder())
    decode.success(user)
  }
  let handler = rsvp.expect_json(decoder, ServerReturnedOptionalAuthUser)

  rsvp.get(url, handler)
}

fn get_auth_user() -> Effect(Message) {
  let url = "/v1/me"
  let decoder = {
    use user <- decode.field("user", shared.auth_user_decoder())
    decode.success(user)
  }
  let handler = rsvp.expect_json(decoder, ServerReturnedAuthUser)

  rsvp.get(url, handler)
}

fn fetch_posts(page: Int) -> Effect(Message) {
  let url =
    "/v1/posts?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler =
    rsvp.expect_json(shared.paginated_posts_decoder(), ServerReturnedPostList)

  rsvp.get(url, handler)
}

fn fetch_profile(username: String, page: Int) -> Effect(Message) {
  let url =
    "/v1/users/"
    <> username
    <> "?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler =
    rsvp.expect_json(shared.user_profile_decoder(), ServerReturnedUserProfile)

  rsvp.get(url, handler)
}

@external(javascript, "./client.ffi.mjs", "update_page_query")
fn update_page_query(page: Int) -> Nil

@external(javascript, "./client.ffi.mjs", "scroll_to_top")
fn scroll_to_top() -> Nil

@external(javascript, "./client.ffi.mjs", "delay")
fn delay(ms: Int, callback: fn() -> Nil) -> Nil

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

fn search_users(
  target: SearchTarget,
  request_id: Int,
  query: String,
) -> Effect(Message) {
  let url = "/v1/users?q=" <> uri.percent_encode(query) <> "&limit=10"
  let handler =
    rsvp.expect_json(
      shared.user_search_results_decoder(),
      ServerReturnedUserSearch(target:, request_id:, res: _),
    )

  rsvp.get(url, handler)
}

fn follow_user_from_search(username: String) -> Effect(Message) {
  let url = "/v1/users/" <> uri.percent_encode(username) <> "/followers"
  let handler =
    rsvp.expect_ok_response(ServerFollowedFromSearch(username:, res: _))

  rsvp.post(url, json.null(), handler)
}

fn unfollow_user_from_search(username: String) -> Effect(Message) {
  let url = "/v1/users/" <> uri.percent_encode(username) <> "/followers"
  let handler =
    rsvp.expect_ok_response(ServerUnfollowedFromSearch(username:, res: _))

  rsvp.delete(url, json.null(), handler)
}

fn report_user(reportee: String, reason: String) {
  let url = "/v1/reports"
  let body =
    json.object([
      #("reportee", json.string(reportee)),
      #("reason", json.string(reason)),
    ])
  let handler = rsvp.expect_ok_response(ServerCreatedReport)

  rsvp.post(url, body, handler)
}

fn fetch_reported_users() {
  let url = "/v1/me/reports"
  let decoder = {
    use reported_users <- decode.field(
      "reported_users",
      decode.list(decode.string),
    )
    decode.success(reported_users)
  }
  let handler = rsvp.expect_json(decoder, ServerReturnedReportedUsers)

  rsvp.get(url, handler)
}

fn delete_post(id: String) {
  let url = "/v1/posts/" <> id
  let handler = rsvp.expect_ok_response(ServerDeletedPost(id, _))

  rsvp.delete(url, json.null(), handler)
}

fn logout() -> Effect(Message) {
  let url = "/v1/tokens"
  let handler = rsvp.expect_ok_response(ServerLoggedOutUser)
  let body = json.null()

  rsvp.delete(url, body, handler)
}

fn rsvp_error_to_string(err: rsvp.Error(String)) {
  case err {
    rsvp.BadBody -> "bad body"
    rsvp.BadUrl(url) -> "bad url: " <> url
    rsvp.HttpError(res) -> {
      case json.parse(res.body, shared.decode_error_response()) {
        Ok(err) -> err
        Error(_) -> "failed decoding error"
      }
    }
    rsvp.JsonError(_) -> "json error"
    rsvp.NetworkError -> "network error"
    rsvp.UnhandledResponse(_) -> "unhandled response"
  }
}
