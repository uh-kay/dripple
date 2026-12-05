update direct_messages
set read_at = $3
where conversation_id = $1
  and sender_id != $2
  and read_at is null;
