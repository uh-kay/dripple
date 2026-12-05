//// This module contains the code to run the sql queries defined in
//// `./src/server/user/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import pog

/// Runs the `activate_user` query
/// defined in `./src/server/user/sql/activate_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn activate_user(
  db: pog.Connection,
  t_hash: BitArray,
  activated_at: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "with user_id as (
    select id from users u join user_tokens t on t.user_id = u.id
    where t.hash = $1 and t.expiry > $2
),
update_user as (
    update users set activated_at = $2
    where id in (select id from user_id)
    returning id
)
delete from user_tokens
where hash = $1 and user_id in (select id from update_user);
"
  |> pog.query
  |> pog.parameter(pog.bytea(t_hash))
  |> pog.parameter(pog.int(activated_at))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `create_user` query
/// defined in `./src/server/user/sql/create_user.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CreateUserRow {
  CreateUserRow(id: Int)
}

/// Runs the `create_user` query
/// defined in `./src/server/user/sql/create_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_user(
  db: pog.Connection,
  arg_1: String,
  arg_2: String,
  arg_3: String,
  arg_4: Int,
) -> Result(pog.Returned(CreateUserRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    decode.success(CreateUserRow(id:))
  }

  "INSERT INTO users (username, email, password_hash, created_at)
VALUES ($1, $2, $3, $4)
RETURNING id;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.text(arg_3))
  |> pog.parameter(pog.int(arg_4))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_user` query
/// defined in `./src/server/user/sql/delete_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_user(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "DELETE FROM users WHERE id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_role_by_name` query
/// defined in `./src/server/user/sql/get_role_by_name.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetRoleByNameRow {
  GetRoleByNameRow(
    id: Int,
    name: String,
    level: Int,
    description: Option(String),
    created_at: Int,
  )
}

/// Runs the `get_role_by_name` query
/// defined in `./src/server/user/sql/get_role_by_name.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_role_by_name(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(GetRoleByNameRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use name <- decode.field(1, decode.string)
    use level <- decode.field(2, decode.int)
    use description <- decode.field(3, decode.optional(decode.string))
    use created_at <- decode.field(4, decode.int)
    decode.success(GetRoleByNameRow(
      id:,
      name:,
      level:,
      description:,
      created_at:,
    ))
  }

  "SELECT id, name, level, description, created_at FROM roles WHERE name = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_user_by_email` query
/// defined in `./src/server/user/sql/get_user_by_email.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetUserByEmailRow {
  GetUserByEmailRow(
    id: Int,
    username: String,
    email: String,
    password_hash: String,
    role_level: Int,
    action_type: Option(String),
    created_at: Int,
  )
}

/// Runs the `get_user_by_email` query
/// defined in `./src/server/user/sql/get_user_by_email.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_user_by_email(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(GetUserByEmailRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use username <- decode.field(1, decode.string)
    use email <- decode.field(2, decode.string)
    use password_hash <- decode.field(3, decode.string)
    use role_level <- decode.field(4, decode.int)
    use action_type <- decode.field(5, decode.optional(decode.string))
    use created_at <- decode.field(6, decode.int)
    decode.success(GetUserByEmailRow(
      id:,
      username:,
      email:,
      password_hash:,
      role_level:,
      action_type:,
      created_at:,
    ))
  }

  "select
    u.id,
    u.username,
    u.email,
    u.password_hash,
    r.level as role_level,
    m.action_type,
    u.created_at
from users u
join roles r on r.id = u.role_id
left join moderation_actions m on m.user_id = u.id
where email = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_user_by_name` query
/// defined in `./src/server/user/sql/get_user_by_name.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetUserByNameRow {
  GetUserByNameRow(
    id: Int,
    username: String,
    email: String,
    password_hash: String,
    role_level: Int,
    created_at: Int,
  )
}

/// Runs the `get_user_by_name` query
/// defined in `./src/server/user/sql/get_user_by_name.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_user_by_name(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(GetUserByNameRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use username <- decode.field(1, decode.string)
    use email <- decode.field(2, decode.string)
    use password_hash <- decode.field(3, decode.string)
    use role_level <- decode.field(4, decode.int)
    use created_at <- decode.field(5, decode.int)
    decode.success(GetUserByNameRow(
      id:,
      username:,
      email:,
      password_hash:,
      role_level:,
      created_at:,
    ))
  }

  "SELECT u.id, u.username, u.email, u.password_hash, r.level as role_level, u.created_at
FROM users u
JOIN roles r ON r.id = u.role_id
WHERE u.username = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_user_by_token` query
/// defined in `./src/server/user/sql/get_user_by_token.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetUserByTokenRow {
  GetUserByTokenRow(
    id: Int,
    username: String,
    email: String,
    password_hash: String,
    role_level: Int,
    action_type: Option(String),
    created_at: Int,
  )
}

