select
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
