import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import pog
import server/context.{type Context}
import server/helper
import server/post/sql
import server/upload
import shared
import valid
import wisp.{type Request}

pub type PostError {
  PostLookupError(pog.QueryError)
  CreatePostError(pog.QueryError)
  DeletePostError(pog.QueryError)
  GetFollowedUserError(pog.QueryError)
  PostNotFoundError
  Unauthorized
}

pub fn title_validator(title: Option(String)) {
  case title {
    None -> valid.ok(None)
    Some(raw) -> {
      let trimmed = string.trim(raw)
      case trimmed {
        "" -> valid.ok(None)
        _ -> {
          use validated <- valid.check(
            trimmed,
            valid.string_max_length(
              shared.post_title_max_length,
              "title must not be more than "
                <> int.to_string(shared.post_title_max_length)
                <> " characters",
            ),
          )
          valid.ok(Some(validated))
        }
      }
    }
  }
}

pub fn body_validator(body: String) {
  let trimmed = string.trim(body)
  use validated <- valid.check(
    trimmed,
    valid.string_max_length(
      shared.post_body_max_length,
      "body must not be more than "
        <> int.to_string(shared.post_body_max_length)
        <> " characters",
    ),
  )

  valid.ok(validated)
}

pub fn create_post(
  ctx: Context,
  title: Option(String),
  body: String,
  link: Option(String),
  image_url: Option(String),
) -> Result(Nil, PostError) {
  case ctx.user {
    Some(user) -> {
      case
        sql.create_post(
          ctx.db,
          option.unwrap(title, ""),
          body,
          option.unwrap(link, ""),
          option.unwrap(image_url, ""),
          user.id,
          helper.current_time(),
        )
      {
        Ok(_) -> Ok(Nil)
        Error(err) -> Error(CreatePostError(err))
      }
    }
    None -> Error(Unauthorized)
  }
}

pub fn delete_post(ctx: Context, id: Int) -> Result(Nil, PostError) {
  let image_url = case ctx.post {
    Some(post) if post.id == id -> post.image_url
    _ ->
      case get_post_by_id(ctx, id) {
        Ok(post) -> post.image_url
        Error(_) -> None
      }
  }

  use _ <- result.try(
    sql.delete_post(ctx.db, id) |> result.map_error(DeletePostError),
  )

  case image_url {
    Some(url) ->
      case sql.count_posts_by_image_url(ctx.db, url) {
        Ok(returned) ->
          case list.first(returned.rows) {
            Ok(row) if row.count == 0 ->
              upload.delete_uploaded_image(ctx.upload_dir, url)
            _ -> Nil
          }
        Error(_) -> Nil
      }
    None -> Nil
  }

  Ok(Nil)
}

pub fn get_post_by_id(ctx: Context, id: Int) -> Result(shared.Post, PostError) {
  use post <- result.try(
    sql.get_post_by_id(ctx.db, id) |> result.map_error(PostLookupError),
  )

  use row <- result.try(
    list.first(post.rows) |> result.replace_error(PostNotFoundError),
  )

  Ok(shared.Post(
    id:,
    title: row.title,
    body: row.body,
    link: row.link,
    image_url: row.image_url,
    user_id: row.user_id,
    created_at: row.created_at,
  ))
}

pub fn get_post_by_date(
  ctx: Context,
  after_epoch: Int,
  before_epoch: Int,
) -> Result(shared.Post, PostError) {
  use post <- result.try(
    sql.get_post_by_date(ctx.db, after_epoch, before_epoch)
    |> result.map_error(PostLookupError),
  )

  use row <- result.try(
    list.first(post.rows) |> result.replace_error(PostNotFoundError),
  )

  Ok(shared.Post(
    id: row.id,
    title: row.title,
    body: row.body,
    link: row.link,
    image_url: row.image_url,
    user_id: row.user_id,
    created_at: row.created_at,
  ))
}

pub fn get_posts_by_user(ctx: Context, username: String) {
  case sql.get_posts_by_user(ctx.db, username) {
    Ok(post) ->
      Ok(
        list.map(post.rows, fn(row) {
          shared.Post(
            id: row.id,
            title: row.title,
            body: row.body,
            link: row.link,
            image_url: row.image_url,
            user_id: row.user_id,
            created_at: row.created_at,
          )
        }),
      )
    Error(err) -> Error(PostLookupError(err))
  }
}

pub fn get_followed_user_posts(
  ctx: Context,
  user_id: Int,
  limit: Int,
  offset: Int,
) {
  case sql.get_followed_user_posts(ctx.db, user_id, limit, offset) {
    Ok(posts) ->
      Ok(
        list.map(posts.rows, fn(row) {
          let preview = case row.link, row.domain {
            Some(link), Some(domain) ->
              Some(shared.LinkPreview(
                url: link,
                domain:,
                site_name: row.site_name,
                title: row.preview_title,
                description: row.description,
                image_url: row.preview_image_url,
                favicon_url: row.favicon_url,
              ))
            _, _ -> None
          }
          shared.FollowedUserPost(
            post_id: row.id,
            title: row.post_title,
            body: row.body,
            link: row.link,
            image_url: row.post_image_url,
            created_at: row.created_at,
            username: row.username,
            author_id: row.author_id,
            preview:,
          )
        }),
      )
    Error(err) -> Error(GetFollowedUserError(err))
  }
}

pub fn count_followed_user_posts(
  ctx: Context,
  user_id: Int,
) -> Result(Int, PostError) {
  case sql.count_followed_user_posts(ctx.db, user_id) {
    Ok(returned) ->
      case list.first(returned.rows) {
        Ok(row) -> Ok(row.count)
        Error(_) -> Ok(0)
      }
    Error(err) -> Error(GetFollowedUserError(err))
  }
}

pub fn handle_error(req: Request, err: PostError) -> wisp.Response {
  case err {
    CreatePostError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    DeletePostError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    Unauthorized -> {
      helper.format_log(req, "unauthorized") |> wisp.log_error()
      helper.unauthorized()
    }
    PostLookupError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    PostNotFoundError -> {
      helper.format_log(req, "post not found") |> wisp.log_error()
      wisp.not_found()
    }
    GetFollowedUserError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
