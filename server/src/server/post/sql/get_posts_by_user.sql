select p.id, p.title, p.body, p.link, p.image_url, p.user_id, u.username, p.created_at
from posts p
inner join users u on p.user_id = u.id
where u.username = $1;
