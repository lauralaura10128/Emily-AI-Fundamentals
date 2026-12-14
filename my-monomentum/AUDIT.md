# Pre-publication audit — my-monomentum

Audit of this project before publishing the repository publicly.
First run 24 November 2026; second and third runs 14 December 2026.
Results of each later run are recorded in their own sections below.

## What was checked

- Every tracked file, plus the **full Git history including deleted files**, searched
  for secret-shaped values: API keys, tokens, JWTs, private-key blocks and
  `password=` / `secret=` assignments.
- Which files are tracked, untracked and ignored; whether any OS, cache, dependency
  or build output is committed.
- `.gitignore` coverage, with attention to the extension-specific artefacts that must
  never be published.
- Outbound network calls and the permissions the extension requests.
- Personal and location data in the source.
- README coverage of purpose, data collection, persistence, user interaction, setup,
  learning and limitations.

## Findings

### Secrets — none, and none are needed

This project has **no credentials of any kind**. Both of its network calls are to
services that require no API key:

| Service | Purpose | Authentication |
| --- | --- | --- |
| `api.open-meteo.com` | Current weather | None required |
| `images.unsplash.com` | Background photographs | None — static image URLs only, no API call |

No secret-shaped value appears in any file or in any commit.

### Extension-specific risks — correctly handled

`.gitignore` excludes `*.pem`, `*.crx` and `*.zip`. This matters: a `.pem` file is the
private signing key for a Chrome extension, and publishing one would let anyone
publish updates impersonating this extension. No such file is tracked, and none
appears anywhere in the Git history.

`manifest.json` requests the minimum: the `storage` permission, and host permissions
for exactly the two hosts above — no broad `<all_urls>` grant.

### Data handling — stored data stays local; the search bar is the one exception

All state (name, priorities, notes, cached weather, background and quote) is written
to `chrome.storage.local`, with a `localStorage` fallback. There is no account, no
analytics, no telemetry and no third-party script. None of the **stored** data is
transmitted anywhere.

**The one thing that does leave the browser is a search query.** The search bar
navigates to `https://www.google.com/search?q=…` (`js/newtab.js`), so anything typed
there and submitted goes to Google, exactly as it would from any other search box.
This is the feature working as intended, not a leak, but it is the reason a blanket
"nothing the user types is transmitted" claim would be wrong. Names, priorities and
notes are never sent anywhere.

### Personal data — present, intentional, and low-risk

| Item | Location | Assessment |
| --- | --- | --- |
| Author's real name | `LICENSE` (MIT copyright line) | Standard and intended for an MIT licence |
| `DEFAULT_NAME = "Emily"` | `js/newtab.js` | The default greeting; editable in the UI. A first name only |
| Lisbon coordinates (`38.7223, -9.1393`) | `js/weather.js` | **Lisbon city centre, not a home address.** Reveals city-level location only |

These are deliberate choices for a personal project rather than leaks. Anyone forking
the project would change the name and coordinates; both are documented as
configuration points in the README.

### Repository hygiene — clean

- No OS files, caches, `node_modules/` or build output tracked.
- `.DS_Store` is ignored and not tracked.
- No dependencies at all: no package manager, no build step, no third-party code.
- Working tree clean.

## Issues found and fixed

No issues required fixing in this project. The repository-wide fixes applied in the
same pass were:

| Issue | Fix |
| --- | --- |
| Repository had no licence at its root | Added MIT `LICENSE` at the repository root (this project already carried its own) |

## Second run — 14 December 2026

Re-audited after an external review of the published repository.

**New issue found, now fixed:** this document claimed "Nothing the user types is
transmitted anywhere." That is false — the search bar navigates to
`google.com/search`, so a submitted query leaves the browser. The claim held for
stored data (name, priorities, notes) but was written as a blanket statement. Both
this file and the README now say so explicitly. A privacy claim an audit cannot
support is a defect in the audit, not a wording preference.

Re-checks performed, and their results:

