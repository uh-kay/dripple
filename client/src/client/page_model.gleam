import client/component
import client/page/activate
import client/page/bookmarks
import client/page/create_post
import client/page/follow
import client/page/home
import client/page/login
import client/page/profile
import client/page/register
import client/page/report
import client/page/user
import client/route
import gleam/option.{None}
import shared

pub type PageModel {
  Home(home.Model)
  Login(login.Model)
  Register(register.Model)
  Logout
  CreatePost(create_post.Model)
  NotFound
  User(user.Model)
  Activate(activate.Model)
  Following(follow.Model)
  Profile(profile.Model)
  Bookmarks(bookmarks.Model)
  Report(report.Model)
  Messages
  Settings
}

pub fn init(route: route.Route) -> PageModel {
  case route {
    route.Home ->
      Home(home.Model(
        posts: [],
        auth_user: None,
        pagination: shared.pagination_from_total(
          1,
          shared.default_page_size,
          0,
        ),
        loading: False,
        post_action: component.PostActionModel(
          reposted_posts: [],
          shared_posts: [],
          reported_users: [],
          deleting_posts: [],
          bookmarked_posts: [],
          pending_bookmarks: [],
        ),
      ))
    route.CreatePost -> CreatePost(create_post.init())
    route.Login -> Login(login.Model(form: login.login_form(), error: None))
    route.Register ->
      Register(register.FormPage(form: register.register_form()))
    route.User(_) ->
      User(user.Model(
        None,
        current_user: None,
        post_action: component.PostActionModel(
          reposted_posts: [],
          shared_posts: [],
          reported_users: [],
          deleting_posts: [],
          bookmarked_posts: [],
          pending_bookmarks: [],
        ),
        loading: False,
      ))
    route.Logout -> Logout
    route.NotFound -> NotFound
    route.Activate(_) -> Activate(activate.Model(token: None))
    route.Following ->
      Following(follow.Model(
        usernames: [],
        search: component.empty_user_search(),
      ))
    route.Profile ->
      Profile(profile.Model(
        profile: None,
        post_action: component.PostActionModel(
          reposted_posts: [],
          shared_posts: [],
          reported_users: [],
          deleting_posts: [],
          bookmarked_posts: [],
          pending_bookmarks: [],
        ),
        current_user: None,
        loading: False,
        editing_bio: False,
        bio_draft: "",
        saving_bio: False,
        bio_error: None,
      ))
    route.Bookmarks ->
      Bookmarks(bookmarks.Model(
        auth_user: None,
        bookmarks: [],
        pagination: shared.pagination_from_total(
          1,
          shared.default_page_size,
          0,
        ),
        loading: False,
        post_action: component.PostActionModel(
          reposted_posts: [],
          shared_posts: [],
          reported_users: [],
          deleting_posts: [],
          bookmarked_posts: [],
          pending_bookmarks: [],
        ),
      ))
    route.Report -> Report(report.Model(current_user: None, reports: []))
    route.Messages(_) -> Messages
    route.Settings -> Settings
  }
}
