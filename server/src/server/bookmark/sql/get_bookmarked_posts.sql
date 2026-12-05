select
    p.id,
    p.title as post_title,
    p.body,
    p.link,
    p.image_url as post_image_url,
    p.created_at,
    b.created_at as bookmarked_at,
    u.username,
    u.id as author_id,
    lm.domain,
    lm.site_name,
    lm.title as preview_title,
    lm.description,
    lm.image_url as preview_image_url,
    lm.favicon_url
from bookmarks b
join posts p on p.id = b.post_id
join users u on p.user_id = u.id
left join link_metadatas lm on lm.url = p.link
where b.user_id = $1
order by b.created_at desc, b.post_id desc
limit $2 offset $3;
