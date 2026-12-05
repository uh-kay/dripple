import client/icon
import client/route
import client/style
import formal/form
import gleam/dynamic/decode
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/time/timestamp
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import shared

pub type PostActionMessage {
  UserClickedShareButton(post_id: String, text: String)
  UserClickedRepostButton(post: DisplayPost)
  UserClickedMessageButton(post: DisplayPost)
  UserClickedBookmarkButton(post_id: Int)
  UserClickedReportButton(username: String)
  UserClickedDeletePostButton(id: String)
}

pub type DmModalMessage {
  UserTypedDmDraft(String)
  UserClickedCancelDm
  UserSubmittedDm
}

pub type UserSearchModel {
  UserSearchModel(
    query: String,
    results: List(shared.UserSearchResult),
    loading: Bool,
    open: Bool,
    pending_usernames: List(String),
    request_id: Int,
  )
}

pub fn empty_user_search() -> UserSearchModel {
  UserSearchModel(
    query: "",
    results: [],
    loading: False,
    open: False,
    pending_usernames: [],
    request_id: 0,
  )
}

pub type UserSearchMessage {
  UserTypedSearch(String)
  UserFocusedSearch
  UserClosedSearch
  UserClearedSearch
  UserClickedSearchFollow(String)
  UserClickedSearchUnfollow(String)
}

pub type NavbarMessage {
  UserClickedLogin
  UserClickedRegister
  UserClickedCreatePost
  UserClickedLogout
  SearchMessage(UserSearchMessage)
}

pub type ReportMessage {
  UserClickedCancel
  UserSubmittedReportForm(Result(CreateReport, form.Form(CreateReport)))
}

pub type PostActionModel {
  PostActionModel(
    reposted_posts: List(String),
    shared_posts: List(String),
    reported_users: List(String),
    deleting_posts: List(String),
    bookmarked_posts: List(Int),
    pending_bookmarks: List(Int),
  )
}

pub fn navbar(
  current_user: option.Option(shared.AuthUser),
  search_model: option.Option(UserSearchModel),
) {
  html.nav(
    [
      attribute.class(
        "flex flex-wrap gap-x-4 gap-y-2 py-2 px-4 sm:px-5 justify-between items-center rounded-2xl sm:rounded-full bg-dripple-surface border border-dripple-border",
      ),
    ],
    [
      html.a(
        [
          attribute.class(
            "font-bold text-dripple-accent hover:text-dripple-link transition-colors shrink-0",
          ),
          attribute.href("/"),
        ],
        [html.text("Dripple")],
      ),

      case current_user, search_model {
        Some(_), Some(search) ->
          navbar_user_search(search) |> element.map(SearchMessage)
        _, _ -> element.none()
      },

      html.div(
        [
          attribute.class(
            "flex items-center gap-3 sm:gap-4 shrink-0 text-sm sm:text-base whitespace-nowrap",
          ),
        ],
        case current_user {
        option.Some(user) -> {
          let show_create_post = case user.mod_action {
            Some(user_mod_action) -> user_mod_action == shared.Muted
            None -> True
          }
          [
            case show_create_post {
              True ->
                html.a(
                  [
                    event.prevent_default(event.on_click(UserClickedCreatePost)),
                    attribute.href("/posts/create"),
                    attribute.class(
                      "flex gap-1 items-center hover:text-dripple-accent transition-colors",
                    ),
                  ],
                  [icon.plus(), html.text("Create Post")],
                )
              False -> element.none()
            },

            case user.role_level >= shared.admin_level {
              True ->
                html.a(
                  [
                    attribute.href("/reports"),
                    attribute.class(
                      "flex gap-1 items-center hover:text-dripple-accent transition-colors",
                    ),
                  ],
                  [html.text("Reports")],
                )
              False -> element.none()
            },
            html.a(
              [
                event.prevent_default(event.on_click(UserClickedLogout)),
                attribute.href("/logout"),
                attribute.class("hover:text-dripple-accent transition-colors"),
              ],
              [html.text("Logout")],
            ),
          ]
        }
        None -> [
          html.a(
            [
              attribute.href("/settings"),
              attribute.class("hover:text-dripple-accent transition-colors"),
            ],
            [html.text("Settings")],
          ),
          html.a(
            [
              event.prevent_default(event.on_click(UserClickedRegister)),
              attribute.href("/register"),
              attribute.class("hover:text-dripple-accent transition-colors"),
            ],
            [html.text("Register")],
          ),
          html.a(
            [
              event.prevent_default(event.on_click(UserClickedLogin)),
              attribute.href("/login"),
              attribute.class("hover:text-dripple-accent transition-colors"),
            ],
            [html.text("Login")],
          ),
        ]
      }),
    ],
  )
}

pub type DisplayPost {
  DisplayPost(
    id: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    preview: option.Option(shared.LinkPreview),
    created_at: Int,
    author: String,
    author_id: Int,
  )
}

pub fn user_post_to_display_post(
  post: shared.UserPost,
  author: String,
  author_id: Int,
) {
  DisplayPost(
    id: post.id,
    title: post.title,
    body: post.body,
    link: post.link,
    image_url: post.image_url,
    preview: post.preview,
    created_at: post.created_at,
    author:,
    author_id:,
  )
}

pub fn followed_post_to_display_post(post: shared.FollowedUserPost) {
  DisplayPost(
    id: post.post_id,
    title: post.title,
    body: post.body,
    link: post.link,
    image_url: post.image_url,
    preview: post.preview,
    created_at: post.created_at,
    author: post.username,
    author_id: post.author_id,
  )
}

pub fn bookmarked_post_to_display_post(post: shared.BookmarkedPost) {
  DisplayPost(
    id: post.post_id,
    title: post.title,
    body: post.body,
    link: post.link,
    image_url: post.image_url,
    preview: post.preview,
    created_at: post.created_at,
    author: post.username,
    author_id: post.author_id,
  )
}

