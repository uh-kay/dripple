select post_id
from bookmarks
where user_id = $1
order by created_at desc, post_id desc;
