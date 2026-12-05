insert into conversations (user1_id, user2_id, created_at, updated_at)
values ($1, $2, $3, $3)
on conflict (user1_id, user2_id)
do update set updated_at = excluded.updated_at
returning id, user1_id, user2_id, created_at, updated_at;