pub fn display_post_to_context(post: DisplayPost) -> shared.PostContext {
  shared.PostContext(
    id: post.id,
    title: post.title,
    body: post.body,
    link: post.link,
    image_url: post.image_url,
    author_id: post.author_id,
    author_username: post.author,
    created_at: post.created_at,
  )
}

pub fn action_list(current_route: route.Route, unread_dm_count: Int) {
  let link_class = fn(is_active: Bool) {
    let active = case is_active {
      True -> "font-bold text-dripple-accent"
      False -> "text-dripple-text"
    }

    "flex items-center gap-2 hover:text-dripple-accent transition-colors "
    <> active
  }

  let is_messages_route = case current_route {
    route.Messages(_) -> True
    _ -> False
  }

  html.nav(
    [
      attribute.attribute("aria-label", "Primary navigation"),
      attribute.class(
        "flex flex-row flex-wrap items-center justify-center gap-x-6 gap-y-2 "
        <> "px-4 py-2.5 rounded-xl bg-dripple-surface/60 border border-dripple-border/60 text-base "
        <> "lg:flex-col lg:items-start lg:justify-start lg:gap-4 lg:w-44 xl:w-52 lg:shrink-0 "
        <> "lg:bg-transparent lg:border-0 lg:p-0 lg:pl-4 xl:pl-8 lg:pt-4 lg:text-lg",
      ),
    ],
    [
      html.a(
        [
          attribute.class(link_class(current_route == route.Profile)),
          attribute.href("/profile"),
        ],
        [
          icon.square_user_round(),
          html.text("Profile"),
        ],
      ),
      html.a(
        [
          attribute.class(link_class(current_route == route.Following)),
          attribute.href("/following"),
        ],
        [
          icon.users(),
          html.text("Following"),
        ],
      ),
      html.a(
        [
          attribute.class(link_class(current_route == route.Bookmarks)),
          attribute.href("/bookmarks"),
        ],
        [
          icon.bookmark_nav(),
          html.text("Bookmarks"),
        ],
      ),
      html.a(
        [
          attribute.class(link_class(is_messages_route)),
          attribute.href("/messages"),
        ],
        [
          icon.mail(),
          html.text("Messages"),
          case unread_dm_count > 0 {
            True ->
              html.span(
                [
                  attribute.class(
                    "ml-1 px-2 py-0.5 text-xs font-semibold rounded-full bg-dripple-accent text-dripple-base",
                  ),
                ],
                [html.text(int.to_string(unread_dm_count))],
              )
            False -> element.none()
          },
        ],
      ),
      html.a(
        [
          attribute.class(link_class(current_route == route.Settings)),
          attribute.href("/settings"),
        ],
        [
          icon.settings(),
          html.text("Settings"),
        ],
      ),
    ],
  )
}

pub fn profile_list_view(profile: shared.UserProfile) {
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
        None -> element.none()
      },
    ],
  )
}

pub fn post_list_view(
  user user: option.Option(shared.AuthUser),
  posts posts: List(DisplayPost),
  model model: PostActionModel,
) {
  post_list_view_with_empty_message(
    user:,
    posts:,
    model:,
    empty_message: "Follow a user to see their posts.",
  )
}

pub fn post_list_view_with_empty_message(
  user user: option.Option(shared.AuthUser),
  posts posts: List(DisplayPost),
  model model: PostActionModel,
  empty_message empty_message: String,
) {
  html.div([attribute.class("max-w-2xl w-full min-w-0")], [
    case posts {
      [] ->
        html.p([attribute.class("mt-6 text-dripple-muted")], [
          html.text(empty_message),
        ])
      [_, ..] -> {
        let groups = group_post_by_date(posts)
        html.ul(
          [],
          list.map(groups, fn(group) {
            let #(day_key, posts) = group
            let ts = timestamp.from_unix_seconds(day_key * 86_400)
            html.li([attribute.class("mt-8")], [
              html.p(
                [
                  attribute.class(
                    "text-xs font-semibold uppercase tracking-wider text-dripple-link mb-2",
                  ),
                ],
                [html.text(shared.format_day(ts))],
              ),
              html.ul(
                [attribute.class("space-y-4")],
                list.map(posts, fn(post) {
                  html.li(
                    [
                      attribute.class(
                        "bg-dripple-surface border border-dripple-border rounded-xl p-4",
                      ),
                    ],
                    [
                      case user {
                        Some(user) ->
                          case post.author_id == user.id {
                            True -> element.none()
                            False ->
                              html.p(
                                [
                                  attribute.class(
                                    "pb-2 text-sm text-dripple-muted",
                                  ),
                                ],
                                [
                                  html.a(
                                    [
                                      attribute.class(
                                        "hover:text-dripple-link transition-colors",
                                      ),
                                      attribute.href("/users/" <> post.author),
                                    ],
                                    [html.text("@" <> post.author)],
                                  ),
                                ],
                              )
                          }
                        None -> element.none()
                      },
                      post_content_view(post),
                      post_action_buttons(user, post, model),
                    ],
                  )
                }),
              ),
            ])
          }),
        )
      }
    },
  ])
}

