import argus
import gleam/crypto
import gleam/int
import gleam/json
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import pog
import server/context.{type Context}
import server/helper
import server/user/sql
import shared
import valid
import wisp

pub type Identifier {
  Email(String)
  Token(String)
  Username(String)
}

pub type UserError {
  QueryError(pog.QueryError)
  WrongCredential
  PasswordHashingError(argus.HashError)
  UserNotFound(Identifier)
  DuplicateEmail
  DuplicateUsername
}

pub fn username_validator(username: String) {
  use username <- valid.check(
    username,
    valid.string_is_not_empty("username must be provided")
      |> valid.then(valid.string_min_length(
        shared.username_min_length,
        "username must be at least "
          <> int.to_string(shared.username_min_length)
          <> " characters",
      ))
      |> valid.then(valid.string_max_length(
        shared.username_max_length,
        "username must not be more than "
          <> int.to_string(shared.username_max_length)
          <> " characters",
      )),
  )

  valid.ok(username)
}

pub fn email_validator(email: String) {
  use email <- valid.check(
    email,
    valid.string_is_not_empty("must be provided")
      |> valid.then(valid.string_is_email("invalid email"))
      |> valid.then(valid.string_max_length(
        shared.email_max_length,
        "email must not be more than"
          <> int.to_string(shared.email_max_length)
          <> " characters",
      )),
  )

  valid.ok(email)
}

pub fn password_validator(password: String) {
  use password <- valid.check(
    password,
    valid.string_is_not_empty("password must be provided")
      |> valid.then(valid.string_min_length(
        shared.password_min_length,
        "password must be at least "
          <> int.to_string(shared.password_min_length)
          <> " characters",
      ))
      |> valid.then(valid.string_max_length(
        shared.password_max_length,
        "password must not be more than "
          <> int.to_string(shared.password_max_length)
          <> " characters",
      )),
  )

  valid.ok(password)
}

pub type AuthUser {
  AuthUser(
    id: Int,
    username: String,
    email: String,
    password: String,
    role_level: Int,
    mod_action: option.Option(shared.ModAction),
    created_at: Int,
  )
}

pub fn get_user_by_email(
  ctx: Context,
  email: String,
) -> Result(AuthUser, UserError) {
  use user <- result.try(
    sql.get_user_by_email(ctx.db, email) |> result.map_error(QueryError),
  )

  use row <- result.try(
    list.first(user.rows)
    |> result.replace_error(UserNotFound(Email(email))),
  )

  Ok(AuthUser(
    id: row.id,
    username: row.username,
    email:,
    password: row.password_hash,
    role_level: row.role_level,
    mod_action: shared.string_to_mod_action(row.action_type),
    created_at: row.created_at,
  ))
}

pub fn create_user(
  ctx: Context,
  email: String,
  username: String,
  password_hash: String,
) -> Result(Int, UserError) {
  case
    sql.create_user(
      ctx.db,
      username,
      email,
      password_hash,
      helper.current_time(),
    )
  {
    Ok(users) ->
      Ok(case list.first(users.rows) {
        Ok(row) -> {
          row.id
        }
        Error(_) -> 0
      })
    Error(err) ->
      case err {
        pog.ConstraintViolated(constraint: "users_email_key", ..) ->
          Error(DuplicateEmail)
        pog.ConstraintViolated(constraint: "users_username_key", ..) ->
          Error(DuplicateUsername)
        _ -> Error(QueryError(err))
      }
  }
}

pub fn hash_password(password: String) -> Result(String, UserError) {
  use password <- result.try(
    argus.hasher()
    |> argus.hash(password, argus.gen_salt())
    |> result.map_error(PasswordHashingError),
  )
  Ok(password.encoded_hash)
}

pub fn verify_user(
  ctx: Context,
  email: String,
  password: String,
) -> Result(shared.AuthUser, UserError) {
  use user <- result.try(get_user_by_email(ctx, email))

  case argus.verify(user.password, password) {
    Ok(True) ->
      Ok(shared.AuthUser(
        id: user.id,
        username: user.username,
        email:,
        role_level: user.role_level,
        mod_action: user.mod_action,
        created_at: user.created_at,
      ))
    Ok(False) -> Error(WrongCredential)
    Error(err) -> Error(PasswordHashingError(err))
  }
}

pub fn get_user_by_token(
  ctx: Context,
  token: String,
) -> Result(shared.AuthUser, UserError) {
  let token_hash = crypto.hash(crypto.Sha256, <<token:utf8>>)

  use user <- result.try(
    sql.get_user_by_token(ctx.db, token_hash, helper.current_time())
    |> result.map_error(QueryError),
  )

  use row <- result.try(
    list.first(user.rows)
    |> result.replace_error(UserNotFound(Token(token))),
  )

  Ok(shared.AuthUser(
    id: row.id,
    username: row.username,
    email: row.email,
    role_level: row.role_level,
    mod_action: shared.string_to_mod_action(row.action_type),
    created_at: row.created_at,
  ))
}

