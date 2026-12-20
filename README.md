# DINX Labs website

Astro static site for DINX Linux, written for a Brazilian Portuguese-first audience with PT-PT, Spanish and English routes.

## Local development

```sh
pnpm install
pnpm dev
```

## Build

```sh
pnpm build
```

Cloudflare Pages settings:

- Framework preset: Astro
- Build command: `pnpm build`
- Build output directory: `dist`
- Node.js version: `22`

The site is static and needs no server adapter. `wrangler.toml` also supports `wrangler pages deploy dist` when deploying from CI.

## Routes

- `/` — Português (Brasil)
- `/pt-pt/` — Português (Portugal)
- `/es/` — Español
- `/en/` — English
