with update_report as (
  update reports set status = 'muted'
  where reportee = $1
)
insert into moderation_actions (user_id, moderator_id, action_type, created_at)
values ((select id from users where username = $1), $2, 'muted', $3);
