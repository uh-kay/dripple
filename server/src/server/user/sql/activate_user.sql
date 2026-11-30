with user_id as (
    select id from users u join user_tokens t on t.user_id = u.id
    where t.hash = $1 and t.expiry > $2
),
update_user as (
    update users set activated_at = $2
    where id in (select id from user_id)
    returning id
)
delete from user_tokens
where hash = $1 and user_id in (select id from update_user);
