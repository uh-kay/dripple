import gleam/dynamic/decode
import gleam/http/response
import gleam/int
import gleam/json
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

pub fn fetch_pending_reports() {
  let url = "/v1/reports"
  let decoder = {
    use reports <- decode.field("reports", decode.list(shared.report_decoder()))
    decode.success(reports)
  }
  let handler = rsvp.expect_json(decoder, ServerReturnedPendingReports)

  rsvp.get(url, handler)
}

pub fn ban_user(reportee: String) {
  let url = "/v1/bans"
  let body = json.object([#("reportee", json.string(reportee))])
  let handler = rsvp.expect_ok_response(ServerBannedUser)

  rsvp.post(url, body, handler)
}

pub fn mute_user(reportee: String) {
  let url = "/v1/mutes"
  let body = json.object([#("reportee", json.string(reportee))])
  let handler = rsvp.expect_ok_response(ServerMutedUser)

  rsvp.post(url, body, handler)
}

pub fn dismiss_report(id: Int) {
  let url = "/v1/reports"
  let body =
    json.object([#("id", json.int(id)), #("status", json.string("dismissed"))])
  let handler = rsvp.expect_ok_response(ServerDismissedReport)

  rsvp.patch(url, body, handler)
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
          html.table(
            [
              attribute.class(
                "mx-auto mt-8 bg-dripple-surface border border-dripple-border rounded-xl overflow-hidden border-collapse",
              ),
            ],
            list.append(
              [
                html.tr([attribute.class("bg-dripple-base/40 text-dripple-link")], [
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Reporter"),
                  ]),
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Reportee"),
                  ]),
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Reason"),
                  ]),
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Status"),
                  ]),
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Created At"),
                  ]),
                  html.th([attribute.class("border border-dripple-border p-3 text-left")], [
                    html.text("Action"),
                  ]),
                ]),
              ],
              list.map(model.reports, fn(report) {
                html.tr([attribute.class("hover:bg-dripple-surface-hover transition-colors")], [
                  html.td([attribute.class("border border-dripple-border p-3")], [
                    html.text(report.reporter),
                  ]),
                  html.td([attribute.class("border border-dripple-border p-3")], [
                    html.text(report.reportee),
                  ]),
                  html.td([attribute.class("border border-dripple-border p-3")], [
                    html.text(report.reason),
                  ]),
                  html.td([attribute.class("border border-dripple-border p-3")], [
                    html.text(report.status),
                  ]),
                  html.td([attribute.class("border border-dripple-border p-3 text-dripple-muted")], [
                    html.text({
                      let ts = timestamp.from_unix_seconds(report.created_at)
                      let #(date, _) =
                        timestamp.to_calendar(ts, calendar.local_offset())
                      int.to_string(date.day)
                      <> " "
                      <> calendar.month_to_string(date.month)
                      <> ", "
                      <> int.to_string(date.year)
                    }),
                  ]),
                  html.td([attribute.class("border border-dripple-border p-3 flex gap-3")], [
                    html.button(
                      [
                        event.on_click(UserClickedMuteButton(report.reporter)),
                        attribute.class(
                          "text-dripple-link hover:underline hover:cursor-pointer",
                        ),
                      ],
                      [
                        html.text("Mute"),
                      ],
                    ),
                    html.button(
                      [
                        event.on_click(UserClickedBanButton(report.reportee)),
                        attribute.class(
                          "text-dripple-warning hover:underline hover:cursor-pointer",
                        ),
                      ],
                      [
                        html.text("Ban"),
                      ],
                    ),
                    html.button(
                      [
                        event.on_click(UserClickedDismissButton(report.id)),
                        attribute.class(
                          "text-dripple-muted hover:text-dripple-text hover:underline hover:cursor-pointer",
                        ),
                      ],
                      [
                        html.text("Dismiss"),
                      ],
                    ),
                  ]),
                ])
              }),
            ),
          )
        }
      }
    }
  }
}
