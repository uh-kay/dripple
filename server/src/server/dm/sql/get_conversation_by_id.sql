select id, user1_id, user2_id, created_at, updated_at
from conversations
where id = $1;
