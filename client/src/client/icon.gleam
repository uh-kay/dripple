import gleam/list
import lustre/attribute.{attribute}
import lustre/element/html
import lustre/element/svg

pub fn users() {
  html.svg(
    [
      attribute.attribute("stroke-linejoin", "round"),
      attribute.attribute("stroke-linecap", "round"),
      attribute.attribute("stroke-width", "2"),
      attribute.attribute("stroke", "currentColor"),
      attribute.attribute("fill", "none"),
      attribute.attribute("viewBox", "0 0 24 24"),
      attribute.attribute("height", "24"),
      attribute.attribute("width", "24"),
      attribute.attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([
        attribute.attribute("d", "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"),
      ]),
      svg.path([attribute.attribute("d", "M16 3.128a4 4 0 0 1 0 7.744")]),
      svg.path([attribute.attribute("d", "M22 21v-2a4 4 0 0 0-3-3.87")]),
      svg.circle([
        attribute.attribute("r", "4"),
        attribute.attribute("cy", "7"),
        attribute.attribute("cx", "9"),
      ]),
    ],
  )
}

pub fn plus() {
  svg.svg(
    [
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "20"),
      attribute("width", "20"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([attribute("d", "M5 12h14")]),
      svg.path([attribute("d", "M12 5v14")]),
    ],
  )
}

pub fn files() {
  svg.svg(
    [
      attribute.class("lucide lucide-files-icon lucide-files"),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "20"),
      attribute("width", "20"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([
        attribute(
          "d",
          "M15 2h-4a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V8",
        ),
      ]),
      svg.path([
        attribute(
          "d",
          "M16.706 2.706A2.4 2.4 0 0 0 15 2v5a1 1 0 0 0 1 1h5a2.4 2.4 0 0 0-.706-1.706z",
        ),
      ]),
      svg.path([
        attribute(
          "d",
          "M5 7a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h8a2 2 0 0 0 1.732-1",
        ),
      ]),
    ],
  )
}

pub fn user() {
  svg.svg(
    [
      attribute.class("lucide lucide-user-icon lucide-user"),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([attribute("d", "M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2")]),
      svg.circle([
        attribute("r", "4"),
        attribute("cy", "7"),
        attribute("cx", "12"),
      ]),
    ],
  )
}

pub fn square_user_round() {
  svg.svg(
    [
      attribute.class(
        "lucide lucide-square-user-round-icon lucide-square-user-round",
      ),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([attribute("d", "M18 21a6 6 0 0 0-12 0")]),
      svg.circle([
        attribute("r", "4"),
        attribute("cy", "11"),
        attribute("cx", "12"),
      ]),
      svg.rect([
        attribute("rx", "2"),
        attribute("y", "3"),
        attribute("x", "3"),
        attribute("height", "18"),
        attribute("width", "18"),
      ]),
    ],
  )
}

pub fn repeat(class: attribute.Attribute(a)) {
  svg.svg(
    [
      attribute.class("lucide lucide-repeat2-icon lucide-repeat-2"),
      class,
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([attribute("d", "m2 9 3-3 3 3")]),
      svg.path([attribute("d", "M13 18H7a2 2 0 0 1-2-2V6")]),
      svg.path([attribute("d", "m22 15-3 3-3-3")]),
      svg.path([attribute("d", "M11 6h6a2 2 0 0 1 2 2v10")]),
    ],
  )
}

pub fn share(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-share-icon lucide-share"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "M12 2v13")]),
      svg.path([attribute("d", "m16 6-4-4-4 4")]),
      svg.path([attribute("d", "M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8")]),
    ],
  )
}

pub fn circle_check(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class(
          "lucide lucide-circle-check-big-icon lucide-circle-check-big",
        ),

        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "24"),
        attribute("width", "24"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "M21.801 10A10 10 0 1 1 17 3.335")]),
      svg.path([attribute("d", "m9 11 3 3L22 4")]),
    ],
  )
}

pub fn flag(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-flag-icon lucide-flag"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([
        attribute(
          "d",
          "M4 22V4a1 1 0 0 1 .4-.8A6 6 0 0 1 8 2c3 0 5 2 7.333 2q2 0 3.067-.8A1 1 0 0 1 20 4v10a1 1 0 0 1-.4.8A6 6 0 0 1 16 16c-3 0-5-2-8-2a6 6 0 0 0-4 1.528",
        ),
      ]),
    ],
  )
}

