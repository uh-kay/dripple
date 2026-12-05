import { Ok, Error } from "./gleam.mjs";

export async function check_login() {
  return !!(await cookieStore.get("logged_in"));
}

export function extract_selected_file(event) {
  const file = event?.target?.files?.[0];
  if (!file) {
    return new Error(undefined);
  }
  const previewUrl = URL.createObjectURL(file);
  return new Ok([file, file.name || "", file.type || "", file.size || 0, previewUrl]);
}

export function revoke_object_url(url) {
  if (url) {
    URL.revokeObjectURL(url);
  }
}

export function clear_file_input(id) {
  const el = document.getElementById(id);
  if (el) {
    el.value = "";
  }
}

async function post_form_data(title, body, file) {
  const formData = new FormData();
  if (title) {
    formData.append("title", title);
  }
  formData.append("body", body);
  if (file) {
    formData.append("image", file);
  }

  try {
    const res = await fetch("/v1/posts", {
      method: "POST",
      body: formData,
      credentials: "same-origin",
    });

    if (res.ok) {
      return new Ok(undefined);
    }

    let message = "failed creating post";
    try {
      const data = await res.json();
      if (data && typeof data.error === "string") {
        message = data.error;
      }
    } catch (_) {
      // ignore non-JSON error body
    }
    return new Error(message);
  } catch (_) {
    return new Error("network error");
  }
}

export function submit_post_with_image(title, body, file) {
  return post_form_data(title, body, file);
}

export function submit_post_without_image(title, body) {
  return post_form_data(title, body, null);
}

export function update_page_query(page) {
  try {
    const url = new URL(window.location.href);
    if (page <= 1) {
      url.searchParams.delete("page");
    } else {
      url.searchParams.set("page", String(page));
    }
    window.history.replaceState(null, "", url.toString());
  } catch (_) {
    // ignore in non-browser environments
  }
}

export function scroll_to_top() {
  try {
    window.scrollTo({ top: 0, behavior: "smooth" });
  } catch (_) {
    // ignore in non-browser environments
  }
}

export function delay(ms, callback) {
  setTimeout(callback, ms);
}

const THEME_STORAGE_KEY = "dripple_theme";

function set_document_theme(theme) {
  try {
    if (theme === "classic") {
      document.documentElement.setAttribute("data-theme", "classic");
    } else {
      document.documentElement.removeAttribute("data-theme");
    }
  } catch (_) {
    // ignore in non-browser environments
  }
}

export function load_theme() {
  let theme = "default";
  try {
    const saved = window.localStorage.getItem(THEME_STORAGE_KEY);
    if (saved === "classic") {
      theme = "classic";
    }
  } catch (_) {
    // ignore storage errors
  }
  set_document_theme(theme);
  return theme;
}

export function apply_theme(theme) {
  const normalized = theme === "classic" ? "classic" : "default";
  try {
    window.localStorage.setItem(THEME_STORAGE_KEY, normalized);
  } catch (_) {
    // ignore storage errors
  }
  set_document_theme(normalized);
}
