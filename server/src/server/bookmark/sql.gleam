//// This module contains the code to run the sql queries defined in
//// `./src/server/bookmark/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import pog

/// A row you get from running the `count_bookmarked_posts` query
/// defined in `./src/server/bookmark/sql/count_bookmarked_posts.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type CountBookmarkedPostsRow {
  CountBookmarkedPostsRow(count: Int)
}

/// Runs the `count_bookmarked_posts` query
/// defined in `./src/server/bookmark/sql/count_bookmarked_posts.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn count_bookmarked_posts(
  db: pog.Connection,
  arg_1: Int,
) -> Result(pog.Returned(CountBookmarkedPostsRow), pog.QueryError) {
  let decoder = {
    use count <- decode.field(0, decode.int)
    decode.success(CountBookmarkedPostsRow(count:))
  }

  "select count(*) as count
from bookmarks
where user_id = $1;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `create_bookmark` query
/// defined in `./src/server/bookmark/sql/create_bookmark.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_bookmark(
  db: pog.Connection,
  arg_1: Int,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "insert into bookmarks (user_id, post_id, created_at)
values ($1, $2, $3)
on conflict (user_id, post_id) do nothing;
"
  |> pog.query
  |> pog.parameter(pog.int(arg_1))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `delete_bookmark` query
/// defined in `./src/server/bookmark/sql/delete_bookmark.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn delete_bookmark(
  db: pog.Connection,
  user_id: Int,
  arg_2: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "delete from bookmarks
where user_id = $1 and post_id = $2;
"
  |> pog.query
  |> pog.parameter(pog.int(user_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_bookmarked_post_ids` query
/// defined in `./src/server/bookmark/sql/get_bookmarked_post_ids.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetBookmarkedPostIdsRow {
  GetBookmarkedPostIdsRow(post_id: Int)
}

/// Runs the `get_bookmarked_post_ids` query
/// defined in `./src/server/bookmark/sql/get_bookmarked_post_ids.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_bookmarked_post_ids(
  db: pog.Connection,
  user_id: Int,
) -> Result(pog.Returned(GetBookmarkedPostIdsRow), pog.QueryError) {
  let decoder = {
    use post_id <- decode.field(0, decode.int)
    decode.success(GetBookmarkedPostIdsRow(post_id:))
  }

  "select post_id
from bookmarks
where user_id = $1
order by created_at desc, post_id desc;
"
  |> pog.query
  |> pog.parameter(pog.int(user_id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_bookmarked_posts` query
/// defined in `./src/server/bookmark/sql/get_bookmarked_posts.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetBookmarkedPostsRow {
  GetBookmarkedPostsRow(
    id: Int,
    post_title: Option(String),
    body: String,
    link: Option(String),
    post_image_url: Option(String),
    created_at: Int,
    bookmarked_at: Int,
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

/// Runs the `get_bookmarked_posts` query
/// defined in `./src/server/bookmark/sql/get_bookmarked_posts.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_bookmarked_posts(
  db: pog.Connection,
  b_user_id: Int,
  arg_2: Int,
  arg_3: Int,
) -> Result(pog.Returned(GetBookmarkedPostsRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use post_title <- decode.field(1, decode.optional(decode.string))
    use body <- decode.field(2, decode.string)
    use link <- decode.field(3, decode.optional(decode.string))
    use post_image_url <- decode.field(4, decode.optional(decode.string))
    use created_at <- decode.field(5, decode.int)
    use bookmarked_at <- decode.field(6, decode.int)
    use username <- decode.field(7, decode.string)
    use author_id <- decode.field(8, decode.int)
    use domain <- decode.field(9, decode.optional(decode.string))
    use site_name <- decode.field(10, decode.optional(decode.string))
    use preview_title <- decode.field(11, decode.optional(decode.string))
    use description <- decode.field(12, decode.optional(decode.string))
    use preview_image_url <- decode.field(13, decode.optional(decode.string))
    use favicon_url <- decode.field(14, decode.optional(decode.string))
    decode.success(GetBookmarkedPostsRow(
      id:,
      post_title:,
      body:,
      link:,
      post_image_url:,
      created_at:,
      bookmarked_at:,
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
    b.created_at as bookmarked_at,
    u.username,
    u.id as author_id,
    lm.domain,
    lm.site_name,
    lm.title as preview_title,
    lm.description,
    lm.image_url as preview_image_url,
    lm.favicon_url
from bookmarks b
join posts p on p.id = b.post_id
join users u on p.user_id = u.id
left join link_metadatas lm on lm.url = p.link
where b.user_id = $1
order by b.created_at desc, b.post_id desc
limit $2 offset $3;
"
  |> pog.query
  |> pog.parameter(pog.int(b_user_id))
  |> pog.parameter(pog.int(arg_2))
  |> pog.parameter(pog.int(arg_3))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
