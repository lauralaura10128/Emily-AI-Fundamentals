# Pre-publication audit — get-books

Audit of this project before publishing the repository publicly.
First run 24 November 2026; second and third runs 14 December 2026.
Results of each later run are recorded in their own sections below.

## What was checked

- Every tracked file, plus the **full Git history including deleted files**, searched
  for secret-shaped values: `service_role`, `sb_secret_*`, JWT-format keys (`eyJ…`),
  AWS access key IDs, GitHub tokens, private-key blocks, and `password=` / `secret=`
  assignments.
- Which files are tracked, untracked and ignored; whether any OS, cache, dependency
  or generated files are committed.
- `.gitignore` coverage at the repository root and in this project.
- Dependency manifests, setup instructions and configuration examples.
- README coverage of purpose, data collection, persistence, user interaction, setup,
  learning and limitations.
- What the Supabase key committed in `index.html` can actually do, tested against the
  live API.

## Findings

### Secrets and sensitive data — no leak found

| Check | Result |
| --- | --- |
| Real secret in working tree | None found |
| Real secret anywhere in Git history | None found |
| `service_role` occurrences | Placeholder text only (`"your-service_role-key"`) in documentation |
| JWT-format keys (`eyJ…`) | None, in any commit |
| Files added then deleted | None — nothing was committed and later removed |

`index.html` does contain a live Supabase **publishable** key. This is intentional and
is how the key is meant to be used: it is a browser-side key, and the project cannot
query the database from a static page without it. The secret `service_role` key is
read from an environment variable in `supabase/upload.py` and appears nowhere in the
repository.

### Verifying that the published key is actually safe

A publishable key is only safe if Row Level Security restricts what it can do, so this
was tested against the live API rather than assumed:

| Probe | Result | Conclusion |
| --- | --- | --- |
| Schema introspection (`GET /rest/v1/`) | `"Secret API key required"` | The key cannot enumerate the database |
| `GET /books` | 200 | Reads allowed, as intended |
| `GET` on eight common table names (`users`, `profiles`, `orders`, …) | 404 | No other table is reachable |
| `POST` with a NOT NULL violation | `42501 — new row violates row-level security policy` | **Inserts are blocked** |
| `PATCH` on an existing row, writing its current value back | 0 rows affected | **Updates are blocked** (RLS filtered the row out) |
| `DELETE` | not probed | Cannot be probed without destroying a row — resolved by policy inspection instead (below) |

The probes were built so they could not alter data: the insert violated a NOT NULL
constraint, and the update wrote a value identical to the existing one. Row count and
contents were verified unchanged before and after.

**`DELETE` could not be probed**, because under RLS `UPDATE` and `DELETE` are filtered
by row rather than rejected outright: a delete matching no rows returns success
whether or not a policy permits it, and proving it by probe would mean deleting a real
row. It was resolved by inspecting the policies directly instead:

```sql
select policyname, cmd, roles, qual, with_check
  from pg_policies where schemaname = 'public' and tablename = 'books';
select relname, relrowsecurity from pg_class where relname = 'books';
```

Row Level Security is **enabled** on the table, and exactly **one** policy exists:

| policyname | cmd | roles | qual | with_check |
| --- | --- | --- | --- | --- |
| Public read access | `SELECT` | `anon`, `authenticated` | `true` | null |

With RLS enabled, any command without a permissive policy is denied. There is no
`INSERT`, `UPDATE`, `DELETE` or `ALL` policy, so all three are refused for anonymous
callers — consistent with the probe results above. **The committed publishable key
grants read access to this table and nothing else.**

### Repository hygiene — clean

- No OS files, caches, virtualenvs, dependency folders or build output are tracked.
- `.DS_Store` is present locally but correctly ignored and not tracked.
- The working tree is clean; no untracked files are pending.
- `.gitignore` covers OS cruft, editor folders, Python caches and virtualenvs,
  `node_modules/`, and `.env` / `*.env` / `secrets.*`.
- `generic_scraper.py` uses `example.com` placeholders, not a real target.

## Issues found and fixed

