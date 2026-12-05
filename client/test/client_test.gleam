import client/component.{Ellipsis, PageNumber}
import client/page/create_post
import client/theme
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn supported_image_file_test() {
  assert create_post.is_supported_image_file("photo.jpg", "image/jpeg") == True
  assert create_post.is_supported_image_file("photo.jpeg", "image/jpeg") == True
  assert create_post.is_supported_image_file("photo.png", "image/png") == True
  assert create_post.is_supported_image_file("photo.webp", "image/webp") == True
  assert create_post.is_supported_image_file("photo.JPG", "") == True
  assert create_post.is_supported_image_file("anim.gif", "image/gif") == False
  assert create_post.is_supported_image_file("vector.svg", "image/svg+xml")
    == False
  assert create_post.is_supported_image_file("notes.txt", "text/plain") == False
}

pub fn page_numbers_small_test() {
  assert component.page_numbers(1, 0) == []
  assert component.page_numbers(1, 5)
    == [
      PageNumber(1),
      PageNumber(2),
      PageNumber(3),
      PageNumber(4),
      PageNumber(5),
    ]
}

pub fn page_numbers_ellipses_test() {
  assert component.page_numbers(1, 10)
    == [PageNumber(1), PageNumber(2), Ellipsis, PageNumber(10)]
  assert component.page_numbers(5, 10)
    == [
      PageNumber(1),
      Ellipsis,
      PageNumber(4),
      PageNumber(5),
      PageNumber(6),
      Ellipsis,
      PageNumber(10),
    ]
  assert component.page_numbers(10, 10)
    == [PageNumber(1), Ellipsis, PageNumber(9), PageNumber(10)]
}

pub fn theme_roundtrip_test() {
  assert theme.to_string(theme.Default) == "default"
  assert theme.to_string(theme.Classic) == "classic"
  assert theme.from_string("default") == theme.Default
  assert theme.from_string("classic") == theme.Classic
  assert theme.from_string("unknown") == theme.Default
  assert theme.from_string("") == theme.Default
  assert theme.all() == [theme.Default, theme.Classic]
}
