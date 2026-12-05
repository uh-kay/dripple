select
    c.id,
    other_user.id as other_user_id,
    other_user.username as other_username,
    c.updated_at,
    (
        select count(*)
        from direct_messages unread_dm
        where unread_dm.conversation_id = c.id
          and unread_dm.sender_id != $1
          and unread_dm.read_at is null
    )::bigint as unread_count,
    last_dm.id as last_message_id,
    last_dm.sender_id as last_message_sender_id,
    last_sender.username as last_message_sender_username,
    last_dm.body as last_message_body,
    last_dm.read_at as last_message_read_at,
    last_dm.created_at as last_message_created_at,
    last_post.id as last_post_id,
    last_post.title as last_post_title,
    last_post.body as last_post_body,
    last_post.link as last_post_link,
    last_post.image_url as last_post_image_url,
    last_post.user_id as last_post_author_id,
    last_post_author.username as last_post_author_username,
    last_post.created_at as last_post_created_at
from conversations c
join users other_user
  on other_user.id = case when c.user1_id = $1 then c.user2_id else c.user1_id end
left join lateral (
    select dm.*
    from direct_messages dm
    where dm.conversation_id = c.id
    order by dm.created_at desc, dm.id desc
    limit 1
) last_dm on true
left join users last_sender on last_sender.id = last_dm.sender_id
left join posts last_post on last_post.id = last_dm.post_id
left join users last_post_author on last_post_author.id = last_post.user_id
where c.user1_id = $1 or c.user2_id = $1
order by c.updated_at desc, c.id desc;
