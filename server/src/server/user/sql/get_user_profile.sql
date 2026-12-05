SELECT
    u.id,
    u.bio,
    u.created_at,
    COALESCE(f.follower_ids, '{}') AS followees,
    COALESCE(p.posts, '[]') AS posts,
    (SELECT COUNT(*) FROM posts WHERE user_id = u.id) AS total_posts
FROM users u
LEFT JOIN (
    SELECT
        followee_id,
        ARRAY_AGG(follower_id::int) AS follower_ids
    FROM follows
    WHERE followee_id = (SELECT id FROM users WHERE username = $1)
    GROUP BY followee_id
) f ON u.id = f.followee_id
LEFT JOIN (
    SELECT
        p.user_id,
        JSON_AGG(
            JSON_BUILD_OBJECT(
                'id', p.id,
                'created_at', p.created_at,
                'title', p.title,
                'body', p.body,
                'link', p.link,
                'image_url', p.image_url,
                'preview', CASE WHEN lm.url IS NOT NULL THEN
                    JSON_BUILD_OBJECT(
                        'url', lm.url,
                        'domain', lm.domain,
                        'site_name', lm.site_name,
                        'title', lm.title,
                        'description', lm.description,
                        'image_url', lm.image_url,
                        'favicon_url', lm.favicon_url
                    )
                END
            )
            ORDER BY p.created_at DESC, p.id DESC
        ) AS posts
    FROM (
        SELECT * FROM posts
        WHERE user_id = (SELECT id FROM users WHERE username = $1)
        ORDER BY created_at DESC, id DESC
        LIMIT $2 OFFSET $3
    ) p
    LEFT JOIN link_metadatas lm ON lm.url = p.link
    GROUP BY p.user_id
) p ON u.id = p.user_id
WHERE u.username = $1;
