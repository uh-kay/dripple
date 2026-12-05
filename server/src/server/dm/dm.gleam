import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import pog
import server/context.{type Context}
import server/dm/sql
import server/helper
import shared

pub type DmError {
  QueryError(pog.QueryError)
  EmptyMessageError
  MessageTooLongError
  CannotMessageSelfError
  UserRestrictedError
  RecipientNotFoundError
  PostNotFoundError
  ConversationNotFoundError
  ForbiddenError
}

pub fn canonical_pair(a: Int, b: Int) -> #(Int, Int) {
  case a < b {
    True -> #(a, b)
    False -> #(b, a)
  }
}

pub fn can_send_dm(user: shared.AuthUser) -> Bool {
  case user.mod_action {
    None -> True
    Some(shared.Muted) | Some(shared.Banned) -> False
  }
}

pub fn validate_body(raw_body: String) -> Result(String, DmError) {
  let trimmed = string.trim(raw_body)
  case trimmed {
    "" -> Error(EmptyMessageError)
    _ ->
      case string.length(trimmed) > shared.dm_body_max_length {
        True -> Error(MessageTooLongError)
        False -> Ok(trimmed)
      }
  }
}

pub fn error_to_client_message(err: DmError) -> String {
  case err {
    EmptyMessageError -> "Message cannot be empty."
    MessageTooLongError ->
      "Message must not exceed "
      <> int.to_string(shared.dm_body_max_length)
      <> " characters."
    CannotMessageSelfError -> "You cannot send a direct message to yourself."
    UserRestrictedError ->
      "Muted or banned users cannot send direct messages."
    RecipientNotFoundError -> "Recipient not found."
    PostNotFoundError -> "Referenced post was not found."
    ConversationNotFoundError -> "Conversation not found."
    ForbiddenError -> "You do not have access to this conversation."
    QueryError(_) -> "Failed to process direct message."
  }
}

