import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result
import gleam/string
import gleam/uri
import pog
import presentable_soup as soup
import server/context
import server/helper
import server/link_metadata/sql
import server/request
import shared
import wisp

pub const cache_ttl_seconds = 604_800

const max_title_length = 200

const max_description_length = 500

pub type LinkMetadataError {
  CreateError(pog.QueryError)
  LookupError(pog.QueryError)
  InvalidUrl
  NotFound
}

pub fn normalize_url(raw_url: String) -> Result(String, LinkMetadataError) {
  let trimmed = string.trim(raw_url)
  use parsed <- result.try(
    uri.parse(trimmed) |> result.replace_error(InvalidUrl),
  )

  use scheme <- result.try(case parsed.scheme {
    Some(s) -> {
      let lowered = string.lowercase(s)
      case lowered {
        "http" | "https" -> Ok(lowered)
        _ -> Error(InvalidUrl)
      }
    }
    None -> Error(InvalidUrl)
  })

  use host <- result.try(case parsed.host {
    Some(h) if h != "" -> Ok(string.lowercase(h))
    _ -> Error(InvalidUrl)
  })

  let normalized_uri =
    uri.Uri(..parsed, scheme: Some(scheme), host: Some(host), fragment: None)

  Ok(uri.to_string(normalized_uri))
}

pub fn extract_domain(url: String) -> String {
  case uri.parse(url) {
    Ok(parsed) ->
      case parsed.host {
        Some(host) -> {
          let lowered = string.lowercase(host)
          case string.starts_with(lowered, "www.") {
            True -> string.drop_start(lowered, 4)
            False -> lowered
          }
        }
        None -> url
      }
    Error(_) -> url
  }
}

pub fn upsert_link_metadata(
  ctx: context.Context,
  preview: shared.LinkPreview,
  now: Int,
) -> Result(Nil, LinkMetadataError) {
  case
    sql.upsert_link_metadata(
      ctx.db,
      preview.url,
      preview.domain,
      option.unwrap(preview.site_name, ""),
      option.unwrap(preview.title, ""),
      option.unwrap(preview.description, ""),
      option.unwrap(preview.image_url, ""),
      option.unwrap(preview.favicon_url, ""),
      now,
      now,
    )
  {
    Ok(_) -> Ok(Nil)
    Error(err) -> Error(CreateError(err))
  }
}

pub fn get_link_metadata_by_url(
  ctx: context.Context,
  url: String,
) -> Result(shared.LinkMetadata, LinkMetadataError) {
  case sql.get_link_metadata_by_url(ctx.db, url) {
    Ok(link_metadata) -> {
      case list.first(link_metadata.rows) {
        Ok(row) ->
          Ok(shared.LinkMetadata(
            preview: shared.LinkPreview(
              url: row.url,
              domain: row.domain,
              site_name: row.site_name,
              title: row.title,
              description: row.description,
              image_url: row.image_url,
              favicon_url: row.favicon_url,
            ),
            created_at: row.created_at,
            updated_at: row.updated_at,
          ))
        Error(_) -> Error(NotFound)
      }
    }
    Error(err) -> Error(LookupError(err))
  }
}

pub fn get_or_fetch_preview(
  ctx: context.Context,
  raw_url: String,
) -> Result(shared.LinkPreview, LinkMetadataError) {
  use url <- result.try(normalize_url(raw_url))
  let now = helper.current_time()

  case get_link_metadata_by_url(ctx, url) {
    Ok(cached) if now - cached.updated_at < cache_ttl_seconds ->
      Ok(cached.preview)
    _ -> {
      let preview = fetch_preview(url)
      let _ = upsert_link_metadata(ctx, preview, now)
      Ok(preview)
    }
  }
}

pub fn fetch_preview(url: String) -> shared.LinkPreview {
  case is_youtube_url(url) {
    True ->
      case fetch_youtube_oembed(url) {
        Some(oembed_preview) -> oembed_preview
        None -> fetch_html_preview(url)
      }
    False -> fetch_html_preview(url)
  }
}

