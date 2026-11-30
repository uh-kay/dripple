import envoy
import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/httpc
import gleam/int
import gleam/json
import gleam/list
import gleam/result
import lustre/attribute
import lustre/element
import lustre/element/html
import server/helper
import wisp

pub type MailError {
  MissingApiUrl
  MissingApiKey
  TransportError(httpc.HttpError)
  UnexpectedResponse(status: Int, body: String)
}

pub fn send_email(
  recipients recipients: List(String),
  sender sender: String,
  sender_name sender_name: String,
  email_subject subject: String,
  html_body html_body: String,
  text_body text_body: String,
  is_prod is_prod: Bool,
) -> Result(Nil, MailError) {
  use url <- result.try(
    envoy.get("MAILTRAP_API_URL") |> result.replace_error(MissingApiUrl),
  )

  use api_key <- result.try(
    envoy.get("MAILTRAP_API_KEY") |> result.replace_error(MissingApiKey),
  )

  let assert Ok(base_request) = request.to(url)

  let email_header = [
    #(
      "from",
      json.object([
        #("email", json.string(sender)),
        #("name", json.string(sender_name)),
      ]),
    ),
    #(
      "to",
      json.array(recipients, fn(recipient) {
        json.object([#("email", json.string(recipient))])
      }),
    ),
    #("subject", json.string(subject)),
  ]
  let email_body = [
    #("html", json.string(html_body)),
    #("text", json.string(text_body)),
  ]

  let payload =
    list.append(email_header, email_body) |> json.object |> json.to_string

  let req =
    base_request
    |> request.set_method(http.Post)
    |> request.set_header("Authorization", "Bearer " <> api_key)
    |> request.set_header("Content-Type", "application/json")
    |> request.set_body(payload)

  use res <- result.try(case is_prod {
    True -> httpc.send(req) |> result.map_error(TransportError)
    False -> Ok(response.Response(status: 200, headers: [], body: ""))
  })

  case res.status >= 200 && res.status < 300 {
    True -> Ok(Nil)
    False -> Error(UnexpectedResponse(res.status, res.body))
  }
}

pub fn register_template(activation_url: String) {
  html.div([], [
    html.p([], [
      html.text(
        "Thank you for registering to Dripple. Please click on the link below to activate your account:\n",
      ),
    ]),
    html.a([attribute.href(activation_url)], [html.text(activation_url)]),
  ])
  |> element.to_string
}

pub fn register_text(activation_url: String) {
  "Thank you for registering to Dripple. Please click on the link below to activate your account:\n"
  <> activation_url
}

pub fn handle_error(req: wisp.Request, err: MailError) {
  case err {
    MissingApiUrl -> {
      helper.format_log(req, "Missing API URL!") |> wisp.log_error()
      helper.internal_server_error()
    }
    MissingApiKey -> {
      helper.format_log(req, "Missing API key!") |> wisp.log_error()
      helper.internal_server_error()
    }
    TransportError(err) -> {
      helper.httpc_error_to_string(err)
      |> helper.format_log(req, _)
      |> wisp.log_error
      helper.internal_server_error()
    }
    UnexpectedResponse(status:, body:) -> {
      helper.format_log(
        req,
        "Mailtrap error: status: " <> int.to_string(status) <> " body: " <> body,
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
  }
}
