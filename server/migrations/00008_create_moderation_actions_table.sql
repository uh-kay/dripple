-- +goose Up
-- +goose StatementBegin
create table if not exists moderation_actions (
    id bigserial primary key,
    user_id bigint not null references users(id),
    moderator_id bigint not null references users(id),
    action_type text not null,
    reason text,
    created_at bigint not null
);

create index idx_moderation_actions_action_type on moderation_actions(action_type);
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
drop table if exists moderation_actions;
-- +goose StatementEnd
