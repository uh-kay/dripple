import gleam/erlang/process
import gleam/option.{None, Some}
import gleam/string
import server/dm/dm
import server/dm/hub
import shared

pub fn canonical_pair_test() {
  assert dm.canonical_pair(5, 2) == #(2, 5)
  assert dm.canonical_pair(2, 5) == #(2, 5)
}

pub fn validate_body_test() {
  assert dm.validate_body("   ") == Error(dm.EmptyMessageError)
  assert dm.validate_body("  hello world  ") == Ok("hello world")
  let too_long = string.repeat("a", shared.dm_body_max_length + 1)
  assert dm.validate_body(too_long) == Error(dm.MessageTooLongError)
}

pub fn can_send_dm_moderation_test() {
  let active_user =
    shared.AuthUser(
      id: 1,
      username: "alice",
      email: "alice@example.com",
      role_level: 1,
      mod_action: None,
      created_at: 1_700_000_000,
    )
  let muted_user = shared.AuthUser(..active_user, mod_action: Some(shared.Muted))
  let banned_user =
    shared.AuthUser(..active_user, mod_action: Some(shared.Banned))

  assert dm.can_send_dm(active_user) == True
  assert dm.can_send_dm(muted_user) == False
  assert dm.can_send_dm(banned_user) == False
}

pub fn hub_deliver_and_unregister_test() {
  let assert Ok(started) = hub.start()
  let dm_hub = started.data

  let client_a = process.new_subject()
  let client_b = process.new_subject()

  hub.register(dm_hub, 10, client_a)
  hub.register(dm_hub, 10, client_b)
  hub.deliver(dm_hub, 10, "hello")

  assert process.receive(client_a, 100) == Ok(hub.TextFrame("hello"))
  assert process.receive(client_b, 100) == Ok(hub.TextFrame("hello"))

  hub.unregister(dm_hub, 10, client_a)
  hub.deliver(dm_hub, 10, "second")

  assert process.receive(client_a, 50) == Error(Nil)
  assert process.receive(client_b, 100) == Ok(hub.TextFrame("second"))

  process.send(dm_hub, hub.Shutdown)
}
