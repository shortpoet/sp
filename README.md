# Shortpoet — Resume & Articles

Live: <https://shortpoet.com>

## Purpose & Context

**What**: Personal portfolio site showcasing Carlos Soriano's professional experience and technical expertise.

**Why**: Multilingual résumé platform with PDF export for professional networking, recruitment, and career opportunities.

**How**: Vue 3 SSG with article authoring, i18n support (18+ languages), and print-friendly views.

**For Whom**: Recruiters, potential employers, technical collaborators, and professional contacts.

Vue 3 + Vite SSG site for a multilingual résumé, PDF export, and a small articles section rendered from Markdown. Infra is managed separately via Terraform and deployed with GitHub Actions.

## Project Structure

- `app/`: Frontend app (Vue 3, Vite, vite-ssg).
  - `app/src/views/`: Main pages (`Landing`, `Start` at `/resume`, `PDF`, `PDFPrint`, `Articles`).
  - `app/src/components/`: Feature components (Landing, Articles, PDF, etc.).
  - `app/locales/`: i18n resources (default `en`).
  - `app/public/`: Static assets. Build output: `app/build/`.
- `.iac/`: Infrastructure-as-code (Cloudflare/AWS). See “Infra”.
- `.github/workflows/`: Build/deploy pipelines for app and infra.

## Getting Started

Prereqs: Node 18+ and pnpm (CI uses pnpm 10; local 7+ works).

```bash
cd app
pnpm i           # install
pnpm dev         # start dev server on :8888
pnpm build       # SSG build to app/build
pnpm preview     # preview local build
pnpm test        # unit tests (Vitest)
pnpm lint        # ESLint + Prettier
pnpm type-check  # TS checks
```

## Notes on Testing & Linting

- Unit tests run with Vitest (jsdom). Default glob is `test/**/*.test.ts` (update if you prefer colocated `*.spec.ts`).
- Legacy Jest config exists, but `pnpm test` uses Vitest by default.
- ESLint config: `app/.eslintrc.esm`; Prettier: `app/.prettierrc.json`.

## Routing & Content

- Routes: `/` (Landing), `/resume` (interactive résumé), `/pdf` (preview), `/print` (print or save as PDF), `/articles` (redirects to first post).
- Articles authored in Markdown with Shiki highlighting; see `app/src/components/Articles/Content`.
- NProgress and i18n registered via user modules in `app/src/modules/`.

## Updating the resume

Edit `hardResume` in [app/src/assets/resume.js](app/src/assets/resume.js). The translation files in `app/locales/` contain no resume text.

| Section | Key |
| --- | --- |
| Name and contact | `name`, `surname`, `address`, `email`, `citizenship`, `flags` |
| Objective | `aboutMe` |
| Skills | `skills` (displayed in reverse order) |
| Languages | `spokenLanguages` |
| Experience | `experiences[0].jobs` |
| Education | `educations` |
| Interests | `interests` |
| Social links | `socials` |

Use `\\n\\r` in the source to separate objective paragraphs and job bullets. When changing the objective, update the page descriptions in `app/index.html` and `app/src/App.vue` too. Match each skill's `type` to a `skill` in `app/src/assets/icons/icons.js`. Replace `app/src/assets/github_profile_pic.jpg` to change the photo.

Check `/resume` and `/pdf`. To export the PDF, use the **PDF** button on the home page, or open `/print` and choose the browser's **Print** command. In the print dialog choose **Save as PDF**. Check each page break before sharing.

## Publishing

1. Merge into `develop` to deploy the development site.
2. Merge `develop` into `uat`. This step deploys nothing.
3. Open a pull request from `uat` into `main` to plan UAT. Merging it deploys UAT.
4. Finish checking UAT, then publish a GitHub release on `main` to deploy production. Its tag must be `v` and three numbers, such as `v0.8.0`. Any other tag skips production.

UAT and production wait for approval. Open **Actions** and approve each run that starts, **Base** before **App** when both start. A change to the resume alone starts only **App** for UAT. Each saved plan expires after five days.

## CI/CD & Infra

- App build/deploy: [`.github/workflows/infra-app.yml`](.github/workflows/infra-app.yml) (reusable workflow). Uses pnpm 10, Node latest, outputs zipped from `app/build`.
- Base infra: [`.github/workflows/infra-base.yml`](.github/workflows/infra-base.yml).
- Terraform & linting live under [`.iac/`](.iac/) with TFLint configured in [`.tflint.hcl`](.tflint.hcl).
- Deployment targets: Cloudflare (primary), AWS (secondary) via GitHub Actions.
- Optional: install pre-commit hooks to lint Terraform and inject docs blocks: `pre-commit install`.

## Troubleshooting

- **pnpm version**: Local development works with pnpm 7+ (tested with 7.27.1), but CI uses pnpm 10.
- **Test runner**: `pnpm test` uses Vitest by default; legacy Jest config exists but is not the primary runner.
- **Production site**: Requires JavaScript - site shows message if JS is disabled.
- **Sitemap URLs** — The build writes `app/build/sitemap.xml` and `app/build/robots.txt` using the hostname in `app/vite.config.ts`. Check that both use `https://shortpoet.com` and that each route has its own `index.html`.

<!-- BEGIN_TF_DOCS -->
## Requirements

No requirements.

## Providers

No providers.

## Modules

No modules.

## Resources

No resources.

## Inputs

No inputs.

## Outputs

No outputs.
<!-- END_TF_DOCS -->