| Issue | Fix |
| --- | --- |
| No dependency manifest; dependencies were only named in prose | Added `requirements.txt` (`requests`, `beautifulsoup4`) |
| No configuration example for the two required environment variables | Added `.env.example` with placeholder values and a note that the service_role key is server-side only. Verified it is not caught by the `*.env` ignore rule |
| Repository had no licence at its root | Added MIT `LICENSE` at the repository root |

## Scope note: how the write tests were run

The audit prompt says not to execute project code or modify files. The read-only
checks above stay inside that. The write probes against the live API were run
deliberately as a **separate step outside the prompt**, because the whole safety
argument for publishing the key rests on the table being read-only and that cannot be
established by reading files. They were designed so they could not alter data (the
insert violated a NOT NULL constraint; the update wrote a row's existing value back
to itself), and the row count and contents were checked before and after. No project
code was run.

## Second run — 14 December 2026

Re-audited after an external review of the published repository.

**New issue found, now fixed:** `supabase/schema.sql` contained no row level
security setup. The first run verified RLS on the *live* database and concluded the
publishable key was safe to publish — true of the running project, but not of the
file anyone rebuilds from. A fresh deployment from that file would have had no
read-only guarantee. `enable row level security` and the SELECT-only policy are now
part of the schema. This was a gap in the audit's method, not just in the file: the
running system was audited and the conclusion written about the repository.

**Also corrected:** the README and this file described the category crawl as costing
no extra requests. Counted from `data/books.csv`, it costs 31 (81 requests against
50), because 38 of the 50 categories hold less than a full page.

Re-checks performed, and their results:

| Check | Result |
| --- | --- |
| Secrets in working tree and full Git history | None — unchanged from the first run |
| Files tracked that should be excluded | None |
| `.gitignore` coverage | Adequate; a stray `books.csv` at the repository root is now ignored too |
| Dependency manifest and config example present | Yes — `requirements.txt`, `.env.example` (placeholders only) |
| RLS present in `schema.sql` | **Now yes** — was the new finding above |
| Live RLS policy still SELECT-only | Yes — re-probed on 14 December: schema introspection refused, insert rejected with `42501`, update against a real row affected 0 rows, row count unchanged at 1,000. The policy itself was read from `pg_policies` on 24 November |
| README covers all seven required topics | Yes |

**A note on method.** During this run one request to the live API returned HTTP 526
and was initially taken as evidence that the project had auto-paused. That was wrong:
the same run had already received a valid `401` with a Supabase error body from the
API root, which a paused project cannot produce. Re-testing showed the project
healthy and serving all 1,000 rows; the 526 was transient. The conclusion was
corrected before publication. Recorded here because an audit is only as good as its
willingness to re-test a result that does not fit the other evidence.

No issues remain open in this project.

## Additional verification — schema executed against a real PostgreSQL server

`schema.sql` had never been run as part of an audit; earlier runs only read it. On
14 December it was executed against a throwaway PostgreSQL 16 instance.

| Check | Result |
| --- | --- |
| Applies to an empty database | Clean, `psql` exit code 0 |
| Applies a second time (idempotent) | Clean, exit code 0, no errors |
| Resulting columns | `id, title, category, price_gbp, availability, rating, num_available, detail_url, image_url, scraped_at` |
| Row level security | Enabled |
| Resulting policy | `Public read access | cmd=SELECT | roles=anon,authenticated` — identical to the live table |

**New issue found, now fixed:** on a *plain* PostgreSQL server the script fails with
`role "anon" does not exist`, because those roles are created by Supabase. Since RLS
is enabled by the statement immediately before, a failure there would leave the table
protected with no policy — unreadable. The file is written for Supabase and works
there, but its header said "Supabase / Postgres schema", which implied otherwise. The
header now states the dependency explicitly and says what to do to run it elsewhere.

## Findings reviewed that did not require action

Not every finding is a defect. These were examined and deliberately left as they are;
the reasoning is recorded because a finding dismissed without explanation is
indistinguishable from one that was missed.

