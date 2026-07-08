# Kubernetes quickstart (local demo with minikube / kind / k3s)

## 1. Build and load the image
```bash
docker build -t parking-backend:latest ./backend
# minikube:
minikube image load parking-backend:latest
# kind:
kind load docker-image parking-backend:latest
```

## 2. Create the real secret (do not apply secrets-and-config.yaml as-is)
```bash
kubectl create secret generic parking-secrets \
  --from-literal=DB_PASSWORD='pick-a-real-password' \
  --from-literal=JWT_SECRET="$(openssl rand -hex 32)"
kubectl apply -f k8s/secrets-and-config.yaml --dry-run=client -o yaml | \
  grep -A2 ConfigMap  # just to sanity check; then:
kubectl apply -f k8s/secrets-and-config.yaml  # applies the ConfigMap part;
# the Secret block in this file is a placeholder/template only - the
# `kubectl create secret` command above is what actually creates it.
```

## 3. Apply everything
```bash
kubectl apply -f k8s/mysql.yaml
kubectl apply -f k8s/backend.yaml
kubectl apply -f k8s/hpa.yaml   # optional, for the autoscaling bonus
```

## 4. Watch it come up
```bash
kubectl get pods -w
kubectl get svc
```

## Demo checklist mapped to the rubric
- **B2.5 Orchestration**: `kubectl get pods` shows 3 running replicas of `parking-backend`
- **B2.6 Scaling**: `kubectl scale deployment parking-backend --replicas=5`, watch new pods come up while the app keeps responding
- **B2.7 High availability**: `kubectl delete pod <one-backend-pod>` — Service keeps routing to the remaining replicas, app stays reachable throughout
- **B5 bonus (autoscaling)**: apply `hpa.yaml`, run a load test, watch `kubectl get hpa -w` scale replicas automatically

## Ingress note
The Ingress in `backend.yaml` needs an ingress controller installed
(minikube: `minikube addons enable ingress`). For a quick demo without
setting up Ingress, you can instead port-forward directly:
```bash
kubectl port-forward svc/parking-backend 8080:8080
```
