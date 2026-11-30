SELECT
    u.id,
    u.username,
    (f.follower_id IS NOT NULL) AS is_following
FROM users u
LEFT JOIN follows f
    ON f.followee_id = u.id
    AND f.follower_id = $2
WHERE u.id != $2
    AND u.username ILIKE $1 ESCAPE '\'
ORDER BY
    CASE
        WHEN LOWER(u.username) = LOWER($3) THEN 0
        WHEN LOWER(u.username) LIKE LOWER($4) ESCAPE '\' THEN 1
        ELSE 2
    END,
    u.username ASC
LIMIT $5;
