import gleam/list
import gleam/result
import pog
import server/context
import server/follow/sql
import server/helper

pub type FollowError {
  QueryError(pog.QueryError)
}

pub fn follow_user(ctx: context.Context, follower_id: Int, followee_id: Int) {
  sql.follow_user(ctx.db, follower_id, followee_id, helper.current_time())
  |> result.map_error(QueryError)
}

pub fn unfollow_user(ctx: context.Context, follower_id: Int, followee_id: Int) {
  sql.unfollow_user(ctx.db, follower_id, followee_id)
  |> result.map_error(QueryError)
}

pub fn get_followed_user(ctx: context.Context, follower_id: Int) {
  sql.get_followed_user(ctx.db, follower_id)
  |> result.map(fn(row) { list.map(row.rows, fn(row) { row.username }) })
  |> result.map_error(QueryError)
}

pub fn handle_error(err: FollowError) {
  case err {
    QueryError(_) -> helper.internal_server_error()
  }
}
