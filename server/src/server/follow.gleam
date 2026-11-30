import gleam/json
import gleam/option
import gleam/result
import server/context
import server/follow/follow
import server/helper
import server/user/user
import wisp

pub type FollowError {
  InvalidId
  Unauthorized
  FollowError(follow.FollowError)
  UserError(user.UserError)
}

pub fn follow_user(ctx: context.Context, req: wisp.Request, username: String) {
  let result = {
    use followed_user <- result.try(
      user.get_user_by_name(ctx, username) |> result.map_error(UserError),
    )

    use user <- result.try(option.to_result(ctx.user, Unauthorized))

    follow.follow_user(ctx, user.id, followed_user.id)
    |> result.map_error(FollowError)
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn unfollow_user(
  ctx: context.Context,
  req: wisp.Request,
  username: String,
) {
  let result = {
    use followed_user <- result.try(
      user.get_user_by_name(ctx, username) |> result.map_error(UserError),
    )

    use user <- result.try(option.to_result(ctx.user, Unauthorized))

    follow.unfollow_user(ctx, user.id, followed_user.id)
    |> result.map_error(FollowError)
  }

  case result {
    Ok(_) -> wisp.no_content()
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_followed_user(ctx: context.Context, req: wisp.Request) {
  let result = {
    case ctx.user {
      option.Some(user) ->
        case follow.get_followed_user(ctx, user.id) {
          Ok(followed_users) -> Ok(followed_users)
          Error(err) -> Error(FollowError(err))
        }
      option.None -> Error(Unauthorized)
    }
  }

  case result {
    Ok(followed_users) ->
      helper.json_response(
        ["followed_users"],
        [json.array(followed_users, json.string)],
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

pub fn handle_error(req: wisp.Request, err: FollowError) {
  case err {
    InvalidId -> helper.error_response("Invalid ID", 400)
    Unauthorized -> helper.unauthorized()
    FollowError(err) -> follow.handle_error(err)
    UserError(err) -> user.handle_error(req, err)
  }
}
