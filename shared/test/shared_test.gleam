import gleam/json
import gleam/option.{None, Some}
import gleeunit
import shared

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn extract_first_url_plain_text_test() {
  assert shared.extract_first_url("Hello world, no links here!") == None
  assert shared.extract_first_url("") == None
  assert shared.extract_first_url("javascript:alert(1) ftp://example.com")
    == None
  assert shared.extract_first_url("https://") == None
}

pub fn extract_first_url_embedded_test() {
  assert shared.extract_first_url("Check out https://example.com/post!")
    == Some("https://example.com/post")
  assert shared.extract_first_url("See (https://gleam.run/tour), really nice.")
    == Some("https://gleam.run/tour")
  assert shared.extract_first_url(
      "Line one\nhttp://first.dev/a and https://second.dev/b",
    )
    == Some("http://first.dev/a")
}

pub fn extract_first_url_ignores_ip_addresses_test() {
  assert shared.extract_first_url("http://127.0.0.1/admin") == None
  assert shared.extract_first_url("https://1.1.1.1/") == None
  assert shared.extract_first_url("http://192.168.1.10:8080/dashboard") == None
  assert shared.extract_first_url("http://[::1]:8000/v1/health") == None
  assert shared.extract_first_url("https://[2001:db8::1]/path") == None
  assert shared.extract_first_url("http://2130706433/") == None
  assert shared.extract_first_url("http://0x7f000001/") == None
  assert shared.extract_first_url("http://localhost:8000/v1/health") == None
  assert shared.extract_first_url(
      "Server at http://192.168.1.1, docs at https://example.com/docs",
    )
    == Some("https://example.com/docs")
}

pub fn is_previewable_url_test() {
  assert shared.is_previewable_url("https://example.com/page") == True
  assert shared.is_previewable_url("http://123.example.org") == True
  assert shared.is_previewable_url("https://1.1.1.1/") == False
  assert shared.is_previewable_url("http://127.0.0.1/admin") == False
  assert shared.is_previewable_url("http://[::1]:8000/") == False
  assert shared.is_previewable_url("http://localhost:8000/") == False
  assert shared.is_previewable_url("http://service.local/") == False
  assert shared.is_previewable_url("http://intranet/admin") == False
  assert shared.is_previewable_url("javascript:alert(1)") == False
}

pub fn post_json_roundtrip_test() {
  let post =
    shared.Post(
      id: 42,
      title: Some("My Title"),
      body: "Check https://example.com",
      link: Some("https://example.com"),
      image_url: Some("/v1/uploads/abc.png"),
      user_id: 7,
      created_at: 1_700_000_000,
    )

  let encoded = shared.post_to_json(post) |> json.to_string
  assert json.parse(encoded, shared.post_decoder()) == Ok(post)
}

pub fn followed_user_post_json_roundtrip_test() {
  let post =
    shared.FollowedUserPost(
      post_id: 9,
      title: None,
      body: "Just a note",
      link: None,
      image_url: None,
      created_at: 1_700_000_000,
      username: "alice",
      author_id: 3,
      preview: None,
    )

  let encoded = shared.followed_user_post_to_json(post) |> json.to_string
  assert json.parse(encoded, shared.followed_user_post_decoder()) == Ok(post)
}

pub fn pagination_from_total_test() {
  assert shared.pagination_from_total(1, 20, 0)
    == shared.Pagination(page: 1, limit: 20, total: 0, total_pages: 0)
  assert shared.pagination_from_total(1, 20, 1)
    == shared.Pagination(page: 1, limit: 20, total: 1, total_pages: 1)
  assert shared.pagination_from_total(1, 20, 20)
    == shared.Pagination(page: 1, limit: 20, total: 20, total_pages: 1)
  assert shared.pagination_from_total(2, 20, 21)
    == shared.Pagination(page: 2, limit: 20, total: 21, total_pages: 2)
  assert shared.pagination_from_total(0, 0, -5)
    == shared.Pagination(
      page: 1,
      limit: shared.default_page_size,
      total: 0,
      total_pages: 0,
    )
}

