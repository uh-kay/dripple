import client/api
import client/component
import client/style
import formal/form
import glaze/basecoat/button
import gleam/option
import lustre/attribute
import lustre/element
import lustre/element/html
import lustre/event
import rsvp
import shared

pub type LoginData {
  LoginData(email: String, password: String)
}

pub type Model {
  Model(form: form.Form(LoginData), error: option.Option(String))
}

pub type Message {
  UserSubmittedLoginForm(result: Result(LoginData, form.Form(LoginData)))
  ServerReturnedLoginInfo(Result(api.Login, rsvp.Error(String)))
}

pub fn login_form() {
  form.new({
    use email <- form.field(
      "email",
      form.parse_email
        |> form.check_not_empty
        |> form.check_string_length_less_than(shared.email_max_length),
    )
    use password <- form.field(
      "password",
      form.parse_string
        |> form.check_not_empty
        |> form.check_string_length_more_than(shared.password_min_length)
        |> form.check_string_length_less_than(shared.password_max_length),
    )
    form.success(LoginData(email:, password:))
  })
}

pub fn view(model: Model) {
  case model {
    Model(form:, error:) -> form_view(form, error)
  }
}

fn form_view(form: form.Form(LoginData), err: option.Option(String)) {
  let handle_submit = fn(values) {
    form |> form.add_values(values) |> form.run |> UserSubmittedLoginForm
  }

  html.div([attribute.class("max-w-sm mx-auto")], [
    html.h1([attribute.class("pt-8 font-bold text-xl text-dripple-text")], [
      html.text("Login"),
    ]),
    html.form([attribute.class("my-4"), event.on_submit(handle_submit)], [
      html.div([], []),
      component.field_input(form, "email", "email", "Email", [
        attribute.required(True),
        attribute.maxlength(shared.email_max_length),
      ]),
      component.field_input(form, "password", "password", "Password", [
        attribute.required(True),
        attribute.maxlength(shared.password_max_length),
      ]),
      case err {
        option.Some(err) ->
          html.p([attribute.class("text-dripple-warning text-sm mb-2")], [
            html.text(err),
          ])
        option.None -> element.none()
      },
      button.submit([style.dripple_button()], [html.text("Login")]),
    ]),
  ])
}