| Check | Result |
| --- | --- |
| Secrets in working tree and full Git history | None — unchanged; this project has no credentials |
| `*.pem` / `*.crx` / `*.zip` tracked or in history | None — the extension signing key has never been committed |
| `manifest.json` permissions still minimal | Yes — `storage` plus exactly two hosts |
| Outbound requests match what is documented | **Now yes** — Open-Meteo, Unsplash images, and the search bar, which was previously undocumented |
| Personal data | Unchanged: first name as the default greeting, city-level Lisbon coordinates, real name in `LICENSE`. All deliberate |
| README covers all seven required topics | Yes |

No issues remain open in this project.

## Findings reviewed that did not require action

Not every finding is a defect. These were examined and deliberately left as they are;
the reasoning is recorded because a finding dismissed without explanation is
indistinguishable from one that was missed.

| Finding | Classification | Decision and reasoning |
| --- | --- | --- |
| Author's real name in `LICENSE` | Possible concern | **No action.** A copyright line naming the author is the point of an MIT licence. Removing it would make the licence meaningless. |
| `DEFAULT_NAME = "Emily"` in `js/newtab.js` | Possible concern | **No action.** A first name only, as the default greeting, editable in the interface. Documented as a configuration point. |
| Lisbon coordinates in `js/weather.js` | Possible concern | **No action.** City-centre coordinates, not a home address; they reveal city-level location only. Documented as a configuration point. |
| Background photos hot-linked from Unsplash | Possible concern | **No action.** Nothing is redistributed here; images are fetched from their origin at runtime and the photographers are credited. Bundling copies would create a copyright problem that does not currently exist. |
| Commit author e-mail visible in the Git history | Possible concern | **No action.** Accepted deliberately. The author is already named in `LICENSE`, so this adds contactability rather than new exposure, and rewriting every commit would be disproportionate. |

## Audit run 3 — the prompt re-run from this project's root (read-only)

14 December 2026. The earlier runs covered the same checks but were carried out
repository-wide, and parts of them executed project code. The supplied prompt asks for
a run from the root folder of **each** project and says not to execute project code,
modify files, commit or push. This run observes that: it is scoped to this project,
reads only, and changes nothing. It is reported in the four parts the prompt asks for.

### 1. Issues to resolve before publishing

None. No confirmed issue of any severity.

Zero secret-shaped values appear in tracked files; the only two matches are the words
`password=` and `secret=` inside `AUDIT.md`, describing what was searched for. No
`*.pem`, `*.crx` or `*.zip` is tracked or appears anywhere in history — the extension
signing key has never been committed.

Reviewed and classified, not blocking: the author's real name in `LICENSE`,
`DEFAULT_NAME = "Emily"` in `js/newtab.js`, and Lisbon's city-centre coordinates in
`js/weather.js`. All deliberate, all documented as configuration points.

### 2. Recommended improvements

None. `.gitignore` covers OS cruft, editor folders and — importantly for a Chrome
extension — packaged builds and signing keys. No dependency manifest is needed, as the
project has no dependencies, no package manager and no build step.

### 3. Steps to resolve each issue

Not applicable — nothing to resolve.

### 4. Anything that could not be verified

- Whether the extension behaves as documented once loaded unpacked; that would require
  executing it, which this prompt excludes.
- Whether the curated Unsplash photo IDs all still resolve.
- Whether the Open-Meteo endpoint still returns the shape the code expects.

Running it correctly found no new issues, which is the expected outcome after the
earlier rounds. It is recorded separately because how a check was carried out is part
of what it is worth.

## Remaining limitations

- **Background images are hot-linked from Unsplash** rather than bundled. The photos
  remain the copyright of their photographers; they are used under the Unsplash
  licence and credited in the README. Nothing is redistributed in this repository.
- **No automated tests**, so nothing mechanically verifies that the storage layer
  behaves as documented.
- **The extension is unpacked and unsigned.** It is loaded via Developer mode rather
  than the Chrome Web Store, so it has no signature a user could verify.
- **Finding no secrets does not prove the project is safe.** The searches look for
  known patterns; a credential in an unusual format could evade them.
- **Repository-level GitHub settings were not inspected**: visibility, collaborators,
  Actions secrets and branch protection are outside what can be checked from the
  working tree.