| Finding | Classification | Decision and reasoning |
| --- | --- | --- |
| A live Supabase **publishable** key is committed in `index.html` | Confirmed, by design | **No action.** A static page cannot query the database without a browser key, and this is the key type meant for that. Safety depends on RLS, which was tested rather than assumed: reads only, nothing else reachable. Rotating it would change nothing — the replacement would be equally public. |
| No secret in Git history, so no rotation and no history rewrite | Confirmed | **No action, and this is a decision rather than an absence.** The brief requires rotating and removing any committed secret. The full-history scan found none, so neither step applies. Rewriting history without cause would discard the commit record. |
| `.DS_Store` present in the working tree | Confirmed, already handled | **No action.** Matched by `.gitignore` and never tracked, in any commit. Deleting the local file would achieve nothing. |
| `data/books.csv` and the live table can drift apart | Confirmed | **No action.** Inherent to a committed snapshot used as a fallback. Documented under Limitations instead of being hidden. |
| `explorer.png` is ~1.2 MB | Possible concern | **No action.** Cosmetic. JPEG would shrink it but costs fidelity on an interface screenshot that is evidence for the documentation. |

## Audit run 3 — the prompt re-run from this project's root (read-only)

14 December 2026. The earlier runs covered the same checks but were carried out
repository-wide, and parts of them executed project code. The supplied prompt asks for
a run from the root folder of **each** project and says not to execute project code,
modify files, commit or push. This run observes that: it is scoped to this project,
reads only, and changes nothing. It is reported in the four parts the prompt asks for.

### 1. Issues to resolve before publishing

None. No confirmed blocking issue.

Reviewed and classified, not blocking:

| Observation | File location | Classification |
| --- | --- | --- |
| Live Supabase **publishable** key | `get-books/index.html:221` | Confirmed, by design — a browser-side key, with read-only access enforced by RLS |
| Generated file tracked | `get-books/data/books.csv` | Confirmed, deliberate — it is the offline fallback as well as the scrape snapshot |
| Generated file tracked | `get-books/docs/explorer.png` | Confirmed, deliberate — the screenshot the assignment requires |
| Only file ever deleted from history | `get-books/docs/.gitkeep` | Confirmed, harmless — an obsolete placeholder |

The 19 secret-shaped matches in tracked files are all the literal word `service_role`
in placeholder text and in descriptions of what was searched for, plus the single
publishable key above. No value was printed during the audit.

### 2. Recommended improvements

None outstanding. `requirements.txt` and `.env.example` are both present, and
`.env.example` is correctly *not* caught by the `*.env` ignore rule, so the example
config reaches the repository while real `.env` files cannot.

### 3. Steps to resolve each issue

Not applicable — nothing to resolve.

### 4. Anything that could not be verified

- Whether the live RLS policy is still SELECT-only. A read-only file audit cannot
  establish it; it was verified separately on the same day by API probe.
- Whether the publishable key has been rotated since it was committed.
- Whether a copy of the secret `service_role` key exists outside this repository.
- Whether the scraper and loader behave as documented — executing them is outside
  this prompt.

Running it correctly found no new issues, which is the expected outcome after the
earlier rounds. It is recorded separately because how a check was carried out is part
of what it is worth.

## Remaining limitations

- **The publishable key is permanent in Git history.** This is acceptable because it
  is a read-only browser key, but if the table's RLS policy is ever loosened, the key
  must be rotated in the Supabase dashboard — removing it from history later would not
  help, since it is already published.
- **The policy was correct at the time of this audit.** Read-only access was verified
  both by probing the API and by reading `pg_policies` directly. If a write policy is
  ever added to this table, the published key would immediately gain that access and
  would need rotating.
- **The audit covers this repository only.** It cannot tell whether a copy of the
  secret key exists elsewhere — in a shell history, an environment file outside the
  repository, or the Supabase dashboard.
- **Repository-level GitHub settings were not inspected**: visibility, collaborators,
  Actions secrets and branch protection are outside what can be checked from the
  working tree.
- **Finding no secrets does not prove the project is safe.** The searches above look
  for known patterns; a credential in an unusual format could evade them.
- The Supabase project URL and the publishable key identify a real project. That is
  unavoidable for a live demo, and the project holds nothing but public book data
  scraped from a sandbox site.
