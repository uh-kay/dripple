import filepath
import gleam/bit_array
import gleam/crypto
import gleam/result
import gleam/string
import server/helper
import shared
import simplifile
import wisp

pub const url_prefix = "/v1/uploads/"

pub type UploadError {
  FileTooLarge
  UnsupportedImageType
  ReadError(simplifile.FileError)
  WriteError(simplifile.FileError)
}

pub fn detect_image_extension(bits: BitArray) -> Result(String, UploadError) {
  case bits {
    <<0xFF, 0xD8, 0xFF, _:bits>> -> Ok(".jpg")
    <<0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, _:bits>> -> Ok(".png")
    <<"RIFF":utf8, _size:bytes-size(4), "WEBP":utf8, _:bits>> -> Ok(".webp")
    _ -> Error(UnsupportedImageType)
  }
}

pub fn save_uploaded_image(
  upload_dir: String,
  uploaded: wisp.UploadedFile,
) -> Result(String, UploadError) {
  use bits <- result.try(
    simplifile.read_bits(uploaded.path) |> result.map_error(ReadError),
  )

  save_image_bits(upload_dir, bits)
}

pub fn save_image_bits(
  upload_dir: String,
  bits: BitArray,
) -> Result(String, UploadError) {
  case bit_array.byte_size(bits) > shared.post_image_max_bytes {
    True -> Error(FileTooLarge)
    False -> {
      use ext <- result.try(detect_image_extension(bits))
      use _ <- result.try(
        simplifile.create_directory_all(upload_dir)
        |> result.map_error(WriteError),
      )

      let filename =
        crypto.strong_random_bytes(16)
        |> bit_array.base16_encode()
        |> string.lowercase()
        <> ext

      let dest_path = filepath.join(upload_dir, filename)
      use _ <- result.try(
        simplifile.write_bits(dest_path, bits)
        |> result.map_error(WriteError),
      )

      Ok(url_prefix <> filename)
    }
  }
}

pub fn delete_uploaded_image(upload_dir: String, image_url: String) -> Nil {
  case extract_safe_filename(image_url) {
    Ok(filename) -> {
      let path = filepath.join(upload_dir, filename)
      let _ = simplifile.delete(path)
      Nil
    }
    Error(_) -> Nil
  }
}

pub fn is_valid_local_image_url(upload_dir: String, image_url: String) -> Bool {
  case extract_safe_filename(image_url) {
    Ok(filename) -> {
      let path = filepath.join(upload_dir, filename)
      case simplifile.is_file(path) {
        Ok(True) -> True
        _ -> False
      }
    }
    Error(_) -> False
  }
}

fn extract_safe_filename(image_url: String) -> Result(String, Nil) {
  case string.starts_with(image_url, url_prefix) {
    False -> Error(Nil)
    True -> {
      let filename = string.drop_start(image_url, string.length(url_prefix))
      let has_unsafe =
        filename == ""
        || string.contains(filename, "/")
        || string.contains(filename, "\\")
        || string.contains(filename, "..")
      case has_unsafe {
        True -> Error(Nil)
        False -> Ok(filename)
      }
    }
  }
}

pub fn handle_error(req: wisp.Request, err: UploadError) -> wisp.Response {
  case err {
    FileTooLarge -> {
      helper.format_log(req, "uploaded image exceeds 30MB limit")
      |> wisp.log_warning()
      helper.error_response("image must be 30MB or smaller", 413)
    }
    UnsupportedImageType -> {
      helper.format_log(req, "unsupported image type")
      |> wisp.log_warning()
      helper.error_response("only JPG, PNG, and WebP images are supported", 400)
    }
    ReadError(_) | WriteError(_) -> {
      helper.format_log(req, "failed storing uploaded image")
      |> wisp.log_error()
      helper.internal_server_error()
    }
  }
}
