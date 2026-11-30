select
    u.id,
    u.username,
    u.email,
    u.password_hash,
    r.level as role_level,
    m.action_type,
    u.created_at
from users u
join roles r on r.id = u.role_id
left join moderation_actions m on m.user_id = u.id
where email = $1;
