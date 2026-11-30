select u.id, u.username, u.email, u.password_hash, r.level as role_level, m.action_type, u.created_at
from users u
join user_tokens t on t.user_id = u.id
join roles r on r.id = u.role_id
left join moderation_actions m on m.user_id = u.id
where t.hash = $1 and t.expiry > $2;
