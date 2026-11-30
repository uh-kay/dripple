import gleam/result
import pog
import server/context.{type Context}
import server/helper
import server/mod_action/sql
import shared
import wisp

pub type ModActionError {
  BanUserError(pog.QueryError)
  MuteUserError(pog.QueryError)
  RevokeBanError(pog.QueryError)
  GetModActionError(pog.QueryError)
}

pub fn ban_user(ctx: Context, moderator_id: Int, reportee: String) {
  sql.ban_user(ctx.db, reportee, moderator_id, shared.current_time())
  |> result.map_error(BanUserError)
}

pub fn mute_user(ctx: Context, moderator_id: Int, reportee: String) {
  sql.mute_user(ctx.db, reportee, moderator_id, shared.current_time())
  |> result.map_error(MuteUserError)
}

pub fn revoke_ban(ctx: Context, user_id: Int, reason: String) {
  sql.revoke_ban(ctx.db, user_id, reason) |> result.map_error(RevokeBanError)
}

pub fn get_user_mod_action(ctx: Context, user_id: Int) {
  sql.get_user_mod_action(ctx.db, user_id)
  |> result.map_error(GetModActionError)
}

pub fn handle_error(req: wisp.Request, err: ModActionError) {
  case err {
    BanUserError(err) -> {
      helper.format_log(
        req,
        "failed to ban user: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
    MuteUserError(err) -> {
      helper.format_log(
        req,
        "failed to mute user: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
    RevokeBanError(err) -> {
      helper.format_log(
        req,
        "failed to ban user: " <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
    GetModActionError(err) -> {
      helper.format_log(
        req,
        "failed to get user moderator action: "
          <> helper.pog_error_to_string(err),
      )
      |> wisp.log_error
      helper.internal_server_error()
    }
  }
}
