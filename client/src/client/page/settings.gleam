import client/theme.{type Theme}
import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event

pub type Message {
  UserSelectedTheme(Theme)
}

pub type Model {
  Model(active_theme: Theme)
}

pub fn view(model: Model) -> Element(Message) {
  html.div([attribute.class("flex justify-center")], [
    html.div([attribute.class("max-w-2xl w-full min-w-0 mt-2 space-y-6")], [
      html.div([], [
        html.h1([attribute.class("text-2xl font-bold text-dripple-text")], [
          html.text("Settings"),
        ]),
        html.p([attribute.class("mt-1 text-sm text-dripple-muted")], [
          html.text("Manage your preferences and customize how Dripple looks."),
        ]),
      ]),
      html.section(
        [
          attribute.class(
            "bg-dripple-surface border border-dripple-border rounded-xl p-5 space-y-4",
          ),
        ],
        [
          html.div([], [
            html.h2(
              [
                attribute.class(
                  "text-xs font-semibold uppercase tracking-wider text-dripple-link",
                ),
              ],
              [html.text("Appearance")],
            ),
            html.p([attribute.class("mt-1 text-sm text-dripple-muted")], [
              html.text("Choose a color theme. Your selection is saved automatically."),
            ]),
          ]),
          html.div(
            [attribute.class("grid grid-cols-1 sm:grid-cols-2 gap-4")],
            list.map(theme.all(), fn(option_theme) {
              theme_card(option_theme, model.active_theme == option_theme)
            }),
          ),
        ],
      ),
    ]),
  ])
}

fn theme_card(option_theme: Theme, is_active: Bool) -> Element(Message) {
  let border_class = case is_active {
    True -> "border-dripple-accent ring-1 ring-dripple-accent bg-dripple-base/60"
    False ->
      "border-dripple-border bg-dripple-base/30 hover:border-dripple-accent/60 hover:bg-dripple-surface-hover/50"
  }

  let #(base_hex, secondary_hex, accent_hex, link_hex) =
    theme_swatches(option_theme)

  html.button(
    [
      attribute.type_("button"),
      attribute.attribute("aria-pressed", case is_active {
        True -> "true"
        False -> "false"
      }),
      event.on_click(UserSelectedTheme(option_theme)),
      attribute.class(
        "text-left rounded-xl border-2 p-4 transition-all cursor-pointer flex flex-col gap-3 "
        <> border_class,
      ),
    ],
    [
      html.div(
        [
          attribute.class(
            "w-full rounded-lg p-3 border flex flex-col gap-2",
          ),
          attribute.style("background-color", base_hex),
          attribute.style("border-color", secondary_hex),
        ],
        [
          html.div(
            [
              attribute.class("rounded-md px-2.5 py-2 flex items-center justify-between"),
              attribute.style("background-color", secondary_hex),
            ],
            [
              html.span(
                [
                  attribute.class("h-2.5 w-14 rounded-full"),
                  attribute.style("background-color", accent_hex),
                ],
                [],
              ),
              html.div([attribute.class("flex items-center gap-1.5")], [
                html.span(
                  [
                    attribute.class("h-2 w-2 rounded-full"),
                    attribute.style("background-color", link_hex),
                  ],
                  [],
                ),
                html.span(
                  [
                    attribute.class("h-2 w-6 rounded-full opacity-70"),
                    attribute.style("background-color", link_hex),
                  ],
                  [],
                ),
              ]),
            ],
          ),
          html.div([attribute.class("flex items-center gap-1.5 pt-0.5")], [
            swatch_dot(base_hex, "Base"),
            swatch_dot(secondary_hex, "Secondary"),
            swatch_dot(accent_hex, "Accent"),
            swatch_dot(link_hex, "Highlight"),
          ]),
        ],
      ),
      html.div([attribute.class("space-y-1")], [
        html.div([attribute.class("flex items-center justify-between gap-2")], [
          html.span([attribute.class("font-semibold text-dripple-text")], [
            html.text(theme.label(option_theme)),
          ]),
          case is_active {
            True ->
              html.span(
                [
                  attribute.class(
                    "px-2 py-0.5 rounded-full text-xs font-semibold bg-dripple-accent text-dripple-base",
                  ),
                ],
                [html.text("Active")],
              )
            False -> element.none()
          },
        ]),
        html.p([attribute.class("text-xs text-dripple-muted leading-relaxed")], [
          html.text(theme.description(option_theme)),
        ]),
      ]),
    ],
  )
}

fn swatch_dot(hex: String, label: String) -> Element(Message) {
  html.span(
    [
      attribute.attribute("title", label <> " (" <> hex <> ")"),
      attribute.class("h-3.5 w-3.5 rounded-full border border-white/15"),
      attribute.style("background-color", hex),
    ],
    [],
  )
}

fn theme_swatches(option_theme: Theme) -> #(String, String, String, String) {
  case option_theme {
    theme.Default -> #("#131C21", "#1A242A", "#3ECF8E", "#86EFAC")
    theme.Classic -> #("#111B15", "#192920", "#E87A5D", "#F2C14E")
  }
}
