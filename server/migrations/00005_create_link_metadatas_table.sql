-- +goose Up
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS link_metadatas(
    url text primary key,
    service text not null,
    title text not null,
    description text,
    created_at bigint not null,
    metadata jsonb
);
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TABLE IF EXISTS link_metadatas;
-- +goose StatementEnd