/// Runs the `get_user_by_token` query
/// defined in `./src/server/user/sql/get_user_by_token.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_user_by_token(
  db: pog.Connection,
  t_hash: BitArray,
  arg_2: Int,
) -> Result(pog.Returned(GetUserByTokenRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use username <- decode.field(1, decode.string)
    use email <- decode.field(2, decode.string)
    use password_hash <- decode.field(3, decode.string)
    use role_level <- decode.field(4, decode.int)
    use action_type <- decode.field(5, decode.optional(decode.string))
    use created_at <- decode.field(6, decode.int)
    decode.success(GetUserByTokenRow(
      id:,
      username:,
      email:,
      password_hash:,
      role_level:,
      action_type:,
      created_at:,
    ))
  }

  "select u.id, u.username, u.email, u.password_hash, r.level as role_level, m.action_type, u.created_at
from users u
join user_tokens t on t.user_id = u.id
join roles r on r.id = u.role_id
left join moderation_actions m on m.user_id = u.id
where t.hash = $1 and t.expiry > $2;
"
  |> pog.query
  |> pog.parameter(pog.bytea(t_hash))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_user_profile` query
/// defined in `./src/server/user/sql/get_user_profile.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetUserProfileRow {
  GetUserProfileRow(
    id: Int,
    bio: Option(String),
    created_at: Int,
    followees: List(Int),
    posts: String,
    total_posts: Int,
  )
}

/// Runs the `get_user_profile` query
/// defined in `./src/server/user/sql/get_user_profile.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_user_profile(
  db: pog.Connection,
  arg_1: String,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(GetUserProfileRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use bio <- decode.field(1, decode.optional(decode.string))
    use created_at <- decode.field(2, decode.int)
    use followees <- decode.field(3, decode.list(decode.int))
    use posts <- decode.field(4, decode.string)
    use total_posts <- decode.field(5, decode.int)
    decode.success(GetUserProfileRow(
      id:,
      bio:,
      created_at:,
      followees:,
      posts:,
      total_posts:,
    ))
  }

  "SELECT
    u.id,
    u.bio,
    u.created_at,
    COALESCE(f.follower_ids, '{}') AS followees,
    COALESCE(p.posts, '[]') AS posts,
    (SELECT COUNT(*) FROM posts WHERE user_id = u.id) AS total_posts
FROM users u
LEFT JOIN (
    SELECT
        followee_id,
        ARRAY_AGG(follower_id::int) AS follower_ids
    FROM follows
    WHERE followee_id = (SELECT id FROM users WHERE username = $1)
    GROUP BY followee_id
) f ON u.id = f.followee_id
LEFT JOIN (
    SELECT
        p.user_id,
        JSON_AGG(
            JSON_BUILD_OBJECT(
                'id', p.id,
                'created_at', p.created_at,
                'title', p.title,
                'body', p.body,
                'link', p.link,
                'image_url', p.image_url,
                'preview', CASE WHEN lm.url IS NOT NULL THEN
                    JSON_BUILD_OBJECT(
                        'url', lm.url,
                        'domain', lm.domain,
                        'site_name', lm.site_name,
                        'title', lm.title,
                        'description', lm.description,
                        'image_url', lm.image_url,
                        'favicon_url', lm.favicon_url
                    )
                END
            )
            ORDER BY p.created_at DESC, p.id DESC
        ) AS posts
    FROM (
        SELECT * FROM posts
        WHERE user_id = (SELECT id FROM users WHERE username = $1)
        ORDER BY created_at DESC, id DESC
        LIMIT $2 OFFSET $3
    ) p
    LEFT JOIN link_metadatas lm ON lm.url = p.link
    GROUP BY p.user_id
) p ON u.id = p.user_id
WHERE u.username = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `search_users` query
/// defined in `./src/server/user/sql/search_users.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type SearchUsersRow {
  SearchUsersRow(id: Int, username: String, is_following: Bool)
}

/// Runs the `search_users` query
/// defined in `./src/server/user/sql/search_users.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn search_users(
  db: pog.Connection,
  arg_1: String,
  f_ollower_id: Int,
  arg_3: String,
  arg_4: String,
  arg_5: Int,
) -> Result(pog.Returned(SearchUsersRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use username <- decode.field(1, decode.string)
    use is_following <- decode.field(2, decode.bool)
    decode.success(SearchUsersRow(id:, username:, is_following:))
  }

  "SELECT
    u.id,
    u.username,
    (f.follower_id IS NOT NULL) AS is_following
FROM users u
LEFT JOIN follows f
    ON f.followee_id = u.id
    AND f.follower_id = $2
WHERE u.id != $2
    AND u.username ILIKE $1 ESCAPE '\\'
ORDER BY
    CASE
        WHEN LOWER(u.username) = LOWER($3) THEN 0
        WHEN LOWER(u.username) LIKE LOWER($4) ESCAPE '\\' THEN 1
        ELSE 2
    END,
    u.username ASC
LIMIT $5;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.int(f_ollower_id))
  |> pog.parameter(pog.text(arg_3))
  |> pog.parameter(pog.text(arg_4))
  |> pog.parameter(pog.int(arg_5))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `update_user_bio` query
/// defined in `./src/server/user/sql/update_user_bio.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type UpdateUserBioRow {
  UpdateUserBioRow(bio: Option(String))
}

/// Runs the `update_user_bio` query
/// defined in `./src/server/user/sql/update_user_bio.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_user_bio(
  db: pog.Connection,
  arg_1: String,
  arg_2: Int,
) -> Result(pog.Returned(UpdateUserBioRow), pog.QueryError) {
  let decoder = {
    use bio <- decode.field(0, decode.optional(decode.string))
    decode.success(UpdateUserBioRow(bio:))
  }

  "UPDATE users
SET bio = NULLIF($1, '')
WHERE id = $2
RETURNING bio;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
