# Pre-publication audit — zapp

Audit of this project before publishing the repository publicly.
First run 24 November 2026; second and third runs 14 December 2026.
Results of each later run are recorded in their own sections below.

## What was checked

- Every tracked file, plus the **full Git history including deleted files**, searched
  for secret-shaped values: API keys, tokens, JWTs, private-key blocks and
  `password=` / `secret=` assignments.
- Which files are tracked, untracked and ignored; whether `node_modules/`, caches or
  build output are committed.
- `.gitignore` coverage and dependency reproducibility.
- Outbound network calls and how third-party content is handled.
- Stored data and where it lives.
- README coverage of purpose, data collection, persistence, user interaction, setup,
  learning and limitations.

## Findings

### Secrets — none, and none are possible

This project has **no credentials**. The TVmaze API is free and requires no key or
account, so there is nothing to leak. No secret-shaped value appears in any file or
in any commit.

### Data handling — nothing leaves the browser

| Store | Contents |
| --- | --- |
| `localStorage` | Watchlist (show IDs only), watched-episode state, theme |
| IndexedDB (`zapp` / `shows`) | Cached show index and schedule |

No account, no server, no analytics, no telemetry. The watchlist holds only numeric
show IDs, not titles or any personal information. Backup and restore are manual, via
a JSON list the user controls.

### Third-party content — handled safely

- **Show summaries arrive from TVmaze as HTML** and are stripped to text before being
  rendered. This was specifically checked, because injecting API-supplied HTML into
  the DOM would be an XSS vector. The project does not do that.
- **Poster art is hot-linked from TVmaze** and remains the copyright of its rights
  holders. No images are redistributed in this repository, and the README credits
  TVmaze as the data source.
- The only other outbound requests are to Google Fonts for two webfonts.

### Repository hygiene — clean

- `node_modules/` is ignored and not tracked; no dependency folder is committed.
- `.DS_Store` ignored and not tracked.
- No caches or build output. The application is a single HTML file with no build step.
- Working tree clean.

## Issues found and fixed

| Issue | Fix |
| --- | --- |
| `.gitignore` excluded `package-lock.json`, so `npm install` was not reproducible — a future `jsdom` release could silently break the test suite for anyone cloning the repository | Removed that rule and committed a lockfile pinning the full dependency tree (29 packages, `jsdom` 31.0.1) |
| Repository had no licence at its root | Added MIT `LICENSE` at the repository root (matching the `"license": "MIT"` already declared in `package.json`) |

## Second run — 14 December 2026

Re-audited after an external review of the published repository.

**New issue found, now fixed:** the pinned `jsdom` 31.0.1 declares
`engines: ^22.22.2 || ^24.15.0 || >=26.0.0`, so `npm install` fails outright on
Node 20 or an older Node 22. The README gave no required version, so anyone cloning
the repository on an older runtime would hit an unexplained failure. The Setup
section now states it. Pinning the lockfile in the first run is what made this
requirement concrete enough to notice.

**Also corrected:** the README described the app's network use only in terms of
TVmaze, omitting the Google Fonts request that this file already listed.

Re-checks performed, and their results:

| Check | Result |
| --- | --- |
| Secrets in working tree and full Git history | None — unchanged; the TVmaze API needs no key |
| `node_modules/` or build output tracked | None |
| Lockfile tracked and dependency tree pinned | Yes — 29 packages, `jsdom` 31.0.1 |
| API-supplied HTML still stripped before rendering | Yes — no change to the summary handling |
| Outbound requests match what is documented | **Now yes** — TVmaze API, TVmaze images, Google Fonts |
| README covers all seven required topics | Yes |

No issues remain open in this project.

## Findings reviewed that did not require action

Not every finding is a defect. These were examined and deliberately left as they are;
the reasoning is recorded because a finding dismissed without explanation is
indistinguishable from one that was missed.

| Finding | Classification | Decision and reasoning |
| --- | --- | --- |
| Poster art hot-linked from TVmaze | Possible concern | **No action.** No images are redistributed in this repository; they are fetched from TVmaze at runtime and TVmaze is credited as the source. |
| Two webfonts loaded from Google Fonts | Confirmed, now documented | **No action on the behaviour**, which is a deliberate design choice. The only defect was that the README did not mention it; that has been corrected. |
| `jsdom` is a third-party dependency | Confirmed | **No action.** Development-only, used by the test suite; nothing third-party ships in the application. Now pinned by a committed lockfile. |
| Commit author e-mail visible in the Git history | Possible concern | **No action.** Accepted deliberately, for the same reason as the other projects: the author is already named in the licence, and rewriting history would be disproportionate. |

## Audit run 3 — the prompt re-run from this project's root (read-only)

14 December 2026. The earlier runs covered the same checks but were carried out
repository-wide, and parts of them executed project code. The supplied prompt asks for
a run from the root folder of **each** project and says not to execute project code,
modify files, commit or push. This run observes that: it is scoped to this project,
reads only, and changes nothing. It is reported in the four parts the prompt asks for.

### 1. Issues to resolve before publishing

None. No confirmed issue of any severity.

Zero secret-shaped values appear in tracked files; the only two matches are the words
`password=` and `secret=` inside `AUDIT.md`, describing what was searched for. The
TVmaze API requires no key, so there is no credential to leak. No `node_modules/`,
cache or build output is tracked.

### 2. Recommended improvements

`zapp/.gitignore` is minimal — `node_modules/` and `.DS_Store` only. The repository-root
`.gitignore` supplies editor and OS coverage on top of it, so this is adequate rather
than deficient, and no change is proposed.

### 3. Steps to resolve each issue

Not applicable — nothing to resolve.

### 4. Anything that could not be verified

- Whether the 176 tests pass; running them is outside this prompt, and they were
  executed separately as a reproducibility check.
- Whether TVmaze's API still behaves as the README's measurements describe.
- Whether the pinned `jsdom` version has since had an advisory raised against it.

Running it correctly found no new issues, which is the expected outcome after the
earlier rounds. It is recorded separately because how a check was carried out is part
of what it is worth.

## Remaining limitations

- **`jsdom` is the single dependency** and is now pinned, but it is a development
  dependency only; no third-party code ships in the application itself. The lockfile
  was generated at audit time and is not automatically monitored for advisories.
- **No accessibility audit** has been carried out. Keyboard shortcuts exist, but
  screen-reader behaviour and focus management inside the virtual-scrolling list are
  untested.
- **The app depends entirely on a third-party API** that could change or disappear.
  There is no cached fallback if TVmaze is unavailable, so the page would be empty.
- **Rate limiting is self-imposed** (16 calls per 10 seconds, 4 concurrent, with
  backoff on HTTP 429), based on a measured limit rather than a documented one. If
  TVmaze tightens its limits, the throttle would need revisiting.
- **Finding no secrets does not prove the project is safe.** The searches look for
  known patterns; a credential in an unusual format could evade them.
- **Repository-level GitHub settings were not inspected**: visibility, collaborators,
  Actions secrets and branch protection are outside what can be checked from the
  working tree.
