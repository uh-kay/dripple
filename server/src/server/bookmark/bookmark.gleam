import gleam/list
import gleam/option.{None, Some}
import gleam/result
import pog
import server/bookmark/sql
import server/context.{type Context}
import server/helper
import shared
import wisp.{type Request}

pub type BookmarkError {
  QueryError(pog.QueryError)
}

pub fn create_bookmark(
  ctx: Context,
  user_id: Int,
  post_id: Int,
) -> Result(Nil, BookmarkError) {
  sql.create_bookmark(ctx.db, user_id, post_id, helper.current_time())
  |> result.replace(Nil)
  |> result.map_error(QueryError)
}

pub fn delete_bookmark(
  ctx: Context,
  user_id: Int,
  post_id: Int,
) -> Result(Nil, BookmarkError) {
  sql.delete_bookmark(ctx.db, user_id, post_id)
  |> result.replace(Nil)
  |> result.map_error(QueryError)
}

pub fn get_bookmarked_posts(
  ctx: Context,
  user_id: Int,
  limit: Int,
  offset: Int,
) -> Result(List(shared.BookmarkedPost), BookmarkError) {
  case sql.get_bookmarked_posts(ctx.db, user_id, limit, offset) {
    Ok(returned) ->
      Ok(
        list.map(returned.rows, fn(row) {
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
          shared.BookmarkedPost(
            post_id: row.id,
            title: row.post_title,
            body: row.body,
            link: row.link,
            image_url: row.post_image_url,
            created_at: row.created_at,
            bookmarked_at: row.bookmarked_at,
            username: row.username,
            author_id: row.author_id,
            preview:,
          )
        }),
      )
    Error(err) -> Error(QueryError(err))
  }
}

pub fn count_bookmarked_posts(
  ctx: Context,
  user_id: Int,
) -> Result(Int, BookmarkError) {
  case sql.count_bookmarked_posts(ctx.db, user_id) {
    Ok(returned) ->
      case list.first(returned.rows) {
        Ok(row) -> Ok(row.count)
        Error(_) -> Ok(0)
      }
    Error(err) -> Error(QueryError(err))
  }
}

pub fn get_bookmarked_post_ids(
  ctx: Context,
  user_id: Int,
) -> Result(List(Int), BookmarkError) {
  case sql.get_bookmarked_post_ids(ctx.db, user_id) {
    Ok(returned) -> Ok(list.map(returned.rows, fn(row) { row.post_id }))
    Error(err) -> Error(QueryError(err))
  }
}

pub fn handle_error(req: Request, err: BookmarkError) -> wisp.Response {
  case err {
    QueryError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