pub fn post_action_buttons(
  user: option.Option(shared.AuthUser),
  post: DisplayPost,
  model: PostActionModel,
) {
  let is_author = case user {
    Some(user) -> user.id == post.author_id
    None -> False
  }

  let can_perform_action = fn(
    user: option.Option(shared.AuthUser),
    mod_action: shared.ModAction,
  ) {
    case user {
      Some(user) ->
        case user.mod_action {
          Some(user_mod_action) -> user_mod_action != mod_action
          None -> True
        }
      None -> False
    }
  }

  let is_admin = case user {
    Some(user) -> user.role_level == shared.admin_level
    None -> False
  }

  let post_id = int.to_string(post.id)

  let is_reported = list.contains(model.reported_users, post.author)
  let has_report_button =
    can_perform_action(user, shared.Muted) && !is_author && is_admin

  let is_reposted = list.contains(model.reposted_posts, post_id)
  let has_repost_button = can_perform_action(user, shared.Banned) && !is_author

  let has_message_button = case user {
    Some(u) -> !is_author && option.is_none(u.mod_action)
    None -> False
  }

  let is_shared = list.contains(model.shared_posts, post_id)
  let share_text = case post.link {
    Some(link) -> link
    None ->
      case string.trim(post.body) {
        "" -> option.unwrap(post.title, "")
        text -> text
      }
  }

  let is_deleting = list.contains(model.deleting_posts, post_id)
  let has_delete_button = is_author || is_admin

  let is_bookmarked = list.contains(model.bookmarked_posts, post.id)
  let is_bookmark_pending = list.contains(model.pending_bookmarks, post.id)
  let has_bookmark_button = can_perform_action(user, shared.Banned)

  html.div(
    [
      attribute.class(
        "flex flex-wrap gap-x-5 gap-y-2 mt-3 pt-3 border-t border-dripple-border/60 text-sm text-dripple-muted",
      ),
    ],
    [
      case has_repost_button {
        True ->
          html.button(
            case is_reposted {
              True -> [
                attribute.class(
                  "flex items-center gap-1.5 group cursor-not-allowed",
                ),
              ]
              False -> [
                event.on_click(UserClickedRepostButton(post)),
                attribute.class(
                  "flex items-center gap-1.5 group hover:cursor-pointer",
                ),
              ]
            },
            [
              html.div([attribute.class("relative w-5 h-5")], [
                icon.repeat(attribute.class(
                  "absolute inset-0 transition-all duration-200 "
                  <> case is_reposted {
                    True -> "opacity-0 scale-0"
                    False ->
                      "opacity-100 scale-100 group-hover:text-dripple-accent"
                  },
                )),

                icon.circle_check([
                  attribute.class(
                    "absolute inset-0 text-dripple-success transition-all "
                    <> "duration-200 "
                    <> case is_reposted {
                      True -> "opacity-100 scale-100"
                      False -> "opacity-0 scale-0"
                    },
                  ),
                ]),
              ]),
              html.p(
                [
                  attribute.class(
                    "transition-colors duration-200 "
                    <> case is_reposted {
                      True -> "text-dripple-success"
                      False ->
                        "text-dripple-muted group-hover:text-dripple-accent"
                    },
                  ),
                ],
                [
                  html.text(case is_reposted {
                    True -> "Reposted"
                    False -> "Repost"
                  }),
                ],
              ),
            ],
          )
        False -> element.none()
      },
      case has_message_button {
        True ->
          html.button(
            [
              attribute.type_("button"),
              attribute.class("flex items-center gap-1.5 cursor-pointer group"),
              event.on_click(UserClickedMessageButton(post)),
            ],
            [
              html.div([attribute.class("relative w-5 h-5")], [
                icon.message_circle([
                  attribute.class(
                    "group-hover:text-dripple-accent transition-colors duration-200",
                  ),
                ]),
              ]),
              html.p(
                [
                  attribute.class(
                    "transition-colors duration-200 group-hover:text-dripple-accent",
                  ),
                ],
                [html.text("Message")],
              ),
            ],
          )
        False -> element.none()
      },
      html.button(
        case is_shared {
          True -> [
            attribute.class("flex items-center gap-1.5 cursor-not-allowed "),
            attribute.class("text-dripple-success group"),
          ]
          False -> [
            attribute.class("flex items-center gap-1.5 cursor-pointer group"),
            event.on_click(UserClickedShareButton(post_id, share_text)),
          ]
        },
        [
          html.div([attribute.class("relative w-5 h-5")], [
            icon.share([
              attribute.class("absolute inset-0"),
              attribute.class(
                " group-hover:text-dripple-accent transition-all duration-200"
                <> case is_shared {
                  True -> " opacity-0 scale-0"
                  False -> " opacity-100 scale-100"
                },
              ),
            ]),
            icon.circle_check([
              attribute.class(
                "absolute inset-0 text-dripple-success transition-all duration-200"
                <> case is_shared {
                  True -> " opacity-100 scale-100"
                  False -> " opacity-0 scale-0"
                },
              ),
            ]),
          ]),
          html.p(
            [
              attribute.class("transition-colors duration-200"),
              attribute.class(case is_shared {
                True -> " text-dripple-success"
                False -> " group-hover:text-dripple-accent"
              }),
            ],
            [
              html.text(case is_shared {
                True -> "Shared"
                False -> "Share"
              }),
            ],
          ),
        ],
      ),
      case has_bookmark_button {
        True ->
          html.button(
            case is_bookmark_pending {
              True -> [
                attribute.type_("button"),
                attribute.disabled(True),
                attribute.class(
                  "flex items-center gap-1.5 cursor-not-allowed opacity-70",
                ),
              ]
              False -> [
                attribute.type_("button"),
                attribute.class("flex items-center gap-1.5 cursor-pointer group"),
                event.on_click(UserClickedBookmarkButton(post.id)),
              ]
            },
            [
              html.div([attribute.class("relative w-5 h-5")], [
                icon.bookmark([
                  attribute.class(
                    "absolute inset-0 transition-all duration-200 "
                    <> case is_bookmarked {
                      True -> "opacity-0 scale-0"
                      False ->
                        "opacity-100 scale-100 group-hover:text-dripple-accent"
                    },
                  ),
                ]),
                icon.bookmark_filled([
                  attribute.class(
                    "absolute inset-0 text-dripple-accent transition-all duration-200 "
                    <> case is_bookmarked {
                      True -> "opacity-100 scale-100"
                      False -> "opacity-0 scale-0"
                    },
                  ),
                ]),
              ]),
              html.p(
                [
                  attribute.class(
                    "transition-colors duration-200 "
                    <> case is_bookmarked {
                      True -> "text-dripple-accent"
                      False -> "group-hover:text-dripple-accent"
                    },
                  ),
                ],
                [
                  html.text(case is_bookmarked {
                    True -> "Bookmarked"
                    False -> "Bookmark"
                  }),
                ],
              ),
            ],
          )
        False -> element.none()
      },
      case has_report_button {
        True ->
          html.button(
            [
              case is_reported {
                True -> attribute.disabled(True)
                False -> attribute.disabled(False)
              },
              attribute.class(
                "flex items-center gap-1.5 relative group cursor-pointer disabled:opacity-50",
              ),
              event.on_click(UserClickedReportButton(post.author)),
            ],
            [
              html.div([attribute.class("relative w-5 h-5")], [
                icon.flag([
                  attribute.class("absolute inset-0"),
                  attribute.class(
                    " group-hover:text-dripple-accent transition-all duration-200"
                    <> case is_reported {
                      True -> " opacity-0 scale-0"
                      False -> " opacity-100 scale-100"
                    },
                  ),
                ]),
                icon.circle_check([
                  attribute.class(
                    "absolute inset-0 text-dripple-success transition-all duration-200"
                    <> case is_reported {
                      True -> " opacity-100 scale-100"
                      False -> " opacity-0 scale-0"
                    },
                  ),
                ]),
              ]),
              html.p(
                [
                  attribute.class(
                    "group-hover:text-dripple-accent transition-colors",
                  ),
                ],
                [
                  html.text("Report"),
                ],
              ),
            ],
          )
        False -> element.none()
      },
      case has_delete_button {
        True ->
          html.button(
            case is_deleting {
              True -> [
                attribute.disabled(True),
                attribute.class(
                  "flex items-center gap-1.5 relative group cursor-not-allowed opacity-70 text-dripple-warning",
                ),
              ]
              False -> [
                attribute.class(
                  "flex items-center gap-1.5 relative group cursor-pointer active:scale-95 transition-transform",
                ),
                event.on_click(UserClickedDeletePostButton(post_id)),
              ]
            },
            [
              html.div([attribute.class("relative w-5 h-5")], [
                icon.trash_2([
                  attribute.class("absolute inset-0"),
                  attribute.class(
                    " group-hover:text-dripple-warning transition-all duration-200"
                    <> case is_deleting {
                      True -> " opacity-0 scale-0"
                      False -> " opacity-100 scale-100"
                    },
                  ),
                ]),
                icon.loader_circle([
                  attribute.class(
                    "absolute inset-0 text-dripple-warning transition-all duration-200"
                    <> case is_deleting {
                      True -> " opacity-100 scale-100 animate-spin"
                      False -> " opacity-0 scale-0"
                    },
                  ),
                ]),
              ]),
              html.p(
                [
                  attribute.class(
                    "transition-colors duration-200 "
                    <> case is_deleting {
                      True -> "text-dripple-warning"
                      False -> "group-hover:text-dripple-warning"
                    },
                  ),
                ],
                [
                  html.text(case is_deleting {
                    True -> "Deleting..."
                    False -> "Delete"
                  }),
                ],
              ),
            ],
          )
        False -> element.none()
      },
    ],
  )
}

