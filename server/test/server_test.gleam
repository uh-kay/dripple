import gleam/option.{None, Some}
import gleam/string
import gleeunit
import server/helper
import server/user/user
import shared

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn parse_pagination_defaults_test() {
  assert helper.parse_pagination([]) == #(1, 20, 0)
}

pub fn parse_pagination_page_param_test() {
  assert helper.parse_pagination([#("page", "3"), #("limit", "10")])
    == #(3, 10, 20)
  assert helper.parse_pagination([#("page", "0"), #("limit", "20")])
    == #(1, 20, 0)
  assert helper.parse_pagination([#("page", "abc"), #("limit", "200")])
    == #(1, 100, 0)
}

pub fn parse_pagination_offset_fallback_test() {
  assert helper.parse_pagination([#("offset", "40"), #("limit", "20")])
    == #(3, 20, 40)
  assert helper.parse_pagination([#("offset", "-10"), #("limit", "20")])
    == #(1, 20, 0)
}

pub fn validate_bio_test() {
  assert user.validate_bio(None) == Ok(None)
  assert user.validate_bio(Some("")) == Ok(None)
  assert user.validate_bio(Some("   \n\t  ")) == Ok(None)
  assert user.validate_bio(Some("  Hello bio!  ")) == Ok(Some("Hello bio!"))

  let max_bio = string.repeat("a", shared.bio_max_length)
  assert user.validate_bio(Some(max_bio)) == Ok(Some(max_bio))

  let too_long = string.repeat("a", shared.bio_max_length + 1)
  let assert Error(_) = user.validate_bio(Some(too_long))
}
