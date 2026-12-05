import gleam/option.{None, Some}
import server/link_metadata/link_metadata
import server/request

pub fn opengraph_precedence_test() {
  let html =
    "<!doctype html>
    <html>
      <head>
        <title>Fallback Title</title>
        <meta name=\"description\" content=\"Fallback description\" />
        <meta name=\"twitter:title\" content=\"Twitter Title\" />
        <meta name=\"twitter:description\" content=\"Twitter description\" />
        <meta name=\"twitter:image\" content=\"https://cdn.example.com/tw.png\" />
        <meta property=\"og:title\" content=\"OG Title\" />
        <meta property=\"og:description\" content=\"OG description\" />
        <meta property=\"og:image\" content=\"/images/og.png\" />
        <meta property=\"og:site_name\" content=\"Example News\" />
        <link rel=\"icon\" href=\"/assets/favicon.svg\" />
      </head>
      <body></body>
    </html>"

  let preview =
    link_metadata.extract_preview_from_html(
      "https://www.example.com/articles/1",
      html,
    )

  assert preview.domain == "example.com"
  assert preview.site_name == Some("Example News")
  assert preview.title == Some("OG Title")
  assert preview.description == Some("OG description")
  assert preview.image_url == Some("https://www.example.com/images/og.png")
  assert preview.favicon_url
    == Some("https://www.example.com/assets/favicon.svg")
}

pub fn twitter_card_fallback_test() {
  let html =
    "<html>
      <head>
        <title>Plain Title</title>
        <meta name=\"twitter:title\" content=\"Twitter Only Title\" />
        <meta name=\"twitter:description\" content=\"Twitter Only Desc\" />
        <meta name=\"twitter:image\" content=\"https://img.example.org/card.jpg\" />
      </head>
    </html>"

  let preview =
    link_metadata.extract_preview_from_html("https://example.org/post", html)

  assert preview.domain == "example.org"
  assert preview.site_name == None
  assert preview.title == Some("Twitter Only Title")
  assert preview.description == Some("Twitter Only Desc")
  assert preview.image_url == Some("https://img.example.org/card.jpg")
  assert preview.favicon_url == Some("https://example.org/favicon.ico")
}

pub fn html_fallback_and_unsafe_image_scheme_test() {
  let html =
    "<html>
      <head>
        <title>  Simple Page  </title>
        <meta name=\"description\" content=\"  Simple summary  \" />
        <meta property=\"og:image\" content=\"javascript:alert(1)\" />
      </head>
    </html>"

  let preview =
    link_metadata.extract_preview_from_html("https://docs.gleam.run/tour", html)

  assert preview.domain == "docs.gleam.run"
  assert preview.title == Some("Simple Page")
  assert preview.description == Some("Simple summary")
  assert preview.image_url == None
  assert preview.favicon_url == Some("https://docs.gleam.run/favicon.ico")
}

pub fn empty_html_falls_back_gracefully_test() {
  let preview =
    link_metadata.extract_preview_from_html("https://minimal.dev/page", "")

  assert preview.domain == "minimal.dev"
  assert preview.title == None
  assert preview.description == None
  assert preview.image_url == None
}

pub fn normalize_url_test() {
  assert link_metadata.normalize_url("  HTTPS://Example.COM/Path#section ")
    == Ok("https://example.com/Path")
  assert link_metadata.normalize_url("javascript:alert(1)")
    == Error(link_metadata.InvalidUrl)
  assert link_metadata.normalize_url("file:///etc/passwd")
    == Error(link_metadata.InvalidUrl)
  assert link_metadata.normalize_url("not-a-url")
    == Error(link_metadata.InvalidUrl)
}

pub fn ssrf_url_validation_test() {
  assert request.is_safe_public_url("http://127.0.0.1/admin") == False
  assert request.is_safe_public_url("http://localhost:8000/v1/health") == False
  assert request.is_safe_public_url("http://169.254.169.254/latest/meta-data/")
    == False
  assert request.is_safe_public_url("http://10.0.0.1/") == False
  assert request.is_safe_public_url("http://192.168.1.10/") == False
  assert request.is_safe_public_url("http://172.16.0.5/") == False
  assert request.is_safe_public_url("https://1.1.1.1/") == False
  assert request.is_safe_public_url("http://[::1]:8000/") == False
  assert request.is_safe_public_url("https://[2606:4700:4700::1111]/") == False
  assert request.is_safe_public_url("file:///etc/passwd") == False
  assert request.is_safe_public_url("javascript:alert(1)") == False
  assert request.is_safe_public_url("https://example.com/article") == True
}
