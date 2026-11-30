import lustre/attribute

pub fn theme(el: String, theme: String) {
  case el {
    "button" -> "bg" <> theme <> "button"
    _ -> ""
  }
}

pub fn dripple_button() {
  attribute.class(
    "bg-dripple-accent border-2 border-dripple-link "
    <> "shadow-[4px_4px_0_var(--color-dripple-link)] transition-all duration-100 "
    <> "hover:bg-dripple-accent-hover hover:translate-x-1 hover:translate-y-1 "
    <> "hover:shadow-none px-4 py-2 rounded-md text-dripple-base font-semibold "
    <> "cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed "
    <> "disabled:hover:translate-x-0 disabled:hover:translate-y-0 mt-2",
  )
}

pub fn dripple_button_secondary() {
  attribute.class(
    "bg-dripple-surface border-2 border-dripple-border "
    <> "hover:border-dripple-accent hover:bg-dripple-surface-hover "
    <> "transition-colors duration-150 px-4 py-2 rounded-md "
    <> "text-dripple-text font-semibold cursor-pointer mt-2",
  )
}

pub fn dripple_input() -> String {
  "bg-dripple-surface border border-dripple-border rounded-md block w-full "
  <> "px-3 py-2 text-dripple-text placeholder:text-dripple-muted "
  <> "focus:outline-none focus:border-dripple-accent focus:ring-1 "
  <> "focus:ring-dripple-accent transition-colors"
}
