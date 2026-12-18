# ClaimDesk on Hyderabad Kubernetes (ap-south-2) - Day 5

This folder contains the **Day 5** Kubernetes manifests for deploying the existing ClaimDesk FastAPI app to the Hyderabad kubeadm cluster (EC2) with **AWS RDS PostgreSQL (Multi-AZ DB cluster)**, **HPA**, and **NetworkPolicies**.

> Existing Day 1 manifests (`app.yaml`, `postgres.yaml`, `config.yaml`) are kept for history. **Do not use `postgres.yaml` for Day 5** (the database is RDS).

## Files
- `namespace.yaml` - `claimdesk` namespace
- `configmap.yaml` - non-secret config (`APP_ENV`, `ENABLE_CRASH_ENDPOINT=false`)
- `secret-template.yaml` - **template only** (no real password). Create the real secret at runtime.
- `deployment.yaml` - ClaimDesk Deployment (2 replicas, probes, resources, non-root, RDS secret)
- `service.yaml` - ClusterIP Service (80 -> 8000)
- `hpa.yaml` - HPA (autoscaling/v2, CPU 70%, min 2 / max 4)
- `network-policy.yaml` - default deny + explicit ingress/egress allow rules

## Runtime behavior note
The existing app calls `init_db()` in its lifespan. If `DATABASE_URL` is unreachable, the container exits during startup (existing behavior, preserved). Readiness, startup and liveness probes all therefore depend on RDS availability.

## Prerequisites (verify before applying)
- Kubernetes cluster Ready (master + worker), Calico working.
- RDS PostgreSQL Multi-AZ DB cluster available in `ap-south-2` (writer endpoint known).
- RDS SG allows TCP 5432 **only** from Kubernetes node SG.
- ECR image pushed to `ap-south-2` and nodes can pull it.
- Metrics Server installed (for HPA).

## 1) Create namespace + config
```bash
kubectl apply -f claims-app/k8s/namespace.yaml
kubectl apply -f claims-app/k8s/configmap.yaml
```

## 2) Create the real DB secret (DO NOT commit password)
Generate/use a strong password and create the secret at deploy time:
```bash
# Example (run on a trusted admin shell; do not echo the password):
read -s -p "DB password: " DB_PASS; echo
RDS_WRITER_ENDPOINT="<your-rds-writer-endpoint>"
kubectl -n claimdesk create secret generic claimdesk-db-secret \
  --from-literal=DATABASE_URL="postgresql://claimdesk_app:${DB_PASS}@${RDS_WRITER_ENDPOINT}:5432/claimsdb?sslmode=require" \
  --dry-run=client -o yaml | kubectl apply -f -
unset DB_PASS
```

## 3) Update image and deploy
Edit `deployment.yaml` image to your real account ID:
`<ACCOUNT_ID>.dkr.ecr.ap-south-2.amazonaws.com/dev/claimdesk:hyderabad-v1`

Then apply:
```bash
kubectl apply -f claims-app/k8s/deployment.yaml
kubectl apply -f claims-app/k8s/service.yaml
kubectl rollout status deployment/claimdesk -n claimdesk
kubectl get pods -n claimdesk -o wide
```

## 4) Install/verify Metrics Server, then apply HPA
```bash
kubectl get deployment metrics-server -n kube-system
kubectl top nodes
kubectl apply -f claims-app/k8s/hpa.yaml
kubectl get hpa -n claimdesk
kubectl describe hpa claimdesk-hpa -n claimdesk
```

## 5) Apply NetworkPolicies (after confirming VPC CIDR)
`network-policy.yaml` allows egress to `172.31.0.0/16` on TCP 5432 (VPC CIDR) because standard NetworkPolicy cannot match DNS names and RDS IPs may change. Verify CIDR first and tighten if you have stable DB subnets/IPs.
```bash
aws ec2 describe-vpcs --vpc-ids vpc-0a04b4bbaa8d13862 --region ap-south-2 --query 'Vpcs[0].CidrBlock' --output text
kubectl apply -f claims-app/k8s/network-policy.yaml
kubectl get networkpolicy -n claimdesk
```

## 6) Test
```bash
kubectl port-forward -n claimdesk service/claimdesk 8080:80
# new terminal:
curl http://localhost:8080/health
curl http://localhost:8080/ready
curl http://localhost:8080/info
curl http://localhost:8080/claims
# create
curl -X POST http://localhost:8080/claims -H 'Content-Type: application/json' \
  -d '{"policy_number":"MM-POL-90001","customer_name":"Test User","claim_type":"motor","amount":"1200.00","description":"day5 persistence test"}'
```

## 7) Self-healing / HPA / NetworkPolicy tests
See `days/day-05/notes.md` for the full command set and evidence log.

## Security notes
- No DB passwords, secrets, AWS creds, or `.env` files committed.
- RDS must be private (no public access), SG allows 5432 only from node SG.
- Container runs as non-root (UID 10001), capabilities dropped.
