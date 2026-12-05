insert into bookmarks (user_id, post_id, created_at)
values ($1, $2, $3)
on conflict (user_id, post_id) do nothing;
