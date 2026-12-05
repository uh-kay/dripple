import gleam/erlang/process
import gleam/option
import pog
import server/dm/hub
import shared

pub type Context {
  Context(
    db: pog.Connection,
    user: option.Option(shared.AuthUser),
    post: option.Option(shared.Post),
    upload_dir: String,
    dm_hub: process.Subject(hub.Message),
  )
}
