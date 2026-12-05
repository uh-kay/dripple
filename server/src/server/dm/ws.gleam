import gleam/bit_array
import gleam/bytes_tree
import gleam/crypto
import gleam/erlang/process.{type Subject}
import gleam/http/request.{type Request}
import gleam/http/response.{type Response}
import gleam/json
import gleam/list
import gleam/option.{Some}
import gleam/result
import mist.{type Connection, type ResponseData}
import server/context.{type Context}
import server/dm/dm
import server/dm/hub
import server/user/user
import shared

type WsState {
  WsState(
    ctx: Context,
    user_id: Int,
    token: String,
    subject: Subject(hub.OutboundMessage),
  )
}

pub fn handle_websocket(
  ctx: Context,
  secret_key_base: String,
  req: Request(Connection),
) -> Response(ResponseData) {
  case authenticate_request(ctx, secret_key_base, req) {
    Error(_) ->
      response.new(401)
      |> response.set_header("content-type", "application/json")
      |> response.set_body(
        mist.Bytes(bytes_tree.from_string("{\"error\":\"unauthorized\"}")),
      )

    Ok(#(auth_user, token)) ->
      case auth_user.mod_action {
        Some(shared.Banned) ->
          response.new(403)
          |> response.set_header("content-type", "application/json")
          |> response.set_body(
            mist.Bytes(bytes_tree.from_string("{\"error\":\"forbidden\"}")),
          )
        _ ->
          mist.websocket(
            request: req,
            on_init: fn(_conn) {
              let subject = process.new_subject()
              hub.register(ctx.dm_hub, auth_user.id, subject)
              let selector =
                process.new_selector()
                |> process.select(subject)
              let state =
                WsState(ctx:, user_id: auth_user.id, token:, subject:)
              #(state, Some(selector))
            },
            on_close: fn(state) {
              hub.unregister(state.ctx.dm_hub, state.user_id, state.subject)
            },
            handler: handle_ws_message,
          )
      }
  }
}

fn handle_ws_message(
  state: WsState,
  message: mist.WebsocketMessage(hub.OutboundMessage),
  conn: mist.WebsocketConnection,
) -> mist.Next(WsState, hub.OutboundMessage) {
  case message {
    mist.Text(raw) -> {
      handle_client_text(state, raw, conn)
      mist.continue(state)
    }
    mist.Custom(hub.TextFrame(payload)) -> {
      let _ = mist.send_text_frame(conn, payload)
      mist.continue(state)
    }
    mist.Binary(_) -> mist.continue(state)
    mist.Closed | mist.Shutdown -> mist.stop()
  }
}

fn handle_client_text(
  state: WsState,
  raw: String,
  conn: mist.WebsocketConnection,
) -> Nil {
  case json.parse(raw, shared.ws_client_event_decoder()) {
    Error(_) -> send_ws_error(conn, "Invalid WebSocket message format.")

    Ok(shared.WsPing) -> {
      let payload = shared.ws_server_event_to_json(shared.WsPong) |> json.to_string
      let _ = mist.send_text_frame(conn, payload)
      Nil
    }

    Ok(shared.SendMessage(recipient_id:, body:, post_id:)) -> {
      case user.get_user_by_token(state.ctx, state.token) {
        Error(_) -> send_ws_error(conn, "Session expired. Please log in again.")
        Ok(fresh_user) ->
          case
            dm.send_message(state.ctx, fresh_user, recipient_id, body, post_id)
          {
            Ok(#(msg, sender_summary, recipient_summary)) -> {
              let sender_payload =
                shared.NewMessage(message: msg, conversation: sender_summary)
                |> shared.ws_server_event_to_json
                |> json.to_string
              let recipient_payload =
                shared.NewMessage(message: msg, conversation: recipient_summary)
                |> shared.ws_server_event_to_json
                |> json.to_string

              hub.deliver(state.ctx.dm_hub, fresh_user.id, sender_payload)
              hub.deliver(state.ctx.dm_hub, recipient_id, recipient_payload)
            }
            Error(err) -> send_ws_error(conn, dm.error_to_client_message(err))
          }
      }
    }

    Ok(shared.MarkConversationRead(conversation_id:)) -> {
      case dm.mark_conversation_read(state.ctx, state.user_id, conversation_id) {
        Ok(#(other_user_id, read_at)) -> {
          let payload =
            shared.ConversationRead(
              conversation_id:,
              reader_id: state.user_id,
              read_at:,
            )
            |> shared.ws_server_event_to_json
            |> json.to_string

          hub.deliver(state.ctx.dm_hub, state.user_id, payload)
          hub.deliver(state.ctx.dm_hub, other_user_id, payload)
        }
        Error(err) -> send_ws_error(conn, dm.error_to_client_message(err))
      }
    }
  }
}

fn send_ws_error(conn: mist.WebsocketConnection, message: String) -> Nil {
  let payload =
    shared.WsError(message:)
    |> shared.ws_server_event_to_json
    |> json.to_string
  let _ = mist.send_text_frame(conn, payload)
  Nil
}

fn authenticate_request(
  ctx: Context,
  secret_key_base: String,
  req: Request(Connection),
) -> Result(#(shared.AuthUser, String), Nil) {
  use token <- result.try(extract_auth_token(req, secret_key_base))
  use auth_user <- result.try(
    user.get_user_by_token(ctx, token) |> result.replace_error(Nil),
  )
  Ok(#(auth_user, token))
}

fn extract_auth_token(
  req: Request(Connection),
  secret_key_base: String,
) -> Result(String, Nil) {
  case request.get_header(req, "authorization") {
    Ok("Bearer " <> token) -> Ok(token)
    _ -> {
      use signed_cookie <- result.try(
        req
        |> request.get_cookies
        |> list.key_find("auth_token"),
      )
      use verified <- result.try(crypto.verify_signed_message(
        signed_cookie,
        <<secret_key_base:utf8>>,
      ))
      bit_array.to_string(verified)
    }
  }
}
