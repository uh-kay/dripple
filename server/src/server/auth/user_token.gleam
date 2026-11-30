import gleam/bit_array
import gleam/crypto
import gleam/time/duration.{type Duration}
import gleam/time/timestamp
import pog
import server/auth/sql
import server/context.{type Context}
import server/helper
import wisp.{type Request}

pub const scope_authentication = "authentication"

pub const scope_activation = "activation"

pub type UserTokenError {
  CreateUserTokenError(pog.QueryError)
  DeleteUserTokenError(pog.QueryError)
}

pub type UserToken {
  UserToken(
    plaintext: String,
    hash: BitArray,
    user_id: Int,
    expiry: Int,
    scope: String,
  )
}

pub fn generate_token(user_id: Int, ttl: Duration, scope: String) -> UserToken {
  let random_bytes = crypto.strong_random_bytes(16)
  let plaintext = random_bytes |> bit_array.base64_url_encode(False)
  let hash = crypto.hash(crypto.Sha256, <<plaintext:utf8>>)
  let expiry = timestamp.add(timestamp.system_time(), ttl)
  let #(expiry_unix, _) = timestamp.to_unix_seconds_and_nanoseconds(expiry)

  UserToken(user_id:, expiry: expiry_unix, scope:, plaintext:, hash:)
}

pub fn create_new_token(
  ctx: Context,
  user_id: Int,
  ttl: Duration,
  scope: String,
) -> Result(UserToken, UserTokenError) {
  let token = generate_token(user_id, ttl, scope)
  case
    sql.create_user_token(
      ctx.db,
      token.hash,
      user_id,
      token.expiry,
      token.scope,
    )
  {
    Ok(_) -> Ok(token)
    Error(err) -> Error(CreateUserTokenError(err))
  }
}

pub fn delete_token(ctx: Context, user_id) {
  case sql.delete_user_token(ctx.db, scope_authentication, user_id) {
    Ok(_) -> Ok(Nil)
    Error(err) -> Error(DeleteUserTokenError(err))
  }
}

pub fn handle_error(req: Request, err: UserTokenError) {
  case err {
    CreateUserTokenError(err) | DeleteUserTokenError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
