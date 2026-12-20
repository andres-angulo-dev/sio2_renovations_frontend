# sio2_renovations_frontend

Flutter web showcase site of SiO₂ Rénovations — https://www.sio2renovations.com

## Local development

```bash
flutter run -d chrome     # dev server
bash build.sh             # clean + release build + sitemap, output in build/web
```

Runtime configuration lives in `local.env` at the repo root (git-ignored, bundled as an
asset): `GOOGLE_MAPS_API_KEY`, `PARTNER_BACKEND_API_URL`, `CUSTOMER_BACKEND_API_URL`.

## Deployment

Every push to `main` builds and deploys the site (`.github/workflows/deploy.yml`):

1. build with the Flutter version pinned in the workflow, `local.env` written from the
   repository secrets of the same names;
2. `cache-bust.sh` adds `?v=<build id>` to the `main.dart.js` references;
3. the exact bundle is kept 90 days as a run artifact (`web-build-<commit>`, without `local.env`);
4. `scripts/deploy/deploy-site.sh` uploads it over SFTP: media compared by size, code and
   config always re-sent, `index.html` last, then a live check (`== Live site OK`).

New articles arrive the same way: the hub commits `lib/data/articles_data.dart` here,
which triggers the workflow. Manual run: Actions → "Build and deploy site" → Run workflow.

| Setting | Kind | Value |
| --- | --- | --- |
| `FTP_USER`, `FTP_PASSWORD` | secret | SFTP login of the hosting |
| `GOOGLE_MAPS_API_KEY`, `PARTNER_BACKEND_API_URL`, `CUSTOMER_BACKEND_API_URL` | secret | same values as the local `local.env` |
| `FTP_DRY_RUN` | variable | `false` to deploy; **any other value or unset = dry run** |

Rules:
- **Replacing an image: give the new file a new name.** Media are compared by size only,
  so a same-size replacement under the same name would not be uploaded.
- After changing a key or URL in `local.env`, update the matching repository secret too.
- The server host key is pinned in `scripts/deploy/ovh-known-hosts` (regenerate with
  `ssh-keyscan` only after checking the new fingerprint with the host).

### Going back to a previous version

- **Usual way:** `git revert <bad commit>` and push — the workflow rebuilds and redeploys.
- **Without rebuilding** (e.g. a broken toolchain): download the `web-build-<commit>`
  artifact of a good run (run page → Artifacts), add `assets/local.env` from your local
  copy, run `bash cache-bust.sh <folder>` only if `index.html` has no `?v=` yet, and upload
  the folder with an SFTP client, overwriting `index.html` last.
- If GitHub Actions itself is down, the live site keeps working; new changes wait for it.
