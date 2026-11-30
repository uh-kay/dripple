-- +goose Up
-- +goose StatementBegin
ALTER TABLE link_metadatas
    ADD COLUMN IF NOT EXISTS domain text,
    ADD COLUMN IF NOT EXISTS site_name text,
    ADD COLUMN IF NOT EXISTS image_url text,
    ADD COLUMN IF NOT EXISTS favicon_url text,
    ADD COLUMN IF NOT EXISTS updated_at bigint;

ALTER TABLE link_metadatas
    ALTER COLUMN title DROP NOT NULL;

UPDATE link_metadatas
SET
    domain = COALESCE(
        NULLIF(
            regexp_replace(
                regexp_replace(url, '^https?://(www\.)?', ''),
                '/.*$',
                ''
            ),
            ''
        ),
        url
    ),
    site_name = CASE
        WHEN service = 'youtube' THEN 'YouTube'
        WHEN service = 'wikipedia' THEN 'Wikipedia'
        ELSE NULL
    END,
    title = COALESCE(
        NULLIF(title, ''),
        NULLIF(metadata->>'title', '')
    ),
    description = NULLIF(description, ''),
    image_url = NULLIF(metadata->>'thumbnail_url', ''),
    updated_at = created_at;

ALTER TABLE link_metadatas
    ALTER COLUMN domain SET NOT NULL,
    ALTER COLUMN updated_at SET NOT NULL;

ALTER TABLE link_metadatas
    DROP COLUMN IF EXISTS service,
    DROP COLUMN IF EXISTS metadata;
-- +goose StatementEnd

-- +goose Down
-- +goose StatementBegin
ALTER TABLE link_metadatas
    ADD COLUMN IF NOT EXISTS service text NOT NULL DEFAULT 'generic',
    ADD COLUMN IF NOT EXISTS metadata jsonb;

UPDATE link_metadatas
SET title = COALESCE(title, '');

ALTER TABLE link_metadatas
    ALTER COLUMN title SET NOT NULL;

ALTER TABLE link_metadatas
    DROP COLUMN IF EXISTS domain,
    DROP COLUMN IF EXISTS site_name,
    DROP COLUMN IF EXISTS image_url,
    DROP COLUMN IF EXISTS favicon_url,
    DROP COLUMN IF EXISTS updated_at;
-- +goose StatementEnd