fn post_content_view(post: DisplayPost) {
  let trimmed_body = string.trim(post.body)
  let previewable_link = case post.link {
    Some(link) ->
      case shared.is_previewable_url(link) {
        True -> Some(link)
        False -> None
      }
    None -> None
  }
  let body_is_only_link = case previewable_link {
    Some(link) -> trimmed_body == link
    None -> False
  }
  let show_body =
    trimmed_body != "" && !{ body_is_only_link && option.is_some(post.preview) }

  html.div([attribute.class("space-y-3")], [
    case post.title {
      Some(title) ->
        html.h3(
          [
            attribute.class(
              "font-semibold text-lg text-dripple-text break-words",
            ),
          ],
          [html.text(title)],
        )
      None -> element.none()
    },
    case show_body {
      True ->
        html.p(
          [
            attribute.class("text-dripple-text whitespace-pre-wrap break-words"),
          ],
          [html.text(post.body)],
        )
      False -> element.none()
    },
    case post.image_url {
      Some(img_url) ->
        html.div(
          [
            attribute.class(
              "rounded-xl border border-dripple-border overflow-hidden bg-dripple-base/60",
            ),
          ],
          [
            html.img([
              attribute.src(img_url),
              attribute.alt(option.unwrap(post.title, "Post image")),
              attribute.attribute("loading", "lazy"),
              attribute.class("w-full max-h-[32rem] object-contain"),
            ]),
          ],
        )
      None -> element.none()
    },
    case previewable_link {
      Some(link) -> link_preview_card(link, post.preview)
      None -> element.none()
    },
  ])
}