pub fn trash_2(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-trash2-icon lucide-trash-2"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "M10 11v6")]),
      svg.path([attribute("d", "M14 11v6")]),
      svg.path([attribute("d", "M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6")]),
      svg.path([attribute("d", "M3 6h18")]),
      svg.path([attribute("d", "M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2")]),
    ],
  )
}

pub fn loader_circle(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-loader-circle-icon lucide-loader-circle"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "M21 12a9 9 0 1 1-6.219-8.56")]),
    ],
  )
}

pub fn search(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-search-icon lucide-search"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "18"),
        attribute("width", "18"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "m21 21-4.34-4.34")]),
      svg.circle([
        attribute("cx", "11"),
        attribute("cy", "11"),
        attribute("r", "8"),
      ]),
    ],
  )
}

pub fn x(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-x-icon lucide-x"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "16"),
        attribute("width", "16"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "M18 6 6 18")]),
      svg.path([attribute("d", "m6 6 12 12")]),
    ],
  )
}

pub fn message_circle(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class(
          "lucide lucide-message-circle-icon lucide-message-circle",
        ),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([
        attribute(
          "d",
          "M7.9 20A9 9 0 1 0 4 16.1L2 22Z",
        ),
      ]),
    ],
  )
}

pub fn send(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-send-icon lucide-send"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "18"),
        attribute("width", "18"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([
        attribute(
          "d",
          "M14.536 21.686a.5.5 0 0 0 .937-.024l6.5-19a.496.496 0 0 0-.635-.635l-19 6.5a.5.5 0 0 0-.024.937l7.93 3.18a2 2 0 0 1 1.112 1.11z",
        ),
      ]),
      svg.path([attribute("d", "m21.854 2.147-10.94 10.939")]),
    ],
  )
}

pub fn mail() {
  svg.svg(
    [
      attribute.class("lucide lucide-mail-icon lucide-mail"),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.rect([
        attribute("width", "20"),
        attribute("height", "16"),
        attribute("x", "2"),
        attribute("y", "4"),
        attribute("rx", "2"),
      ]),
      svg.path([attribute("d", "m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7")]),
    ],
  )
}

pub fn bookmark_nav() {
  svg.svg(
    [
      attribute.class("lucide lucide-bookmark-icon lucide-bookmark"),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([attribute("d", "m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z")]),
    ],
  )
}

pub fn bookmark(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-bookmark-icon lucide-bookmark"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "none"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z")]),
    ],
  )
}

pub fn bookmark_filled(attrs: List(attribute.Attribute(a))) {
  svg.svg(
    list.append(
      [
        attribute.class("lucide lucide-bookmark-icon lucide-bookmark"),
        attribute("stroke-linejoin", "round"),
        attribute("stroke-linecap", "round"),
        attribute("stroke-width", "2"),
        attribute("stroke", "currentColor"),
        attribute("fill", "currentColor"),
        attribute("viewBox", "0 0 24 24"),
        attribute("height", "20"),
        attribute("width", "20"),
        attribute("xmlns", "http://www.w3.org/2000/svg"),
      ],
      attrs,
    ),
    [
      svg.path([attribute("d", "m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z")]),
    ],
  )
}

pub fn settings() {
  svg.svg(
    [
      attribute.class("lucide lucide-settings-icon lucide-settings"),
      attribute("stroke-linejoin", "round"),
      attribute("stroke-linecap", "round"),
      attribute("stroke-width", "2"),
      attribute("stroke", "currentColor"),
      attribute("fill", "none"),
      attribute("viewBox", "0 0 24 24"),
      attribute("height", "24"),
      attribute("width", "24"),
      attribute("xmlns", "http://www.w3.org/2000/svg"),
    ],
    [
      svg.path([
        attribute(
          "d",
          "M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z",
        ),
      ]),
      svg.circle([
        attribute("cx", "12"),
        attribute("cy", "12"),
        attribute("r", "3"),
      ]),
    ],
  )
}