fn fetch_html_preview(url: String) -> shared.LinkPreview {
  case request.fetch_safe_html(url) {
    Ok(#(final_url, html)) -> {
      let extracted = extract_preview_from_html(final_url, html)
      shared.LinkPreview(..extracted, url:)
    }
    Error(_) -> domain_fallback_preview(url)
  }
}

pub fn extract_preview_from_html(
  url: String,
  html: String,
) -> shared.LinkPreview {
  let domain = extract_domain(url)

  let meta_tags =
    soup.elements([soup.with_tag("meta")])
    |> soup.return(soup.attributes())
    |> soup.scrape(html)
    |> result.unwrap([])

  let link_tags =
    soup.elements([soup.with_tag("link")])
    |> soup.return(soup.attributes())
    |> soup.scrape(html)
    |> result.unwrap([])

  let html_title =
    soup.element([soup.with_tag("title")])
    |> soup.return(soup.text_content())
    |> soup.scrape(html)
    |> result.map(fn(parts) { string.join(parts, "") })
    |> option.from_result()
    |> option.then(clean_text(_, max_title_length))

  let title =
    find_meta_content(meta_tags, ["og:title", "twitter:title"])
    |> option.then(clean_text(_, max_title_length))
    |> option.or(html_title)

  let description =
    find_meta_content(meta_tags, [
      "og:description",
      "twitter:description",
      "description",
    ])
    |> option.then(clean_text(_, max_description_length))

  let site_name =
    find_meta_content(meta_tags, ["og:site_name", "application-name"])
    |> option.then(clean_text(_, 100))

  let image_url =
    find_meta_content(meta_tags, [
      "og:image",
      "twitter:image",
      "twitter:image:src",
    ])
    |> option.then(resolve_http_url(url, _))

  let favicon_url =
    find_favicon_href(link_tags)
    |> option.then(resolve_http_url(url, _))
    |> option.or(default_favicon_url(url))

  shared.LinkPreview(
    url:,
    domain:,
    site_name:,
    title:,
    description:,
    image_url:,
    favicon_url:,
  )
}

pub fn preview_link(ctx: context.Context, req: wisp.Request) -> wisp.Response {
  use body <- wisp.require_json(req)

  let url_decoder = {
    use url <- decode.field("url", decode.string)
    decode.success(url)
  }

  case decode.run(body, url_decoder) {
    Error(err) -> helper.handle_decode_error(err)
    Ok(raw_url) ->
      case normalize_url(raw_url) {
        Error(_) -> helper.error_response("invalid url", 400)
        Ok(normalized) ->
          case request.is_safe_public_url(normalized) {
            False -> helper.error_response("url is not allowed", 400)
            True ->
              case get_or_fetch_preview(ctx, normalized) {
                Ok(preview) ->
                  helper.json_response(
                    ["preview"],
                    [shared.link_preview_to_json(preview)],
                    200,
                  )
                Error(err) -> handle_error(req, err)
              }
          }
      }
  }
}

fn domain_fallback_preview(url: String) -> shared.LinkPreview {
  shared.LinkPreview(
    url:,
    domain: extract_domain(url),
    site_name: None,
    title: None,
    description: None,
    image_url: None,
    favicon_url: default_favicon_url(url),
  )
}

fn is_youtube_url(url: String) -> Bool {
  let domain = extract_domain(url)
  domain == "youtube.com" || domain == "youtu.be" || domain == "m.youtube.com"
}

