# Dripple

A full-stack web application built with [Gleam](https://gleam.run/), featuring a [Lustre](https://lustre.build/) frontend (`client`), a [Wisp](https://github.com/gleam-wisp/wisp) + [Mist](https://github.com/rawhat/mist) backend (`server`), and shared types (`shared`).

## Project Structure

- `client/` — Gleam (JavaScript target) frontend using Lustre
- `server/` — Gleam (Erlang/BEAM target) API server using Wisp, Mist, and PostgreSQL (`pog`)
- `shared/` — Shared Gleam modules used by both `client` and `server`
- `server/priv/static/` — Bundled frontend assets (`index.html`, `client.js`, `client.css`)

## Prerequisites

- [Docker](https://www.docker.com/) & Docker Compose (for local PostgreSQL)
- [Gleam](https://gleam.run/getting-started/installing/) & [Erlang/OTP](https://www.erlang.org/) (for running the backend and Gleam development)
- [Goose](https://github.com/pressly/goose) (for database migrations)
- [Just](https://github.com/casey/just) (optional, for running helper commands in `justfile`)
- [Watchexec](https://github.com/watchexec/watchexec) (optional, for auto-reloading the backend)

---

## Local Setup (Required for Both Modes)

### 1. Start PostgreSQL with Docker Compose

From the `server/` directory, start the PostgreSQL container:

```bash
cd server
docker compose up -d
```

This starts PostgreSQL 18 on `localhost:5432` with:
- **User:** `root`
- **Password:** `password`
- **Database:** `dripple`
- **Init script:** `server/init.sql` (enables the `citext` extension)

### 2. Configure Environment Variables

Copy the example environment file and update the database URLs to match `docker-compose.yml`:

```bash
cd server
cp .env.example .env
```

Edit `server/.env`:

```env
SECRET_KEY_BASE="test"
DATABASE_URL=postgres://root:password@localhost:5432/dripple
GOOSE_DRIVER=postgres
GOOSE_DBSTRING=postgres://root:password@localhost:5432/dripple
GOOSE_MIGRATION_DIR=./migrations
API_URL=http://localhost:8000/v1
MAILTRAP_API_URL=https://send.api.mailtrap.io/api/send
MAILTRAP_API_KEY=
ENV=dev
FRONTEND_URL=http://localhost:1234
```

> **Note:** When `ENV=dev`, registration emails are not sent externally; the activation link is returned directly in the response. Keep `MAILTRAP_API_URL` and `MAILTRAP_API_KEY` defined in `.env` even in development.

### 3. Run Database Migrations

With `just` (automatically loads `.env`):

```bash
cd server
just migrate-up
```

Or without `just`:

```bash
cd server
set -a && source .env && set +a
goose up
```

### 4. Start the Backend Server

With `just`:

```bash
cd server
just run
```

Or without `just`:

```bash
cd server
set -a && source .env && set +a
gleam run
```

The API server will listen on `http://localhost:8000` (API endpoints under `/v1`).

---

## Option 1: Running the Bundled JS, CSS, and HTML

The bundled frontend files are located in `server/priv/static/`:
- `index.html`
- `client.js`
- `client.css`

### Rebuilding the Bundle (Optional)

If you want to rebuild the bundled assets from the Gleam source:

```bash
cd client
just build
# or for a minified production build:
just build-minify
```

Without `just`:

```bash
cd client
gleam run -m lustre/dev build --outdir=../server/priv/static --minify
```

### Serving the Bundled Frontend

Make sure the PostgreSQL database and backend server (`http://localhost:8000`) are running (see **Local Setup** above).

Because `index.html` loads `/client.js` and `/client.css` from the root path and sends API requests to `/v1/...`, serve `server/priv/static` with a web server/reverse proxy that:
1. Serves static files from `server/priv/static`
2. Falls back to `index.html` for client-side routes (SPA routing)
3. Proxies `/v1/*` requests to `http://localhost:8000`

#### Example using Caddy

Create a `Caddyfile` (or run Caddy with this config) to serve the bundled app on `http://localhost:8080`:

```caddyfile
:8080 {
    handle /v1/* {
        reverse_proxy localhost:8000
    }

    handle {
        root * ./server/priv/static
        try_files {path} /index.html
        file_server
    }
}
```

Then run:

```bash
caddy run
```

Open `http://localhost:8080` in your browser. (If using port `8080`, update `FRONTEND_URL=http://localhost:8080` in `server/.env`.)

> **Quick static-only preview (UI only, no API proxy):** You can also serve `server/priv/static` directly with `python3 -m http.server -d server/priv/static 8080` or `npx serve -s server/priv/static`, though API requests to `/v1/*` require a proxy to `http://localhost:8000`.

---

## Option 2: Running for Development with Gleam

For active development with live reloading and automatic API proxying:

1. **Ensure PostgreSQL is running and migrations are applied** (see **Local Setup** steps 1–3).

2. **Terminal 1 — Start the backend server:**
   ```bash
   cd server
   just run
   # Or with auto-restart on file changes (requires watchexec):
   just watch
   ```

3. **Terminal 2 — Start the Lustre dev server:**
   ```bash
   cd client
   just dev
   # Or without just:
   gleam run -m lustre/dev start
   ```

4. Open `http://localhost:1234` in your browser.

`client/gleam.toml` is preconfigured to proxy `/v1` requests from `http://localhost:1234` to `http://localhost:8000/v1`, so the frontend and backend work together seamlessly during development.

---

## Useful Commands

| Command | Directory | Description |
| --- | --- | --- |
| `docker compose up -d` | `server/` | Start local PostgreSQL container |
| `docker compose down` | `server/` | Stop local PostgreSQL container |
| `just migrate-up` | `server/` | Apply all database migrations |
| `just migrate-down` | `server/` | Roll back all database migrations |
| `just run` | `server/` | Run the backend server |
| `just watch` | `server/` | Run backend server with file watching |
| `just test` | `server/` | Run backend tests (`gleam test`) |
| `just dev` | `client/` | Start Lustre dev server on port 1234 |
| `just build` | `client/` | Build bundled JS/CSS/HTML into `server/priv/static` |
| `just build-minify` | `client/` | Build minified bundle into `server/priv/static` |
