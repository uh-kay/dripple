select id, title, body, link, image_url, user_id, created_at
from posts
where created_at < $1 and created_at > $2;
