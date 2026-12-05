import gleam/http/response
import gleam/int
import gleam/list
import gleam/option
import gleam/time/calendar
import gleam/time/timestamp
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import plinth/javascript/date
import rsvp
import shared

pub type Model {
  Model(
    current_user: option.Option(shared.AuthUser),
    reports: List(shared.Report),
  )
}

pub type Message {
  UserClickedMuteButton(username: String)
  UserClickedBanButton(username: String)
  UserClickedDismissButton(report_id: Int)
  ServerReturnedPendingReports(Result(List(shared.Report), rsvp.Error(String)))
  ServerBannedUser(Result(response.Response(String), rsvp.Error(String)))
  ServerMutedUser(Result(response.Response(String), rsvp.Error(String)))
  ServerDismissedReport(Result(response.Response(String), rsvp.Error(String)))
}

pub fn view(model: Model) {
  case model.current_user {
    option.None -> element.none()
    option.Some(user) -> {
      echo user.role_level
      case user.role_level >= shared.admin_level {
        False -> element.none()
        True -> {
          echo model.reports
          html.div(
            [
              attribute.class(
                "w-full max-w-5xl mx-auto mt-4 overflow-x-auto rounded-xl border border-dripple-border bg-dripple-surface",
              ),
            ],
            [
              html.table(
                [attribute.class("w-full border-collapse text-sm")],
                list.append(
                  [
                    html.tr(
                      [attribute.class("bg-dripple-base/40 text-dripple-link")],
                      [
                        html.th(
                          [
                            attribute.class(
                              "border-b border-r border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Reporter")],
                        ),
                        html.th(
                          [
                            attribute.class(
                              "border-b border-r border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Reportee")],
                        ),
                        html.th(
                          [
                            attribute.class(
                              "border-b border-r border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Reason")],
                        ),
                        html.th(
                          [
                            attribute.class(
                              "border-b border-r border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Status")],
                        ),
                        html.th(
                          [
                            attribute.class(
                              "border-b border-r border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Created At")],
                        ),
                        html.th(
                          [
                            attribute.class(
                              "border-b border-dripple-border p-3 text-left whitespace-nowrap",
                            ),
                          ],
                          [html.text("Action")],
                        ),
                      ],
                    ),
                  ],
                  list.map(model.reports, fn(report) {
                    html.tr(
                      [
                        attribute.class(
                          "hover:bg-dripple-surface-hover transition-colors",
                        ),
                      ],
                      [
                        html.td(
                          [
                            attribute.class(
                              "border-t border-r border-dripple-border p-3 whitespace-nowrap",
                            ),
                          ],
                          [html.text(report.reporter)],
                        ),
                        html.td(
                          [
                            attribute.class(
                              "border-t border-r border-dripple-border p-3 whitespace-nowrap",
                            ),
                          ],
                          [html.text(report.reportee)],
                        ),
                        html.td(
                          [
                            attribute.class(
                              "border-t border-r border-dripple-border p-3",
                            ),
                          ],
                          [html.text(report.reason)],
                        ),
                        html.td(
                          [
                            attribute.class(
                              "border-t border-r border-dripple-border p-3 whitespace-nowrap",
                            ),
                          ],
                          [html.text(report.status)],
                        ),
                        html.td(
                          [
                            attribute.class(
                              "border-t border-r border-dripple-border p-3 text-dripple-muted whitespace-nowrap",
                            ),
                          ],
                          [
                            html.text({
                              let ts =
                                timestamp.from_unix_seconds(report.created_at)
                              let #(date, _) =
                                timestamp.to_calendar(
                                  ts,
                                  calendar.local_offset(),
                                )
                              int.to_string(date.day)
                              <> " "
                              <> calendar.month_to_string(date.month)
                              <> ", "
                              <> int.to_string(date.year)
                            }),
                          ],
                        ),
                        html.td(
                          [
                            attribute.class(
                              "border-t border-dripple-border p-3 whitespace-nowrap",
                            ),
                          ],
                          [
                            html.div([attribute.class("flex items-center gap-3")], [
                              html.button(
                                [
                                  event.on_click(UserClickedMuteButton(
                                    report.reporter,
                                  )),
                                  attribute.class(
                                    "text-dripple-link hover:underline hover:cursor-pointer",
                                  ),
                                ],
                                [html.text("Mute")],
                              ),
                              html.button(
                                [
                                  event.on_click(UserClickedBanButton(
                                    report.reportee,
                                  )),
                                  attribute.class(
                                    "text-dripple-warning hover:underline hover:cursor-pointer",
                                  ),
                                ],
                                [html.text("Ban")],
                              ),
                              html.button(
                                [
                                  event.on_click(UserClickedDismissButton(
                                    report.id,
                                  )),
                                  attribute.class(
                                    "text-dripple-muted hover:text-dripple-text hover:underline hover:cursor-pointer",
                                  ),
                                ],
                                [html.text("Dismiss")],
                              ),
                            ]),
                          ],
                        ),
                      ],
                    )
                  }),
                ),
              ),
            ],
          )
        }
      }
    }
  }
}
