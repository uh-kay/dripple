import gleam/dict.{type Dict}
import gleam/erlang/process.{type Name, type Subject}
import gleam/list
import gleam/otp/actor
import gleam/otp/supervision

pub type OutboundMessage {
  TextFrame(String)
}

pub type Message {
  Register(user_id: Int, client: Subject(OutboundMessage))
  Unregister(user_id: Int, client: Subject(OutboundMessage))
  Deliver(user_id: Int, payload: String)
  Shutdown
}

type State =
  Dict(Int, List(Subject(OutboundMessage)))

pub fn supervised(
  name: Name(Message),
) -> supervision.ChildSpecification(Subject(Message)) {
  supervision.worker(fn() { start_named(name) })
}

pub fn start_named(
  name: Name(Message),
) -> Result(actor.Started(Subject(Message)), actor.StartError) {
  actor.new(dict.new())
  |> actor.named(name)
  |> actor.on_message(handle_message)
  |> actor.start
}

pub fn start() -> Result(actor.Started(Subject(Message)), actor.StartError) {
  actor.new(dict.new())
  |> actor.on_message(handle_message)
  |> actor.start
}

pub fn register(
  hub: Subject(Message),
  user_id: Int,
  client: Subject(OutboundMessage),
) -> Nil {
  process.send(hub, Register(user_id:, client:))
}

pub fn unregister(
  hub: Subject(Message),
  user_id: Int,
  client: Subject(OutboundMessage),
) -> Nil {
  process.send(hub, Unregister(user_id:, client:))
}

pub fn deliver(hub: Subject(Message), user_id: Int, payload: String) -> Nil {
  process.send(hub, Deliver(user_id:, payload:))
}

fn handle_message(state: State, message: Message) -> actor.Next(State, Message) {
  case message {
    Register(user_id:, client:) -> {
      let existing = case dict.get(state, user_id) {
        Ok(clients) -> clients
        Error(_) -> []
      }
      let next_clients = case list.contains(existing, client) {
        True -> existing
        False -> [client, ..existing]
      }
      actor.continue(dict.insert(state, user_id, next_clients))
    }

    Unregister(user_id:, client:) -> {
      let next_state = case dict.get(state, user_id) {
        Ok(clients) -> {
          let remaining = list.filter(clients, fn(c) { c != client })
          case remaining {
            [] -> dict.delete(state, user_id)
            _ -> dict.insert(state, user_id, remaining)
          }
        }
        Error(_) -> state
      }
      actor.continue(next_state)
    }

    Deliver(user_id:, payload:) -> {
      case dict.get(state, user_id) {
        Ok(clients) -> {
          list.each(clients, fn(client) {
            process.send(client, TextFrame(payload))
          })
        }
        Error(_) -> Nil
      }
      actor.continue(state)
    }

    Shutdown -> actor.stop()
  }
}
