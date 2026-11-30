select count(*) as count
from posts
where image_url = $1;
