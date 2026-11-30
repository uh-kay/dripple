-- +goose Up
-- +goose StatementBegin
CREATE TABLE IF NOT EXISTS follows (
    follower_id bigint NOT NULL,
    followee_id bigint NOT NULL,
    created_at bigint NOT NULL,
    PRIMARY KEY (follower_id, followee_id)
);
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
DROP TABLE IF EXISTS follows;
-- +goose StatementEnd
