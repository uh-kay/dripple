import client/component
import client/icon
import client/style
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string
import gleam/time/timestamp
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import shared

pub type Model {
  Model(
    current_user: Option(shared.AuthUser),
    conversations: List(shared.ConversationSummary),
    active_conversation_id: Option(Int),
    messages: List(shared.DirectMessage),
    loading_conversations: Bool,
    loading_messages: Bool,
    draft: String,
    sending: Bool,
    error: Option(String),
    ws_connected: Bool,
  )
}

pub type Message {
  UserSelectedConversation(Int)
  UserTypedMessage(String)
  UserSubmittedMessage
}

pub fn view(model: Model) -> Element(Message) {
  let active_conversation = case model.active_conversation_id {
    Some(active_id) ->
      list.find(model.conversations, fn(c) { c.id == active_id })
      |> option.from_result
    None -> None
  }

  let is_restricted = case model.current_user {
    Some(user) -> option.is_some(user.mod_action)
    None -> True
  }

  html.div([attribute.class("flex justify-center pt-2")], [
    html.div(
      [
        attribute.class(
          "max-w-4xl w-full bg-dripple-surface border border-dripple-border rounded-xl overflow-hidden grid grid-cols-1 grid-rows-[minmax(8rem,12rem)_minmax(0,1fr)] md:grid-cols-3 md:grid-rows-1 h-[calc(100dvh-11rem)] lg:h-[calc(100dvh-7.5rem)] min-h-[28rem] max-h-[48rem]",
        ),
      ],
      [
        // Left pane: Conversations list
        html.div(
          [
            attribute.class(
              "border-b md:border-b-0 md:border-r border-dripple-border flex flex-col min-h-0 overflow-hidden",
            ),
          ],
          [
            html.div(
              [
                attribute.class(
                  "px-4 py-3 border-b border-dripple-border flex items-center justify-between",
                ),
              ],
              [
                html.h1(
                  [attribute.class("font-semibold text-base text-dripple-text")],
                  [html.text("Messages")],
                ),
                html.span(
                  [
                    attribute.class(case model.ws_connected {
                      True -> "w-2 h-2 rounded-full bg-dripple-success"
                      False -> "w-2 h-2 rounded-full bg-dripple-warning"
                    }),
                    attribute.title(case model.ws_connected {
                      True -> "Connected"
                      False -> "Reconnecting..."
                    }),
                  ],
                  [],
                ),
              ],
            ),
            html.div([attribute.class("flex-1 overflow-y-auto")], [
              case model.loading_conversations, model.conversations {
                True, [] ->
                  html.p(
                    [attribute.class("p-4 text-sm text-dripple-muted")],
                    [html.text("Loading conversations...")],
                  )
                False, [] ->
                  html.p(
                    [attribute.class("p-4 text-sm text-dripple-muted")],
                    [
                      html.text(
                        "No messages yet. Click Message on any post to start a conversation.",
                      ),
                    ],
                  )
                _, conversations ->
                  html.ul(
                    [attribute.class("divide-y divide-dripple-border/60")],
                    list.map(conversations, fn(conv) {
                      conversation_item(conv, model.active_conversation_id)
                    }),
                  )
              },
            ]),
          ],
        ),

        // Right pane: Active conversation thread
        html.div(
          [attribute.class("md:col-span-2 flex flex-col min-h-0 overflow-hidden")],
          case active_conversation {
            None -> [
              html.div(
                [
                  attribute.class(
                    "flex-1 flex items-center justify-center p-8 text-sm text-dripple-muted",
                  ),
                ],
                [html.text("Select a conversation to view messages.")],
              ),
            ]
            Some(conv) -> [
              // Conversation header
              html.div(
                [
                  attribute.class(
                    "px-4 py-3 border-b border-dripple-border flex items-center justify-between",
                  ),
                ],
                [
                  html.a(
                    [
                      attribute.href("/users/" <> conv.other_username),
                      attribute.class(
                        "font-semibold text-dripple-text hover:text-dripple-link transition-colors",
                      ),
                    ],
                    [html.text("@" <> conv.other_username)],
                  ),
                ],
              ),

              // Message list
              html.div(
                [attribute.class("flex-1 overflow-y-auto p-4 space-y-3")],
                case model.loading_messages, model.messages {
                  True, [] -> [
                    html.p([attribute.class("text-sm text-dripple-muted")], [
                      html.text("Loading messages..."),
                    ]),
                  ]
                  False, [] -> [
                    html.p([attribute.class("text-sm text-dripple-muted")], [
                      html.text("No messages in this conversation yet."),
                    ]),
                  ]
                  _, messages ->
                    list.map(messages, fn(msg) {
                      message_bubble(msg, model.current_user)
                    })
                },
              ),

              // Error banner
              case model.error {
                Some(err) ->
                  html.div(
                    [
                      attribute.class(
                        "px-4 py-2 text-xs text-dripple-warning border-t border-dripple-border/60",
                      ),
                    ],
                    [html.text(err)],
                  )
                None -> element.none()
              },

              // Composer
              composer_view(model, conv.other_username, is_restricted),
            ]
          },
        ),
      ],
    ),
  ])
}

