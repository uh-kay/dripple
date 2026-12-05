import gleam/http.{Delete, Get, Patch, Post}
import server/auth
import server/bookmark
import server/context.{type Context}
import server/dm
import server/follow
import server/health
import server/link_metadata/link_metadata
import server/middleware
import server/mod_action
import server/post
import server/report
import server/user
import wisp.{type Request, type Response}

pub fn handle_request(ctx: Context, static_directory: String, req: Request) {
  use req <- middleware.middleware(req, static_directory, ctx.upload_dir)

  case req.method, wisp.path_segments(req) {
    _, ["v1", ..rest] -> api_routes(ctx, req, rest)
    _, _ -> wisp.not_found()
  }
}

fn api_routes(ctx: Context, req: Request, segments: List(String)) -> Response {
  case req.method, segments {
    Get, ["health"] -> health.health()
    Get, ["me"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      auth.get_auth_user(ctx, req)
    }
    Get, ["session"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      auth.get_optional_auth_user(ctx, req)
    }
    Get, ["me", "posts"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      user.get_auth_user_profile(ctx, req)
    }
    Patch, ["me", "bio"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      user.update_bio(ctx, req)
    }
    Get, ["me", "reports"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      report.get_reported_users(ctx, req)
    }
    Get, ["me", "bookmarks", "ids"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      bookmark.get_bookmarked_post_ids(ctx, req)
    }
    Get, ["bookmarks"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      bookmark.get_bookmarked_posts(ctx, req)
    }
    Post, ["register"] -> auth.register(ctx, req)
    Post, ["activate"] -> auth.activate_user(ctx, req)
    Post, ["tokens"] -> {
      echo req
      auth.create_token(ctx, req)
    }
    Delete, ["tokens"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      auth.delete_token(ctx, req)
    }
    Get, ["follows"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      follow.get_followed_user(ctx, req)
    }
    Get, ["posts"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      post.get_followed_user_posts(ctx, req)
    }
    Get, ["posts", id] -> post.get_post_by_id(ctx, req, id)
    Post, ["posts"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      post.create_post(ctx, req)
    }
    Post, ["link-preview"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      link_metadata.preview_link(ctx, req)
    }
    Delete, ["posts", id] -> {
      use ctx, req <- middleware.require_admin_or_owner(ctx, req, id)
      post.delete_post(ctx, req, id)
    }
    Post, ["posts", id, "bookmark"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      bookmark.create_bookmark(ctx, req, id)
    }
    Delete, ["posts", id, "bookmark"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      bookmark.delete_bookmark(ctx, req, id)
    }
    Get, ["users"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      user.search_users(ctx, req)
    }
    Get, ["users", username] -> user.get_user_profile(ctx, req, username)
    Get, ["users", username, "posts"] ->
      post.get_posts_by_user(ctx, req, username)
    Post, ["users", username, "followers"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      follow.follow_user(ctx, req, username)
    }
    Delete, ["users", username, "followers"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      follow.unfollow_user(ctx, req, username)
    }
    Get, ["reports"] -> {
      use ctx, req <- middleware.require_admin(ctx, req)
      report.get_pending_reports(ctx, req)
    }
    Post, ["reports"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      report.create_report(ctx, req)
    }
    Patch, ["reports"] -> {
      use ctx, req <- middleware.require_admin(ctx, req)
      report.update_report_status(ctx, req)
    }
    Post, ["bans"] -> {
      use ctx, req <- middleware.require_admin(ctx, req)
      mod_action.ban_user(ctx, req)
    }
    Post, ["mutes"] -> {
      use ctx, req <- middleware.require_admin(ctx, req)
      mod_action.mute_user(ctx, req)
    }
    Patch, ["bans"] -> {
      use ctx, req <- middleware.require_admin(ctx, req)
      mod_action.revoke_ban(ctx, req)
    }
    Get, ["conversations"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      dm.get_conversations(ctx, req)
    }
    Get, ["conversations", id, "messages"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      dm.get_conversation_messages(ctx, req, id)
    }
    Post, ["conversations", id, "read"] -> {
      use ctx, req <- middleware.require_auth(ctx, req)
      dm.mark_conversation_read(ctx, req, id)
    }
    _, _ -> wisp.not_found()
  }
}
// fn web_routes(req: Request, segments: List(String)) {
//   case req.method, segments {
//     Get, ["login"] -> login.login_page(req)
//     Post, ["login"] -> login.login_submit(req)
//     Get, ["register"] -> register.register_page(req)
//     Post, ["register"] -> register.register_submit(req)
//     Get, _ -> home.home_page(req)
//     _, _ -> helper.html_error_response(404)
//   }
// }