pub fn validate_bio(
  raw_bio: option.Option(String),
) -> Result(option.Option(String), String) {
  let trimmed =
    raw_bio
    |> option.unwrap("")
    |> string.trim()

  case trimmed {
    "" -> Ok(option.None)
    _ ->
      case string.length(trimmed) <= shared.bio_max_length {
        True -> Ok(option.Some(trimmed))
        False ->
          Error(
            "bio must not be more than "
            <> int.to_string(shared.bio_max_length)
            <> " characters",
          )
      }
  }
}

pub fn update_user_bio(
  ctx: Context,
  user_id: Int,
  bio: option.Option(String),
) -> Result(option.Option(String), UserError) {
  let raw = option.unwrap(bio, "")
  case sql.update_user_bio(ctx.db, raw, user_id) {
    Ok(res) ->
      case list.first(res.rows) {
        Ok(row) -> Ok(row.bio)
        Error(_) -> Error(UserNotFound(Username(int.to_string(user_id))))
      }
    Error(err) -> Error(QueryError(err))
  }
}

pub fn get_user_profile(
  ctx: Context,
  username: String,
  page: Int,
  limit: Int,
  offset: Int,
) {
  case sql.get_user_profile(ctx.db, username, limit, offset) {
    Ok(profile) ->
      case list.first(profile.rows) {
        Ok(row) ->
          Ok(
            shared.UserProfile(
              username:,
              id: row.id,
              bio: row.bio,
              created_at: row.created_at,
              followees: row.followees,
              posts: case json.parse(row.posts, shared.user_posts_decoder()) {
                Ok(posts) -> posts
                Error(_) -> []
              },
              pagination: shared.pagination_from_total(
                page,
                limit,
                row.total_posts,
              ),
            ),
          )
        Error(_) -> Error(UserNotFound(Username(username)))
      }
    Error(err) -> Error(QueryError(err))
  }
}

pub fn get_user_by_name(ctx: Context, username: String) {
  case sql.get_user_by_name(ctx.db, username) {
    Ok(user) ->
      case list.first(user.rows) {
        Ok(row) ->
          Ok(shared.User(
            id: row.id,
            username:,
            email: row.email,
            password: row.password_hash,
            role_level: row.role_level,
            created_at: row.created_at,
          ))
        Error(_) -> Error(UserNotFound(Username(username)))
      }
    Error(err) -> Error(QueryError(err))
  }
}

pub fn search_users(
  ctx: Context,
  current_user_id: Int,
  query: String,
  limit: Int,
) -> Result(List(shared.UserSearchResult), UserError) {
  let escaped = escape_like_pattern(query)
  let contains_pattern = "%" <> escaped <> "%"
  let prefix_pattern = escaped <> "%"

  case
    sql.search_users(
      ctx.db,
      contains_pattern,
      current_user_id,
      query,
      prefix_pattern,
      limit,
    )
  {
    Ok(res) ->
      Ok(
        list.map(res.rows, fn(row) {
          shared.UserSearchResult(
            id: row.id,
            username: row.username,
            is_following: row.is_following,
          )
        }),
      )
    Error(err) -> Error(QueryError(err))
  }
}

fn escape_like_pattern(value: String) -> String {
  value
  |> string.replace("\\", "\\\\")
  |> string.replace("%", "\\%")
  |> string.replace("_", "\\_")
}

pub fn delete_user(ctx: Context, id: Int) {
  sql.delete_user(ctx.db, id) |> result.map_error(QueryError)
}

pub fn activate_user(ctx: Context, token: String) {
  let token_hash = crypto.hash(crypto.Sha256, <<token:utf8>>)

  sql.activate_user(ctx.db, token_hash, helper.current_time())
  |> result.map_error(QueryError)
}

pub fn handle_error(req: wisp.Request, err: UserError) {
  case err {
    UserNotFound(identifier) ->
      case identifier {
        Email(email) -> {
          helper.format_log(req, "user with email: " <> email <> " not found")
          helper.error_response("user not found", 404)
        }
        Token(token) -> {
          helper.format_log(
            req,
            "user with token: "
              <> string.slice(token, 0, 4)
              <> "..."
              <> " not found",
          )
          helper.error_response("user not found", 404)
        }
        Username(_) -> helper.error_response("user not found", 404)
      }
    WrongCredential -> {
      helper.format_log(req, "wrong email or password")
      |> wisp.log_warning()
      helper.error_response("wrong email or password", 401)
    }
    PasswordHashingError(err) -> {
      helper.format_log(req, helper.argus_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    QueryError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    DuplicateEmail -> {
      helper.format_log(req, "duplicate email")
      |> wisp.log_warning()
      helper.error_response("email already exists", 409)
    }
    DuplicateUsername -> {
      helper.format_log(req, "duplicate username")
      |> wisp.log_warning()
      helper.error_response("username already exists", 409)
    }
  }
}
