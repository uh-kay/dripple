insert into posts (title, body, link, image_url, user_id, created_at)
values (nullif($1, ''), $2, nullif($3, ''), nullif($4, ''), $5, $6);
