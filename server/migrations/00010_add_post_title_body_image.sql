-- +goose Up
-- +goose StatementBegin
ALTER TABLE posts
    ADD COLUMN IF NOT EXISTS title text,
    ADD COLUMN IF NOT EXISTS body text,
    ADD COLUMN IF NOT EXISTS image_url text;

UPDATE posts
SET body = link
WHERE body IS NULL;

ALTER TABLE posts
    ALTER COLUMN body SET NOT NULL,
    ALTER COLUMN body SET DEFAULT '',
    ALTER COLUMN link DROP NOT NULL;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
UPDATE posts
SET link = COALESCE(link, body);

ALTER TABLE posts
    ALTER COLUMN link SET NOT NULL,
    DROP COLUMN IF EXISTS title,
    DROP COLUMN IF EXISTS body,
    DROP COLUMN IF EXISTS image_url;
-- +goose StatementEnd
