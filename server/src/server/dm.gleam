import gleam/int
import gleam/json
import gleam/option.{None, Some}
import server/context.{type Context}
import server/dm/dm
import server/dm/hub
import server/helper
import shared
import wisp.{type Request, type Response}

pub fn get_conversations(ctx: Context, req: Request) -> Response {
  case ctx.user {
    None -> helper.unauthorized()
    Some(auth_user) ->
      case dm.get_conversations(ctx, auth_user.id) {
        Ok(conversations) ->
          helper.json_response(
            ["conversations"],
            [json.array(conversations, shared.conversation_summary_to_json)],
            200,
          )
        Error(err) -> handle_error(req, err)
      }
  }
}

pub fn get_conversation_messages(
  ctx: Context,
  req: Request,
  conversation_id_str: String,
) -> Response {
  case ctx.user {
    None -> helper.unauthorized()
    Some(auth_user) -> {
      case int.parse(conversation_id_str) {
        Error(_) -> helper.error_response("invalid conversation id", 400)
        Ok(conversation_id) -> {
          let queries = wisp.get_query(req)
          let #(_page, limit, offset) = helper.parse_pagination(queries)
          case
            dm.get_conversation_messages(
              ctx,
              auth_user.id,
              conversation_id,
              limit,
              offset,
            )
          {
            Ok(messages) ->
              helper.json_response(
                ["messages"],
                [json.array(messages, shared.direct_message_to_json)],
                200,
              )
            Error(err) -> handle_error(req, err)
          }
        }
      }
    }
  }
}

pub fn mark_conversation_read(
  ctx: Context,
  req: Request,
  conversation_id_str: String,
) -> Response {
  case ctx.user {
    None -> helper.unauthorized()
    Some(auth_user) -> {
      case int.parse(conversation_id_str) {
        Error(_) -> helper.error_response("invalid conversation id", 400)
        Ok(conversation_id) ->
          case dm.mark_conversation_read(ctx, auth_user.id, conversation_id) {
            Ok(#(other_user_id, read_at)) -> {
              let payload =
                shared.ConversationRead(
                  conversation_id:,
                  reader_id: auth_user.id,
                  read_at:,
                )
                |> shared.ws_server_event_to_json
                |> json.to_string
              hub.deliver(ctx.dm_hub, auth_user.id, payload)
              hub.deliver(ctx.dm_hub, other_user_id, payload)
              helper.json_response(["read_at"], [json.int(read_at)], 200)
            }
            Error(err) -> handle_error(req, err)
          }
      }
    }
  }
}

fn handle_error(req: Request, err: dm.DmError) -> Response {
  case err {
    dm.QueryError(pg_err) -> {
      helper.format_log(req, helper.pog_error_to_string(pg_err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    dm.ConversationNotFoundError | dm.RecipientNotFoundError | dm.PostNotFoundError ->
      helper.error_response(dm.error_to_client_message(err), 404)
    dm.ForbiddenError | dm.UserRestrictedError ->
      helper.error_response(dm.error_to_client_message(err), 403)
    dm.EmptyMessageError | dm.MessageTooLongError | dm.CannotMessageSelfError ->
      helper.error_response(dm.error_to_client_message(err), 400)
  }
}
