import envoy
import gleam/erlang/process
import gleam/http
import gleam/http/request
import gleam/int
import gleam/option.{None}
import gleam/otp/static_supervisor.{OneForOne}
import gleam/result
import gleam/time/calendar
import gleam/time/timestamp
import logging
import mist.{type Builder}
import pog
import server/context.{type Context}
import server/dm/hub
import server/dm/ws as dm_ws
import server/router
import simplifile
import wisp
import wisp/wisp_mist

pub fn main() -> Nil {
  wisp.configure_logger()

  let upload_dir = result.unwrap(envoy.get("UPLOAD_DIR"), "uploads")
  let assert Ok(_) = simplifile.create_directory_all(upload_dir)

  let pog_config = pog_config()
  let dm_hub_name = process.new_name("dm_hub")
  let ctx =
    context.Context(
      pog.named_connection(pog_config.pool_name),
      None,
      None,
      upload_dir,
      process.named_subject(dm_hub_name),
    )
  let assert Ok(priv_directory) = wisp.priv_directory("server")
  let db_spec = pog_config |> pog.supervised
  let dm_hub_spec = hub.supervised(dm_hub_name)
  let server_spec = mist_config(ctx, priv_directory) |> mist.supervised

  let assert Ok(_) =
    static_supervisor.new(OneForOne)
    |> static_supervisor.add(db_spec)
    |> static_supervisor.add(dm_hub_spec)
    |> static_supervisor.add(server_spec)
    |> static_supervisor.start()

  logging.log(
    logging.Info,
    timestamp.to_rfc3339(timestamp.system_time(), calendar.local_offset())
      <> " server started",
  )

  process.sleep_forever()
}

fn mist_config(
  ctx: Context,
  priv_directory: String,
) -> Builder(mist.Connection, mist.ResponseData) {
  let secret_key_base =
    result.unwrap(envoy.get("SECRET_KEY_BASE"), "changethis")
  let static_directory = priv_directory <> "/static"
  let port_str = result.unwrap(envoy.get("PORT"), "8000")
  let assert Ok(port) = int.parse(port_str)

  let wisp_handler =
    router.handle_request(ctx, static_directory, _)
    |> wisp_mist.handler(secret_key_base)

  fn(req: request.Request(mist.Connection)) {
    case req.method, request.path_segments(req) {
      http.Get, ["v1", "ws"] ->
        dm_ws.handle_websocket(ctx, secret_key_base, req)
      _, _ -> wisp_handler(req)
    }
  }
  |> mist.new
  |> mist.port(port)
  |> mist.bind("0.0.0.0")
}

fn pog_config() -> pog.Config {
  let db_pool_name = process.new_name("db_pool")
  let assert Ok(database_url) = envoy.get("DATABASE_URL")
  let assert Ok(pog_config) = pog.url_config(db_pool_name, database_url)
  pog_config |> pog.pool_size(10)
}
