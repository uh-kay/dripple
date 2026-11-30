import gleam/bit_array
import gleam/string
import server/upload
import simplifile

pub fn detect_jpeg_magic_bytes_test() {
  let jpeg = <<0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10>>
  assert upload.detect_image_extension(jpeg) == Ok(".jpg")
}

pub fn detect_png_magic_bytes_test() {
  let png = <<0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00>>
  assert upload.detect_image_extension(png) == Ok(".png")
}

pub fn detect_webp_magic_bytes_test() {
  let webp = <<"RIFF":utf8, 0x24, 0x00, 0x00, 0x00, "WEBP":utf8, "VP8 ":utf8>>
  assert upload.detect_image_extension(webp) == Ok(".webp")
}

pub fn reject_unsupported_image_types_test() {
  let gif = <<"GIF89a":utf8, 0x01, 0x00>>
  let svg = <<"<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>":utf8>>
  let plain = <<"hello world":utf8>>
  let empty = <<>>

  assert upload.detect_image_extension(gif)
    == Error(upload.UnsupportedImageType)
  assert upload.detect_image_extension(svg)
    == Error(upload.UnsupportedImageType)
  assert upload.detect_image_extension(plain)
    == Error(upload.UnsupportedImageType)
  assert upload.detect_image_extension(empty)
    == Error(upload.UnsupportedImageType)
}

pub fn save_validate_and_delete_image_test() {
  let test_dir = "/tmp/dripple_upload_test"
  let _ = simplifile.delete(test_dir)
  let png = <<0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x01, 0x02>>

  let assert Ok(url) = upload.save_image_bits(test_dir, png)
  assert string.starts_with(url, upload.url_prefix)
  assert string.ends_with(url, ".png")
  assert upload.is_valid_local_image_url(test_dir, url) == True
  assert upload.is_valid_local_image_url(test_dir, "/v1/uploads/../etc/passwd")
    == False
  assert upload.is_valid_local_image_url(test_dir, "https://evil.com/x.png")
    == False

  let filename = string.drop_start(url, string.length(upload.url_prefix))
  let assert Ok(saved_bits) = simplifile.read_bits(test_dir <> "/" <> filename)
  assert saved_bits == png
  assert bit_array.byte_size(saved_bits) == bit_array.byte_size(png)

  upload.delete_uploaded_image(test_dir, url)
  assert upload.is_valid_local_image_url(test_dir, url) == False

  let _ = simplifile.delete(test_dir)
  Nil
}
