select count(*) as count
from posts p
join follows f on f.followee_id = p.user_id and f.follower_id = $1
where f.followee_id is not null;
