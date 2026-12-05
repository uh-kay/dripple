select count(*) as count
from bookmarks
where user_id = $1;
