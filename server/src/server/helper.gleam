import argus
import envoy
import gleam/dynamic/decode
import gleam/http
import gleam/httpc
import gleam/int
import gleam/json.{type Json}
import gleam/list
import gleam/result
import gleam/string
import gleam/time/calendar
import gleam/time/timestamp
import pog
import shared
import wisp.{type Request, type Response}

// Returns the current time in UNIX seconds.
pub fn current_time() -> Int {
  let #(now, _) =
    timestamp.system_time() |> timestamp.to_unix_seconds_and_nanoseconds()
  now
}

pub fn api_url() -> String {
  result.unwrap(envoy.get("API_URL"), "")
}

pub fn json_response(
  key: List(String),
  value: List(Json),
  status: Int,
) -> Response {
  list.zip(key, value)
  |> json.object
  |> json.to_string
  |> wisp.json_response(status)
}

// pub fn html_response(
//   req: Request,
//   title: String,
//   content: Element(a),
//   status: Int,
// ) -> Response {
//   layout.page_layout_view(req, title, content)
//   |> string_tree.to_string
//   |> wisp.html_response(status)
// }

pub fn error_response(message: String, status: Int) -> Response {
  json_response(["error"], [json.string(message)], status)
}

pub fn internal_server_error() {
  error_response("internal server error", 500)
}

pub fn unauthorized() {
  error_response("unauthorized", 401)
}

// pub fn html_error_response(status: Int) -> Response {
//   error_page_view(int.to_string(status))
//   |> string_tree.to_string
//   |> wisp.html_response(status)
// }

// fn error_page_view(status: String) -> StringTree {
//   html.div([], [html.img([attribute.src("https://http.cat/images/" <> status)])])
//   |> element.to_document_string_tree
// }

