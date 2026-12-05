select
    dm.id,
    dm.conversation_id,
    dm.sender_id,
    sender.username as sender_username,
    dm.body,
    dm.read_at,
    dm.created_at,
    p.id as post_id,
    p.title as post_title,
    p.body as post_body,
    p.link as post_link,
    p.image_url as post_image_url,
    p.user_id as post_author_id,
    post_author.username as post_author_username,
    p.created_at as post_created_at
from direct_messages dm
join users sender on sender.id = dm.sender_id
left join posts p on p.id = dm.post_id
left join users post_author on post_author.id = p.user_id
where dm.conversation_id = $1
order by dm.created_at desc, dm.id desc
limit $2 offset $3;