pub fn paginated_posts_json_roundtrip_test() {
  let paginated =
    shared.PaginatedPosts(
      posts: [],
      pagination: shared.Pagination(page: 2, limit: 20, total: 45, total_pages: 3),
    )

  let encoded = shared.paginated_posts_to_json(paginated) |> json.to_string
  assert json.parse(encoded, shared.paginated_posts_decoder()) == Ok(paginated)
}

pub fn paginated_bookmarks_json_roundtrip_test() {
  let bookmark =
    shared.BookmarkedPost(
      post_id: 15,
      title: Some("Saved Post"),
      body: "Useful reference",
      link: Some("https://gleam.run"),
      image_url: None,
      created_at: 1_700_000_000,
      bookmarked_at: 1_700_001_000,
      username: "alice",
      author_id: 3,
      preview: None,
    )
  let paginated =
    shared.PaginatedBookmarks(
      bookmarks: [bookmark],
      pagination: shared.Pagination(page: 1, limit: 20, total: 1, total_pages: 1),
    )

  let encoded = shared.paginated_bookmarks_to_json(paginated) |> json.to_string
  assert json.parse(encoded, shared.paginated_bookmarks_decoder())
    == Ok(paginated)
}

pub fn bookmarked_post_ids_decoder_test() {
  let encoded =
    json.object([#("post_ids", json.array([3, 1, 2], json.int))])
    |> json.to_string
  assert json.parse(encoded, shared.bookmarked_post_ids_decoder())
    == Ok([3, 1, 2])
}

pub fn dm_protocol_json_roundtrip_test() {
  let post_ctx =
    shared.PostContext(
      id: 101,
      title: Some("Check this out"),
      body: "Post body text",
      link: Some("https://gleam.run"),
      image_url: None,
      author_id: 2,
      author_username: "bob",
      created_at: 1_700_000_000,
    )

  let msg =
    shared.DirectMessage(
      id: 55,
      conversation_id: 12,
      sender_id: 1,
      sender_username: "alice",
      body: "Loved your post!",
      post_context: Some(post_ctx),
      read_at: None,
      created_at: 1_700_000_100,
    )

  let conv =
    shared.ConversationSummary(
      id: 12,
      other_user_id: 2,
      other_username: "bob",
      last_message: Some(msg),
      unread_count: 1,
      updated_at: 1_700_000_100,
    )

  let client_evt =
    shared.SendMessage(
      recipient_id: 2,
      body: "Loved your post!",
      post_id: Some(101),
    )
  let encoded_client =
    shared.ws_client_event_to_json(client_evt) |> json.to_string
  assert json.parse(encoded_client, shared.ws_client_event_decoder())
    == Ok(client_evt)

  let server_evt = shared.NewMessage(message: msg, conversation: conv)
  let encoded_server =
    shared.ws_server_event_to_json(server_evt) |> json.to_string
  assert json.parse(encoded_server, shared.ws_server_event_decoder())
    == Ok(server_evt)
}

pub fn user_profile_json_roundtrip_test() {
  let profile_with_bio =
    shared.UserProfile(
      username: "alice",
      id: 1,
      bio: Some("Hello from Gleam!"),
      followees: [2, 3],
      created_at: 1_700_000_000,
      posts: [],
      pagination: shared.Pagination(page: 1, limit: 20, total: 0, total_pages: 0),
    )

  let encoded =
    shared.user_profile_to_json(profile_with_bio) |> json.to_string
  assert json.parse(encoded, shared.user_profile_decoder())
    == Ok(profile_with_bio)

  let profile_without_bio = shared.UserProfile(..profile_with_bio, bio: None)
  let encoded_none =
    shared.user_profile_to_json(profile_without_bio) |> json.to_string
  assert json.parse(encoded_none, shared.user_profile_decoder())
    == Ok(profile_without_bio)
}

pub fn bio_decoder_test() {
  let encoded_some =
    json.object([#("bio", json.string("Maker & reader"))]) |> json.to_string
  assert json.parse(encoded_some, shared.bio_decoder())
    == Ok(Some("Maker & reader"))

  let encoded_none =
    json.object([#("bio", json.null())]) |> json.to_string
  assert json.parse(encoded_none, shared.bio_decoder()) == Ok(None)
}
