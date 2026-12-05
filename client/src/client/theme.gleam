pub type Theme {
  Default
  Classic
}

pub fn all() -> List(Theme) {
  [Default, Classic]
}

pub fn to_string(theme: Theme) -> String {
  case theme {
    Default -> "default"
    Classic -> "classic"
  }
}

pub fn from_string(value: String) -> Theme {
  case value {
    "classic" -> Classic
    _ -> Default
  }
}

pub fn label(theme: Theme) -> String {
  case theme {
    Default -> "Default"
    Classic -> "Classic"
  }
}

pub fn description(theme: Theme) -> String {
  case theme {
    Default -> "Cool dark slate with emerald green accents."
    Classic -> "The original deep forest theme with warm coral and gold accents."
  }
}
