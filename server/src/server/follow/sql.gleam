//// This module contains the code to run the sql queries defined in
//// `./src/server/follow/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import pog

/// Runs the `follow_user` query
/// defined in `./src/server/follow/sql/follow_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn follow_user(
  db: pog.Connection,
  arg_1: Int,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "INSERT INTO follows (follower_id, followee_id, created_at)
VALUES ($1, $2, $3);
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_followed_user` query
/// defined in `./src/server/follow/sql/get_followed_user.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetFollowedUserRow {
  GetFollowedUserRow(username: String)
}

/// Runs the `get_followed_user` query
/// defined in `./src/server/follow/sql/get_followed_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_followed_user(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(GetFollowedUserRow), pog.QueryError) {
  let decoder = {
    use username <- decode.field(0, decode.string)
    decode.success(GetFollowedUserRow(username:))
  }

  "select u.username
from follows f
join users u on f.followee_id = u.id
where follower_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `unfollow_user` query
/// defined in `./src/server/follow/sql/unfollow_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn unfollow_user(
  db: pog.Connection,
  follower_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "DELETE FROM follows WHERE follower_id = $1 AND followee_id = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(follower_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
