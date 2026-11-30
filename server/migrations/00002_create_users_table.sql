-- +goose Up
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS users (
    id bigserial primary key,
    username varchar(255) unique not null,
    email citext unique not null,
    role_id bigint not null default 1 references roles(id),
    password_hash text not null,
    bio text,
    activated_at bigint,
    created_at bigint not null
);
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TABLE IF EXISTS users;
-- +goose StatementEnd
