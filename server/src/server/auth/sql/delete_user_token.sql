DELETE FROM user_tokens
WHERE scope = $1 AND user_id = $2;
