//// This module contains the code to run the sql queries defined in
//// `./src/server/link_metadata/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import gleam/option.{type Option}
import pog

/// A row you get from running the `get_link_metadata_by_url` query
/// defined in `./src/server/link_metadata/sql/get_link_metadata_by_url.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetLinkMetadataByUrlRow {
  GetLinkMetadataByUrlRow(
    url: String,
    domain: String,
    site_name: Option(String),
    title: Option(String),
    description: Option(String),
    image_url: Option(String),
    favicon_url: Option(String),
    created_at: Int,
    updated_at: Int,
  )
}

/// Runs the `get_link_metadata_by_url` query
/// defined in `./src/server/link_metadata/sql/get_link_metadata_by_url.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_link_metadata_by_url(
  db: pog.Connection,
  arg_1: String,
) -> Result(pog.Returned(GetLinkMetadataByUrlRow), pog.QueryError) {
  let decoder = {
    use url <- decode.field(0, decode.string)
    use domain <- decode.field(1, decode.string)
    use site_name <- decode.field(2, decode.optional(decode.string))
    use title <- decode.field(3, decode.optional(decode.string))
    use description <- decode.field(4, decode.optional(decode.string))
    use image_url <- decode.field(5, decode.optional(decode.string))
    use favicon_url <- decode.field(6, decode.optional(decode.string))
    use created_at <- decode.field(7, decode.int)
    use updated_at <- decode.field(8, decode.int)
    decode.success(GetLinkMetadataByUrlRow(
      url:,
      domain:,
      site_name:,
      title:,
      description:,
      image_url:,
      favicon_url:,
      created_at:,
      updated_at:,
    ))
  }

  "SELECT
    url,
    domain,
    site_name,
    title,
    description,
    image_url,
    favicon_url,
    created_at,
    updated_at
FROM link_metadatas
WHERE url = $1;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `upsert_link_metadata` query
/// defined in `./src/server/link_metadata/sql/upsert_link_metadata.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn upsert_link_metadata(
  db: pog.Connection,
  arg_1: String,
  arg_2: String,
  arg_3: String,
  arg_4: String,
  arg_5: String,
  arg_6: String,
  arg_7: String,
  arg_8: Int,
  arg_9: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "INSERT INTO link_metadatas (
    url,
    domain,
    site_name,
    title,
    description,
    image_url,
    favicon_url,
    created_at,
    updated_at
)
VALUES (
    $1,
    $2,
    NULLIF($3, ''),
    NULLIF($4, ''),
    NULLIF($5, ''),
    NULLIF($6, ''),
    NULLIF($7, ''),
    $8,
    $9
)
ON CONFLICT (url) DO UPDATE SET
    domain = EXCLUDED.domain,
    site_name = EXCLUDED.site_name,
    title = EXCLUDED.title,
    description = EXCLUDED.description,
    image_url = EXCLUDED.image_url,
    favicon_url = EXCLUDED.favicon_url,
    updated_at = EXCLUDED.updated_at;
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.text(arg_3))
  |> pog.parameter(pog.text(arg_4))
  |> pog.parameter(pog.text(arg_5))
  |> pog.parameter(pog.text(arg_6))
  |> pog.parameter(pog.text(arg_7))
  |> pog.parameter(pog.int(arg_8))
  |> pog.parameter(pog.int(arg_9))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
