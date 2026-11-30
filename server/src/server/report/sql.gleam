//// This module contains the code to run the sql queries defined in
//// `./src/server/report/sql`.
//// > 🐿️ This module was generated automatically using v4.7.0 of
//// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
////

import gleam/dynamic/decode
import pog

/// Runs the `create_report` query
/// defined in `./src/server/report/sql/create_report.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn create_report(
  db: pog.Connection,
  arg_1: String,
  arg_2: String,
  arg_3: String,
  arg_4: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "insert into reports
    (reporter, reportee, reason, created_at)
values ($1, $2, $3, $4)
"
  |> pog.query
  |> pog.parameter(pog.text(arg_1))
  |> pog.parameter(pog.text(arg_2))
  |> pog.parameter(pog.text(arg_3))
  |> pog.parameter(pog.int(arg_4))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `dismiss_report` query
/// defined in `./src/server/report/sql/dismiss_report.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn dismiss_report(
  db: pog.Connection,
  reporter: String,
  arg_2: String,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "update reports set status = 'dismissed'
where reporter = $1 and reportee = $2;
"
  |> pog.query
  |> pog.parameter(pog.text(reporter))
  |> pog.parameter(pog.text(arg_2))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_pending_reports` query
/// defined in `./src/server/report/sql/get_pending_reports.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetPendingReportsRow {
  GetPendingReportsRow(
    id: Int,
    reporter: String,
    reportee: String,
    reason: String,
    status: String,
    created_at: Int,
  )
}

/// Runs the `get_pending_reports` query
/// defined in `./src/server/report/sql/get_pending_reports.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_pending_reports(
  db: pog.Connection,
) -> Result(pog.Returned(GetPendingReportsRow), pog.QueryError) {
  let decoder = {
    use id <- decode.field(0, decode.int)
    use reporter <- decode.field(1, decode.string)
    use reportee <- decode.field(2, decode.string)
    use reason <- decode.field(3, decode.string)
    use status <- decode.field(4, decode.string)
    use created_at <- decode.field(5, decode.int)
    decode.success(GetPendingReportsRow(
      id:,
      reporter:,
      reportee:,
      reason:,
      status:,
      created_at:,
    ))
  }

  "select
    id, reporter, reportee, reason, status, created_at
from reports
where status = 'pending'
"
  |> pog.query
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// A row you get from running the `get_reported_users` query
/// defined in `./src/server/report/sql/get_reported_users.sql`.
///
/// > 🐿️ This type definition was generated automatically using v4.7.0 of the
/// > [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub type GetReportedUsersRow {
  GetReportedUsersRow(reportee: String)
}

/// Runs the `get_reported_users` query
/// defined in `./src/server/report/sql/get_reported_users.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn get_reported_users(
  db: pog.Connection,
  reporter: String,
) -> Result(pog.Returned(GetReportedUsersRow), pog.QueryError) {
  let decoder = {
    use reportee <- decode.field(0, decode.string)
    decode.success(GetReportedUsersRow(reportee:))
  }

  "select reportee from reports
where reporter = $1 and status = 'pending';
"
  |> pog.query
  |> pog.parameter(pog.text(reporter))
  |> pog.returning(decoder)
  |> pog.execute(db)
}

/// Runs the `update_report_status` query
/// defined in `./src/server/report/sql/update_report_status.sql`.
///
/// > 🐿️ This function was generated automatically using v4.7.0 of
/// > the [squirrel package](https://github.com/giacomocavalieri/squirrel).
///
pub fn update_report_status(
  db: pog.Connection,
  status: String,
  id: Int,
) -> Result(pog.Returned(Nil), pog.QueryError) {
  let decoder = decode.map(decode.dynamic, fn(_) { Nil })

  "update reports
set status = $1
where id = $2
"
  |> pog.query
  |> pog.parameter(pog.text(status))
  |> pog.parameter(pog.int(id))
  |> pog.returning(decoder)
  |> pog.execute(db)
}