fn conversation_item(
  conv: shared.ConversationSummary,
  active_id: Option(Int),
) -> Element(Message) {
  let is_active = active_id == Some(conv.id)
  let preview_text = case conv.last_message {
    Some(msg) -> {
      let prefix = case msg.post_context {
        Some(_) -> "[Post] "
        None -> ""
      }
      prefix <> msg.body
    }
    None -> "No messages"
  }

  html.li([], [
    html.button(
      [
        attribute.type_("button"),
        event.on_click(UserSelectedConversation(conv.id)),
        attribute.class(
          "w-full text-left px-4 py-3 transition-colors cursor-pointer "
          <> case is_active {
            True -> "bg-dripple-surface-hover"
            False -> "hover:bg-dripple-surface-hover/60"
          },
        ),
      ],
      [
        html.div([attribute.class("flex items-center justify-between gap-2")], [
          html.span(
            [attribute.class("font-medium text-sm text-dripple-text truncate")],
            [html.text("@" <> conv.other_username)],
          ),
          case conv.unread_count > 0 {
            True ->
              html.span(
                [
                  attribute.class(
                    "px-2 py-0.5 text-xs font-semibold rounded-full bg-dripple-accent text-dripple-base shrink-0",
                  ),
                ],
                [html.text(int.to_string(conv.unread_count))],
              )
            False ->
              html.span(
                [attribute.class("text-xs text-dripple-muted shrink-0")],
                [
                  html.text(
                    shared.format_day(
                      timestamp.from_unix_seconds(conv.updated_at),
                    ),
                  ),
                ],
              )
          },
        ]),
        html.p(
          [attribute.class("text-xs text-dripple-muted truncate mt-1")],
          [html.text(preview_text)],
        ),
      ],
    ),
  ])
}

fn message_bubble(
  msg: shared.DirectMessage,
  current_user: Option(shared.AuthUser),
) -> Element(Message) {
  let is_mine = case current_user {
    Some(user) -> user.id == msg.sender_id
    None -> False
  }

  html.div(
    [
      attribute.class(
        "flex "
        <> case is_mine {
          True -> "justify-end"
          False -> "justify-start"
        },
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "max-w-[80%] rounded-xl p-3 space-y-2 border "
            <> case is_mine {
              True ->
                "bg-dripple-accent/15 border-dripple-accent/40 text-dripple-text"
              False ->
                "bg-dripple-base border-dripple-border text-dripple-text"
            },
          ),
        ],
        [
          case msg.post_context {
            Some(post_ctx) ->
              html.div([attribute.class("space-y-1")], [
                html.p([attribute.class("text-[11px] text-dripple-muted")], [
                  html.text("Attached post:"),
                ]),
                component.post_context_card(post_ctx),
              ])
            None -> element.none()
          },
          html.p(
            [attribute.class("text-sm whitespace-pre-wrap break-words")],
            [html.text(msg.body)],
          ),
          html.p(
            [attribute.class("text-[11px] text-dripple-muted text-right")],
            [
              html.text(
                shared.format_day(timestamp.from_unix_seconds(msg.created_at)),
              ),
            ],
          ),
        ],
      ),
    ],
  )
}

fn composer_view(
  model: Model,
  other_username: String,
  is_restricted: Bool,
) -> Element(Message) {
  case is_restricted {
    True ->
      html.div(
        [
          attribute.class(
            "p-3 border-t border-dripple-border text-xs text-dripple-warning bg-dripple-base/40",
          ),
        ],
        [html.text("Muted or banned users cannot send direct messages.")],
      )
    False -> {
      let trimmed = string.trim(model.draft)
      let over_limit = string.length(model.draft) > shared.dm_body_max_length
      let can_send =
        model.ws_connected && !model.sending && trimmed != "" && !over_limit

      html.form(
        [
          event.on_submit(fn(_) { UserSubmittedMessage }),
          attribute.class(
            "p-3 border-t border-dripple-border flex items-end gap-2",
          ),
        ],
        [
          html.textarea(
            [
              attribute.name("message"),
              attribute.rows(2),
              attribute.placeholder("Message @" <> other_username <> "..."),
              attribute.disabled(model.sending),
              attribute.class(style.dripple_input() <> " flex-1 min-w-0 resize-none"),
              event.on_input(UserTypedMessage),
            ],
            model.draft,
          ),
          html.button(
            [
              attribute.type_("submit"),
              attribute.disabled(!can_send),
              style.dripple_button(),
              attribute.class("flex items-center gap-1.5 shrink-0"),
            ],
            [
              icon.send([]),
              html.text(case model.sending {
                True -> "Sending"
                False -> "Send"
              }),
            ],
          ),
        ],
      )
    }
  }
}
