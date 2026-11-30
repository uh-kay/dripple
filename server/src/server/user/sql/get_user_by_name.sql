SELECT u.id, u.username, u.email, u.password_hash, r.level as role_level, u.created_at
FROM users u
JOIN roles r ON r.id = u.role_id
WHERE u.username = $1;