pub fn query_to_int(queries: List(#(a, String)), key: a, fallback: Int) -> Int {
  list.key_find(queries, key)
  |> result.unwrap("")
  |> int.parse()
  |> result.unwrap(fallback)
}

pub fn parse_pagination(queries: List(#(String, String))) -> #(Int, Int, Int) {
  let raw_limit = query_to_int(queries, "limit", shared.default_page_size)
  let limit = int.clamp(raw_limit, min: 1, max: shared.max_page_size)

  case list.key_find(queries, "page") {
    Ok(raw_page) -> {
      let page = case int.parse(raw_page) {
        Ok(p) if p >= 1 -> p
        _ -> 1
      }
      let offset = { page - 1 } * limit
      #(page, limit, offset)
    }
    Error(_) -> {
      let raw_offset = query_to_int(queries, "offset", 0)
      let offset = int.max(raw_offset, 0)
      let page = { offset / limit } + 1
      #(page, limit, offset)
    }
  }
}

pub fn format_log_with_res(
  req: Request,
  res: Response,
  message: String,
) -> String {
  let log =
    timestamp.to_rfc3339(timestamp.system_time(), calendar.local_offset())
    <> " "
  log
  <> int.to_string(res.status)
  <> " "
  <> http_method_to_string(req.method)
  <> " "
  <> req.path
  <> " "
  <> message
}

pub fn format_log(req: Request, message: String) -> String {
  let log =
    timestamp.to_rfc3339(timestamp.system_time(), calendar.local_offset())
    <> " "

  log <> http_method_to_string(req.method) <> " " <> req.path <> " " <> message
}

fn http_method_to_string(method: http.Method) -> String {
  case method {
    http.Get -> "GET"
    http.Post -> "POST"
    http.Head -> "HEAD"
    http.Put -> "PUT"
    http.Delete -> "DELETE"
    http.Trace -> "TRACE"
    http.Connect -> "CONNECT"
    http.Options -> "OPTIONS"
    http.Patch -> "PATCH"
    http.Other(_) -> "OTHER"
  }
}

pub fn httpc_error_to_string(err: httpc.HttpError) -> String {
  case err {
    httpc.InvalidUtf8Response -> "invalid UTF-8 response"
    httpc.FailedToConnect(_, _) -> "failed to connect"
    httpc.ResponseTimeout -> "response timeout"
  }
}

pub fn pog_error_to_string(err: pog.QueryError) -> String {
  case err {
    pog.ConstraintViolated(message:, constraint:, detail:) ->
      "constraint violated: { message:"
      <> message
      <> " constraint: "
      <> constraint
      <> " detail: "
      <> detail
      <> " }"
    pog.PostgresqlError(code:, name:, message:) ->
      "postgresql error: { code: "
      <> code
      <> " name: "
      <> name
      <> " message: "
      <> message
      <> " }"
    pog.UnexpectedArgumentCount(expected:, got:) ->
      "unexpected argument count: { expected: "
      <> int.to_string(expected)
      <> " got: "
      <> int.to_string(got)
      <> " }"
    pog.UnexpectedArgumentType(expected:, got:) ->
      "unexpected argument type: { expected: "
      <> expected
      <> " got: "
      <> got
      <> " }"
    pog.UnexpectedResultType(_) -> "unexpected result type"
    pog.QueryTimeout -> "query timeout"
    pog.ConnectionUnavailable -> "connection unavailable"
  }
}

pub fn argus_error_to_string(err: argus.HashError) -> String {
  case err {
    argus.OutputPointerIsNull -> "output pointer is null"
    argus.OutputTooShort -> "output too short"
    argus.OutputTooLong -> "output too long"
    argus.PasswordTooShort -> "password too short"
    argus.PasswordTooLong -> "password too long"
    argus.SaltTooShort -> "salt too short"
    argus.SaltTooLong -> "salt too long"
    argus.AssociatedDataTooShort -> "associated data too short"
    argus.AssociatedDataTooLong -> "associated data too long"
    argus.SecretTooShort -> "secret too short"
    argus.SecretTooLong -> "secret too long"
    argus.TimeCostTooSmall -> "time cost too small"
    argus.TimeCostTooLarge -> "time cost too large"
    argus.MemoryCostTooSmall -> "memory cost too small"
    argus.MemoryCostTooLarge -> "memory cost too large"
    argus.TooFewLanes -> "too few lanes"
    argus.TooManyLanes -> "too many lanes"
    argus.PasswordPointerMismatch -> "password pointer mismatch"
    argus.SaltPointerMismatch -> "salt pointer mismatch"
    argus.SecretPointerMismatch -> "secret pointer mismatch"
    argus.AssociatedDataPointerMismatch -> "associated data pointer mismatch"
    argus.MemoryAllocationError -> "memory allocation error"
    argus.FreeMemoryCallbackNull -> "free memory callback null"
    argus.AllocateMemoryCallbackNull -> "allocate memory callback null"
    argus.IncorrectParameter -> "incorrect parameter"
    argus.IncorrectType -> "incorrect type"
    argus.InvalidAlgorithm -> "invalid algorithm"
    argus.OutputPointerMismatch -> "output pointer mismatch"
    argus.TooFewThreads -> "too few threads"
    argus.TooManyThreads -> "too many threads"
    argus.NotEnoughMemory -> "not enough memory"
    argus.EncodingFailed -> "encoding failed"
    argus.DecodingFailed -> "decoding failed"
    argus.ThreadFailure -> "thread failure"
    argus.DecodingLengthFailure -> "decoding length failure"
    argus.VerificationFailure -> "verification failure"
    argus.UnknownErrorCode -> "unknown error code"
  }
}

pub fn decode_error_to_string(err: List(decode.DecodeError)) {
  list.map(err, fn(err) {
    case err {
      decode.DecodeError(expected:, found:, ..) ->
        "expected: " <> expected <> ", found: " <> found
    }
  })
  |> string.join(",")
}

pub fn handle_decode_error(err: List(decode.DecodeError)) {
  decode_error_to_string(err) |> wisp.log_warning()
  error_response("bad request", 400)
}

pub fn validation_error_to_string(err: List(String)) {
  string.join(err, " , ")
}

pub fn handle_validation_error(err: List(String)) {
  validation_error_to_string(err) |> wisp.log_warning()
  error_response(validation_error_to_string(err), 400)
}
