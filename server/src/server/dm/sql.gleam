//// This module contains the code to run the sql queries defined in
//// `./src/server/dm/sql`.

import gleam/dynamic/decode
import gleam/option.{type Option}
import pog

pub type UpsertConversationRow {
  UpsertConversationRow(
    id: Int,
    user1_id: Int,
    user2_id: Int,
    created_at: Int,
    updated_at: Int,
  )
}

pub fn upsert_conversation(
  db: pog.Connection,
  user1_id: Int,
  user2_id: Int,
  now: Int,
) -> Result(pog.Returned(UpsertConversationRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use user1_id <- decode.field(1, decode.int)
    use user2_id <- decode.field(2, decode.int)
    use created_at <- decode.field(3, decode.int)
    use updated_at <- decode.field(4, decode.int)
    decode.success(UpsertConversationRow(
      id:,
      user1_id:,
      user2_id:,
      created_at:,
      updated_at:,
    ))
  }

  "insert into conversations (user1_id, user2_id, created_at, updated_at)
values ($1, $2, $3, $3)
on conflict (user1_id, user2_id)
do update set updated_at = excluded.updated_at
returning id, user1_id, user2_id, created_at, updated_at;
"
  |> pog.query
  |> pog.parameter(pog.int(user1_id))
  |> pog.parameter(pog.int(user2_id))
  |> pog.parameter(pog.int(now))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type CreateMessageRow {
  CreateMessageRow(
    id: Int,
    conversation_id: Int,
    sender_id: Int,
    body: String,
    post_id: Option(Int),
    read_at: Option(Int),
    created_at: Int,
  )
}

pub fn create_message(
  db: pog.Connection,
  conversation_id: Int,
  sender_id: Int,
  body: String,
  post_id: Int,
  created_at: Int,
) -> Result(pog.Returned(CreateMessageRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use conversation_id <- decode.field(1, decode.int)
    use sender_id <- decode.field(2, decode.int)
    use body <- decode.field(3, decode.string)
    use post_id <- decode.field(4, decode.optional(decode.int))
    use read_at <- decode.field(5, decode.optional(decode.int))
    use created_at <- decode.field(6, decode.int)
    decode.success(CreateMessageRow(
      id:,
      conversation_id:,
      sender_id:,
      body:,
      post_id:,
      read_at:,
      created_at:,
    ))
  }

  "insert into direct_messages (conversation_id, sender_id, body, post_id, created_at)
values ($1, $2, $3, nullif($4::bigint, 0), $5)
returning id, conversation_id, sender_id, body, post_id, read_at, created_at;
"
  |> pog.query
  |> pog.parameter(pog.int(conversation_id))
  |> pog.parameter(pog.int(sender_id))
  |> pog.parameter(pog.text(body))
  |> pog.parameter(pog.int(post_id))
  |> pog.parameter(pog.int(created_at))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type GetConversationByIdRow {
  GetConversationByIdRow(
    id: Int,
    user1_id: Int,
    user2_id: Int,
    created_at: Int,
    updated_at: Int,
  )
}

pub fn get_conversation_by_id(
  db: pog.Connection,
  id: Int,
) -> Result(pog.Returned(GetConversationByIdRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use user1_id <- decode.field(1, decode.int)
    use user2_id <- decode.field(2, decode.int)
    use created_at <- decode.field(3, decode.int)
    use updated_at <- decode.field(4, decode.int)
    decode.success(GetConversationByIdRow(
      id:,
      user1_id:,
      user2_id:,
      created_at:,
      updated_at:,
    ))
  }

  "select id, user1_id, user2_id, created_at, updated_at
from conversations
where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type GetConversationsRow {
  GetConversationsRow(
    id: Int,
    other_user_id: Int,
    other_username: String,
    updated_at: Int,
    unread_count: Int,
    last_message_id: Option(Int),
    last_message_sender_id: Option(Int),
    last_message_sender_username: Option(String),
    last_message_body: Option(String),
    last_message_read_at: Option(Int),
    last_message_created_at: Option(Int),
    last_post_id: Option(Int),
    last_post_title: Option(String),
    last_post_body: Option(String),
    last_post_link: Option(String),
    last_post_image_url: Option(String),
    last_post_author_id: Option(Int),
    last_post_author_username: Option(String),
    last_post_created_at: Option(Int),
  )
}

pub fn get_conversations(
  db: pog.Connection,
  user_id: Int,
) -> Result(pog.Returned(GetConversationsRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use other_user_id <- decode.field(1, decode.int)
    use other_username <- decode.field(2, decode.string)
    use updated_at <- decode.field(3, decode.int)
    use unread_count <- decode.field(4, decode.int)
    use last_message_id <- decode.field(5, decode.optional(decode.int))
    use last_message_sender_id <- decode.field(6, decode.optional(decode.int))
    use last_message_sender_username <- decode.field(
      7,
      decode.optional(decode.string),
    )
    use last_message_body <- decode.field(8, decode.optional(decode.string))
    use last_message_read_at <- decode.field(9, decode.optional(decode.int))
    use last_message_created_at <- decode.field(10, decode.optional(decode.int))
    use last_post_id <- decode.field(11, decode.optional(decode.int))
    use last_post_title <- decode.field(12, decode.optional(decode.string))
    use last_post_body <- decode.field(13, decode.optional(decode.string))
    use last_post_link <- decode.field(14, decode.optional(decode.string))
    use last_post_image_url <- decode.field(15, decode.optional(decode.string))
    use last_post_author_id <- decode.field(16, decode.optional(decode.int))
    use last_post_author_username <- decode.field(
      17,
      decode.optional(decode.string),
    )
    use last_post_created_at <- decode.field(18, decode.optional(decode.int))
    decode.success(GetConversationsRow(
      id:,
      other_user_id:,
      other_username:,
      updated_at:,
      unread_count:,
      last_message_id:,
      last_message_sender_id:,
      last_message_sender_username:,
      last_message_body:,
      last_message_read_at:,
      last_message_created_at:,
      last_post_id:,
      last_post_title:,
      last_post_body:,
      last_post_link:,
      last_post_image_url:,
      last_post_author_id:,
      last_post_author_username:,
      last_post_created_at:,
    ))
  }

  "select
    c.id,
    other_user.id as other_user_id,
    other_user.username as other_username,
    c.updated_at,
    (
        select count(*)
        from direct_messages unread_dm
        where unread_dm.conversation_id = c.id
          and unread_dm.sender_id != $1
          and unread_dm.read_at is null
    )::bigint as unread_count,
    last_dm.id as last_message_id,
    last_dm.sender_id as last_message_sender_id,
    last_sender.username as last_message_sender_username,
    last_dm.body as last_message_body,
    last_dm.read_at as last_message_read_at,
    last_dm.created_at as last_message_created_at,
    last_post.id as last_post_id,
    last_post.title as last_post_title,
    last_post.body as last_post_body,
    last_post.link as last_post_link,
    last_post.image_url as last_post_image_url,
    last_post.user_id as last_post_author_id,
    last_post_author.username as last_post_author_username,
    last_post.created_at as last_post_created_at
from conversations c
join users other_user
  on other_user.id = case when c.user1_id = $1 then c.user2_id else c.user1_id end
left join lateral (
    select dm.*
    from direct_messages dm
    where dm.conversation_id = c.id
    order by dm.created_at desc, dm.id desc
    limit 1
) last_dm on true
left join users last_sender on last_sender.id = last_dm.sender_id
left join posts last_post on last_post.id = last_dm.post_id
left join users last_post_author on last_post_author.id = last_post.user_id
where c.user1_id = $1 or c.user2_id = $1
order by c.updated_at desc, c.id desc;
"
  |> pog.query
  |> pog.parameter(pog.int(user_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type GetConversationMessagesRow {
  GetConversationMessagesRow(
    id: Int,
    conversation_id: Int,
    sender_id: Int,
    sender_username: String,
    body: String,
    read_at: Option(Int),
    created_at: Int,
    post_id: Option(Int),
    post_title: Option(String),
    post_body: Option(String),
    post_link: Option(String),
    post_image_url: Option(String),
    post_author_id: Option(Int),
    post_author_username: Option(String),
    post_created_at: Option(Int),
  )
}

pub fn get_conversation_messages(
  db: pog.Connection,
  conversation_id: Int,
  limit: Int,
  offset: Int,
) -> Result(pog.Returned(GetConversationMessagesRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use conversation_id <- decode.field(1, decode.int)
    use sender_id <- decode.field(2, decode.int)
    use sender_username <- decode.field(3, decode.string)
    use body <- decode.field(4, decode.string)
    use read_at <- decode.field(5, decode.optional(decode.int))
    use created_at <- decode.field(6, decode.int)
    use post_id <- decode.field(7, decode.optional(decode.int))
    use post_title <- decode.field(8, decode.optional(decode.string))
    use post_body <- decode.field(9, decode.optional(decode.string))
    use post_link <- decode.field(10, decode.optional(decode.string))
    use post_image_url <- decode.field(11, decode.optional(decode.string))
    use post_author_id <- decode.field(12, decode.optional(decode.int))
    use post_author_username <- decode.field(
      13,
      decode.optional(decode.string),
    )
    use post_created_at <- decode.field(14, decode.optional(decode.int))
    decode.success(GetConversationMessagesRow(
      id:,
      conversation_id:,
      sender_id:,
      sender_username:,
      body:,
      read_at:,
      created_at:,
      post_id:,
      post_title:,
      post_body:,
      post_link:,
      post_image_url:,
      post_author_id:,
      post_author_username:,
      post_created_at:,
    ))
  }

  "select
    dm.id,
    dm.conversation_id,
    dm.sender_id,
    sender.username as sender_username,
    dm.body,
    dm.read_at,
    dm.created_at,
    p.id as post_id,
    p.title as post_title,
    p.body as post_body,
    p.link as post_link,
    p.image_url as post_image_url,
    p.user_id as post_author_id,
    post_author.username as post_author_username,
    p.created_at as post_created_at
from direct_messages dm
join users sender on sender.id = dm.sender_id
left join posts p on p.id = dm.post_id
left join users post_author on post_author.id = p.user_id
where dm.conversation_id = $1
order by dm.created_at desc, dm.id desc
limit $2 offset $3;
"
  |> pog.query
  |> pog.parameter(pog.int(conversation_id))
  |> pog.parameter(pog.int(limit))
  |> pog.parameter(pog.int(offset))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub fn mark_conversation_read(
  db: pog.Connection,
  conversation_id: Int,
  reader_id: Int,
  read_at: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  "update direct_messages
set read_at = $3
where conversation_id = $1
  and sender_id != $2
  and read_at is null;
"
  |> pog.query
  |> pog.parameter(pog.int(conversation_id))
  |> pog.parameter(pog.int(reader_id))
  |> pog.parameter(pog.int(read_at))
  |> pog.execute(db)
}

pub type GetUserByIdRow {
  GetUserByIdRow(id: Int, username: String)
}

pub fn get_user_by_id(
  db: pog.Connection,
  id: Int,
) -> Result(pog.Returned(GetUserByIdRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use username <- decode.field(1, decode.string)
    decode.success(GetUserByIdRow(id:, username:))
  }

  "select id, username
from users
where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type GetPostContextByIdRow {
  GetPostContextByIdRow(
    id: Int,
    title: Option(String),
    body: String,
    link: Option(String),
    image_url: Option(String),
    author_id: Int,
    author_username: String,
    created_at: Int,
  )
}

pub fn get_post_context_by_id(
  db: pog.Connection,
  id: Int,
) -> Result(pog.Returned(GetPostContextByIdRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use image_url <- decode.field(4, decode.optional(decode.string))
    use author_id <- decode.field(5, decode.int)
    use author_username <- decode.field(6, decode.string)
    use created_at <- decode.field(7, decode.int)
    decode.success(GetPostContextByIdRow(
      id:,
      title:,
      body:,
      link:,
      image_url:,
      author_id:,
      author_username:,
      created_at:,
    ))
  }

  "select
    p.id,
    p.title,
    p.body,
    p.link,
    p.image_url,
    p.user_id as author_id,
    u.username as author_username,
    p.created_at
from posts p
join users u on u.id = p.user_id
where p.id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

pub type CountUnreadInConversationRow {
  CountUnreadInConversationRow(count: Int)
}

pub fn count_unread_in_conversation(
  db: pog.Connection,
  conversation_id: Int,
  user_id: Int,
) -> Result(pog.Returned(CountUnreadInConversationRow), pog.QueryError) {
  let decoder = {
    use count <- decode.field(0, decode.int)
    decode.success(CountUnreadInConversationRow(count:))
  }

  "select count(*)::bigint as count
from direct_messages
where conversation_id = $1
  and sender_id != $2
  and read_at is null;
"
  |> pog.query
  |> pog.parameter(pog.int(conversation_id))
  |> pog.parameter(pog.int(user_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
