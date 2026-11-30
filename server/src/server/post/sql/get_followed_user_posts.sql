select
    p.id,
    p.title as post_title,
    p.body,
    p.link,
    p.image_url as post_image_url,
    p.created_at,
    u.username,
    u.id as author_id,
    lm.domain,
    lm.site_name,
    lm.title as preview_title,
    lm.description,
    lm.image_url as preview_image_url,
    lm.favicon_url
from posts p
join users u on p.user_id = u.id
left join link_metadatas lm on lm.url = p.link
join follows f on f.followee_id = p.user_id and f.follower_id = $1
where f.followee_id is not null
order by p.created_at desc, p.id desc
limit $2 offset $3;
