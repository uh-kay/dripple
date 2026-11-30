select u.username
from follows f
join users u on f.followee_id = u.id
where follower_id = $1;
