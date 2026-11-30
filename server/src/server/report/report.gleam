import gleam/list
import gleam/result
import pog
import server/context.{type Context}
import server/helper
import server/report/sql
import shared
import wisp

pub type ReportError {
  CreateError(pog.QueryError)
  GetPendingReportError(pog.QueryError)
  UpdateError(pog.QueryError)
  GetReportedUserError(pog.QueryError)
  DuplicateReport
}

pub fn create_report(
  ctx: Context,
  reporter: String,
  reportee: String,
  reason: String,
) {
  case
    sql.create_report(ctx.db, reporter, reportee, reason, shared.current_time())
  {
    Ok(_) -> Ok(Nil)
    Error(err) ->
      case err {
        pog.ConstraintViolated(constraint: "reports_reporter_reportee_key", ..) -> {
          Error(DuplicateReport)
        }
        _ -> Error(CreateError(err))
      }
  }
}

pub fn get_pending_reports(ctx: Context) {
  sql.get_pending_reports(ctx.db)
  |> result.map_error(GetPendingReportError)
  |> result.map(fn(reports) {
    list.map(reports.rows, fn(row) {
      shared.Report(
        id: row.id,
        reporter: row.reporter,
        reportee: row.reportee,
        reason: row.reason,
        status: row.status,
        created_at: row.created_at,
      )
    })
  })
}

pub fn update_report_status(ctx: Context, status: String, id: Int) {
  sql.update_report_status(ctx.db, status, id) |> result.map_error(UpdateError)
}

pub fn get_reported_users(ctx: Context, reporter: String) {
  sql.get_reported_users(ctx.db, reporter)
  |> result.map(fn(users) { list.map(users.rows, fn(row) { row.reportee }) })
  |> result.map_error(GetReportedUserError)
}

pub fn handle_error(req: wisp.Request, err: ReportError) {
  case err {
    CreateError(err) -> {
      helper.format_log(
        req,
        "creating report failed: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error()
      helper.internal_server_error()
    }
    GetPendingReportError(err) -> {
      helper.format_log(
        req,
        "getting pending report failed: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error()
      helper.internal_server_error()
    }
    UpdateError(err) -> {
      helper.format_log(
        req,
        "updating report failed: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error()
      helper.internal_server_error()
    }
    DuplicateReport -> helper.error_response("duplicate profile report", 400)
    GetReportedUserError(err) -> {
      helper.format_log(
        req,
        "getting reported user failed: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
