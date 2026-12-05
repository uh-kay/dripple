import gleam/int
import gleam/list
import gleam/option
import gleam/uri
import plinth/browser/location
import plinth/browser/window

pub type Route {
  Home
  CreatePost
  Login
  Register
  Logout
  NotFound
  User(username: String)
  Activate(token: option.Option(String))
  Following
  Profile
  Bookmarks
  Report
  Messages(conversation_id: option.Option(Int))
  Settings
}

pub fn get_route() -> Route {
  let uri = case
    window.self() |> window.location() |> location.href() |> uri.parse()
  {
    Ok(uri) -> uri
    Error(_) -> uri.empty
  }

  let token = case
    uri.parse_query(case uri.query {
      option.Some(query_string) -> query_string
      option.None -> ""
    })
  {
    Ok(queries) ->
      case list.find(queries, fn(query) { query.0 == "token" }) {
        Ok(query) -> option.Some(query.1)
        Error(_) -> option.None
      }
    Error(_) -> option.None
  }

  case uri.path |> uri.path_segments {
    [] -> Home
    ["profile"] -> Profile
    ["posts", "create"] -> CreatePost
    ["login"] -> Login
    ["register"] -> Register
    ["users", username] -> User(username)
    ["activate"] -> Activate(token)
    ["following"] -> Following
    ["bookmarks"] -> Bookmarks
    ["reports"] -> Report
    ["messages"] -> Messages(option.None)
    ["messages", id] -> Messages(int.parse(id) |> option.from_result)
    ["settings"] -> Settings

    _ -> NotFound
  }
}

pub fn get_page() -> Int {
  let uri = case
    window.self() |> window.location() |> location.href() |> uri.parse()
  {
    Ok(uri) -> uri
    Error(_) -> uri.empty
  }

  case
    uri.parse_query(case uri.query {
      option.Some(query_string) -> query_string
      option.None -> ""
    })
  {
    Ok(queries) ->
      case list.find(queries, fn(query) { query.0 == "page" }) {
        Ok(#(_, value)) ->
          case int.parse(value) {
            Ok(page) if page >= 1 -> page
            _ -> 1
          }
        Error(_) -> 1
      }
    Error(_) -> 1
  }
}
