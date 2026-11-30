//// This module contains the code to run the sql queries defined in
//// `./src/server/mod_action/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import pog

/// Runs the `ban_user` query
/// defined in `./src/server/mod_action/sql/ban_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn ban_user(
  db: pog.Connection,
  reportee: String,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "with update_report as (
  update reports set status = 'banned'
  where reportee = $1
)
insert into moderation_actions (user_id, moderator_id, action_type, created_at)
values ((select id from users where username = $1), $2, 'banned', $3);
"
  |> pog.query
  |> pog.parameter(pog.text(reportee))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_user_mod_action` query
/// defined in `./src/server/mod_action/sql/get_user_mod_action.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetUserModActionRow {
  GetUserModActionRow(action_type: String)
}

/// Runs the `get_user_mod_action` query
/// defined in `./src/server/mod_action/sql/get_user_mod_action.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_user_mod_action(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(GetUserModActionRow), pog.QueryError) {
  let decoder = {
    use action_type <- decode.field(0, decode.string)
    decode.success(GetUserModActionRow(action_type:))
  }

  "select action_type from moderation_actions
where user_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `mute_user` query
/// defined in `./src/server/mod_action/sql/mute_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn mute_user(
  db: pog.Connection,
  reportee: String,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "with update_report as (
  update reports set status = 'muted'
  where reportee = $1
)
insert into moderation_actions (user_id, moderator_id, action_type, created_at)
values ((select id from users where username = $1), $2, 'muted', $3);
"
  |> pog.query
  |> pog.parameter(pog.text(reportee))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `revoke_ban` query
/// defined in `./src/server/mod_action/sql/revoke_ban.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn revoke_ban(
  db: pog.Connection,
  user_id: Int,
  arg_2: String,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from moderation_actions where user_id = $1 and action_type = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(user_id))
  |> pog.parameter(pog.text(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
