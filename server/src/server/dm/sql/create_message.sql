insert into direct_messages (conversation_id, sender_id, body, post_id, created_at)
values ($1, $2, $3, nullif($4::bigint, 0), $5)
returning id, conversation_id, sender_id, body, post_id, read_at, created_at;
