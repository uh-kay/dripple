import gleam/list
import gleam/option
import gleam/result
import pog
import server/context
import server/helper
import server/user/sql
import wisp

pub type RoleError {
  RoleLookupError(pog.QueryError)
  RoleNotFound(role_name: String)
}

pub type Role {
  Role(
    id: Int,
    name: String,
    level: Int,
    description: option.Option(String),
    created_at: Int,
  )
}

pub fn get_role(ctx: context.Context, role_name: String) {
  use role <- result.try(
    sql.get_role_by_name(ctx.db, role_name)
    |> result.map_error(RoleLookupError),
  )

  list.first(role.rows)
  |> result.replace_error(RoleNotFound(role_name))
  |> result.map(fn(row) {
    Role(
      id: row.id,
      name: row.name,
      level: row.level,
      description: row.description,
      created_at: row.created_at,
    )
  })
}

pub fn handle_error(req: wisp.Request, err: RoleError) -> wisp.Response {
  case err {
    RoleLookupError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      |> wisp.log_error()
      helper.internal_server_error()
    }
    RoleNotFound(role_name:) -> {
      helper.format_log(req, "role with name: " <> role_name <> " not found")
      |> wisp.log_warning()
      helper.error_response("role not found", 404)
    }
  }
}
