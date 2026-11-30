import envoy
import gleam/dynamic/decode
import gleam/http/cookie
import gleam/http/response
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import gleam/time/duration
import server/auth/user_token
import server/context.{type Context}
import server/helper
import server/mail/mail
import server/user/user
import shared
import valid
import wisp.{type Request, type Response}

pub type AuthError {
  MissingTokenError
  UserError(user.UserError)
  MailError(mail.MailError)
  UserTokenError(user_token.UserTokenError)
  DecodeError(List(decode.DecodeError))
  ValidationError(List(String))
}

pub type Register {
  Register(username: String, email: String, password: String)
}

pub type ValidRegister {
  ValidRegister(username: String, email: String, password: String)
}

pub fn register_to_json(register: Register) -> json.Json {
  let Register(username:, email:, password:) = register
  json.object([
    #("username", json.string(username)),
    #("email", json.string(email)),
    #("password", json.string(password)),
  ])
}

fn register_decoder() -> decode.Decoder(Register) {
  use username <- decode.field("username", decode.string)
  use email <- decode.field("email", decode.string)
  use password <- decode.field("password", decode.string)
  decode.success(Register(username:, email:, password:))
}

pub fn register_validator(input: Register) {
  use username <- valid.check(input.username, user.username_validator)
  use email <- valid.check(input.email, user.email_validator)
  use password <- valid.check(input.password, user.password_validator)

  valid.ok(Register(username:, email:, password:))
}

pub fn register(ctx: Context, req: Request) -> Response {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, register_decoder()) |> result.map_error(DecodeError),
    )

    use input <- result.try(
      valid.validate(input, register_validator)
      |> result.map_error(ValidationError),
    )

    use password <- result.try(
      user.hash_password(input.password) |> result.map_error(UserError),
    )

    use id <- result.try(
      user.create_user(ctx, input.email, input.username, password)
      |> result.map_error(UserError),
    )

    use token <- result.try(
      user_token.create_new_token(
        ctx,
        id,
        duration.hours(3 * 24),
        user_token.scope_activation,
      )
      |> result.map_error(UserTokenError),
    )

    let frontend_url =
      envoy.get("FRONTEND_URL") |> result.unwrap("http://localhost:1234")

    let activation_url = frontend_url <> "/activate?token=" <> token.plaintext

    let is_prod = envoy.get("ENV") |> result.unwrap("dev") == "prod"

    case
      mail.send_email(
        recipients: [input.email],
        sender: "no-reply@dripple.org",
        sender_name: "Dripple",
        email_subject: "Please activate your account",
        html_body: mail.register_template(activation_url),
        text_body: mail.register_text(activation_url),
        is_prod:,
      )
      |> result.map_error(MailError)
    {
      Ok(_) ->
        case is_prod {
          True -> Ok("")
          False -> Ok(activation_url)
        }
      Error(err) -> {
        case user.delete_user(ctx, id) |> result.map_error(UserError) {
          Ok(_) -> Ok("")
          Error(_) -> Error(err)
        }
      }
    }
  }

  case result {
    Ok(url) -> {
      case url {
        "" -> Nil
        _ -> helper.format_log(req, url) |> wisp.log_info
      }
      helper.json_response(["message"], [json.string("user created")], 201)
    }
    Error(err) -> handle_error(req, err)
  }
}

