import gleam/dynamic/decode
import gleam/option
import gleam/result
import server/context.{type Context}
import server/helper
import server/mod_action/mod_action
import wisp.{type Request}

pub type ModActionError {
  Unauthorized
  DecodeError(List(decode.DecodeError))
  ModActionError(mod_action.ModActionError)
}

pub fn ban_user(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use reportee <- result.try(
      decode.run(json, {
        use reportee <- decode.field("reportee", decode.string)
        decode.success(reportee)
      })
      |> result.map_error(DecodeError),
    )

    use mod_id <- result.try(case ctx.user {
      option.Some(user) -> Ok(user.id)
      option.None -> Error(Unauthorized)
    })

    mod_action.ban_user(ctx, mod_id, reportee)
    |> result.map_error(ModActionError)
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn mute_user(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use reportee <- result.try(
      decode.run(json, {
        use reportee <- decode.field("reportee", decode.string)
        decode.success(reportee)
      })
      |> result.map_error(DecodeError),
    )

    use mod_id <- result.try(case ctx.user {
      option.Some(user) -> Ok(user.id)
      option.None -> Error(Unauthorized)
    })

    mod_action.mute_user(ctx, mod_id, reportee)
    |> result.map_error(ModActionError)
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn revoke_ban(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, {
        use user_id <- decode.field("user_id", decode.int)
        use action_type <- decode.field("action_type", decode.string)
        decode.success(#(user_id, action_type))
      })
      |> result.map_error(DecodeError),
    )

    mod_action.revoke_ban(ctx, input.0, input.1)
    |> result.map_error(ModActionError)
  }

  case result {
    Ok(_) -> wisp.ok()
    Error(err) -> handle_error(req, err)
  }
}

pub fn handle_error(req: Request, err: ModActionError) {
  case err {
    Unauthorized -> helper.unauthorized()
    DecodeError(err) -> {
      helper.format_log(
        req,
        "failed decoding json: " <> helper.decode_error_to_string(err),
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
    ModActionError(err) -> mod_action.handle_error(req, err)
  }
}
