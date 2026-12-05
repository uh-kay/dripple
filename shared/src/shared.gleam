import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/time/calendar
import gleam/time/timestamp
import gleam/uri

pub const username_min_length = 3

pub const username_max_length = 255

pub const password_min_length = 5

pub const password_max_length = 72

pub const email_max_length = 255

pub const post_title_max_length = 200

pub const post_body_max_length = 5000

pub const dm_body_max_length = 2000

pub const bio_max_length = 300

pub const post_image_max_bytes = 31_457_280

pub const default_page_size = 20

pub const max_page_size = 100

pub type Pagination {
  Pagination(page: Int, limit: Int, total: Int, total_pages: Int)
}

pub fn pagination_from_total(page: Int, limit: Int, total: Int) -> Pagination {
  let safe_limit = case limit < 1 {
    True -> default_page_size
    False -> limit
  }
  let safe_page = case page < 1 {
    True -> 1
    False -> page
  }
  let safe_total = case total < 0 {
    True -> 0
    False -> total
  }
  let total_pages = case safe_total == 0 {
    True -> 0
    False -> { safe_total + safe_limit - 1 } / safe_limit
  }
  Pagination(
    page: safe_page,
    limit: safe_limit,
    total: safe_total,
    total_pages:,
  )
}

pub fn pagination_to_json(pagination: Pagination) -> json.Json {
  let Pagination(page:, limit:, total:, total_pages:) = pagination
  json.object([
    #("page", json.int(page)),
    #("limit", json.int(limit)),
    #("total", json.int(total)),
    #("total_pages", json.int(total_pages)),
  ])
}

pub fn pagination_decoder() -> decode.Decoder(Pagination) {
  use page <- decode.field("page", decode.int)
  use limit <- decode.field("limit", decode.int)
  use total <- decode.field("total", decode.int)
  use total_pages <- decode.field("total_pages", decode.int)
  decode.success(Pagination(page:, limit:, total:, total_pages:))
}

pub const user_level = 1

pub const admin_level = 2

pub const report_action_muted = "muted"

pub const report_action_banned = "banned"

pub const report_action_dismissed = "dismissed"

pub type ModAction {
  Muted
  Banned
}

fn mod_action_to_json(mod_action: ModAction) -> json.Json {
  case mod_action {
    Muted -> json.string("muted")
    Banned -> json.string("banned")
  }
}

fn mod_action_decoder() -> decode.Decoder(ModAction) {
  use variant <- decode.then(decode.string)
  case variant {
    "muted" -> decode.success(Muted)
    "banned" -> decode.success(Banned)
    _ -> decode.failure(Muted, "ModAction")
  }
}

pub fn mod_action_to_string(mod_action: ModAction) {
  case mod_action {
    Muted -> "muted"
    Banned -> "banned"
  }
}

pub fn string_to_mod_action(value: option.Option(String)) {
  case value {
    Some(value) ->
      case value {
        "muted" -> Some(Muted)
        "banned" -> Some(Banned)
        _ -> None
      }
    None -> None
  }
}

pub type Post {
  Post(
    id: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    user_id: Int,
    created_at: Int,
  )
}