pub fn activate_user(ctx: Context, req: Request) {
  let queries = wisp.get_query(req)
  let result = case
    list.find(queries, fn(query) {
      let #(k, _) = query
      k == "token"
    })
  {
    Ok(#(_, v)) ->
      case user.activate_user(ctx, v) {
        Ok(_) -> Ok(Nil)
        Error(err) -> Error(UserError(err))
      }
    Error(_) -> Error(MissingTokenError)
  }

  case result {
    Ok(_) ->
      helper.json_response(["message"], [json.string("user activated")], 200)
    Error(err) -> handle_error(req, err)
  }
}

pub type CreateToken {
  CreateToken(email: String, password: String)
}

pub type ValidCreateToken {
  ValidCreateToken(email: String, password: String)
}

pub fn create_token_to_json(create_token: CreateToken) -> json.Json {
  let CreateToken(email:, password:) = create_token
  json.object([
    #("email", json.string(email)),
    #("password", json.string(password)),
  ])
}

fn create_token_decoder() -> decode.Decoder(CreateToken) {
  use email <- decode.field("email", decode.string)
  use password <- decode.field("password", decode.string)
  decode.success(CreateToken(email:, password:))
}

fn create_token_validator(input: CreateToken) {
  use email <- valid.check(input.email, user.email_validator)
  use password <- valid.check(input.password, user.password_validator)

  valid.ok(ValidCreateToken(email:, password:))
}

pub fn create_token(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, create_token_decoder()) |> result.map_error(DecodeError),
    )

    use input <- result.try(
      valid.validate(input, create_token_validator)
      |> result.map_error(ValidationError),
    )

    use user <- result.try(
      user.verify_user(ctx, input.email, input.password)
      |> result.map_error(UserError),
    )

    case
      user_token.create_new_token(
        ctx,
        user.id,
        duration.hours(365 * 24),
        user_token.scope_authentication,
      )
    {
      Ok(token) -> Ok(#(token.plaintext, user))
      Error(err) -> Error(UserTokenError(err))
    }
  }

  case result {
    Ok(#(token, user)) ->
      helper.json_response(
        ["token", "user"],
        [
          json.string(token),
          shared.auth_user_to_json(shared.AuthUser(
            id: user.id,
            username: user.username,
            email: user.email,
            role_level: user.role_level,
            mod_action: user.mod_action,
            created_at: user.created_at,
          )),
        ],
        201,
      )
      |> wisp.set_cookie(
        req,
        "auth_token",
        token,
        wisp.Signed,
        365 * 24 * 60 * 60,
      )
    Error(err) -> {
      handle_error(req, err)
    }
  }
}

pub fn delete_token(ctx: Context, req: Request) {
  let result = {
    use token <- result.try(
      wisp.get_cookie(req, "auth_token", wisp.Signed)
      |> result.replace_error(MissingTokenError),
    )

    use user <- result.try(
      user.get_user_by_token(ctx, token) |> result.map_error(UserError),
    )

    user_token.delete_token(ctx, user.id) |> result.map_error(UserTokenError)
  }

  case result {
    Ok(_) ->
      wisp.redirect("/")
      |> wisp.set_cookie(req, "auth_token", "", wisp.Signed, 0)
      |> response.set_cookie(
        "logged_in",
        "",
        cookie.Attributes(
          max_age: Some(0),
          domain: None,
          path: Some("/"),
          secure: False,
          http_only: False,
          same_site: Some(cookie.Lax),
        ),
      )
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_auth_user(ctx: Context, _req: Request) {
  case ctx.user {
    Some(user) ->
      helper.json_response(
        ["user"],
        [
          shared.auth_user_to_json(shared.AuthUser(
            id: user.id,
            username: user.username,
            email: user.email,
            role_level: user.role_level,
            mod_action: user.mod_action,
            created_at: user.created_at,
          )),
        ],
        200,
      )
    None -> helper.unauthorized()
  }
}

pub fn get_optional_auth_user(ctx: Context, _req: Request) {
  case ctx.user {
    Some(user) ->
      helper.json_response(["user"], [shared.auth_user_to_json(user)], 200)
    None -> wisp.json_response(json.null() |> json.to_string, 200)
  }
}

fn handle_error(req: Request, err: AuthError) -> Response {
  case err {
    UserError(err) -> user.handle_error(req, err)
    DecodeError(err) -> helper.handle_decode_error(err)
    ValidationError(err) -> helper.handle_validation_error(err)
    UserTokenError(err) -> user_token.handle_error(req, err)
    MissingTokenError -> {
      helper.format_log(req, "missing auth token") |> wisp.log_warning()
      helper.unauthorized()
    }
    MailError(err) -> mail.handle_error(req, err)
  }
}
