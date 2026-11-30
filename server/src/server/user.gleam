import gleam/int
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import server/context
import server/helper
import server/user/user
import shared
import wisp

pub type UserError {
  Unauthorized
  UserError(user.UserError)
}

pub fn get_user_profile(
  ctx: context.Context,
  req: wisp.Request,
  username: String,
) {
  let queries = wisp.get_query(req)
  let #(page, limit, offset) = helper.parse_pagination(queries)

  case user.get_user_profile(ctx, username, page, limit, offset) {
    Ok(profile) ->
      wisp.json_response(
        shared.user_profile_to_json(profile) |> json.to_string,
        200,
      )
    Error(err) -> user.handle_error(req, err)
  }
}

pub fn get_auth_user_profile(ctx: context.Context, req: wisp.Request) {
  let queries = wisp.get_query(req)
  let #(page, limit, offset) = helper.parse_pagination(queries)

  let result = {
    use username <- result.try(case ctx.user {
      option.Some(user) -> Ok(user.username)
      option.None -> Error(Unauthorized)
    })

    case user.get_user_profile(ctx, username, page, limit, offset) {
      Ok(profile) -> Ok(profile)
      Error(err) -> Error(UserError(err))
    }
  }

  case result {
    Ok(profile) ->
      wisp.json_response(
        shared.user_profile_to_json(profile) |> json.to_string,
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

pub fn search_users(ctx: context.Context, req: wisp.Request) {
  let queries = wisp.get_query(req)
  let query =
    list.key_find(queries, "q")
    |> result.unwrap("")
    |> string.trim()
  let limit =
    helper.query_to_int(queries, "limit", 10)
    |> int.clamp(min: 1, max: 20)

  case ctx.user {
    option.None -> handle_error(req, Unauthorized)
    option.Some(auth_user) ->
      case query {
        "" ->
          helper.json_response(
            ["users"],
            [json.array([], shared.user_search_result_to_json)],
            200,
          )
        _ ->
          case user.search_users(ctx, auth_user.id, query, limit) {
            Ok(users) ->
              helper.json_response(
                ["users"],
                [json.array(users, shared.user_search_result_to_json)],
                200,
              )
            Error(err) -> handle_error(req, UserError(err))
          }
      }
  }
}

fn handle_error(req: wisp.Request, err: UserError) {
  case err {
    Unauthorized -> helper.unauthorized()
    UserError(err) -> user.handle_error(req, err)
  }
}
