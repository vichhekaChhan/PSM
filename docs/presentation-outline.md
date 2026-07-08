# Joint Presentation & Demo Kit — "Secure Software, Delivered Securely"

One continuous talk. Security proves it's *built* secure; DevOps proves it's *delivered* secure. Time-box ~15 min + Q&A. Every member owns a part they can defend.

## Slide flow
1. **Intro (1 slide)** — ParkSmart app + theme. Scope slide: purpose, users, stack, data stores, [[Data-Flow-Diagram|trust boundary]].
2. **Security half (A1–A7)**
   - A1 Threat model — DFD + STRIDE → OWASP 2025 (Threat Dragon export).
   - A2 Auth — BCrypt row in DB, JWT + **live logout revocation**, **live 403**, **lockout + 429**.
   - A3 Injection — **blocked SQLi** (`' OR 1=1 --` → 0 rows), **inert XSS**, allow-list rejection.
   - A4 Secrets/crypto — `grep` shows no secrets, env injection, **HTTPS via Caddy**, **AES-GCM `gcm:` ciphertext in DB**.
   - A5 SCA — Trivy/Dependency-Check/OSV + **SBOM**; **23→0 CVE** remediation; Dependabot PRs.
   - A6 SAST+DAST — Semgrep + Sonar hotspot; **ZAP before/after** (headers fix verified).
   - A7 Logging — JSON security events in **Grafana/Loki**; generic errors; **credential-stuffing detection** line.
3. **Hand-off slide** — "these controls are only as good as the pipeline that enforces them every release."
4. **DevOps half (B1–B3)** — CI gates running the scans (green pipeline), image scan + GHCR, secret injection, k8s rolling deploy, **HA pod-kill**, **HPA autoscale under k6 load**, **backup/restore**, Loki dashboard.
5. **Joint close** — walk one feature end-to-end: check-in written securely (validation, authz, encrypted PII) and shipped through the secure pipeline. Combined Q&A.

## Live demo script (with fallbacks in `evidence/`)
| # | Action | Expected | Rubric |
|---|---|---|---|
| 1 | `curl` register with bad email | 400 generic | A3 |
| 2 | Login as admin | 200 + JWT | A2 |
| 3 | `curl` check-in with `' OR 1=1 --` plate | 400 allow-list | A3 |
| 4 | Check-in with `<script>` owner name; read record | literal text, inert | A3 |
| 5 | USER token → `GET /users` | **403** | A2 |
| 6 | 6× wrong password | lockout, then 429 | A2 |
| 7 | Logout, reuse token | **401 revoked** | A2 |
| 8 | `SELECT owner_phone FROM vehicles` | `gcm:` ciphertext | A4 |
| 9 | `curl -i` any endpoint | HSTS/CSP/etc headers | A4 |
| 10 | Grafana query `\|= "SECURITY"` | events, no secrets | A7/B2.9 |
| 11 | Push a commit | CI gates run green | A5/A6/B1 |
| 12 | `db-backup.sh` → delete → `db-restore.sh` | row returns | B2.8 |
| 13 | `kubectl scale` / k6 load | pods scale, app stays up | B2.6/2.7/B5 |
| 14 | bad deploy → `kubectl rollout undo` | recovers | B2.3/B3 |

## Q&A prep (design trade-offs)
- **Why BCrypt over SHA-256?** Adaptive/slow + per-password salt; SHA-256 is fast → brute-forceable.
- **Why stateless JWT + a denylist?** Scales without server sessions; the denylist restores real logout/revocation.
- **What did the scans miss?** SAST/DAST don't prove business-logic authz — that's why we test 403 explicitly; SCA only knows *published* CVEs — hence Dependabot + SBOM for fast response.
- **Why AES-GCM not ECB?** Authenticated encryption + random IV; ECB leaks patterns.
- **Why rate-limit *and* lockout?** Different layers — IP-based (stuffing) vs account-based (targeted).

## Roles (assign — everyone must answer on any part)
Threat model · Auth · Validation · Secrets/crypto · Scanning/CI · Infra/k8s · Logging/monitoring · Slides.
