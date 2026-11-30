import gleeunit
import server/helper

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
