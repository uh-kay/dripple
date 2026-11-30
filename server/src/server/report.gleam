import gleam/dynamic/decode
import gleam/json
import gleam/option
import gleam/result
import server/context.{type Context}
import server/helper
import server/report/report
import shared
import wisp.{type Request, type Response}

type ReportError {
  DecodeError(List(decode.DecodeError))
  Unauthorized
  ReportError(report.ReportError)
}

type CreateReport {
  CreateReport(reportee: String, reason: String)
}

fn create_report_decoder() -> decode.Decoder(CreateReport) {
  use reportee <- decode.field("reportee", decode.string)
  use reason <- decode.field("reason", decode.string)
  decode.success(CreateReport(reportee:, reason:))
}

pub fn create_report(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, create_report_decoder()) |> result.map_error(DecodeError),
    )

    use username <- result.try(case ctx.user {
      option.Some(user) -> Ok(user.username)
      option.None -> Error(Unauthorized)
    })

    case report.create_report(ctx, username, input.reportee, input.reason) {
      Ok(_) -> Ok(Nil)
      Error(err) -> Error(ReportError(err))
    }
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_pending_reports(ctx: Context, req: Request) -> Response {
  case report.get_pending_reports(ctx) {
    Ok(reports) ->
      helper.json_response(
        ["reports"],
        [json.array(reports, shared.report_to_json)],
        200,
      )
    Error(err) -> handle_error(req, ReportError(err))
  }
}

pub type UpdateReport {
  UpdateReport(id: Int, status: String)
}

fn update_report_decoder() -> decode.Decoder(UpdateReport) {
  use id <- decode.field("id", decode.int)
  use status <- decode.field("status", decode.string)
  decode.success(UpdateReport(id:, status:))
}

pub fn update_report_status(ctx: Context, req: Request) -> Response {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, update_report_decoder()) |> result.map_error(DecodeError),
    )

    case report.update_report_status(ctx, input.status, input.id) {
      Ok(_) -> Ok(Nil)
      Error(err) -> Error(ReportError(err))
    }
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_reported_users(ctx: Context, req: Request) {
  let result = {
    use username <- result.try(case ctx.user {
      option.Some(user) -> Ok(user.username)
      option.None -> Error(Unauthorized)
    })

    report.get_reported_users(ctx, username) |> result.map_error(ReportError)
  }

  case result {
    Ok(reported_users) ->
      helper.json_response(
        ["reported_users"],
        [json.array(reported_users, json.string)],
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

fn handle_error(req: Request, err: ReportError) -> Response {
  case err {
    DecodeError(err) -> helper.handle_decode_error(err)
    Unauthorized -> helper.unauthorized()
    ReportError(err) -> report.handle_error(req, err)
  }
}
