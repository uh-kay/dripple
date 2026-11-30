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
