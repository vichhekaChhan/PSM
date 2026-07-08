# A1 — Threat Model: Parking Management System

> Tool-built model: `docs/threat-model/parksmart-threatdragon.json` (OWASP Threat Dragon v2, importable/exportable). The data-flow diagram below renders on GitHub; the STRIDE table is the exported threat list.

## Scope
- **App**: Flutter mobile client + Spring Boot REST API + MySQL.
- **Users**: USER (register/login, view slots, own reservations), OPERATOR (check-in/out, manage slots/records), ADMIN (manage users).
- **Scoped slice (demo)**: `POST /auth/register`, `POST /auth/login`, `POST /parking/check-in` (authenticated), `GET /parking/users` + `DELETE /api/admin/users/{id}` (admin-only).

## Data-flow diagram & trust boundary

```mermaid
flowchart LR
    subgraph UNTRUSTED["🔴 UNTRUSTED (attacker-controlled)"]
        U([User / Attacker])
        APP[Flutter App<br/>holds JWT in secure storage]
    end
    subgraph TRUSTED["🟢 TRUSTED (server-side)"]
        RL[RateLimitFilter<br/>Bucket4j]
        F[JwtAuthFilter<br/>authn + revocation check]
        SEC[SecurityFilterChain<br/>+ @PreAuthorize authz]
        C[Controllers<br/>@Valid allow-list]
        S[Services<br/>business logic]
        DB[(MySQL<br/>BCrypt pwd · AES-GCM PII)]
    end
    U -->|uses| APP
    APP ==>|HTTPS + Bearer JWT<br/>**TRUST BOUNDARY**| RL
    RL --> F --> SEC --> C --> S -->|JPA parameterized| DB
    DB --> S --> C -->|generic errors, security headers| APP

    classDef untrust fill:#3a1a1a,stroke:#d16969,color:#fff;
    classDef trust fill:#1a3a1a,stroke:#6a9955,color:#fff;
    class U,APP untrust;
    class RL,F,SEC,C,S,DB trust;
```

The Flutter client is **untrusted** (rootable/decompilable, requests forgeable). Every guarantee is re-established server-side after the boundary at the REST edge. MySQL is the only data store, reached exclusively via Spring Data JPA (parameterized).

## STRIDE threat list → OWASP Top 10:2025

| # | STRIDE | Threat | OWASP 2025 | Mitigation |
|---|---|---|---|---|
| 1 | **Spoofing** | Forged/stolen/replayed JWT to impersonate a user | A07 Authentication Failures | JWT signed (HS256, ≥256-bit key enforced), signature+expiry checked every request (`JwtAuthFilter`); server-side revocation denylist (logout); short-lived tokens |
| 2 | **Spoofing** | Credential stuffing / brute-force on `/auth/login` | A07 Authentication Failures | **Fixed:** per-IP Bucket4j rate limit (429) + account lockout after N fails; passwords BCrypt-hashed; generic errors (no enumeration) |
| 3 | **Tampering** | Client sends `"role":"ROLE_ADMIN"` to self-promote | A01 Broken Access Control | **Fixed:** `AuthService.register()` hard-codes `ROLE_USER`; only `@PreAuthorize`-gated admin path sets roles |
| 4 | **Tampering** | SQL injection via crafted plate/email/search field | A05 Injection | Spring Data JPA parameterized everywhere; `@Valid` allow-list on every DTO; `' OR 1=1 --` proven inert by test |
| 5 | **Tampering** | Stored XSS via owner name/notes rendered by a client | A05 Injection | JSON API returns data not markup; Flutter renders inert `Text`; proven by test (`<script>` round-trips as literal) |
| 6 | **Repudiation** | User denies a check-in/out; admin denies a role change | A09 Logging & Alerting Failures | Structured JSON security events (login, authz denial, validation) with who/what/when; no secrets in logs |
| 7 | **Info disclosure** | Verbose errors leak whether an email exists (enumeration) | A09 / A01 | **Fixed:** generic `Registration failed` / `Invalid email or password`; detail server-side only |
| 8 | **Info disclosure** | Secrets committed / logged; PII readable at rest | A02 Misconfiguration / A04 Crypto | Secrets via env/secret manager, `.env` git-ignored; TLS in transit (Caddy/Ingress); **AES-256-GCM** on PII columns; token never logged |
| 9 | **Denial of service** | Flood `/auth/*` or `/check-in` | A10 Mishandling Exceptional Conditions | **Fixed:** rate limiting (429) + k8s HPA autoscale + resource limits; fail-safe global error handling |
| 10 | **Elevation of privilege** | USER calls an ADMIN-only endpoint directly | A01 Broken Access Control | `@PreAuthorize("hasRole('ADMIN')")` + URL matchers, default-deny; **live 403** proven by test |

## Presentation notes
- Lead with **#3 and #7** as the "we found a real bug" story (register-as-admin + enumeration), show before/after.
- **#2 and #9** were the honest baseline gaps — now **closed** (rate limit + lockout); show the 429 + lockout live.
- Tie **#4** to the SCA/SAST slide (A5/A6) as the shift-left hand-off into DevOps.
- Every top threat maps to an OWASP 2025 category and a named, demonstrable mitigation (this table = A1's four sub-criteria).