pub fn post_to_json(post: Post) -> json.Json {
  let Post(id:, title:, body:, link:, image_url:, user_id:, created_at:) = post
  json.object([
    #("id", json.int(id)),
    #("title", json.nullable(title, json.string)),
    #("body", json.string(body)),
    #("link", json.nullable(link, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("user_id", json.int(user_id)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn post_list_decoder() -> decode.Decoder(List(Post)) {
  use posts <- decode.field("posts", decode.list(post_decoder()))
  decode.success(posts)
}

pub fn post_decoder() -> decode.Decoder(Post) {
  use id <- decode.field("id", decode.int)
  use title <- decode.field("title", decode.optional(decode.string))
  use body <- decode.field("body", decode.string)
  use link <- decode.field("link", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use user_id <- decode.field("user_id", decode.int)
  use created_at <- decode.field("created_at", decode.int)
  decode.success(Post(
    id:,
    title:,
    body:,
    link:,
    image_url:,
    user_id:,
    created_at:,
  ))
}

pub type User {
  User(
    id: Int,
    username: String,
    email: String,
    password: String,
    role_level: Int,
    created_at: Int,
  )
}

pub fn user_to_json(user: User) -> json.Json {
  let User(id:, username:, email:, password:, role_level:, created_at:) = user
  json.object([
    #("id", json.int(id)),
    #("username", json.string(username)),
    #("email", json.string(email)),
    #("password", json.string(password)),
    #("role_level", json.int(role_level)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn user_decoder() -> decode.Decoder(User) {
  use id <- decode.field("id", decode.int)
  use username <- decode.field("username", decode.string)
  use email <- decode.field("email", decode.string)
  use password <- decode.field("password", decode.string)
  use role_level <- decode.field("role_level", decode.int)
  use created_at <- decode.field("created_at", decode.int)
  decode.success(User(
    id:,
    username:,
    email:,
    password:,
    role_level:,
    created_at:,
  ))
}

pub type AuthUser {
  AuthUser(
    id: Int,
    username: String,
    email: String,
    role_level: Int,
    mod_action: option.Option(ModAction),
    created_at: Int,
  )
}

pub fn auth_user_to_json(auth_user: AuthUser) -> json.Json {
  let AuthUser(id:, username:, email:, role_level:, mod_action:, created_at:) =
    auth_user
  json.object([
    #("id", json.int(id)),
    #("username", json.string(username)),
    #("email", json.string(email)),
    #("role_level", json.int(role_level)),
    #("mod_action", json.nullable(mod_action, mod_action_to_json)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn auth_user_decoder() -> decode.Decoder(AuthUser) {
  use id <- decode.field("id", decode.int)
  use username <- decode.field("username", decode.string)
  use email <- decode.field("email", decode.string)
  use role_level <- decode.field("role_level", decode.int)
  use mod_action <- decode.field(
    "mod_action",
    decode.optional(mod_action_decoder()),
  )
  use created_at <- decode.field("created_at", decode.int)
  decode.success(AuthUser(
    id:,
    username:,
    email:,
    role_level:,
    mod_action:,
    created_at:,
  ))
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

pub fn role_to_json(role: Role) -> json.Json {
  let Role(id:, name:, level:, description:, created_at:) = role
  json.object([
    #("id", json.int(id)),
    #("name", json.string(name)),
    #("level", json.int(level)),
    #("description", case description {
      None -> json.null()
      Some(value) -> json.string(value)
    }),
    #("created_at", json.int(created_at)),
  ])
}

pub fn role_decoder() -> decode.Decoder(Role) {
  use id <- decode.field("id", decode.int)
  use name <- decode.field("name", decode.string)
  use level <- decode.field("level", decode.int)
  use description <- decode.field("description", decode.optional(decode.string))
  use created_at <- decode.field("created_at", decode.int)
  decode.success(Role(id:, name:, level:, description:, created_at:))
}

pub type LinkPreview {
  LinkPreview(
    url: String,
    domain: String,
    site_name: option.Option(String),
    title: option.Option(String),
    description: option.Option(String),
    image_url: option.Option(String),
    favicon_url: option.Option(String),
  )
}

pub fn link_preview_to_json(preview: LinkPreview) -> json.Json {
  let LinkPreview(
    url:,
    domain:,
    site_name:,
    title:,
    description:,
    image_url:,
    favicon_url:,
  ) = preview
  json.object([
    #("url", json.string(url)),
    #("domain", json.string(domain)),
    #("site_name", json.nullable(site_name, json.string)),
    #("title", json.nullable(title, json.string)),
    #("description", json.nullable(description, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("favicon_url", json.nullable(favicon_url, json.string)),
  ])
}

pub fn link_preview_decoder() -> decode.Decoder(LinkPreview) {
  use url <- decode.field("url", decode.string)
  use domain <- decode.field("domain", decode.string)
  use site_name <- decode.field("site_name", decode.optional(decode.string))
  use title <- decode.field("title", decode.optional(decode.string))
  use description <- decode.field("description", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use favicon_url <- decode.field("favicon_url", decode.optional(decode.string))
  decode.success(LinkPreview(
    url:,
    domain:,
    site_name:,
    title:,
    description:,
    image_url:,
    favicon_url:,
  ))
}

pub type LinkMetadata {
  LinkMetadata(preview: LinkPreview, created_at: Int, updated_at: Int)
}

pub fn link_metadata_to_json(link_metadata: LinkMetadata) -> json.Json {
  let LinkMetadata(preview:, created_at:, updated_at:) = link_metadata
  json.object([
    #("url", json.string(preview.url)),
    #("domain", json.string(preview.domain)),
    #("site_name", json.nullable(preview.site_name, json.string)),
    #("title", json.nullable(preview.title, json.string)),
    #("description", json.nullable(preview.description, json.string)),
    #("image_url", json.nullable(preview.image_url, json.string)),
    #("favicon_url", json.nullable(preview.favicon_url, json.string)),
    #("created_at", json.int(created_at)),
    #("updated_at", json.int(updated_at)),
  ])
}

pub fn link_metadata_decoder() -> decode.Decoder(LinkMetadata) {
  use preview <- decode.then(link_preview_decoder())
  use created_at <- decode.field("created_at", decode.int)
  use updated_at <- decode.field("updated_at", decode.int)
  decode.success(LinkMetadata(preview:, created_at:, updated_at:))
}

pub type UserProfile {
  UserProfile(
    username: String,
    id: Int,
    bio: option.Option(String),
    followees: List(Int),
    created_at: Int,
    posts: List(UserPost),
    pagination: Pagination,
  )
}

pub type UserSearchResult {
  UserSearchResult(id: Int, username: String, is_following: Bool)
}

pub fn user_search_result_to_json(result: UserSearchResult) -> json.Json {
  let UserSearchResult(id:, username:, is_following:) = result
  json.object([
    #("id", json.int(id)),
    #("username", json.string(username)),
    #("is_following", json.bool(is_following)),
  ])
}

pub fn user_search_result_decoder() -> decode.Decoder(UserSearchResult) {
  use id <- decode.field("id", decode.int)
  use username <- decode.field("username", decode.string)
  use is_following <- decode.field("is_following", decode.bool)
  decode.success(UserSearchResult(id:, username:, is_following:))
}

pub fn user_search_results_decoder() -> decode.Decoder(List(UserSearchResult)) {
  use users <- decode.field("users", decode.list(user_search_result_decoder()))
  decode.success(users)
}

pub fn user_profile_to_json(user_profile: UserProfile) -> json.Json {
  let UserProfile(
    username:,
    id:,
    bio:,
    followees:,
    created_at:,
    posts:,
    pagination:,
  ) = user_profile
  json.object([
    #("username", json.string(username)),
    #("id", json.int(id)),
    #("bio", json.nullable(bio, json.string)),
    #("followees", json.array(followees, json.int)),
    #("created_at", json.int(created_at)),
    #("posts", json.array(posts, user_post_to_json)),
    #("pagination", pagination_to_json(pagination)),
  ])
}

pub fn bio_decoder() -> decode.Decoder(option.Option(String)) {
  use bio <- decode.field("bio", decode.optional(decode.string))
  decode.success(bio)
}

pub fn user_posts_to_json(posts: List(UserPost)) {
  json.array(posts, user_post_to_json)
}

pub fn user_profile_decoder() -> decode.Decoder(UserProfile) {
  use username <- decode.field("username", decode.string)
  use id <- decode.field("id", decode.int)
  use bio <- decode.field("bio", decode.optional(decode.string))
  use followees <- decode.field("followees", decode.list(decode.int))
  use created_at <- decode.field("created_at", decode.int)
  use posts <- decode.field("posts", decode.list(user_post_decoder()))
  use pagination <- decode.field("pagination", pagination_decoder())
  decode.success(UserProfile(
    username:,
    id:,
    bio:,
    followees:,
    created_at:,
    posts:,
    pagination:,
  ))
}

pub type UserPost {
  UserPost(
    id: Int,
    created_at: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    preview: option.Option(LinkPreview),
  )
}

fn user_post_to_json(user_post: UserPost) -> json.Json {
  let UserPost(id:, created_at:, title:, body:, link:, image_url:, preview:) =
    user_post
  json.object([
    #("id", json.int(id)),
    #("created_at", json.int(created_at)),
    #("title", json.nullable(title, json.string)),
    #("body", json.string(body)),
    #("link", json.nullable(link, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("preview", json.nullable(preview, link_preview_to_json)),
  ])
}

fn user_post_decoder() -> decode.Decoder(UserPost) {
  use id <- decode.field("id", decode.int)
  use created_at <- decode.field("created_at", decode.int)
  use title <- decode.field("title", decode.optional(decode.string))
  use body <- decode.field("body", decode.string)
  use link <- decode.field("link", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use preview <- decode.field("preview", decode.optional(link_preview_decoder()))
  decode.success(UserPost(
    id:,
    created_at:,
    title:,
    body:,
    link:,
    image_url:,
    preview:,
  ))
}

pub fn user_posts_decoder() -> decode.Decoder(List(UserPost)) {
  decode.list(user_post_decoder())
}

pub type FollowedUserPost {
  FollowedUserPost(
    post_id: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    created_at: Int,
    username: String,
    author_id: Int,
    preview: option.Option(LinkPreview),
  )
}

pub fn followed_user_post_to_json(
  followed_user_post: FollowedUserPost,
) -> json.Json {
  let FollowedUserPost(
    post_id:,
    title:,
    body:,
    link:,
    image_url:,
    created_at:,
    username:,
    author_id:,
    preview:,
  ) = followed_user_post
  json.object([
    #("post_id", json.int(post_id)),
    #("title", json.nullable(title, json.string)),
    #("body", json.string(body)),
    #("link", json.nullable(link, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("created_at", json.int(created_at)),
    #("username", json.string(username)),
    #("author_id", json.int(author_id)),
    #("preview", json.nullable(preview, link_preview_to_json)),
  ])
}

pub fn followed_user_post_decoder() -> decode.Decoder(FollowedUserPost) {
  use post_id <- decode.field("post_id", decode.int)
  use title <- decode.field("title", decode.optional(decode.string))
  use body <- decode.field("body", decode.string)
  use link <- decode.field("link", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use created_at <- decode.field("created_at", decode.int)
  use username <- decode.field("username", decode.string)
  use author_id <- decode.field("author_id", decode.int)
  use preview <- decode.field("preview", decode.optional(link_preview_decoder()))
  decode.success(FollowedUserPost(
    post_id:,
    title:,
    body:,
    link:,
    image_url:,
    created_at:,
    username:,
    author_id:,
    preview:,
  ))
}

pub type PaginatedPosts {
  PaginatedPosts(posts: List(FollowedUserPost), pagination: Pagination)
}

pub fn paginated_posts_to_json(paginated: PaginatedPosts) -> json.Json {
  let PaginatedPosts(posts:, pagination:) = paginated
  json.object([
    #("posts", json.array(posts, followed_user_post_to_json)),
    #("pagination", pagination_to_json(pagination)),
  ])
}

pub fn paginated_posts_decoder() -> decode.Decoder(PaginatedPosts) {
  use posts <- decode.field("posts", decode.list(followed_user_post_decoder()))
  use pagination <- decode.field("pagination", pagination_decoder())
  decode.success(PaginatedPosts(posts:, pagination:))
}

pub type BookmarkedPost {
  BookmarkedPost(
    post_id: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    created_at: Int,
    bookmarked_at: Int,
    username: String,
    author_id: Int,
    preview: option.Option(LinkPreview),
  )
}

pub fn bookmarked_post_to_json(post: BookmarkedPost) -> json.Json {
  let BookmarkedPost(
    post_id:,
    title:,
    body:,
    link:,
    image_url:,
    created_at:,
    bookmarked_at:,
    username:,
    author_id:,
    preview:,
  ) = post
  json.object([
    #("post_id", json.int(post_id)),
    #("title", json.nullable(title, json.string)),
    #("body", json.string(body)),
    #("link", json.nullable(link, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("created_at", json.int(created_at)),
    #("bookmarked_at", json.int(bookmarked_at)),
    #("username", json.string(username)),
    #("author_id", json.int(author_id)),
    #("preview", json.nullable(preview, link_preview_to_json)),
  ])
}

pub fn bookmarked_post_decoder() -> decode.Decoder(BookmarkedPost) {
  use post_id <- decode.field("post_id", decode.int)
  use title <- decode.field("title", decode.optional(decode.string))
  use body <- decode.field("body", decode.string)
  use link <- decode.field("link", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use created_at <- decode.field("created_at", decode.int)
  use bookmarked_at <- decode.field("bookmarked_at", decode.int)
  use username <- decode.field("username", decode.string)
  use author_id <- decode.field("author_id", decode.int)
  use preview <- decode.field("preview", decode.optional(link_preview_decoder()))
  decode.success(BookmarkedPost(
    post_id:,
    title:,
    body:,
    link:,
    image_url:,
    created_at:,
    bookmarked_at:,
    username:,
    author_id:,
    preview:,
  ))
}

pub type PaginatedBookmarks {
  PaginatedBookmarks(bookmarks: List(BookmarkedPost), pagination: Pagination)
}

pub fn paginated_bookmarks_to_json(paginated: PaginatedBookmarks) -> json.Json {
  let PaginatedBookmarks(bookmarks:, pagination:) = paginated
  json.object([
    #("bookmarks", json.array(bookmarks, bookmarked_post_to_json)),
    #("pagination", pagination_to_json(pagination)),
  ])
}

pub fn paginated_bookmarks_decoder() -> decode.Decoder(PaginatedBookmarks) {
  use bookmarks <- decode.field(
    "bookmarks",
    decode.list(bookmarked_post_decoder()),
  )
  use pagination <- decode.field("pagination", pagination_decoder())
  decode.success(PaginatedBookmarks(bookmarks:, pagination:))
}

pub fn bookmarked_post_ids_decoder() -> decode.Decoder(List(Int)) {
  use post_ids <- decode.field("post_ids", decode.list(decode.int))
  decode.success(post_ids)
}

pub fn decode_error_response() {
  use error <- decode.field("error", decode.string)
  decode.success(error)
}

pub const report_reason = ["Spam", "Child Safety"]

pub type Report {
  Report(
    id: Int,
    reporter: String,
    reportee: String,
    reason: String,
    status: String,
    created_at: Int,
  )
}

pub fn report_to_json(report: Report) -> json.Json {
  let Report(id:, reporter:, reportee:, reason:, status:, created_at:) = report
  json.object([
    #("id", json.int(id)),
    #("reporter", json.string(reporter)),
    #("reportee", json.string(reportee)),
    #("reason", json.string(reason)),
    #("status", json.string(status)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn report_decoder() -> decode.Decoder(Report) {
  use id <- decode.field("id", decode.int)
  use reporter <- decode.field("reporter", decode.string)
  use reportee <- decode.field("reportee", decode.string)
  use reason <- decode.field("reason", decode.string)
  use status <- decode.field("status", decode.string)
  use created_at <- decode.field("created_at", decode.int)
  decode.success(Report(
    id:,
    reporter:,
    reportee:,
    reason:,
    status:,
    created_at:,
  ))
}

pub type PostContext {
  PostContext(
    id: Int,
    title: option.Option(String),
    body: String,
    link: option.Option(String),
    image_url: option.Option(String),
    author_id: Int,
    author_username: String,
    created_at: Int,
  )
}

pub fn post_context_to_json(post: PostContext) -> json.Json {
  let PostContext(
    id:,
    title:,
    body:,
    link:,
    image_url:,
    author_id:,
    author_username:,
    created_at:,
  ) = post
  json.object([
    #("id", json.int(id)),
    #("title", json.nullable(title, json.string)),
    #("body", json.string(body)),
    #("link", json.nullable(link, json.string)),
    #("image_url", json.nullable(image_url, json.string)),
    #("author_id", json.int(author_id)),
    #("author_username", json.string(author_username)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn post_context_decoder() -> decode.Decoder(PostContext) {
  use id <- decode.field("id", decode.int)
  use title <- decode.field("title", decode.optional(decode.string))
  use body <- decode.field("body", decode.string)
  use link <- decode.field("link", decode.optional(decode.string))
  use image_url <- decode.field("image_url", decode.optional(decode.string))
  use author_id <- decode.field("author_id", decode.int)
  use author_username <- decode.field("author_username", decode.string)
  use created_at <- decode.field("created_at", decode.int)
  decode.success(PostContext(
    id:,
    title:,
    body:,
    link:,
    image_url:,
    author_id:,
    author_username:,
    created_at:,
  ))
}

pub type DirectMessage {
  DirectMessage(
    id: Int,
    conversation_id: Int,
    sender_id: Int,
    sender_username: String,
    body: String,
    post_context: option.Option(PostContext),
    read_at: option.Option(Int),
    created_at: Int,
  )
}

pub fn direct_message_to_json(msg: DirectMessage) -> json.Json {
  let DirectMessage(
    id:,
    conversation_id:,
    sender_id:,
    sender_username:,
    body:,
    post_context:,
    read_at:,
    created_at:,
  ) = msg
  json.object([
    #("id", json.int(id)),
    #("conversation_id", json.int(conversation_id)),
    #("sender_id", json.int(sender_id)),
    #("sender_username", json.string(sender_username)),
    #("body", json.string(body)),
    #("post_context", json.nullable(post_context, post_context_to_json)),
    #("read_at", json.nullable(read_at, json.int)),
    #("created_at", json.int(created_at)),
  ])
}

pub fn direct_message_decoder() -> decode.Decoder(DirectMessage) {
  use id <- decode.field("id", decode.int)
  use conversation_id <- decode.field("conversation_id", decode.int)
  use sender_id <- decode.field("sender_id", decode.int)
  use sender_username <- decode.field("sender_username", decode.string)
  use body <- decode.field("body", decode.string)
  use post_context <- decode.field(
    "post_context",
    decode.optional(post_context_decoder()),
  )
  use read_at <- decode.field("read_at", decode.optional(decode.int))
  use created_at <- decode.field("created_at", decode.int)
  decode.success(DirectMessage(
    id:,
    conversation_id:,
    sender_id:,
    sender_username:,
    body:,
    post_context:,
    read_at:,
    created_at:,
  ))
}

pub fn direct_messages_decoder() -> decode.Decoder(List(DirectMessage)) {
  use messages <- decode.field(
    "messages",
    decode.list(direct_message_decoder()),
  )
  decode.success(messages)
}

pub type ConversationSummary {
  ConversationSummary(
    id: Int,
    other_user_id: Int,
    other_username: String,
    last_message: option.Option(DirectMessage),
    unread_count: Int,
    updated_at: Int,
  )
}

pub fn conversation_summary_to_json(
  conversation: ConversationSummary,
) -> json.Json {
  let ConversationSummary(
    id:,
    other_user_id:,
    other_username:,
    last_message:,
    unread_count:,
    updated_at:,
  ) = conversation
  json.object([
    #("id", json.int(id)),
    #("other_user_id", json.int(other_user_id)),
    #("other_username", json.string(other_username)),
    #("last_message", json.nullable(last_message, direct_message_to_json)),
    #("unread_count", json.int(unread_count)),
    #("updated_at", json.int(updated_at)),
  ])
}

pub fn conversation_summary_decoder() -> decode.Decoder(ConversationSummary) {
  use id <- decode.field("id", decode.int)
  use other_user_id <- decode.field("other_user_id", decode.int)
  use other_username <- decode.field("other_username", decode.string)
  use last_message <- decode.field(
    "last_message",
    decode.optional(direct_message_decoder()),
  )
  use unread_count <- decode.field("unread_count", decode.int)
  use updated_at <- decode.field("updated_at", decode.int)
  decode.success(ConversationSummary(
    id:,
    other_user_id:,
    other_username:,
    last_message:,
    unread_count:,
    updated_at:,
  ))
}

pub fn conversations_decoder() -> decode.Decoder(List(ConversationSummary)) {
  use conversations <- decode.field(
    "conversations",
    decode.list(conversation_summary_decoder()),
  )
  decode.success(conversations)
}

pub type WsClientEvent {
  SendMessage(
    recipient_id: Int,
    body: String,
    post_id: option.Option(Int),
  )
  MarkConversationRead(conversation_id: Int)
  WsPing
}

pub fn ws_client_event_to_json(event: WsClientEvent) -> json.Json {
  case event {
    SendMessage(recipient_id:, body:, post_id:) ->
      json.object([
        #("type", json.string("send_message")),
        #("recipient_id", json.int(recipient_id)),
        #("body", json.string(body)),
        #("post_id", json.nullable(post_id, json.int)),
      ])
    MarkConversationRead(conversation_id:) ->
      json.object([
        #("type", json.string("mark_read")),
        #("conversation_id", json.int(conversation_id)),
      ])
    WsPing -> json.object([#("type", json.string("ping"))])
  }
}

pub fn ws_client_event_decoder() -> decode.Decoder(WsClientEvent) {
  use event_type <- decode.field("type", decode.string)
  case event_type {
    "send_message" -> {
      use recipient_id <- decode.field("recipient_id", decode.int)
      use body <- decode.field("body", decode.string)
      use post_id <- decode.optional_field(
        "post_id",
        None,
        decode.optional(decode.int),
      )
      decode.success(SendMessage(recipient_id:, body:, post_id:))
    }
    "mark_read" -> {
      use conversation_id <- decode.field("conversation_id", decode.int)
      decode.success(MarkConversationRead(conversation_id:))
    }
    "ping" -> decode.success(WsPing)
    _ -> decode.failure(WsPing, "WsClientEvent")
  }
}

pub type WsServerEvent {
  NewMessage(message: DirectMessage, conversation: ConversationSummary)
  ConversationRead(conversation_id: Int, reader_id: Int, read_at: Int)
  WsError(message: String)
  WsPong
}

pub fn ws_server_event_to_json(event: WsServerEvent) -> json.Json {
  case event {
    NewMessage(message:, conversation:) ->
      json.object([
        #("type", json.string("new_message")),
        #("message", direct_message_to_json(message)),
        #("conversation", conversation_summary_to_json(conversation)),
      ])
    ConversationRead(conversation_id:, reader_id:, read_at:) ->
      json.object([
        #("type", json.string("conversation_read")),
        #("conversation_id", json.int(conversation_id)),
        #("reader_id", json.int(reader_id)),
        #("read_at", json.int(read_at)),
      ])
    WsError(message:) ->
      json.object([
        #("type", json.string("error")),
        #("message", json.string(message)),
      ])
    WsPong -> json.object([#("type", json.string("pong"))])
  }
}

pub fn ws_server_event_decoder() -> decode.Decoder(WsServerEvent) {
  use event_type <- decode.field("type", decode.string)
  case event_type {
    "new_message" -> {
      use message <- decode.field("message", direct_message_decoder())
      use conversation <- decode.field(
        "conversation",
        conversation_summary_decoder(),
      )
      decode.success(NewMessage(message:, conversation:))
    }
    "conversation_read" -> {
      use conversation_id <- decode.field("conversation_id", decode.int)
      use reader_id <- decode.field("reader_id", decode.int)
      use read_at <- decode.field("read_at", decode.int)
      decode.success(ConversationRead(conversation_id:, reader_id:, read_at:))
    }
    "error" -> {
      use message <- decode.field("message", decode.string)
      decode.success(WsError(message:))
    }
    "pong" -> decode.success(WsPong)
    _ -> decode.failure(WsPong, "WsServerEvent")
  }
}

pub fn current_time() -> Int {
  let #(now, _) =
    timestamp.system_time() |> timestamp.to_unix_seconds_and_nanoseconds()
  now
}

pub fn time_until(unix_timestamp) {
  let diff = unix_timestamp - current_time()

  case diff {
    _ if diff > 86_400 -> int.to_string(diff / 86_400) <> " days"
    _ if diff > 3600 -> int.to_string(diff / 3600) <> " hours"
    _ if diff > 60 -> int.to_string(diff / 60) <> " minutes"
    _ -> "expired"
  }
}

pub fn format_day(ts: timestamp.Timestamp) {
  let #(date, _) = timestamp.to_calendar(ts, calendar.utc_offset)
  let value = date.year
  calendar.month_to_string(date.month)
  <> " "
  <> int.to_string(date.day)
  <> ", "
  <> int.to_string(value)
}

pub fn is_ip_host(host: String) -> Bool {
  let normalized =
    host
    |> string.trim
    |> string.lowercase
    |> trim_trailing_dots

  case normalized {
    "" -> False
    _ ->
      case
        string.starts_with(normalized, "[")
        || string.ends_with(normalized, "]")
        || string.contains(normalized, ":")
      {
        True -> True
        False -> {
          let labels = string.split(normalized, ".")
          case labels {
            [] -> False
            _ -> list.all(labels, is_numeric_ip_label)
          }
        }
      }
  }
}

pub fn is_previewable_url(raw_url: String) -> Bool {
  case uri.parse(string.trim(raw_url)) {
    Ok(parsed) -> {
      let valid_scheme = case parsed.scheme {
        Some(scheme) ->
          case string.lowercase(scheme) {
            "http" | "https" -> True
            _ -> False
          }
        None -> False
      }

      case valid_scheme, parsed.host {
        True, Some(host) -> {
          let normalized =
            host
            |> string.lowercase
            |> trim_trailing_dots

          let blocked_name =
            normalized == ""
            || normalized == "localhost"
            || string.ends_with(normalized, ".localhost")
            || string.ends_with(normalized, ".local")
            || string.ends_with(normalized, ".internal")

          let labels = string.split(normalized, ".")
          let has_valid_domain_shape =
            string.contains(normalized, ".")
            && list.all(labels, fn(label) { label != "" })

          !blocked_name && has_valid_domain_shape && !is_ip_host(normalized)
        }
        _, _ -> False
      }
    }
    Error(_) -> False
  }
}

pub fn extract_first_url(text: String) -> option.Option(String) {
  text
  |> string.replace("\r\n", " ")
  |> string.replace("\n", " ")
  |> string.replace("\r", " ")
  |> string.replace("\t", " ")
  |> string.split(" ")
  |> list.find_map(fn(token) {
    let candidate =
      token
      |> trim_leading_wrappers
      |> trim_trailing_punctuation

    case is_previewable_url(candidate) {
      True -> Ok(candidate)
      False -> Error(Nil)
    }
  })
  |> option.from_result
}

fn trim_trailing_dots(value: String) -> String {
  case string.ends_with(value, ".") {
    True -> trim_trailing_dots(string.drop_end(value, 1))
    False -> value
  }
}

fn is_numeric_ip_label(label: String) -> Bool {
  case label {
    "" -> False
    _ ->
      case string.starts_with(label, "0x") {
        True -> {
          let hex_part = string.drop_start(label, 2)
          hex_part != "" && all_chars_match(hex_part, is_hex_digit)
        }
        False -> all_chars_match(label, is_ascii_digit)
      }
  }
}

fn all_chars_match(value: String, pred: fn(String) -> Bool) -> Bool {
  value
  |> string.to_graphemes
  |> list.all(pred)
}

fn is_ascii_digit(ch: String) -> Bool {
  case ch {
    "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" -> True
    _ -> False
  }
}

fn is_hex_digit(ch: String) -> Bool {
  case ch {
    "0"
    | "1"
    | "2"
    | "3"
    | "4"
    | "5"
    | "6"
    | "7"
    | "8"
    | "9"
    | "a"
    | "b"
    | "c"
    | "d"
    | "e"
    | "f" -> True
    _ -> False
  }
}

fn trim_leading_wrappers(token: String) -> String {
  case string.pop_grapheme(token) {
    Ok(#(first, rest)) ->
      case first {
        "(" | "[" | "{" | "<" | "\"" | "'" -> trim_leading_wrappers(rest)
        _ -> token
      }
    Error(_) -> token
  }
}

fn trim_trailing_punctuation(token: String) -> String {
  let graphemes = string.to_graphemes(token)
  let trimmed =
    graphemes
    |> list.reverse
    |> drop_trailing_punct
    |> list.reverse
  string.concat(trimmed)
}

fn drop_trailing_punct(reversed: List(String)) -> List(String) {
  case reversed {
    [first, ..rest] ->
      case first {
        "." | "," | ";" | ":" | "!" | "?" | ")" | "]" | "}" | ">" | "\"" | "'" ->
          drop_trailing_punct(rest)
        _ -> reversed
      }
    [] -> []
  }
}