pub fn send_message(
  ctx: Context,
  sender: shared.AuthUser,
  recipient_id: Int,
  raw_body: String,
  post_id: Option(Int),
) -> Result(
  #(shared.DirectMessage, shared.ConversationSummary, shared.ConversationSummary),
  DmError,
) {
  use _ <- result.try(case can_send_dm(sender) {
    True -> Ok(Nil)
    False -> Error(UserRestrictedError)
  })

  use _ <- result.try(case sender.id == recipient_id {
    True -> Error(CannotMessageSelfError)
    False -> Ok(Nil)
  })

  use body <- result.try(validate_body(raw_body))

  use recipient <- result.try(
    case sql.get_user_by_id(ctx.db, recipient_id) {
      Ok(pog.Returned(rows: [row, ..], ..)) -> Ok(row)
      Ok(_) -> Error(RecipientNotFoundError)
      Error(err) -> Error(QueryError(err))
    },
  )

  use post_context <- result.try(case post_id {
    None -> Ok(None)
    Some(pid) ->
      case sql.get_post_context_by_id(ctx.db, pid) {
        Ok(pog.Returned(rows: [row, ..], ..)) ->
          Ok(
            Some(shared.PostContext(
              id: row.id,
              title: row.title,
              body: row.body,
              link: row.link,
              image_url: row.image_url,
              author_id: row.author_id,
              author_username: row.author_username,
              created_at: row.created_at,
            )),
          )
        Ok(_) -> Error(PostNotFoundError)
        Error(err) -> Error(QueryError(err))
      }
  })

  let now = helper.current_time()
  let #(user1_id, user2_id) = canonical_pair(sender.id, recipient.id)

  use conversation <- result.try(
    case sql.upsert_conversation(ctx.db, user1_id, user2_id, now) {
      Ok(pog.Returned(rows: [row, ..], ..)) -> Ok(row)
      Ok(_) -> Error(ConversationNotFoundError)
      Error(err) -> Error(QueryError(err))
    },
  )

  let post_id_param = option.unwrap(post_id, 0)
  use created_msg <- result.try(
    case
      sql.create_message(
        ctx.db,
        conversation.id,
        sender.id,
        body,
        post_id_param,
        now,
      )
    {
      Ok(pog.Returned(rows: [row, ..], ..)) -> Ok(row)
      Ok(_) -> Error(ConversationNotFoundError)
      Error(err) -> Error(QueryError(err))
    },
  )

  let message =
    shared.DirectMessage(
      id: created_msg.id,
      conversation_id: created_msg.conversation_id,
      sender_id: sender.id,
      sender_username: sender.username,
      body: created_msg.body,
      post_context:,
      read_at: created_msg.read_at,
      created_at: created_msg.created_at,
    )

  let sender_unread = count_unread(ctx.db, conversation.id, sender.id)
  let recipient_unread = count_unread(ctx.db, conversation.id, recipient.id)

  let sender_summary =
    shared.ConversationSummary(
      id: conversation.id,
      other_user_id: recipient.id,
      other_username: recipient.username,
      last_message: Some(message),
      unread_count: sender_unread,
      updated_at: conversation.updated_at,
    )

  let recipient_summary =
    shared.ConversationSummary(
      id: conversation.id,
      other_user_id: sender.id,
      other_username: sender.username,
      last_message: Some(message),
      unread_count: recipient_unread,
      updated_at: conversation.updated_at,
    )

  Ok(#(message, sender_summary, recipient_summary))
}

fn count_unread(db: pog.Connection, conversation_id: Int, user_id: Int) -> Int {
  case sql.count_unread_in_conversation(db, conversation_id, user_id) {
    Ok(pog.Returned(rows: [row, ..], ..)) -> row.count
    _ -> 0
  }
}

pub fn get_conversations(
  ctx: Context,
  user_id: Int,
) -> Result(List(shared.ConversationSummary), DmError) {
  use returned <- result.try(
    sql.get_conversations(ctx.db, user_id)
    |> result.map_error(QueryError),
  )

  let conversations =
    list.map(returned.rows, fn(row) {
      let last_message = case
        row.last_message_id,
        row.last_message_sender_id,
        row.last_message_sender_username,
        row.last_message_body,
        row.last_message_created_at
      {
        Some(id), Some(sender_id), Some(sender_username), Some(body), Some(
          created_at,
        ) -> {
          let post_context =
            build_optional_post_context(
              row.last_post_id,
              row.last_post_title,
              row.last_post_body,
              row.last_post_link,
              row.last_post_image_url,
              row.last_post_author_id,
              row.last_post_author_username,
              row.last_post_created_at,
            )
          Some(shared.DirectMessage(
            id:,
            conversation_id: row.id,
            sender_id:,
            sender_username:,
            body:,
            post_context:,
            read_at: row.last_message_read_at,
            created_at:,
          ))
        }
        _, _, _, _, _ -> None
      }

      shared.ConversationSummary(
        id: row.id,
        other_user_id: row.other_user_id,
        other_username: row.other_username,
        last_message:,
        unread_count: row.unread_count,
        updated_at: row.updated_at,
      )
    })

  Ok(conversations)
}

pub fn get_conversation_messages(
  ctx: Context,
  user_id: Int,
  conversation_id: Int,
  limit: Int,
  offset: Int,
) -> Result(List(shared.DirectMessage), DmError) {
  use _ <- result.try(verify_participant(ctx.db, conversation_id, user_id))

  use returned <- result.try(
    sql.get_conversation_messages(ctx.db, conversation_id, limit, offset)
    |> result.map_error(QueryError),
  )

  let messages =
    returned.rows
    |> list.reverse
    |> list.map(fn(row) {
      let post_context =
        build_optional_post_context(
          row.post_id,
          row.post_title,
          row.post_body,
          row.post_link,
          row.post_image_url,
          row.post_author_id,
          row.post_author_username,
          row.post_created_at,
        )
      shared.DirectMessage(
        id: row.id,
        conversation_id: row.conversation_id,
        sender_id: row.sender_id,
        sender_username: row.sender_username,
        body: row.body,
        post_context:,
        read_at: row.read_at,
        created_at: row.created_at,
      )
    })

  Ok(messages)
}

pub fn mark_conversation_read(
  ctx: Context,
  user_id: Int,
  conversation_id: Int,
) -> Result(#(Int, Int), DmError) {
  use conv <- result.try(verify_participant(ctx.db, conversation_id, user_id))
  let now = helper.current_time()

  use _ <- result.try(
    sql.mark_conversation_read(ctx.db, conversation_id, user_id, now)
    |> result.map_error(QueryError),
  )

  let other_user_id = case conv.user1_id == user_id {
    True -> conv.user2_id
    False -> conv.user1_id
  }

  Ok(#(other_user_id, now))
}

fn verify_participant(
  db: pog.Connection,
  conversation_id: Int,
  user_id: Int,
) -> Result(sql.GetConversationByIdRow, DmError) {
  case sql.get_conversation_by_id(db, conversation_id) {
    Ok(pog.Returned(rows: [conv, ..], ..)) ->
      case conv.user1_id == user_id || conv.user2_id == user_id {
        True -> Ok(conv)
        False -> Error(ForbiddenError)
      }
    Ok(_) -> Error(ConversationNotFoundError)
    Error(err) -> Error(QueryError(err))
  }
}

fn build_optional_post_context(
  id: Option(Int),
  title: Option(String),
  body: Option(String),
  link: Option(String),
  image_url: Option(String),
  author_id: Option(Int),
  author_username: Option(String),
  created_at: Option(Int),
) -> Option(shared.PostContext) {
  case id, body, author_id, author_username, created_at {
    Some(id), Some(body), Some(author_id), Some(author_username), Some(
      created_at,
    ) ->
      Some(shared.PostContext(
        id:,
        title:,
        body:,
        link:,
        image_url:,
        author_id:,
        author_username:,
        created_at:,
      ))
    _, _, _, _, _ -> None
  }
}