fn fetch_youtube_oembed(url: String) -> Option(shared.LinkPreview) {
  let oembed_url =
    "https://www.youtube.com/oembed?format=json&url=" <> uri.percent_encode(url)

  let decoder = {
    use title <- decode.field("title", decode.string)
    use thumbnail_url <- decode.field("thumbnail_url", decode.string)
    decode.success(#(title, thumbnail_url))
  }

  case request.fetch_safe_json(oembed_url) {
    Ok(body) ->
      case json.parse(body, decoder) {
        Ok(#(title, thumbnail_url)) ->
          Some(shared.LinkPreview(
            url:,
            domain: extract_domain(url),
            site_name: Some("YouTube"),
            title: clean_text(title, max_title_length),
            description: None,
            image_url: resolve_http_url(url, thumbnail_url),
            favicon_url: Some("https://www.youtube.com/favicon.ico"),
          ))
        Error(_) -> None
      }
    Error(_) -> None
  }
}

fn find_meta_content(
  meta_tags: List(List(#(String, String))),
  keys: List(String),
) -> Option(String) {
  list.find_map(keys, fn(target_key) {
    list.find_map(meta_tags, fn(attrs) {
      let key_matches =
        list.any(attrs, fn(attr) {
          let attr_name = string.lowercase(attr.0)
          let attr_val = string.lowercase(string.trim(attr.1))
          { attr_name == "property" || attr_name == "name" }
          && attr_val == target_key
        })

      case key_matches {
        False -> Error(Nil)
        True ->
          list.find_map(attrs, fn(attr) {
            case string.lowercase(attr.0) {
              "content" -> {
                let val = string.trim(attr.1)
                case val {
                  "" -> Error(Nil)
                  _ -> Ok(val)
                }
              }
              _ -> Error(Nil)
            }
          })
      }
    })
  })
  |> option.from_result()
}

fn find_favicon_href(
  link_tags: List(List(#(String, String))),
) -> Option(String) {
  let rel_priorities = ["icon", "shortcut icon", "apple-touch-icon"]

  list.find_map(rel_priorities, fn(target_rel) {
    list.find_map(link_tags, fn(attrs) {
      let rel_matches =
        list.any(attrs, fn(attr) {
          string.lowercase(attr.0) == "rel"
          && string.lowercase(string.trim(attr.1)) == target_rel
        })

      case rel_matches {
        False -> Error(Nil)
        True ->
          list.find_map(attrs, fn(attr) {
            case string.lowercase(attr.0) {
              "href" -> {
                let val = string.trim(attr.1)
                case val {
                  "" -> Error(Nil)
                  _ -> Ok(val)
                }
              }
              _ -> Error(Nil)
            }
          })
      }
    })
  })
  |> option.from_result()
}

fn resolve_http_url(base_url: String, candidate: String) -> Option(String) {
  let trimmed = string.trim(candidate)
  case trimmed {
    "" -> None
    _ -> {
      use base_uri <- option.then(uri.parse(base_url) |> option.from_result())
      use rel_uri <- option.then(uri.parse(trimmed) |> option.from_result())
      let allowed_scheme = case rel_uri.scheme {
        None -> True
        Some(s) -> {
          let lowered = string.lowercase(s)
          lowered == "http" || lowered == "https"
        }
      }
      case allowed_scheme {
        False -> None
        True -> {
          use merged <- option.then(
            uri.merge(base_uri, rel_uri) |> option.from_result(),
          )
          case merged.scheme {
            Some("http") | Some("https") -> Some(uri.to_string(merged))
            _ -> None
          }
        }
      }
    }
  }
}

fn default_favicon_url(url: String) -> Option(String) {
  use parsed <- option.then(uri.parse(url) |> option.from_result())
  use scheme <- option.then(parsed.scheme)
  use host <- option.then(parsed.host)
  Some(scheme <> "://" <> host <> "/favicon.ico")
}

fn clean_text(raw: String, max_len: Int) -> Option(String) {
  let trimmed = string.trim(raw)
  case trimmed {
    "" -> None
    _ ->
      case string.length(trimmed) > max_len {
        True -> Some(string.slice(trimmed, 0, max_len - 1) <> "…")
        False -> Some(trimmed)
      }
  }
}

pub fn handle_error(
  req: wisp.Request,
  err: LinkMetadataError,
) -> wisp.Response {
  case err {
    CreateError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      helper.internal_server_error()
    }
    LookupError(err) -> {
      helper.format_log(req, helper.pog_error_to_string(err))
      helper.internal_server_error()
    }
    InvalidUrl -> {
      helper.format_log(req, "invalid url")
      helper.error_response("invalid url", 400)
    }
    NotFound -> {
      helper.format_log(req, "link metadata not found")
      wisp.not_found()
    }
  }
}
