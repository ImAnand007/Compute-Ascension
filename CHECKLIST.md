# Checklist: COMPUTE ASCENSION Merge Work

Checked on 25 December 2026. Update a line when it changes, and check the whole list before you publish.

5 done, 10 to do, 0 need you, 25 not needed.

## Tests and releases

| | Item | Status | Note |
|---|---|---|---|
| [ ] | CI/CD | To do | No git repository or automatic checks yet. |
| [ ] | Unit tests | To do | Smoke tests cover progress, circuits, workshop and PC parts. No small unit tests. |
| [ ] | Smoke tests | To do | 5 smoke tests exist in tests/. Not run in this check: Godot was not found on this PC. |
| [ ] | Regression tests | To do | The same 5 tests. Run them after each change. |
| – | Dependency audit | Not needed | Uses no packages. |
| [ ] | Tested on several devices | To do | Not tested on a real phone or tablet. |
| [ ] | Tested on slow networks | To do | Not measured. |
| – | Staging environment | Not needed | Runs only on your PC. Needed once it is online. |
| [ ] | Rollback plan for bad deploys | To do | No git history. The 24 December backup in _backup_2026-12-24 is the only way back. |

## Security

| | Item | Status | Note |
|---|---|---|---|
| – | Auth on every endpoint | Not needed | No accounts and no private endpoints. |
| [x] | Secrets kept out of the project | Done | Searched for key patterns and .env files on 25 December: none found. |
| – | Leaked keys rotated | Not needed | No leaked key was found. |
| – | Rate limiting | Not needed | No online endpoint. |
| – | Email auth (SPF, DKIM, DMARC) | Not needed | Sends no email. |

## Running it

| | Item | Status | Note |
|---|---|---|---|
| [x] | Logging | Done | Godot writes a log file. |
| – | Error tracking | Not needed | Godot writes its own log. |
| – | Alerting | Not needed | Nothing is running online. |
| – | Uptime monitoring | Not needed | Not online. |
| [ ] | Performance monitoring | To do | No measurements are kept. |
| – | Analytics | Not needed | Not online. |
| – | Spend caps and billing alerts | Not needed | Uses no paid service. |
| [ ] | Database or data backup | To do | The save has no second copy or export that I found. |
| [x] | Restore actually tested | Done | The 24 December project backup was unpacked on 25 December: all 390 files across all projects came back. Work done after that date is not in it. |
| – | Caching | Not needed | Not online. |
| – | Custom domain and SSL | Not needed | Not online by itself. |

## AI

| | Item | Status | Note |
|---|---|---|---|
| – | Evals | Not needed | No AI model. |
| – | Prompt injection tests | Not needed | No AI model. |
| – | Fallback when the model is down | Not needed | No AI model. |
| – | Token limits and context overflow | Not needed | No AI model. |

## Pages and people

| | Item | Status | Note |
|---|---|---|---|
| – | 404, 500, empty and loading states | Not needed | A game, with no pages. |
| [ ] | Accessibility | To do | Not checked: text size, colours and keyboard play. |
| – | SEO and AEO (sitemap, robots.txt, structured data) | Not needed | A game. The portfolio describes it. |
| – | OG images and favicon | Not needed | A game. The portfolio describes it. |
| [x] | Optimised images | Done | Drawn in code. |
| – | Privacy policy and terms | Not needed | Collects nothing. |
| – | Cookie consent | Not needed | Sets no cookies. |
| – | People can delete their account and data | Not needed | No accounts. |
| – | Password reset | Not needed | No accounts. |
| – | Email verification | Not needed | No accounts. |
| [x] | README | Done | README.md |
