import gleam/option
import pog
import shared

pub type Context {
  Context(
    db: pog.Connection,
    user: option.Option(shared.AuthUser),
    post: option.Option(shared.Post),
    upload_dir: String,
  )
}