pub fn link_preview_card(
  link: String,
  preview: option.Option(shared.LinkPreview),
) {
  case preview {
    Some(p) -> {
      let label = option.unwrap(p.site_name, p.domain)
      let heading = option.unwrap(p.title, p.domain)

      html.a(
        [
          attribute.href(link),
          attribute.target("_blank"),
          attribute.rel("noopener noreferrer"),
          attribute.class(
            "group flex items-stretch rounded-xl border border-dripple-border "
            <> "bg-dripple-base/40 hover:bg-dripple-surface-hover "
            <> "hover:border-dripple-accent/70 transition-colors overflow-hidden",
          ),
        ],
        [
          case p.image_url {
            Some(img) ->
              html.div(
                [
                  attribute.class(
                    "w-24 h-24 sm:w-28 sm:h-28 shrink-0 bg-dripple-primary/30 overflow-hidden",
                  ),
                ],
                [
                  html.img([
                    attribute.src(img),
                    attribute.alt(heading),
                    attribute.attribute("loading", "lazy"),
                    attribute.class("w-full h-full object-cover"),
                  ]),
                ],
              )
            None -> element.none()
          },
          html.div(
            [
              attribute.class(
                "p-3 min-w-0 flex-1 flex flex-col justify-center gap-1",
              ),
            ],
            [
              html.div(
                [
                  attribute.class(
                    "flex items-center gap-1.5 text-xs text-dripple-muted min-w-0",
                  ),
                ],
                [
                  case p.favicon_url {
                    Some(fav) ->
                      html.img([
                        attribute.src(fav),
                        attribute.alt(""),
                        attribute.class("w-4 h-4 rounded-sm shrink-0"),
                      ])
                    None -> element.none()
                  },
                  html.span([attribute.class("truncate")], [html.text(label)]),
                ],
              ),
              html.p(
                [
                  attribute.class(
                    "font-semibold text-base text-dripple-text "
                    <> "group-hover:text-dripple-link truncate",
                  ),
                ],
                [html.text(heading)],
              ),
              case p.description {
                Some(desc) ->
                  html.p(
                    [
                      attribute.class("text-sm text-dripple-muted line-clamp-2"),
                    ],
                    [html.text(desc)],
                  )
                None -> element.none()
              },
            ],
          ),
        ],
      )
    }
    None ->
      html.a(
        [
          attribute.href(link),
          attribute.target("_blank"),
          attribute.rel("noopener noreferrer"),
          attribute.class(
            "group block rounded-xl border border-dripple-border "
            <> "bg-dripple-base/40 hover:bg-dripple-surface-hover "
            <> "hover:border-dripple-accent/70 transition-colors p-3",
          ),
        ],
        [
          html.p(
            [
              attribute.class(
                "text-sm text-dripple-link group-hover:underline break-all",
              ),
            ],
            [html.text(link)],
          ),
        ],
      )
  }
}

pub fn field_input(
  form: form.Form(t),
  kind: String,
  name: String,
  label: String,
  extra_attrs: List(attribute.Attribute(a)),
) {
  let errors = form.field_error_messages(form, name)

  html.div([attribute.class("mb-4")], [
    html.label([attribute.class("block mb-2 text-sm text-dripple-text")], [
      html.text(label),
    ]),
    html.input([
      attribute.class(style.dripple_input()),
      attribute.type_(kind),
      attribute.name(name),
      attribute.value(form.field_value(form, name)),
      case errors {
        [] -> attribute.none()
        _ -> attribute.aria_invalid("true")
      },
      ..extra_attrs
    ]),
    ..list.map(errors, fn(msg) {
      html.p([attribute.class("mt-1 text-sm text-dripple-warning")], [
        html.text(msg),
      ])
    })
  ])
}

pub fn radio(
  name name: String,
  value value: String,
  style style,
  extra_attrs extra_attrs: List(attribute.Attribute(a)),
) {
  html.input([
    attribute.type_("radio"),
    attribute.class(style),
    attribute.name(name),
    attribute.value(value),
    ..extra_attrs
  ])
}

pub fn textarea(
  name name,
  value value,
  style style,
  extra_attrs extra_attrs: List(attribute.Attribute(a)),
) {
  html.textarea(
    [attribute.name(name), attribute.class(style), ..extra_attrs],
    value,
  )
}

fn group_post_by_date(
  posts: List(DisplayPost),
) -> List(#(Int, List(DisplayPost))) {
  posts
  |> list.sort(fn(a, b) { int.compare(b.created_at, a.created_at) })
  |> list.chunk(fn(post) { day_key(post.created_at) })
  |> list.map(fn(group) {
    let assert [first, ..] = group
    #(day_key(first.created_at), group)
  })
}

fn day_key(unix_seconds: Int) -> Int {
  unix_seconds / 86_400
}

pub type CreateReport {
  CreateReport(reportee: String, reason: String)
}

fn create_report_form() {
  form.new({
    use reportee <- form.field("reportee", form.parse_string)
    use reason <- form.field("reason", form.parse_string)
    form.success(CreateReport(reportee:, reason:))
  })
}

pub fn report_modal(reportee: String) {
  let radio_input_class =
    "appearance-none w-4 h-4 relative border-2 border-dripple-border "
    <> "checked:border-dripple-accent rounded-full after:content-[''] "
    <> "after:absolute after:inset-[3px] after:rounded-full "
    <> "after:bg-dripple-accent after:scale-0 checked:after:scale-100 "
    <> "transition-colors cursor-pointer"

  let submitted = fn(fields) {
    create_report_form()
    |> form.add_values(fields)
    |> form.run
    |> UserSubmittedReportForm
  }

  html.div(
    [
      attribute.class(
        "bg-black/60 fixed inset-0 z-50 flex items-center justify-center p-4",
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "w-full max-w-md p-6 sm:p-8 bg-dripple-surface rounded-xl border border-dripple-border shadow-xl",
          ),
        ],
        [
          html.h2([attribute.class("text-xl font-semibold text-dripple-text")], [
            html.text("Report Profile"),
          ]),
          html.form(
            [
              event.on_submit(submitted),
              attribute.class("mt-4 flex flex-col gap-4"),
            ],
            [
              html.input([
                attribute.value(reportee),
                attribute.type_("hidden"),
                attribute.name("reportee"),
              ]),
              element.fragment(
                list.map(shared.report_reason, fn(reason) {
                  html.div([attribute.class("flex items-center gap-2")], [
                    html.input([
                      attribute.class(radio_input_class),
                      attribute.type_("radio"),
                      attribute.name("reason"),
                      attribute.value(reason),
                    ]),
                    html.label([attribute.for(reason)], [html.text(reason)]),
                  ])
                }),
              ),
              html.div([attribute.class("flex gap-4")], [
                html.button(
                  [
                    event.on_click(UserClickedCancel),
                    style.dripple_button_secondary(),
                  ],
                  [
                    html.text("Cancel"),
                  ],
                ),
                html.button(
                  [attribute.type_("submit"), style.dripple_button()],
                  [
                    html.text("Submit"),
                  ],
                ),
              ]),
            ],
          ),
        ],
      ),
    ],
  )
}

