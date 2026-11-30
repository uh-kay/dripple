import gleam/bit_array
import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/httpc
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/string
import gleam/uri
import server/helper
import wisp.{type Request}

pub type RequestError {
  InvalidURL
  RequestError(httpc.HttpError)
}

pub type SafeFetchError {
  UnsafeOrInvalidUrl
  TooManyRedirects
  UnsupportedContentType
  ResponseTooLarge
  InvalidUtf8
  FetchFailed(String)
  NonSuccessStatus(Int)
}

pub type Header {
  Header(key: String, value: String)
}

const max_redirects = 3

const fetch_timeout_ms = 5000

const max_body_bytes = 1_048_576

const user_agent = "DrippleBot/1.0 (+https://dripple.app)"

@external(erlang, "server_ssrf_ffi", "is_host_public")
fn is_host_public_ip(host: String) -> Bool

@external(erlang, "server_ssrf_ffi", "http_get")
fn raw_http_get(
  url: String,
  headers: List(#(String, String)),
  timeout_ms: Int,
) -> Result(#(Int, List(#(String, String)), BitArray), String)

pub fn is_safe_public_url(raw_url: String) -> Bool {
  case uri.parse(raw_url) {
    Ok(parsed) -> {
      let valid_scheme = case parsed.scheme {
        Some("http") | Some("https") -> True
        _ -> False
      }
      case valid_scheme, parsed.host {
        True, Some(host) -> {
          let lowered = string.lowercase(host)
          let blocked_name =
            lowered == ""
            || lowered == "localhost"
            || string.ends_with(lowered, ".localhost")
            || string.ends_with(lowered, ".local")
            || string.ends_with(lowered, ".internal")
          !blocked_name && is_host_public_ip(lowered)
        }
        _, _ -> False
      }
    }
    Error(_) -> False
  }
}

pub fn fetch_safe_html(
  url: String,
) -> Result(#(String, String), SafeFetchError) {
  fetch_safe_with_redirects(url, max_redirects, True)
}

pub fn fetch_safe_json(url: String) -> Result(String, SafeFetchError) {
  fetch_safe_with_redirects(url, max_redirects, False)
  |> result.map(fn(res) { res.1 })
}

fn fetch_safe_with_redirects(
  url: String,
  remaining_redirects: Int,
  require_html: Bool,
) -> Result(#(String, String), SafeFetchError) {
  case is_safe_public_url(url) {
    False -> Error(UnsafeOrInvalidUrl)
    True -> {
      let accept = case require_html {
        True -> "text/html,application/xhtml+xml;q=0.9,*/*;q=0.1"
        False -> "application/json,text/plain;q=0.9,*/*;q=0.1"
      }

      let headers = [
        #("user-agent", user_agent),
        #("accept", accept),
      ]

      use #(status, resp_headers, resp_body) <- result.try(
        raw_http_get(url, headers, fetch_timeout_ms)
        |> result.map_error(FetchFailed),
      )

      let res = response.Response(status:, headers: resp_headers, body: resp_body)

      case res.status {
        301 | 302 | 303 | 307 | 308 -> {
          case remaining_redirects > 0 {
            False -> Error(TooManyRedirects)
            True -> {
              use location <- result.try(
                response.get_header(res, "location")
                |> result.replace_error(NonSuccessStatus(res.status)),
              )
              use next_url <- result.try(resolve_redirect(url, location))
              fetch_safe_with_redirects(
                next_url,
                remaining_redirects - 1,
                require_html,
              )
            }
          }
        }
        status if status >= 200 && status < 300 -> {
          let content_type_ok = case require_html {
            False -> True
            True ->
              case response.get_header(res, "content-type") {
                Ok(ct) -> {
                  let lowered = string.lowercase(ct)
                  string.contains(lowered, "text/html")
                  || string.contains(lowered, "application/xhtml+xml")
                }
                Error(_) -> True
              }
          }

          case content_type_ok {
            False -> Error(UnsupportedContentType)
            True -> {
              let body_bits = case bit_array.byte_size(res.body) > max_body_bytes {
                True ->
                  bit_array.slice(res.body, 0, max_body_bytes)
                  |> result.unwrap(res.body)
                False -> res.body
              }
              use body_str <- result.try(
                bit_array.to_string(body_bits)
                |> result.replace_error(InvalidUtf8),
              )
              Ok(#(url, body_str))
            }
          }
        }
        status -> Error(NonSuccessStatus(status))
      }
    }
  }
}

fn resolve_redirect(
  base_url: String,
  location: String,
) -> Result(String, SafeFetchError) {
  use base_uri <- result.try(
    uri.parse(base_url) |> result.replace_error(UnsafeOrInvalidUrl),
  )
  use loc_uri <- result.try(
    uri.parse(location) |> result.replace_error(UnsafeOrInvalidUrl),
  )
  use merged <- result.try(
    uri.merge(base_uri, loc_uri) |> result.replace_error(UnsafeOrInvalidUrl),
  )
  Ok(uri.to_string(merged))
}

pub fn send_external_request(
  url url: String,
  body body: option.Option(String),
  method method: http.Method,
  headers headers: List(Header),
) {
  use api_req <- result.try(
    request.to(url)
    |> result.replace_error(InvalidURL),
  )

  api_req
  |> request.set_method(method)
  |> fn(api_req) {
    case body {
      Some(body) -> request.set_body(api_req, body)
      None -> api_req
    }
  }
  |> fn(api_req) {
    list.fold(headers, api_req, fn(acc_req, header) {
      request.set_header(acc_req, header.key, header.value)
    })
  }
  |> httpc.send()
  |> result.map_error(RequestError)
}

pub fn send_request(
  path path: String,
  body body: option.Option(String),
  method method: http.Method,
  headers headers: List(Header),
) {
  use api_req <- result.try(
    request.to(helper.api_url() <> path)
    |> result.replace_error(InvalidURL),
  )

  api_req
  |> request.set_method(method)
  |> fn(api_req) {
    case body {
      Some(body) -> request.set_body(api_req, body)
      None -> api_req
    }
  }
  |> fn(api_req) {
    list.fold(headers, api_req, fn(acc_req, header) {
      request.set_header(acc_req, header.key, header.value)
    })
  }
  |> httpc.send()
  |> result.map_error(RequestError)
}

pub fn handle_error(req: Request, err: RequestError) {
  case err {
    InvalidURL -> {
      helper.format_log(req, "invalid URL") |> wisp.log_error()
      helper.internal_server_error()
    }
    RequestError(err) -> {
      helper.format_log(req, helper.httpc_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
