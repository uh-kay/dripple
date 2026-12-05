import gleam/dynamic/decode
import gleam/http/response.{type Response}
import gleam/int
import gleam/javascript/promise.{type Promise}
import gleam/json
import gleam/option.{type Option, None, Some}
import gleam/string
import gleam/uri
import lustre/effect.{type Effect}
import rsvp
import shared

pub type Login {
  Login(token: String, user: shared.AuthUser)
}

@external(javascript, "../client.ffi.mjs", "submit_post_with_image")
fn submit_post_with_image(
  title: String,
  body: String,
  file: file,
) -> Promise(Result(Nil, String))

@external(javascript, "../client.ffi.mjs", "submit_post_without_image")
fn submit_post_without_image(
  title: String,
  body: String,
) -> Promise(Result(Nil, String))

fn login_decoder() -> decode.Decoder(Login) {
  use token <- decode.field("token", decode.string)
  use user <- decode.field("user", shared.auth_user_decoder())
  decode.success(Login(token:, user:))
}

pub fn get_optional_auth_user(
  on_response: fn(Result(shared.AuthUser, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/session"
  let decoder = {
    use user <- decode.field("user", shared.auth_user_decoder())
    decode.success(user)
  }
  let handler = rsvp.expect_json(decoder, on_response)

  rsvp.get(url, handler)
}

pub fn get_auth_user(
  on_response: fn(Result(shared.AuthUser, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/me"
  let decoder = {
    use user <- decode.field("user", shared.auth_user_decoder())
    decode.success(user)
  }
  let handler = rsvp.expect_json(decoder, on_response)

  rsvp.get(url, handler)
}

pub fn login(
  email: String,
  password: String,
  on_response: fn(Result(Login, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/tokens"
  let handler = rsvp.expect_json(login_decoder(), on_response)
  let body =
    json.object([
      #("email", json.string(email)),
      #("password", json.string(password)),
    ])

  rsvp.post(url, body, handler)
}

pub fn register(
  username: String,
  email: String,
  password: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/register"
  let handler = rsvp.expect_ok_response(on_response)
  let body =
    json.object([
      #("username", json.string(username)),
      #("email", json.string(email)),
      #("password", json.string(password)),
    ])

  rsvp.post(url, body, handler)
}

pub fn activate_user(
  token: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/activate?token=" <> token
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, json.null(), handler)
}

pub fn logout(
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/tokens"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.delete(url, json.null(), handler)
}

pub fn fetch_posts(
  page: Int,
  on_response: fn(Result(shared.PaginatedPosts, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url =
    "/v1/posts?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler = rsvp.expect_json(shared.paginated_posts_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn save_post(
  title: String,
  body: String,
  file: Option(file),
  on_response: fn(Result(Nil, String)) -> msg,
) -> Effect(msg) {
  effect.from(fn(dispatch) {
    let req = case file {
      Some(file) -> submit_post_with_image(title, body, file)
      None -> submit_post_without_image(title, body)
    }

    req
    |> promise.map(on_response)
    |> promise.tap(dispatch)

    Nil
  })
}

pub fn repost(
  title: Option(String),
  body: String,
  image_url: Option(String),
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/posts"
  let body =
    json.object([
      #("title", json.nullable(title, json.string)),
      #("body", json.string(body)),
      #("image_url", json.nullable(image_url, json.string)),
    ])

  rsvp.post(url, body, rsvp.expect_ok_response(on_response))
}

pub fn delete_post(
  id: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/posts/" <> id
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.delete(url, json.null(), handler)
}

pub fn fetch_link_preview(
  link: String,
  on_response: fn(Result(shared.LinkPreview, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/link-preview"
  let body = json.object([#("url", json.string(string.trim(link)))])
  let decoder = {
    use preview <- decode.field("preview", shared.link_preview_decoder())
    decode.success(preview)
  }

  rsvp.post(url, body, rsvp.expect_json(decoder, on_response))
}

pub fn fetch_profile(
  username: String,
  page: Int,
  on_response: fn(Result(shared.UserProfile, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url =
    "/v1/users/"
    <> uri.percent_encode(username)
    <> "?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler = rsvp.expect_json(shared.user_profile_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn fetch_auth_user_profile(
  page: Int,
  on_response: fn(Result(shared.UserProfile, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url =
    "/v1/me/posts?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler = rsvp.expect_json(shared.user_profile_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn update_bio(
  bio: String,
  on_response: fn(Result(Option(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/me/bio"
  let body = json.object([#("bio", json.string(bio))])
  let handler = rsvp.expect_json(shared.bio_decoder(), on_response)

  rsvp.patch(url, body, handler)
}

pub fn search_users(
  query: String,
  on_response: fn(Result(List(shared.UserSearchResult), rsvp.Error(String))) ->
    msg,
) -> Effect(msg) {
  let url = "/v1/users?q=" <> uri.percent_encode(query) <> "&limit=10"
  let handler =
    rsvp.expect_json(shared.user_search_results_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn fetch_followed_users(
  on_response: fn(Result(List(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/follows"
  let decoder = {
    use followed_users <- decode.field(
      "followed_users",
      decode.list(decode.string),
    )
    decode.success(followed_users)
  }
  let handler = rsvp.expect_json(decoder, on_response)

  rsvp.get(url, handler)
}

pub fn follow_user(
  username: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/users/" <> uri.percent_encode(username) <> "/followers"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, json.null(), handler)
}

pub fn unfollow_user(
  username: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/users/" <> uri.percent_encode(username) <> "/followers"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.delete(url, json.null(), handler)
}

pub fn fetch_bookmarks(
  page: Int,
  on_response: fn(Result(shared.PaginatedBookmarks, rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url =
    "/v1/bookmarks?page="
    <> int.to_string(page)
    <> "&limit="
    <> int.to_string(shared.default_page_size)
  let handler =
    rsvp.expect_json(shared.paginated_bookmarks_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn fetch_bookmarked_post_ids(
  on_response: fn(Result(List(Int), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/me/bookmarks/ids"
  let handler =
    rsvp.expect_json(shared.bookmarked_post_ids_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn bookmark_post(
  post_id: Int,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/posts/" <> int.to_string(post_id) <> "/bookmark"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, json.null(), handler)
}

pub fn unbookmark_post(
  post_id: Int,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/posts/" <> int.to_string(post_id) <> "/bookmark"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.delete(url, json.null(), handler)
}

pub fn report_user(
  reportee: String,
  reason: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/reports"
  let body =
    json.object([
      #("reportee", json.string(reportee)),
      #("reason", json.string(reason)),
    ])
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, body, handler)
}

pub fn fetch_reported_users(
  on_response: fn(Result(List(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/me/reports"
  let decoder = {
    use reported_users <- decode.field(
      "reported_users",
      decode.list(decode.string),
    )
    decode.success(reported_users)
  }
  let handler = rsvp.expect_json(decoder, on_response)

  rsvp.get(url, handler)
}

pub fn fetch_pending_reports(
  on_response: fn(Result(List(shared.Report), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/reports"
  let decoder = {
    use reports <- decode.field("reports", decode.list(shared.report_decoder()))
    decode.success(reports)
  }
  let handler = rsvp.expect_json(decoder, on_response)

  rsvp.get(url, handler)
}

pub fn ban_user(
  reportee: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/bans"
  let body = json.object([#("reportee", json.string(reportee))])
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, body, handler)
}

pub fn mute_user(
  reportee: String,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/mutes"
  let body = json.object([#("reportee", json.string(reportee))])
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, body, handler)
}

pub fn dismiss_report(
  id: Int,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/reports"
  let body =
    json.object([#("id", json.int(id)), #("status", json.string("dismissed"))])
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.patch(url, body, handler)
}

pub fn fetch_conversations(
  on_response: fn(Result(List(shared.ConversationSummary), rsvp.Error(String))) ->
    msg,
) -> Effect(msg) {
  let url = "/v1/conversations"
  let handler = rsvp.expect_json(shared.conversations_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn fetch_conversation_messages(
  conversation_id: Int,
  on_response: fn(Result(List(shared.DirectMessage), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url =
    "/v1/conversations/"
    <> int.to_string(conversation_id)
    <> "/messages?page=1&limit=50"
  let handler = rsvp.expect_json(shared.direct_messages_decoder(), on_response)

  rsvp.get(url, handler)
}

pub fn mark_conversation_read(
  conversation_id: Int,
  on_response: fn(Result(Response(String), rsvp.Error(String))) -> msg,
) -> Effect(msg) {
  let url = "/v1/conversations/" <> int.to_string(conversation_id) <> "/read"
  let handler = rsvp.expect_ok_response(on_response)

  rsvp.post(url, json.null(), handler)
}

pub fn error_to_string(err: rsvp.Error(String)) -> String {
  case err {
    rsvp.BadBody -> "bad body"
    rsvp.BadUrl(url) -> "bad url: " <> url
    rsvp.HttpError(res) -> {
      case json.parse(res.body, shared.decode_error_response()) {
        Ok(err) -> err
        Error(_) -> "failed decoding error"
      }
    }
    rsvp.JsonError(_) -> "json error"
    rsvp.NetworkError -> "network error"
    rsvp.UnhandledResponse(_) -> "unhandled response"
  }
}
