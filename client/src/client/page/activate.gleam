import client/style
import gleam/http/response
import gleam/json
import gleam/option
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import rsvp

pub type Message {
  UserClickedActivateButton(token: String)
  ServerActivatedUser(Result(response.Response(String), rsvp.Error(String)))
}

pub type Model {
  Model(token: option.Option(String))
}

pub fn activate_user(token: String) {
  let url = "/v1/activate?token=" <> token
  let handler = rsvp.expect_ok_response(ServerActivatedUser)

  rsvp.post(url, json.null(), handler)
}

pub fn view(model: Model) {
  case model.token {
    option.Some(token) ->
      html.div([attribute.class("mx-auto max-w-2xl")], [
        html.button(
          [
            event.on_click(UserClickedActivateButton(token)),
            style.dripple_button(),
          ],
          [
            html.text("Activate Account"),
          ],
        ),
      ])
    option.None -> element.none()
  }
}
