INSERT INTO link_metadatas (
    url,
    domain,
    site_name,
    title,
    description,
    image_url,
    favicon_url,
    created_at,
    updated_at
)
VALUES (
    $1,
    $2,
    NULLIF($3, ''),
    NULLIF($4, ''),
    NULLIF($5, ''),
    NULLIF($6, ''),
    NULLIF($7, ''),
    $8,
    $9
)
ON CONFLICT (url) DO UPDATE SET
    domain = EXCLUDED.domain,
    site_name = EXCLUDED.site_name,
    title = EXCLUDED.title,
    description = EXCLUDED.description,
    image_url = EXCLUDED.image_url,
    favicon_url = EXCLUDED.favicon_url,
    updated_at = EXCLUDED.updated_at;
