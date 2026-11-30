import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import server/context.{type Context}
import server/helper
import server/link_metadata/link_metadata
import server/post/post
import server/upload
import shared
import valid
import wisp.{type Request}

pub type PostError {
  ValidationError(List(String))
  PostError(post.PostError)
  LinkMetadataError(link_metadata.LinkMetadataError)
  UploadError(upload.UploadError)
  DecodeError(List(decode.DecodeError))
  InvalidIDError(String)
  Unauthorized
}

pub type CreatePostInput {
  CreatePostInput(
    title: Option(String),
    body: String,
    image_url: Option(String),
  )
}

fn create_post_json_decoder() -> decode.Decoder(CreatePostInput) {
  use title <- decode.optional_field(
    "title",
    None,
    decode.optional(decode.string),
  )
  use body <- decode.optional_field("body", "", decode.string)
  use image_url <- decode.optional_field(
    "image_url",
    None,
    decode.optional(decode.string),
  )
  decode.success(CreatePostInput(title:, body:, image_url:))
}

pub fn get_posts_by_user(ctx: Context, req: Request, username: String) {
  let result = {
    use posts <- result.try(
      post.get_posts_by_user(ctx, username)
      |> result.map_error(PostError),
    )

    let posts_with_previews =
      list.map(posts, fn(p) {
        let preview = case p.link {
          Some(link) ->
            case link_metadata.get_link_metadata_by_url(ctx, link) {
              Ok(meta) -> Some(meta.preview)
              Error(_) -> None
            }
          None -> None
        }
        shared.UserPost(
          id: p.id,
          created_at: p.created_at,
          title: p.title,
          body: p.body,
          link: p.link,
          image_url: p.image_url,
          preview:,
        )
      })

    Ok(posts_with_previews)
  }

  case result {
    Ok(posts) ->
      helper.json_response(
        ["posts"],
        [shared.user_posts_to_json(posts)],
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_post_by_id(ctx: Context, req: Request, id: String) {
  let result = {
    use id <- result.try(
      int.parse(id) |> result.replace_error(InvalidIDError(id)),
    )

    case post.get_post_by_id(ctx, id) {
      Ok(post) -> Ok(post)
      Error(err) -> Error(PostError(err))
    }
  }

  case result {
    Ok(post) -> helper.json_response(["post"], [shared.post_to_json(post)], 200)
    Error(err) -> handle_error(req, err)
  }
}

fn create_post_validator(input: CreatePostInput) {
  use title <- valid.check(input.title, post.title_validator)
  use body <- valid.check(input.body, post.body_validator)

  case body == "" && option.is_none(input.image_url) {
    True ->
      valid.fail(
        CreatePostInput(title:, body:, image_url: input.image_url),
        "post must include a body or an image",
      )
    False -> valid.ok(CreatePostInput(title:, body:, image_url: input.image_url))
  }
}

pub fn create_post(ctx: Context, req: Request) {
  let is_json = case list.key_find(req.headers, "content-type") {
    Ok(ct) ->
      ct == "application/json" || string.starts_with(ct, "application/json;")
    Error(_) -> False
  }

  case is_json {
    True -> create_post_from_json(ctx, req)
    False -> create_post_from_form(ctx, req)
  }
}

fn create_post_from_json(ctx: Context, req: Request) {
  use json <- wisp.require_json(req)

  let result = {
    use input <- result.try(
      decode.run(json, create_post_json_decoder())
      |> result.map_error(DecodeError),
    )

    let validated_image_url = case input.image_url {
      Some(url) ->
        case upload.is_valid_local_image_url(ctx.upload_dir, url) {
          True -> Ok(Some(url))
          False -> Error(ValidationError(["invalid image url"]))
        }
      None -> Ok(None)
    }
    use image_url <- result.try(validated_image_url)

    persist_post(ctx, CreatePostInput(..input, image_url:), False)
  }

  case result {
    Ok(_) ->
      helper.json_response(["message"], [json.string("post created")], 201)
    Error(err) -> handle_error(req, err)
  }
}

fn create_post_from_form(ctx: Context, req: Request) {
  let req =
    req
    |> wisp.set_max_files_size(shared.post_image_max_bytes + 65_536)
    |> wisp.set_max_body_size(shared.post_image_max_bytes + 1_048_576)

  use formdata <- wisp.require_form(req)

  let title =
    list.key_find(formdata.values, "title")
    |> option.from_result
  let body =
    list.key_find(formdata.values, "body")
    |> result.unwrap("")

  let uploaded_file = case list.key_find(formdata.files, "image") {
    Ok(file) if file.file_name != "" -> Some(file)
    _ -> None
  }

  let result = {
    use image_url <- result.try(case uploaded_file {
      Some(file) ->
        upload.save_uploaded_image(ctx.upload_dir, file)
        |> result.map(Some)
        |> result.map_error(UploadError)
      None -> Ok(None)
    })

    persist_post(ctx, CreatePostInput(title:, body:, image_url:), True)
  }

  case result {
    Ok(_) ->
      helper.json_response(["message"], [json.string("post created")], 201)
    Error(err) -> handle_error(req, err)
  }
}

fn persist_post(
  ctx: Context,
  raw_input: CreatePostInput,
  cleanup_image_on_failure: Bool,
) -> Result(Nil, PostError) {
  let save_result = {
    use input <- result.try(
      valid.validate(raw_input, create_post_validator)
      |> result.map_error(ValidationError),
    )

    let extracted_link = case shared.extract_first_url(input.body) {
      Some(raw_url) ->
        case link_metadata.normalize_url(raw_url) {
          Ok(normalized) -> Some(normalized)
          Error(_) -> None
        }
      None -> None
    }

    use _ <- result.try(
      post.create_post(
        ctx,
        input.title,
        input.body,
        extracted_link,
        input.image_url,
      )
      |> result.map_error(PostError),
    )

    // Best-effort cache lookup/fetch; post creation succeeds even if scraping fails
    case extracted_link {
      Some(link) -> {
        let _ = link_metadata.get_or_fetch_preview(ctx, link)
        Nil
      }
      None -> Nil
    }

    Ok(Nil)
  }

  case save_result, cleanup_image_on_failure, raw_input.image_url {
    Error(err), True, Some(url) -> {
      upload.delete_uploaded_image(ctx.upload_dir, url)
      Error(err)
    }
    res, _, _ -> res
  }
}

pub fn delete_post(ctx: Context, req: Request, id: String) {
  let result = {
    use id <- result.try(
      int.parse(id) |> result.replace_error(InvalidIDError(id)),
    )

    post.delete_post(ctx, id) |> result.map_error(PostError)
  }

  case result {
    Ok(_) ->
      helper.json_response(["message"], [json.string("post deleted")], 201)
    Error(err) -> handle_error(req, err)
  }
}

pub fn get_followed_user_posts(ctx: Context, req: Request) {
  let queries = wisp.get_query(req)
  let #(page, limit, offset) = helper.parse_pagination(queries)

  let result = {
    use user <- result.try(case ctx.user {
      Some(user) -> Ok(user)
      None -> Error(Unauthorized)
    })

    use posts <- result.try(
      post.get_followed_user_posts(ctx, user.id, limit, offset)
      |> result.map_error(PostError),
    )

    use total <- result.try(
      post.count_followed_user_posts(ctx, user.id)
      |> result.map_error(PostError),
    )

    let pagination = shared.pagination_from_total(page, limit, total)
    Ok(shared.PaginatedPosts(posts:, pagination:))
  }

  case result {
    Ok(paginated) ->
      wisp.json_response(
        shared.paginated_posts_to_json(paginated) |> json.to_string,
        200,
      )
    Error(err) -> handle_error(req, err)
  }
}

fn handle_error(req: Request, err: PostError) {
  case err {
    PostError(err) -> post.handle_error(req, err)
    UploadError(err) -> upload.handle_error(req, err)
    DecodeError(err) -> helper.handle_decode_error(err)
    ValidationError(err) -> helper.handle_validation_error(err)
    InvalidIDError(id) -> {
      helper.format_log(req, "invalid id: " <> id) |> wisp.log_warning()
      helper.error_response("bad request", 400)
    }
    Unauthorized -> {
      helper.format_log(req, "unauthorized") |> wisp.log_warning()
      helper.unauthorized()
    }
    LinkMetadataError(err) -> link_metadata.handle_error(req, err)
  }
}
