UPDATE users
SET bio = NULLIF($1, '')
WHERE id = $2
RETURNING bio;
