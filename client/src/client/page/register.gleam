import client/style
import formal/form.{type Form}
import glaze/basecoat/input
import glaze/basecoat/label
import gleam/http/response.{type Response}
import gleam/json
import lustre/attribute
import lustre/element/html
import lustre/event
import rsvp
import shared

pub type RegisterForm {
  RegisterForm(username: String, email: String, password: String)
}

pub type Model {
  FormPage(form: Form(RegisterForm))
}

pub type Message {
  UserSubmittedRegisterForm(result: Result(RegisterForm, Form(RegisterForm)))
  ServerCreatedUser(Result(Response(String), rsvp.Error(String)))
}

pub fn register_form() {
  form.new({
    use username <- form.field("username", form.parse_string)
    use email <- form.field("email", form.parse_email)
    use password <- form.field("password", form.parse_string)

    form.success(RegisterForm(username, email, password))
  })
}

pub fn register(form: RegisterForm) {
  let url = "/v1/register"
  let handler = rsvp.expect_ok_response(ServerCreatedUser)
  let body =
    json.object([
      #("username", json.string(form.username)),
      #("email", json.string(form.email)),
      #("password", json.string(form.password)),
    ])
  rsvp.post(url, body, handler)
}

pub fn view(model: Model) {
  case model {
    FormPage(form:) -> register_view(form)
  }
}

fn register_view(form) {
  let input_class = style.dripple_input() <> " mb-3"
  let submitted = fn(fields) {
    form |> form.add_values(fields) |> form.run |> UserSubmittedRegisterForm
  }

  html.form(
    [
      event.on_submit(submitted),
      attribute.method("post"),
      attribute.class("max-w-sm mx-auto"),
    ],
    [
      html.h1([attribute.class("text-xl font-bold my-4 text-dripple-text")], [
        html.text("Create a New Account"),
      ]),
      label.label([attribute.class("block mb-1 text-sm text-dripple-text")], [
        html.text("Username"),
      ]),
      input.input([
        attribute.class(input_class),
        attribute.name("username"),
        attribute.value(form.field_value(form, "username")),
        attribute.minlength(shared.username_min_length),
        attribute.maxlength(shared.username_max_length),
        attribute.required(True),
      ]),
      label.label([attribute.class("block mb-1 text-sm text-dripple-text")], [
        html.text("Email"),
      ]),
      input.email([
        attribute.class(input_class),
        attribute.name("email"),
        attribute.value(form.field_value(form, "email")),
        attribute.maxlength(shared.email_max_length),
        attribute.required(True),
      ]),
      label.label([attribute.class("block mb-1 text-sm text-dripple-text")], [
        html.text("Password"),
      ]),
      input.password([
        attribute.class(input_class),
        attribute.name("password"),
        attribute.value(form.field_value(form, "password")),
        attribute.minlength(shared.password_min_length),
        attribute.maxlength(shared.password_max_length),
        attribute.required(True),
      ]),
      html.button([attribute.type_("submit"), style.dripple_button()], [
        html.text("Create Account"),
      ]),
    ],
  )
}
