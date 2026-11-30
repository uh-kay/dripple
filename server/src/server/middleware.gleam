import gleam/http/request
import gleam/int
import gleam/option.{None, Some}
import gleam/result
import server/context.{type Context, Context}
import server/helper
import server/post/post
import server/user/role
import server/user/user
import wisp.{type Request, type Response}

type MiddlewareError {
  RoleError(role.RoleError)
  UnauthenticatedError
  UserNotFoundError
  PostNotFoundError
  BadPostId(String)
}

pub fn middleware(
  req: Request,
  static_directory: String,
  upload_directory: String,
  handle_request: fn(Request) -> Response,
) -> Response {
  let req = wisp.method_override(req)
  use <- log_request(req)
  use <- wisp.rescue_crashes
  use req <- wisp.handle_head(req)
  use <- wisp.serve_static(req, under: "/static", from: static_directory)
  use <- wisp.serve_static(req, under: "/v1/uploads", from: upload_directory)
  use req <- wisp.csrf_known_header_protection(req)

  handle_request(req)
}

pub fn log_request(req: Request, handler: fn() -> Response) -> Response {
  let res = handler()
  helper.format_log_with_res(req, res, "")
  |> wisp.log_info
  res
}

pub fn require_auth(
  ctx: Context,
  req: Request,
  next: fn(Context, Request) -> Response,
) -> Response {
  let token = request.get_header(req, "Authorization")

  case token {
    Ok("Bearer " <> token) -> {
      case user.get_user_by_token(ctx, token) {
        Ok(user) -> next(Context(..ctx, user: Some(user)), req)
        Error(err) -> user.handle_error(req, err)
      }
    }
    _ -> {
      case
        wisp.get_cookie(req, "auth_token", wisp.Signed)
        |> result.replace_error(UnauthenticatedError)
      {
        Ok(token) ->
          case user.get_user_by_token(ctx, token) {
            Ok(user) -> next(Context(..ctx, user: Some(user)), req)
            Error(err) -> user.handle_error(req, err)
          }
        Error(err) -> handle_error(req, err)
      }
    }
  }
}

pub fn require_permission(
  ctx: Context,
  req: Request,
  role_name: String,
  next: fn(Context, Request) -> Response,
) {
  let is_owner = check_owner(ctx) |> result.unwrap(False)
  let is_admin = check_role_level(ctx, role_name) |> result.unwrap(False)

  case is_owner || is_admin {
    True -> next(ctx, req)
    False -> wisp.response(401)
  }
}

pub fn post_context_middleware(
  ctx: Context,
  req: Request,
  id: String,
  next: fn(Context, Request) -> Response,
) -> Response {
  case result.replace_error(int.parse(id), BadPostId(id)) {
    Ok(id) ->
      case post.get_post_by_id(ctx, id) {
        Ok(post) -> next(Context(..ctx, post: Some(post)), req)
        Error(err) -> post.handle_error(req, err)
      }
    Error(err) -> handle_error(req, err)
  }
}

fn check_owner(ctx: Context) -> Result(Bool, MiddlewareError) {
  case ctx.post {
    Some(post) ->
      case ctx.user {
        Some(user) -> Ok({ user.id == post.user_id })
        None -> Error(UserNotFoundError)
      }
    None -> Error(PostNotFoundError)
  }
}

fn check_role_level(
  ctx: Context,
  role_name: String,
) -> Result(Bool, MiddlewareError) {
  use role <- result.try(
    role.get_role(ctx, role_name) |> result.map_error(RoleError),
  )

  case ctx.user {
    Some(user) -> Ok({ user.role_level >= role.level })
    None -> Error(UserNotFoundError)
  }
}

pub fn authenticate_web(req: Request) -> Request {
  case wisp.get_cookie(req, "auth_token", wisp.Signed) {
    Ok(cookie) ->
      request.prepend_header(req, "authorization", "Bearer " <> cookie)
    Error(_) -> req
  }
}

pub fn require_admin_or_owner(
  ctx: Context,
  req: Request,
  id: String,
  next: fn(Context, Request) -> Response,
) -> Response {
  use ctx, req <- require_auth(ctx, req)
  use ctx, req <- post_context_middleware(ctx, req, id)
  use ctx, req <- require_permission(ctx, req, "admin")
  next(ctx, req)
}

pub fn require_admin(
  ctx: Context,
  req: Request,
  next: fn(Context, Request) -> Response,
) {
  use ctx, req <- require_auth(ctx, req)
  case check_role_level(ctx, "admin") |> result.unwrap(False) {
    True -> next(ctx, req)
    False -> wisp.response(401)
  }
}

fn handle_error(req: Request, err: MiddlewareError) -> Response {
  case err {
    RoleError(err) -> role.handle_error(req, err)
    UnauthenticatedError -> {
      helper.format_log(req, "unauthenticated") |> wisp.log_warning()
      helper.unauthorized()
    }
    UserNotFoundError -> {
      helper.format_log(req, "user not found") |> wisp.log_warning()
      helper.unauthorized()
    }
    BadPostId(id) -> {
      helper.format_log(req, "bad post ID: " <> id) |> wisp.log_warning()
      helper.error_response("bad request", 400)
    }
    PostNotFoundError -> {
      helper.format_log(req, "post not found") |> wisp.log_warning()
      helper.unauthorized()
    }
  }
}
