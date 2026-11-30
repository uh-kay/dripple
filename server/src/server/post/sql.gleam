//// This module contains the code to run the sql queries defined in
//// `./src/server/post/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import pog

/// A row you get from running the `count_followed_user_posts` query
/// defined in `./src/server/post/sql/count_followed_user_posts.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CountFollowedUserPostsRow {
  CountFollowedUserPostsRow(count: Int)
}

/// Runs the `count_followed_user_posts` query
/// defined in `./src/server/post/sql/count_followed_user_posts.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn count_followed_user_posts(
  db: pog.Connection,
  f_ollower_id: Int,
) -> Result(pog.Returned(CountFollowedUserPostsRow), pog.QueryError) {
  let decoder = {
    use count <- decode.field(0, decode.int)
    decode.success(CountFollowedUserPostsRow(count:))
  }

  "select count(*) as count
from posts p
join follows f on f.followee_id = p.user_id and f.follower_id = $1
where f.followee_id is not null;
"
  |> pog.query
  |> pog.parameter(pog.int(f_ollower_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `count_posts_by_image_url` query
/// defined in `./src/server/post/sql/count_posts_by_image_url.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CountPostsByImageUrlRow {
  CountPostsByImageUrlRow(count: Int)
}

/// Runs the `count_posts_by_image_url` query
/// defined in `./src/server/post/sql/count_posts_by_image_url.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn count_posts_by_image_url(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(CountPostsByImageUrlRow), pog.QueryError) {
  let decoder = {
    use count <- decode.field(0, decode.int)
    decode.success(CountPostsByImageUrlRow(count:))
  }

  "select count(*) as count
from posts
where image_url = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_post` query
/// defined in `./src/server/post/sql/create_post.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_post(
  db: pog.Connection,
  arg_1: String,
  arg_2: String,
  arg_3: String,
  arg_4: String,
  arg_5: Int,
  arg_6: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "insert into posts (title, body, link, image_url, user_id, created_at)
values (nullif($1, ''), $2, nullif($3, ''), nullif($4, ''), $5, $6);
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.text(arg_3))
  |> pog.parameter(pog.text(arg_4))
  |> pog.parameter(pog.int(arg_5))
  |> pog.parameter(pog.int(arg_6))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_post` query
/// defined in `./src/server/post/sql/delete_post.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_post(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from posts where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_followed_user_posts` query
/// defined in `./src/server/post/sql/get_followed_user_posts.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetFollowedUserPostsRow {
  GetFollowedUserPostsRow(
    id: Int,
    post_title: Option(String),
    body: String,
    link: Option(String),
    post_image_url: Option(String),
    created_at: Int,
    username: String,
    author_id: Int,
    domain: Option(String),
    site_name: Option(String),
    preview_title: Option(String),
    description: Option(String),
    preview_image_url: Option(String),
    favicon_url: Option(String),
  )
}

/// Runs the `get_followed_user_posts` query
/// defined in `./src/server/post/sql/get_followed_user_posts.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_followed_user_posts(
  db: pog.Connection,
  f_ollower_id: Int,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(GetFollowedUserPostsRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use post_title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use post_image_url <- decode.field(4, decode.optional(decode.string))
    use created_at <- decode.field(5, decode.int)
    use username <- decode.field(6, decode.string)
    use author_id <- decode.field(7, decode.int)
    use domain <- decode.field(8, decode.optional(decode.string))
    use site_name <- decode.field(9, decode.optional(decode.string))
    use preview_title <- decode.field(10, decode.optional(decode.string))
    use description <- decode.field(11, decode.optional(decode.string))
    use preview_image_url <- decode.field(12, decode.optional(decode.string))
    use favicon_url <- decode.field(13, decode.optional(decode.string))
    decode.success(GetFollowedUserPostsRow(
      id:,
      post_title:,
      body:,
      link:,
      post_image_url:,
      created_at:,
      username:,
      author_id:,
      domain:,
      site_name:,
      preview_title:,
      description:,
      preview_image_url:,
      favicon_url:,
    ))
  }

  "select
    p.id,
    p.title as post_title,
    p.body,
    p.link,
    p.image_url as post_image_url,
    p.created_at,
    u.username,
    u.id as author_id,
    lm.domain,
    lm.site_name,
    lm.title as preview_title,
    lm.description,
    lm.image_url as preview_image_url,
    lm.favicon_url
from posts p
join users u on p.user_id = u.id
left join link_metadatas lm on lm.url = p.link
join follows f on f.followee_id = p.user_id and f.follower_id = $1
where f.followee_id is not null
order by p.created_at desc, p.id desc
limit $2 offset $3;
"
  |> pog.query
  |> pog.parameter(pog.int(f_ollower_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_post_by_date` query
/// defined in `./src/server/post/sql/get_post_by_date.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetPostByDateRow {
  GetPostByDateRow(
    id: Int,
    title: Option(String),
    body: String,
    link: Option(String),
    image_url: Option(String),
    user_id: Int,
    created_at: Int,
  )
}

/// Runs the `get_post_by_date` query
/// defined in `./src/server/post/sql/get_post_by_date.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_post_by_date(
  db: pog.Connection,
  arg_1: Int,
  arg_2: Int,
) -> Result(pog.Returned(GetPostByDateRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use image_url <- decode.field(4, decode.optional(decode.string))
    use user_id <- decode.field(5, decode.int)
    use created_at <- decode.field(6, decode.int)
    decode.success(GetPostByDateRow(
      id:,
      title:,
      body:,
      link:,
      image_url:,
      user_id:,
      created_at:,
    ))
  }

  "select id, title, body, link, image_url, user_id, created_at
from posts
where created_at < $1 and created_at > $2;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_post_by_id` query
/// defined in `./src/server/post/sql/get_post_by_id.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetPostByIdRow {
  GetPostByIdRow(
    id: Int,
    title: Option(String),
    body: String,
    link: Option(String),
    image_url: Option(String),
    user_id: Int,
    created_at: Int,
  )
}

/// Runs the `get_post_by_id` query
/// defined in `./src/server/post/sql/get_post_by_id.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_post_by_id(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(GetPostByIdRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use image_url <- decode.field(4, decode.optional(decode.string))
    use user_id <- decode.field(5, decode.int)
    use created_at <- decode.field(6, decode.int)
    decode.success(GetPostByIdRow(
      id:,
      title:,
      body:,
      link:,
      image_url:,
      user_id:,
      created_at:,
    ))
  }

  "select id, title, body, link, image_url, user_id, created_at
from posts
where id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_posts_by_user` query
/// defined in `./src/server/post/sql/get_posts_by_user.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetPostsByUserRow {
  GetPostsByUserRow(
    id: Int,
    title: Option(String),
    body: String,
    link: Option(String),
    image_url: Option(String),
    user_id: Int,
    username: String,
    created_at: Int,
  )
}

/// Runs the `get_posts_by_user` query
/// defined in `./src/server/post/sql/get_posts_by_user.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_posts_by_user(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(GetPostsByUserRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use image_url <- decode.field(4, decode.optional(decode.string))
    use user_id <- decode.field(5, decode.int)
    use username <- decode.field(6, decode.string)
    use created_at <- decode.field(7, decode.int)
    decode.success(GetPostsByUserRow(
      id:,
      title:,
      body:,
      link:,
      image_url:,
      user_id:,
      username:,
      created_at:,
    ))
  }

  "select p.id, p.title, p.body, p.link, p.image_url, p.user_id, u.username, p.created_at
from posts p
inner join users u on p.user_id = u.id
where u.username = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
