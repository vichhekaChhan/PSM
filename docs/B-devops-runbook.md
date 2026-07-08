# Track B — DevOps Runbook

Maps every B-rubric line to a concrete artifact + command. The security controls in
`docs/A1-threat-model.md` are *delivered* through this pipeline (shift-left).

## DevOps lifecycle (B1)

```mermaid
flowchart LR
    P[Plan<br/>GitHub Issues] --> C[Code<br/>GitHub + PRs]
    C --> B[Build<br/>Maven + Docker]
    B --> T[Test + Scan<br/>JUnit · Semgrep · Dep-Check/OSV · Trivy · ZAP]
    T --> D[Deploy<br/>GHCR image → k8s rolling]
    D --> M[Monitor<br/>Loki + Grafana · HPA]
    M -.feedback.-> P
```

| Phase | Tool | Evidence |
|---|---|---|
| Plan | GitHub Issues board | repo Issues |
| Code | GitHub, feature branches, PR review | PRs #1–#7 |
| Build | Maven, multi-stage Dockerfile | CI `build-and-test` |
| Test/Scan | JUnit, Semgrep, Dependency-Check, OSV, Trivy, ZAP | CI gates (green) |
| Deploy | GHCR + k8s RollingUpdate | `publish-image` job, `k8s/` |
| Monitor | Loki+Grafana, HPA | `observability/`, `k8s/hpa.yaml` |

## B2.1 IaC
`docker-compose.yml` (+ `docker-compose.ci.yml` overlay) and `k8s/*.yaml` are the committed, repeatable infra.

## B2.2 CI + automated tests
`.github/workflows/ci.yml` triggers on every push/PR: builds the jar+image, runs **21 JUnit tests** (they gate the merge), then the security scans. A failing test stops the pipeline before deploy.

## B2.3 Deployment strategy + rollback
`k8s/backend.yaml` uses `RollingUpdate` (`maxSurge: 1, maxUnavailable: 0`) — zero-downtime. Roll back a bad release:
```bash
kubectl rollout status deployment/parking-backend
kubectl rollout undo deployment/parking-backend      # revert to previous ReplicaSet
kubectl rollout history deployment/parking-backend
```

## B2.4 Containerization + registry
Multi-stage `backend/Dockerfile` (JRE-only base, **non-root** `spring` user, no secrets baked in). CI `publish-image` pushes to **GHCR**: `ghcr.io/vichhekachhan/psm-secured-backend:{latest,<sha>}`.

## B2.5 Orchestration / B2.6 Scaling / B2.7 HA
```bash
kubectl apply -f k8s/            # Deployment(3) + Service + Ingress + HPA + MySQL
kubectl get pods                 # 3 running replicas
kubectl scale deployment parking-backend --replicas=5   # scale live
kubectl delete pod <one-backend-pod>                    # HA: Service keeps serving
```
Autoscaling metric: CPU 60% (HPA min 2, max 6). Load test: `loadtest/load-test.js` (k6) → watch `kubectl get hpa -w`.

## B2.8 Backup & Disaster Recovery
- **What/where/when:** nightly `mysqldump` of `parking_db` to a PVC (`k8s/backup-cronjob.yaml`, 02:00 daily, 7-day retention).
- **Local demo:**
```bash
./scripts/db-backup.sh                       # -> backups/parking_db-<ts>.sql
./scripts/db-restore.sh backups/parking_db-<ts>.sql
```
- **k8s restore:** `kubectl exec -i deploy/mysql -- mysql -uroot -p"$PW" parking_db < dump.sql`

## B2.9 Logging & Monitoring
App emits **JSON logs with severity levels** (Stage 4). Centralized with **Loki + Promtail + Grafana**:
```bash
docker compose -f observability/docker-compose.observability.yml up -d
# Grafana http://localhost:3000 (anonymous admin) -> Explore -> Loki:
#   {container="parking-backend"} |= "SECURITY"        # find a specific security event
```

## B3 Practical execution
Live: push → pipeline → image in GHCR → `kubectl set image`/rollout. Failure demo: deploy a bad image tag, watch pods `CrashLoopBackOff`, `kubectl rollout undo`. Deep-dive = security (the whole Track A story runs as CI gates here).