pub fn post_context_card(post: shared.PostContext) {
  let snippet = case string.length(post.body) > 160 {
    True -> string.slice(post.body, 0, 160) <> "..."
    False -> post.body
  }

  html.div(
    [
      attribute.class(
        "rounded-lg border border-dripple-border bg-dripple-base/60 p-3 text-left space-y-1.5",
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "flex items-center justify-between gap-2 text-xs text-dripple-muted",
          ),
        ],
        [
          html.a(
            [
              attribute.href("/users/" <> post.author_username),
              attribute.class(
                "font-medium text-dripple-link hover:underline truncate",
              ),
            ],
            [html.text("@" <> post.author_username)],
          ),
          html.span([attribute.class("shrink-0")], [
            html.text(
              shared.format_day(timestamp.from_unix_seconds(post.created_at)),
            ),
          ]),
        ],
      ),
      case post.title {
        Some(title) ->
          html.p(
            [
              attribute.class(
                "text-sm font-semibold text-dripple-text break-words",
              ),
            ],
            [html.text(title)],
          )
        None -> element.none()
      },
      case string.trim(snippet) {
        "" -> element.none()
        text ->
          html.p(
            [
              attribute.class(
                "text-xs text-dripple-text/90 whitespace-pre-wrap break-words",
              ),
            ],
            [html.text(text)],
          )
      },
      case post.image_url {
        Some(img) ->
          html.img([
            attribute.src(img),
            attribute.alt(option.unwrap(post.title, "Post image")),
            attribute.class(
              "mt-1 max-h-32 w-full object-cover rounded-md border border-dripple-border",
            ),
          ])
        None -> element.none()
      },
      case post.link {
        Some(link) ->
          html.a(
            [
              attribute.href(link),
              attribute.target("_blank"),
              attribute.rel("noopener noreferrer"),
              attribute.class(
                "block text-xs text-dripple-link hover:underline truncate",
              ),
            ],
            [html.text(link)],
          )
        None -> element.none()
      },
    ],
  )
}

pub fn dm_modal(
  post: DisplayPost,
  draft: String,
  sending: Bool,
  error: option.Option(String),
  ws_connected: Bool,
) {
  let trimmed = string.trim(draft)
  let char_count = string.length(draft)
  let over_limit = char_count > shared.dm_body_max_length
  let can_send =
    ws_connected && !sending && trimmed != "" && !over_limit

  html.div(
    [
      attribute.class(
        "bg-black/60 fixed inset-0 z-50 flex items-center justify-center p-4",
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "w-full max-w-lg max-h-[90vh] overflow-y-auto p-6 bg-dripple-surface rounded-xl border border-dripple-border shadow-xl space-y-4",
          ),
        ],
        [
          html.div([attribute.class("flex items-center justify-between")], [
            html.h2(
              [attribute.class("text-lg font-semibold text-dripple-text")],
              [html.text("Message @" <> post.author)],
            ),
            html.button(
              [
                attribute.type_("button"),
                event.on_click(UserClickedCancelDm),
                attribute.class(
                  "text-dripple-muted hover:text-dripple-text cursor-pointer p-1",
                ),
              ],
              [icon.x([])],
            ),
          ]),
          html.div([attribute.class("space-y-1")], [
            html.p([attribute.class("text-xs text-dripple-muted")], [
              html.text("Replying to post:"),
            ]),
            post_context_card(display_post_to_context(post)),
          ]),
          case ws_connected {
            True -> element.none()
            False ->
              html.p([attribute.class("text-xs text-dripple-warning")], [
                html.text("Connecting to messaging server..."),
              ])
          },
          case error {
            Some(msg) ->
              html.p([attribute.class("text-sm text-dripple-warning")], [
                html.text(msg),
              ])
            None -> element.none()
          },
          html.form(
            [
              event.on_submit(fn(_) { UserSubmittedDm }),
              attribute.class("space-y-3"),
            ],
            [
              html.textarea(
                [
                  attribute.name("body"),
                  attribute.rows(4),
                  attribute.placeholder(
                    "Write your message to @" <> post.author <> "...",
                  ),
                  attribute.disabled(sending),
                  attribute.class(style.dripple_input() <> " resize-none"),
                  event.on_input(UserTypedDmDraft),
                ],
                draft,
              ),
              html.div([attribute.class("flex items-center justify-between")], [
                html.span(
                  [
                    attribute.class(case over_limit {
                      True -> "text-xs text-dripple-warning"
                      False -> "text-xs text-dripple-muted"
                    }),
                  ],
                  [
                    html.text(
                      int.to_string(char_count)
                      <> " / "
                      <> int.to_string(shared.dm_body_max_length),
                    ),
                  ],
                ),
                html.div([attribute.class("flex gap-3")], [
                  html.button(
                    [
                      attribute.type_("button"),
                      event.on_click(UserClickedCancelDm),
                      style.dripple_button_secondary(),
                    ],
                    [html.text("Cancel")],
                  ),
                  html.button(
                    [
                      attribute.type_("submit"),
                      attribute.disabled(!can_send),
                      style.dripple_button(),
                    ],
                    [
                      html.text(case sending {
                        True -> "Sending..."
                        False -> "Send"
                      }),
                    ],
                  ),
                ]),
              ]),
            ],
          ),
        ],
      ),
    ],
  )
}

