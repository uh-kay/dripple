select id, title, body, link, image_url, user_id, created_at
from posts
where id = $1;
