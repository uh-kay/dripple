SELECT
    url,
    domain,
    site_name,
    title,
    description,
    image_url,
    favicon_url,
    created_at,
    updated_at
FROM link_metadatas
WHERE url = $1;