pub type PageItem {
  PageNumber(Int)
  Ellipsis
}

fn page_range(from: Int, to: Int) -> List(PageItem) {
  case from > to {
    True -> []
    False -> [PageNumber(from), ..page_range(from + 1, to)]
  }
}

pub fn page_numbers(current: Int, total_pages: Int) -> List(PageItem) {
  case total_pages {
    n if n <= 0 -> []
    n if n <= 7 -> page_range(1, n)
    _ -> {
      let start = case current - 1 <= 3 {
        True -> 2
        False -> int.min(current - 1, total_pages - 1)
      }
      let end = case current + 1 >= total_pages - 2 {
        True -> total_pages - 1
        False -> int.max(current + 1, 2)
      }
      let middle = page_range(start, end)
      let leading = case start > 2 {
        True -> [PageNumber(1), Ellipsis]
        False -> [PageNumber(1)]
      }
      let trailing = case end < total_pages - 1 {
        True -> [Ellipsis, PageNumber(total_pages)]
        False -> [PageNumber(total_pages)]
      }
      list.flatten([leading, middle, trailing])
    }
  }
}

pub fn pagination_view(
  pagination: shared.Pagination,
  loading: Bool,
  on_page_change: fn(Int) -> msg,
) {
  let show = pagination.total_pages > 1 || pagination.page > 1
  case show {
    False -> element.none()
    True -> {
      let has_prev = pagination.page > 1
      let has_next = pagination.page < pagination.total_pages
      let display_total = int.max(pagination.total_pages, 1)
      let items = page_numbers(pagination.page, display_total)

      html.nav(
        [
          attribute.attribute("aria-label", "Pagination"),
          attribute.class(
            "flex flex-col items-center gap-3 mt-8 mb-6 pt-4 border-t border-dripple-border/60",
          ),
        ],
        [
          html.div(
            [attribute.class("flex flex-wrap items-center justify-center gap-2")],
            [
              html.button(
                [
                  attribute.type_("button"),
                  attribute.disabled(!has_prev || loading),
                  event.on_click(on_page_change(pagination.page - 1)),
                  attribute.class(
                    "px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed disabled:hover:border-dripple-border disabled:hover:text-dripple-text",
                  ),
                ],
                [html.text("Previous")],
              ),
              ..list.append(
                list.map(items, fn(item) {
                  case item {
                    Ellipsis ->
                      html.span(
                        [
                          attribute.class(
                            "px-2 py-1.5 text-sm text-dripple-muted select-none",
                          ),
                        ],
                        [html.text("...")],
                      )
                    PageNumber(n) -> {
                      let is_current = n == pagination.page
                      html.button(
                        [
                          attribute.type_("button"),
                          attribute.disabled(is_current || loading),
                          case is_current {
                            True -> attribute.attribute("aria-current", "page")
                            False -> attribute.none()
                          },
                          event.on_click(on_page_change(n)),
                          attribute.class(case is_current {
                            True ->
                              "min-w-9 px-3 py-1.5 rounded-lg text-sm font-semibold bg-dripple-accent text-dripple-base border border-dripple-accent cursor-default"
                            False ->
                              "min-w-9 px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed"
                          }),
                        ],
                        [html.text(int.to_string(n))],
                      )
                    }
                  }
                }),
                [
                  html.button(
                    [
                      attribute.type_("button"),
                      attribute.disabled(!has_next || loading),
                      event.on_click(on_page_change(pagination.page + 1)),
                      attribute.class(
                        "px-3 py-1.5 rounded-lg text-sm font-medium bg-dripple-surface border border-dripple-border text-dripple-text hover:border-dripple-accent hover:text-dripple-accent transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed disabled:hover:border-dripple-border disabled:hover:text-dripple-text",
                      ),
                    ],
                    [html.text("Next")],
                  ),
                ],
              )
            ],
          ),
          html.p([attribute.class("text-xs text-dripple-muted")], [
            html.text(
              "Page "
              <> int.to_string(pagination.page)
              <> " of "
              <> int.to_string(display_total),
            ),
          ]),
        ],
      )
    }
  }
}

fn on_escape_close() {
  event.on("keydown", {
    use key <- decode.field("key", decode.string)
    case key {
      "Escape" -> decode.success(UserClosedSearch)
      _ -> decode.failure(UserClosedSearch, "Escape")
    }
  })
}

pub fn navbar_user_search(model: UserSearchModel) {
  let has_query = string.trim(model.query) != ""
  let show_dropdown = model.open && has_query

  element.fragment([
    case show_dropdown {
      True ->
        html.div(
          [
            event.on_click(UserClosedSearch),
            attribute.class("fixed inset-0 z-40"),
          ],
          [],
        )
      False -> element.none()
    },
    html.div([attribute.class("relative flex-1 min-w-[140px] max-w-sm z-50")], [
      html.div([attribute.class("relative flex items-center")], [
        html.span(
          [
            attribute.class(
              "pointer-events-none absolute left-3 text-dripple-muted flex items-center",
            ),
          ],
          [icon.search([])],
        ),
        html.input([
          attribute.type_("text"),
          attribute.value(model.query),
          attribute.placeholder("Search users..."),
          attribute.attribute("aria-label", "Search users"),
          attribute.attribute("autocomplete", "off"),
          event.on_input(UserTypedSearch),
          event.on_focus(UserFocusedSearch),
          on_escape_close(),
          attribute.class(
            "w-full rounded-full bg-dripple-base border border-dripple-border "
            <> "pl-9 pr-8 py-1.5 text-sm text-dripple-text placeholder:text-dripple-muted "
            <> "focus:outline-none focus:border-dripple-accent focus:ring-1 "
            <> "focus:ring-dripple-accent transition-colors",
          ),
        ]),
        case model.query != "" {
          True ->
            html.button(
              [
                attribute.type_("button"),
                attribute.attribute("aria-label", "Clear search"),
                event.on_click(UserClearedSearch),
                attribute.class(
                  "absolute right-2.5 text-dripple-muted hover:text-dripple-text "
                  <> "transition-colors cursor-pointer flex items-center",
                ),
              ],
              [icon.x([])],
            )
          False -> element.none()
        },
      ]),
      case show_dropdown {
        False -> element.none()
        True ->
          html.div(
            [
              attribute.class(
                "absolute left-0 right-0 mt-2 rounded-xl bg-dripple-surface "
                <> "border border-dripple-border shadow-xl overflow-hidden",
              ),
            ],
            [
              case model.loading, model.results {
                True, [] ->
                  html.p(
                    [attribute.class("px-4 py-3 text-sm text-dripple-muted")],
                    [html.text("Searching...")],
                  )
                False, [] ->
                  html.p(
                    [attribute.class("px-4 py-3 text-sm text-dripple-muted")],
                    [html.text("No users found")],
                  )
                _, results ->
                  html.ul(
                    [attribute.class("divide-y divide-dripple-border/60 max-h-80 overflow-y-auto")],
                    list.map(results, fn(user) {
                      search_result_row(
                        user,
                        list.contains(model.pending_usernames, user.username),
                        True,
                      )
                    }),
                  )
              },
            ],
          )
      },
    ]),
  ])
}

