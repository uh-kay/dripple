select count(*)::bigint as count
from direct_messages
where conversation_id = $1
  and sender_id != $2
  and read_at is null;
