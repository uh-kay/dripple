import gleam/int
import gleam/json
import gleam/option.{None, Some}
import gleam/result
import server/bookmark/bookmark
import server/context.{type Context}
import server/helper
import server/post/post
import shared
import wisp.{type Request, type Response}

pub type BookmarkError {
  InvalidIDError(String)
  Unauthorized
  PostError(post.PostError)
  BookmarkError(bookmark.BookmarkError)
}

pub fn create_bookmark(ctx: Context, req: Request, id: String) -> Response {
  let result = {
    use user <- result.try(case ctx.user {
      Some(user) -> Ok(user)
      None -> Error(Unauthorized)
    })
    use post_id <- result.try(
      int.parse(id) |> result.replace_error(InvalidIDError(id)),
    )
    use _ <- result.try(
      post.get_post_by_id(ctx, post_id) |> result.map_error(PostError),
    )

    bookmark.create_bookmark(ctx, user.id, post_id)
    |> result.map_error(BookmarkError)
  }

  case result {
    Ok(_) ->
      helper.json_response(["message"], [json.string("post bookmarked")], 200)
    Error(err) -> handle_error(req, err)
  }
}

pub fn delete_bookmark(ctx: Context, req: Request, id: String) -> Response {
  let result = {
    use user <- result.try(case ctx.user {
      Some(user) -> Ok(user)
      None -> Error(Unauthorized)
    })
    use post_id <- result.try(
      int.parse(id) |> result.replace_error(InvalidIDError(id)),
    )

    bookmark.delete_bookmark(ctx, user.id, post_id)
    |> result.map_error(BookmarkError)
  }

  case result {
    Ok(_) -> wisp.no_content()
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_bookmarked_posts(ctx: Context, req: Request) -> Response {
  let queries = wisp.get_query(req)
  let #(page, limit, offset) = helper.parse_pagination(queries)

  let result = {
    use user <- result.try(case ctx.user {
      Some(user) -> Ok(user)
      None -> Error(Unauthorized)
    })
    use bookmarks <- result.try(
      bookmark.get_bookmarked_posts(ctx, user.id, limit, offset)
      |> result.map_error(BookmarkError),
    )
    use total <- result.try(
      bookmark.count_bookmarked_posts(ctx, user.id)
      |> result.map_error(BookmarkError),
    )

    let pagination = shared.pagination_from_total(page, limit, total)
    Ok(shared.PaginatedBookmarks(bookmarks:, pagination:))
  }

  case result {
    Ok(paginated) ->
      wisp.json_response(
        shared.paginated_bookmarks_to_json(paginated) |> json.to_string,
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_bookmarked_post_ids(ctx: Context, req: Request) -> Response {
  let result = {
    use user <- result.try(case ctx.user {
      Some(user) -> Ok(user)
      None -> Error(Unauthorized)
    })

    bookmark.get_bookmarked_post_ids(ctx, user.id)
    |> result.map_error(BookmarkError)
  }

  case result {
    Ok(post_ids) ->
      helper.json_response(["post_ids"], [json.array(post_ids, json.int)], 200)
    Error(err) -> handle_error(req, err)
  }
}

fn handle_error(req: Request, err: BookmarkError) -> Response {
  case err {
    InvalidIDError(id) -> {
      helper.format_log(req, "invalid post id: " <> id) |> wisp.log_warning()
      helper.error_response("bad request", 400)
    }
    Unauthorized -> {
      helper.format_log(req, "unauthorized") |> wisp.log_warning()
      helper.unauthorized()
    }
    PostError(err) -> post.handle_error(req, err)
    BookmarkError(err) -> bookmark.handle_error(req, err)
  }
}