pub fn inline_user_search(model: UserSearchModel) {
  let has_query = string.trim(model.query) != ""

  html.div([attribute.class("space-y-3")], [
    html.h2(
      [
        attribute.class(
          "text-xs font-semibold uppercase tracking-wider text-dripple-link",
        ),
      ],
      [html.text("Find Users")],
    ),
    html.div([attribute.class("relative flex items-center")], [
      html.span(
        [
          attribute.class(
            "pointer-events-none absolute left-3.5 text-dripple-muted flex items-center",
          ),
        ],
        [icon.search([])],
      ),
      html.input([
        attribute.type_("text"),
        attribute.value(model.query),
        attribute.placeholder("Search users by username..."),
        attribute.attribute("aria-label", "Search users by username"),
        attribute.attribute("autocomplete", "off"),
        event.on_input(UserTypedSearch),
        event.on_focus(UserFocusedSearch),
        on_escape_close(),
        attribute.class(
          "w-full rounded-xl bg-dripple-surface border border-dripple-border "
          <> "pl-10 pr-9 py-2.5 text-dripple-text placeholder:text-dripple-muted "
          <> "focus:outline-none focus:border-dripple-accent focus:ring-1 "
          <> "focus:ring-dripple-accent transition-colors",
        ),
      ]),
      case model.query != "" {
        True ->
          html.button(
            [
              attribute.type_("button"),
              attribute.attribute("aria-label", "Clear search"),
              event.on_click(UserClearedSearch),
              attribute.class(
                "absolute right-3 text-dripple-muted hover:text-dripple-text "
                <> "transition-colors cursor-pointer flex items-center",
              ),
            ],
            [icon.x([])],
          )
        False -> element.none()
      },
    ]),
    case has_query {
      False -> element.none()
      True ->
        html.div(
          [
            attribute.class(
              "rounded-xl bg-dripple-surface border border-dripple-border overflow-hidden",
            ),
          ],
          [
            case model.loading, model.results {
              True, [] ->
                html.p(
                  [attribute.class("px-4 py-3 text-sm text-dripple-muted")],
                  [html.text("Searching...")],
                )
              False, [] ->
                html.p(
                  [attribute.class("px-4 py-3 text-sm text-dripple-muted")],
                  [html.text("No users found")],
                )
              _, results ->
                html.ul(
                  [attribute.class("divide-y divide-dripple-border/60")],
                  list.map(results, fn(user) {
                    search_result_row(
                      user,
                      list.contains(model.pending_usernames, user.username),
                      False,
                    )
                  }),
                )
            },
          ],
        )
    },
  ])
}

fn search_result_row(
  user: shared.UserSearchResult,
  is_pending: Bool,
  compact: Bool,
) {
  let row_padding = case compact {
    True -> "px-3.5 py-2.5"
    False -> "px-4 py-3"
  }
  let name_class = case compact {
    True -> "text-sm font-medium hover:text-dripple-link transition-colors truncate"
    False -> "text-base font-medium hover:text-dripple-link transition-colors truncate"
  }
  let follow_button_class = case user.is_following {
    True ->
      "shrink-0 px-3 py-1 rounded-md text-xs font-semibold bg-dripple-surface "
      <> "border border-dripple-border text-dripple-text hover:border-dripple-accent "
      <> "hover:text-dripple-accent transition-colors cursor-pointer "
      <> "disabled:opacity-50 disabled:cursor-not-allowed"
    False ->
      "shrink-0 px-3 py-1 rounded-md text-xs font-semibold bg-dripple-accent "
      <> "text-dripple-base border border-dripple-link hover:bg-dripple-accent-hover "
      <> "transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed"
  }

  html.li(
    [
      attribute.class(
        "flex items-center justify-between gap-3 " <> row_padding,
      ),
    ],
    [
      html.a(
        [
          attribute.href("/users/" <> user.username),
          attribute.class(name_class),
        ],
        [html.text("@" <> user.username)],
      ),
      html.button(
        [
          attribute.type_("button"),
          attribute.disabled(is_pending),
          attribute.class(follow_button_class),
          event.on_click(case user.is_following {
            True -> UserClickedSearchUnfollow(user.username)
            False -> UserClickedSearchFollow(user.username)
          }),
        ],
        [
          html.text(case user.is_following, is_pending {
            True, True -> "Unfollowing..."
            True, False -> "Unfollow"
            False, True -> "Following..."
            False, False -> "Follow"
          }),
        ],
      ),
    ],
  )
}
