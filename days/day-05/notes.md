# Day 5 — ClaimDesk on Hyderabad Kubernetes (ap-south-2) with RDS PostgreSQL, HPA and NetworkPolicies

## Objective
Deploy the **existing ClaimDesk application** (no new demo app) on a new EC2-backed kubeadm cluster in AWS `ap-south-2` (Hyderabad), connect it to a managed **RDS PostgreSQL Multi-AZ DB cluster**, implement **HPA**, **NetworkPolicies**, verify availability/DB/autoscaling/network isolation, document evidence, and prepare GitHub submission.

**Status:** Phase 1/1B inspection and local Day-5 manifest preparation completed. Live AWS/node execution is currently **blocked by missing AWS credentials and no authenticated EC2 node access** (see `## Problems encountered`). No billable AWS resource was created. No cluster/Kubernetes resource was modified.

---

## 1) Region selection
- Region: `ap-south-2` (Hyderabad).
- Chosen because the assignment requires Hyderabad and the existing master/worker EC2 instances are in this region (`master` i-073ed8b4e8688f8c1 / `worker` i-0727abbec73f6b971).

## 2) EC2 instance details (live-verified 2026-12-18)
| Role | Instance ID | Private IP | Public IP | OS | Size |
|---|---|---|---|---|---|
| master | i-073ed8b4e8688f8c1 | 172.31.29.47 | 16.113.30.50 | Ubuntu 24.04.5 LTS | 2 vCPU / 3.7 GiB |
| worker | i-0727abbec73f6b971 | 172.31.22.215 | 16.113.111.253 | Ubuntu 24.04.5 LTS | 2 vCPU / 3.7 GiB |

Constraint: reuse these instances; do not terminate/replace; do not touch Ohio cluster.

Live AWS verification:
- Both instances are `running`, type `c7i-flex.large`, in `subnet-09450ef056653285c`, `vpc-0a04b4bbaa8d13862`, SG `sg-02fee16c8cb8b6d11`, key pair `133kyepair`.
- Both have **`IamInstanceProfile: null`** — no instance role; node-level AWS CLI cannot be used for discovery.

## 3) VPC and subnet configuration (live-verified 2026-12-18)
- VPC: `vpc-0a04b4bbaa8d13862`
- Subnet: `subnet-09450ef056653285c`
- Security group: `sg-02fee16c8cb8b6d11`
- Verified VPC CIDR: `172.31.0.0/16` (default VPC).
- Three subnets found, one per AZ, all with `MapPublicIpOnLaunch=true`:
  - `subnet-08d368f830886ee6e` — `ap-south-2a` — `172.31.0.0/20`
  - `subnet-08a9033a0c23ee438` — `ap-south-2b` — `172.31.32.0/20`
  - `subnet-09450ef056653285c` — `ap-south-2c` — `172.31.16.0/20` (both EC2 nodes here)
- Available AZs: `ap-south-2a`, `ap-south-2b`, `ap-south-2c`.
- Route table `rtb-03e830b17b040990d`: local `172.31.0.0/16` + `0.0.0.0/0` via IGW `igw-0f0fab3e87ff9f5ec`.
- No NAT gateway exists.
- SG `sg-02fee16c8cb8b6d11` (default SG): inbound allow all from itself and `0.0.0.0/0`; outbound allow all. This permits VXLAN UDP 4789 between nodes, but also exposes SSH to the internet. Tightening it is a mutating change and needs explicit approval.

Planned verification commands (read-only, already executed):
```bash
aws ec2 describe-vpcs --region ap-south-2 --vpc-ids vpc-0a04b4bbaa8d13862 --query 'Vpcs[0].CidrBlock' --output text
aws ec2 describe-subnets --region ap-south-2 --filters Name=vpc-id,Values=vpc-0a04b4bbaa8d13862 --output table
aws ec2 describe-route-tables --region ap-south-2 --filters Name=vpc-id,Values=vpc-0a04b4bbaa8d13862
aws ec2 describe-internet-gateways --region ap-south-2 --filters Name=attachment.vpc-id,Values=vpc-0a04b4bbaa8d13862
aws ec2 describe-nat-gateways --region ap-south-2 --filter Name=vpc-id,Values=vpc-0a04b4bbaa8d13862
aws ec2 describe-security-groups --region ap-south-2 --group-ids sg-02fee16c8cb8b6d11
```

## 4) Kubernetes installation / state
**Inspected locally:** repository app code (FastAPI, psycopg, endpoints `/health`, `/ready`, `/info`, `/claims`), Dockerfile, tests and Day-1 k8s manifests.

**Live node state:** not inspected (blocked: no AWS/node access). Do **not** assume cluster is uninitialized.

**Local application verification (performed 2026-12-18, no AWS):**
- `python -m compileall claims-app/app claims-app/scripts claims-app/tests` — passed.
- `docker build -t claimdesk:hyderabad-v1 ./claims-app` — passed; resulting image ID `sha256:04d9c005...`; `Config.User=appuser` (non-root).
- Local throwaway Postgres container (`postgres:16-alpine`) + `pytest -q` with `DATABASE_URL` set to that local test DB — **4 passed** (1 known Starlette deprecation warning). This validates the existing API/schema logic; it is **not** evidence of RDS/Kubernetes deployment.
- Container startup behavior observed: `app.main` lifespan calls `init_db()`, so if the DB is unreachable the app exits during startup (existing behavior, preserved). Therefore both readiness and startup/liveness probes depend on DB availability; do not expect `/health` to answer when RDS is down.

Provided tool versions (verify on nodes): kubeadm/kubelet/kubectl v1.38.0, containerd active, swap disabled, IP forwarding enabled.

**Compatibility check (official docs, 2026-12-18):** Calico Open Source latest documented release is v3.33 and it is **tested against Kubernetes 1.35, 1.36 and 1.37**. Kubernetes 1.38 is newer than the tested list; "newer versions may also work", but not actively tested. Per the assignment rule, **do not initialize a 1.38 cluster until compatibility is resolved**. Preferred path: verify `apt-cache madison` on both nodes and align kubeadm/kubelet/kubectl to a 1.37.x patch (or another version in Calico's tested list) before `kubeadm init`; document the decision. Source: `https://docs.tigera.io/calico/latest/getting-started/kubernetes/requirements`.

**Worker node live inspection (2026-12-18, from EC2 Instance Connect output):**
- Host: `ip-172-31-22-215`, private IP `172.31.22.215`.
- Ubuntu 24.04.5 LTS, kernel `7.0.0-1021-aws`.
- `swapoff` confirmed: `swapon --show` empty.
- `net.ipv4.ip_forward = 1`.
- `containerd` active.
- Initially kubeadm/kubelet/kubectl `v1.38.0`; `apt-cache madison` initially offered only `1.38.0-1.1`.
- The Kubernetes apt repo was changed from `/v1.38/` to `/v1.37/` and the three packages were downgraded with `--allow-downgrades` to `1.37.4-1.1`. Verified after downgrade: `kubeadm v1.37.4`, `kubelet v1.37.4`, `kubectl v1.37.4`; packages held.
- This version is inside Calico v3.33's tested range.
- Master version/state verified later: also `v1.37.4`, so both nodes are aligned.

**Master node live inspection (2026-12-18, from EC2 Instance Connect output):**
- Host: `ip-172-31-29-47`, private IP `172.31.29.47/20`, gateway `172.31.16.1`.
- Ubuntu 24.04.5 LTS, kernel `7.0.0-1021-aws`, `c7i-flex.large`, 2 vCPU / 3.7 GiB RAM.
- Swap disabled; IP forwarding and bridge netfilter sysctls enabled; `br_netfilter` and `overlay` loaded.
- `containerd` active and `kubelet` active.
- kubeadm/kubelet/kubectl all `v1.37.4`; packages available from `/v1.37` repo.
- **Cluster already initialized** (contrary to earlier assumption):
  - `/etc/kubernetes/admin.conf` present.
  - Static pods present: `etcd`, `kube-apiserver`, `kube-controller-manager`, `kube-scheduler`.
  - `kubectl get nodes`: master `NotReady`, role `control-plane`, `v1.37.4`.
  - Control-plane pods Running; CoreDNS pods Pending; kube-proxy Running.
  - `kubectl cluster-info` succeeds.
  - No Calico CRDs or `calico-node` pods found.
- Root cause of `NotReady`: kubelet log repeatedly reports `NetworkPluginNotReady message:Network plugin returns error: cni plugin not initialized`; `/etc/cni/net.d/` is empty. **CNI installation is required; do not re-run `kubeadm init`.**

**Worker node live inspection continued (2026-12-18):**
- kubeadm/kubelet/kubectl all `v1.37.4`; packages available from `/v1.37` repo.
- `containerd` active; `kubelet` **inactive/dead**.
- No `/etc/kubernetes/kubelet.conf`, no `/var/lib/kubelet/config.yaml`, no `/etc/kubernetes/pki`; `ADMIN_CONF_MISSING`.
- `/etc/cni/net.d/` empty.
- Worker is **not joined** to the cluster; join is required after CNI is installed.

Cluster prerequisite commands (run on both nodes, read-only first):
```bash
hostnamectl; nproc; free -h; df -h /
swapon --show; sysctl net.ipv4.ip_forward
systemctl is-active containerd kubelet
kubeadm version -o short; kubelet --version; kubectl version --client
apt-cache madison kubeadm kubelet kubectl | head -n 30
```

Before init (master/worker only after prereq checks & compatibility verification):
```bash
sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml >/dev/null
sudo sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
sudo systemctl restart containerd
cat <<'EOF' | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
sudo modprobe overlay && sudo modprobe br_netfilter
cat <<'EOF' | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sudo sysctl --system
```

## 5) Calico installation / CNI
**Live status:** not inspected (blocked). Check:
```bash
ls -la /etc/cni/net.d/ 2>/dev/null; cat /etc/cni/net.d/* 2>/dev/null
sudo -E kubectl get crd | grep calico
sudo -E kubectl -n kube-system get pods -l k8s-app=calico-node -o wide
```
Install a **Calico version verified compatible** with the selected Kubernetes minor version. Use pod CIDR `192.168.0.0/16`. Use VXLAN where appropriate for AWS VPC; verify official docs before applying.

## 6) RDS PostgreSQL architecture (planned; not created)
Target: **RDS Multi-AZ DB cluster** in `ap-south-2` (1 writer + 2 readers across 3 AZs), private, no public access, encrypted, automated backups, port 5432, DB `claimsdb`, user `claimdesk_app`, cluster `claimdesk-pg-cluster`.

Read-only discovery completed 2026-12-18:
- `aws rds describe-db-instances --region ap-south-2` -> `[]` (no existing DB instances).
- `aws rds describe-db-clusters --region ap-south-2` -> `[]` (no existing DB clusters).
- Available PostgreSQL versions include `17.12` and `18.7`; proposed version is **17.12** (stable, supported).
- `aws rds describe-orderable-db-instance-options --engine postgres --engine-version 17.12` in this region/account: classes with `SupportsClusters=true` are only `db.m6gd.large` / `db.m6gd.xlarge` / `db.m6gd.2xlarge` / `db.m6gd.4xlarge` / `db.m6gd.8xlarge` / `db.m6gd.12xlarge` / `db.m6gd.16xlarge`. All support Multi-AZ, gp3 and encryption; gp3 min 20 GB.
- Public AWS Price List file for `ap-south-2` (fetched 2026-12-18, no AWS credentials required):
  - `db.m6gd.large`, deployment `Multi-AZ (readable standbys)`: **$0.81 per instance-hour**.
  - gp3 storage for `Multi-AZ (readable standbys)` PostgreSQL: **$0.393 per GB-month**.
- Proposed configuration for approval:
  - Engine: PostgreSQL **17.12**
  - Deployment: Multi-AZ DB cluster, 3 instances (`db.m6gd.large` writer + 2 readers) across `ap-south-2a/b/c`
  - Storage: gp3 **20 GB** (minimum supported; encryption enabled)
  - Backups: automated backups enabled, retention 7 days; backup storage free up to provisioned storage, billed only beyond that
  - Network: private (no public IP), SG inbound 5432 only from `sg-02fee16c8cb8b6d11`
  - Estimated on-demand cost (730 h/month): compute `3 x 0.81 x 730 = $1,773.90`; storage `20 x 0.393 = $7.86`; **total ~$1,781.76/month** before tax, excluding data transfer and any backup beyond the free allowance.

**Approval gate:** the above was explicitly approved by the user on 2026-12-18. Never print passwords.

**Creation attempts (2026-12-18):**
- Created DB subnet group `claimdesk-db-subnets` with subnets in `ap-south-2a/b/c` — succeeded.
- Created security group `sg-0e1256149a6809142` (`claimdesk-rds-sg`) in the existing VPC with inbound TCP 5432 from `sg-02fee16c8cb8b6d11` — succeeded.
- Generated a 24-character master password locally; stored only in a temp file outside the repo; never printed or committed.
- `create-db-cluster` with `--backup-retention-period 7` failed: `FreeTierRestrictionError` — free-tier backup retention maximum exceeded.
- Retried with `--backup-retention-period 1` and engine `postgres` failed: `FreeTierRestrictionError` — **free plan accounts only allow `aurora-postgresql` cluster engine type**.
- **Blocked:** the account plan does not permit an Amazon RDS for PostgreSQL Multi-AZ DB cluster. Need either an account plan upgrade or explicit approval to change the engine to Aurora PostgreSQL. Do not create Aurora without re-approval because it changes the approved plan and cost.
- Alternatives evaluated read-only (not created):
  - `aurora-postgresql` is listed by the free-plan restriction as the only allowed cluster engine type. Orderable options exist for `db.t3.medium`, `db.t3.large`, `db.t4g.*`, `db.r5.*`, `db.r6g.*`, `db.r7g.*`, `db.r8g.*` and Serverless v2.
  - Public ap-south-2 price list: Aurora PostgreSQL `db.t3.medium` **$0.118/instance-hour**, `db.r6g.large` **$0.294/instance-hour**, storage **$0.11/GB-month**, I/O **$0.22 per 1M requests**, backup storage free up to 100% of cluster storage then **$0.023/GB-month**.
  - Indicative 3-instance, 20 GB Aurora estimate (not approved): `db.t3.medium` `3 x 0.118 x 730 + 20 x 0.11 = ~$260.62/month`; `db.r6g.large` `3 x 0.294 x 730 + 20 x 0.11 = ~$646.06/month`; both exclude I/O, data transfer and tax.
  - Attempted `create-db-cluster` with `aurora-postgresql` 17.11, full configuration, VPC subnet group, SG, 3 AZs and the locally generated password. It failed with `FreeTierRestrictionError`: **free plan accounts require `WithExpressConfiguration`**.
  - Official AWS free-tier page confirms Aurora PostgreSQL free tier supports **only express configuration** (Serverless v2), max **4 ACUs/cluster**, max **1 GB storage/cluster**, max **2 clusters and 2 instances per account**. Therefore neither provisioned `db.t3.medium` nor 1 writer + 2 readers is possible on this account plan.
  - Verified no cluster was created by the failed call (`describe-db-clusters --db-cluster-identifier claimdesk-pg-cluster` -> `DBClusterNotFoundFault`).
  - User approved the free-tier Express Aurora Serverless v2 alternative. Created `claimdesk-pg-cluster` with `--with-express-configuration --enable-vpc-networking --no-enable-internet-access-gateway`, subnet group `claimdesk-db-subnets`, SG `sg-0e1256149a6809142`, IPv4, scaling `0.5–4 ACU`, master user `claimdesk_app`, backup retention 1 day. No password was printed or committed.
  - Express configuration rejected `--database-name` and `--master-user-password`; both were removed. The cluster was created with IAM auth and default database, as required by express configuration.
  - Created cluster details (at creation time): engine `aurora-postgresql` `17.9`, status `creating`, `db.serverless` writer `claimdesk-pg-cluster-instance-1` in `ap-south-2c`; endpoints `claimdesk-pg-cluster.cluster-cfucuaq82hl6.ap-south-2.rds.amazonaws.com` (writer) and `claimdesk-pg-cluster.cluster-ro-cfucuaq82hl6.ap-south-2.rds.amazonaws.com` (reader), port 5432.
  - VPC move was still in progress at last check: `VPCNetworkingEnabled=true`, `InternetAccessGatewayEnabled=true`, `PendingModifiedValues={VPCNetworkingEnabled:true, InternetAccessGatewayEnabled:false}`. Do not treat the cluster as private until `InternetAccessGatewayEnabled=false`.
  - `StorageEncrypted` currently reports `false` even though AWS docs state express-configuration clusters are encrypted with an AWS/RDS service-managed key; DB instances report `StorageEncryptionType=sse-rds`. This discrepancy is documented rather than assumed away.
  - Verified cluster is private: `Status=available`, `VPCNetworkingEnabled=true`, `InternetAccessGatewayEnabled=false`, `DBSubnetGroup=claimdesk-db-subnets`, endpoints `claimdesk-pg-cluster.cluster-cfucuaq82hl6.ap-south-2.rds.amazonaws.com` (writer) and `claimdesk-pg-cluster.cluster-ro-cfucuaq82hl6.ap-south-2.rds.amazonaws.com` (reader), port 5432.
  - Added free-tier reader `claimdesk-pg-reader-1` (`db.serverless`, `ap-south-2a`) alongside writer `claimdesk-pg-cluster-instance-1` (`ap-south-2c`); both are private (`PubliclyAccessible=false`). This is the 2-instance maximum for the free plan, not the originally requested 3 instances.
  - After the cluster moved into the VPC, changed master authentication from IAM-only to password auth using the locally stored 24-character password (`modify-db-cluster --master-user-authentication-type password --master-user-password ... --apply-immediately`); password was not printed. At last check cluster status was `resetting-master-credentials`.
  - Express configuration could not create `claimsdb` at cluster creation. The app will use the default `postgres` database unless a database is created later from an authorized node; this is a documented deviation from the earlier DB-name plan.

## 7) Database security configuration (planned)
- Dedicated RDS security group; inbound TCP 5432 **only** from node SG `sg-02fee16c8cb8b6d11`.
- No public DB access; private subnet group spanning 3 AZs (prefer private subnets).
- Encryption at rest enabled; automated backups enabled (retention per plan).
- App uses `DATABASE_URL` with `?sslmode=require` from K8s Secret `claimdesk-db-secret`.

## 8) Application deployment (manifests prepared locally)
Files in `claims-app/k8s/`: `namespace.yaml`, `configmap.yaml`, `secret-template.yaml`, `deployment.yaml`, `service.yaml`, `hpa.yaml`, `network-policy.yaml`, `README.md`. Existing Day-1 files kept; not overwritten blindly.

Key Deployment settings: 2 replicas, image `<ACCOUNT_ID>.dkr.ecr.ap-south-2.amazonaws.com/dev/claimdesk:hyderabad-v1` (edit account ID), env from ConfigMap + Secret, requests 100m/128Mi, limits 500m/512Mi, readiness `/ready`, liveness `/health`, startup `/health`, rolling update maxUnavailable=0/maxSurge=1, non-root UID 10001, dropped caps, seccomp RuntimeDefault.

Apply (after secret/image/ECR prerequisites):
```bash
kubectl apply -f claims-app/k8s/namespace.yaml
kubectl apply -f claims-app/k8s/configmap.yaml
# create real secret at runtime (see claims-app/k8s/README.md)
kubectl apply -f claims-app/k8s/deployment.yaml
kubectl apply -f claims-app/k8s/service.yaml
kubectl rollout status deployment/claimdesk -n claimdesk
kubectl get all -n claimdesk
```

## 9) ECR image publishing (completed 2026-12-18, with explicit approval)
- Created repository `dev/claimdesk` in `ap-south-2` with scan-on-push and AES256 encryption.
- `docker build -t claimdesk:hyderabad-v1 ./claims-app` — passed; image remains non-root (`appuser`).
- Pushed `945752100047.dkr.ecr.ap-south-2.amazonaws.com/dev/claimdesk:hyderabad-v1`.
- Verified image digest `sha256:2d4d09236ad46754155994fba07ca1738a59072637e29ef19eb05d97a752dfb7`, size `64,556,750` bytes.
- Nodes still need ECR pull permissions; preferred fix is an IAM instance profile (no credentials in image). This is not configured yet.
- Instance-profile attempt (2026-12-18, user approved "do it"): all IAM writes were denied for IAM user `hasty` — `iam:CreateRole`, `iam:AttachRolePolicy`, `iam:CreateInstanceProfile`, `iam:AddRoleToInstanceProfile` (`AccessDenied`, no identity-based policy allows the action). No role, policy attachment or instance profile was created; EC2 associations were therefore not attempted.

## 10) Kubernetes Secret configuration
Real secret `claimdesk-db-secret` created at runtime (never committed). `secret-template.yaml` uses placeholders only; `.gitignore` already ignores `claims-app/k8s/config.yaml` and `.env`. Do not print decoded secret.

## 11) Metrics Server installation
Verify official compatibility first, then install. Official releases page checked on 2026-12-18: latest Metrics Server is **v0.9.2** (Kubernetes dependencies v0.36.8). Use the pinned upstream manifest:
```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.9.2/components.yaml
kubectl get deployment metrics-server -n kube-system
kubectl top nodes
kubectl top pods -n claimdesk
```
Do not apply HPA until `kubectl top` works. Avoid disabling kubelet TLS verification unless necessary and explicitly documented. Source: `https://github.com/kubernetes-sigs/metrics-server/releases`.

## 12) HPA configuration
`claims-app/k8s/hpa.yaml`: autoscaling/v2, CPU utilization 70%, min 2, max 4, scale-down stabilization 300s. Verify:
```bash
kubectl get hpa -n claimdesk
kubectl describe hpa claimdesk-hpa -n claimdesk
```

## 13) NetworkPolicy configuration
Default deny + explicit:
- ingress from `access=claimdesk-client` in `claimdesk` namespace and known node IPs for probes (TCP 8000)
- egress to kube-system `k8s-app=kube-dns` (UDP/TCP 53)
- egress to VPC CIDR on TCP 5432 for RDS (standard NetworkPolicy cannot use DNS names; endpoint IPs can change; documented tradeoff)
No unrestricted egress. Verify after apply:
```bash
kubectl get networkpolicy -n claimdesk
kubectl describe networkpolicy -n claimdesk
```

## 14) Database connectivity / persistence testing (planned)
```bash
kubectl port-forward -n claimdesk service/claimdesk 8080:80
curl http://localhost:8080/health
curl http://localhost:8080/ready
curl http://localhost:8080/info
curl http://localhost:8080/claims
curl -X POST http://localhost:8080/claims -H 'Content-Type: application/json' \
  -d '{"policy_number":"MM-POL-90001","customer_name":"Test User","claim_type":"motor","amount":"1200.00","description":"day5 persistence test"}'
# restart pod, re-read claim; do not delete real data
```

## 15) Self-healing test (planned)
```bash
kubectl get pods -n claimdesk
kubectl delete pod <POD_NAME> -n claimdesk
kubectl get pods -n claimdesk -w
```

## 16) Autoscaling test results
**Not run yet (blocked).** Planned: temporary busybox/curl load-generator pod, watch `kubectl get hpa -n claimdesk -w`, `kubectl get pods -w`, `kubectl top pods -n claimdesk`; record actual CPU/replica numbers or node-capacity limits truthfully.

## 17) Network isolation test results
**Not run yet (blocked).** Planned:
- allowed client pod (label `access=claimdesk-client`) -> `curl http://claimdesk:80/health` succeeds
- unauthorized pod (no label) -> blocked
- `nslookup kubernetes.default` works from ClaimDesk pod
- `/ready` remains 200 and DB connectivity works.

## 18) Problems encountered and solutions
| Problem | Status / solution |
|---|---|
| AWS CLI has no credentials (`aws sts get-caller-identity` -> NoCredentials); profile `nithin` only has region `us-east-2`, no credential source | Blocker: configure/use an authorized AWS profile/SSO for ap-south-2 before AWS commands |
| No SSH private key / SSM plugin / EC2 Instance Connect session available locally | Blocker: open EC2 Instance Connect sessions (ubuntu) or provide approved node access for inspection |
| `kubectl` not runnable locally | Cluster commands must run on master via `sudo -E kubectl` (or configured admin host) |
| Live cluster state unknown | Do not assume uninitialized; inspect `/etc/kubernetes/admin.conf`, systemd units and `kubectl get ...` first |
| Master/worker versions were initially 1.38.0 but both are now 1.37.4 | Resolved; versions aligned and within Calico v3.33 tested range |
| Cluster already initialized on master, but node is NotReady because no CNI is installed | Install Calico; do not re-run kubeadm init or reset |
| Worker not joined; kubelet inactive and no kubeadm config | Generate join command from master and join worker after Calico is ready |
| `crictl info | grep SystemdCgroup` produced no visible match on both nodes | Verify directly in `/etc/containerd/config.toml` before creating workloads |
| RDS/ECR existence unknown | Read-only discovery after AWS auth; RDS creation paused for cost approval |
| NetworkPolicy cannot match DNS names for RDS | Use port-scoped VPC CIDR egress + RDS SG as primary control; document limitation |

## 19) Final architecture (target)
```
Internet -> EC2 master/worker (SG: K8s ports private, SSH admin only)
              |
      kubeadm K8s cluster (Calico VXLAN, pod CIDR 192.168.0.0/16)
        Namespace claimdesk:
          Service(ClusterIP 80) -> Deployment(2..4 pods, non-root)
                  |                    |
             HPA (CPU 70%)        NetworkPolicies (default deny + explicit)
                  |
        ECR ap-south-2 image (node IAM pull)
                  |
    RDS PostgreSQL Multi-AZ DB cluster (private, 1 writer + 2 readers, SG 5432 from nodes only)
```

## 20) Evidence log (fill after live execution)
Local (completed):
- `python -m compileall ...`: passed.
- `docker build -t claimdesk:hyderabad-v1 ./claims-app`: passed (`appuser`, non-root).
- `pytest -q` against local throwaway Postgres: `4 passed`.
- AWS credential check (initial): `aws sts get-caller-identity --profile nithin --region ap-south-2` -> `NoCredentials`.
- AWS profile config was corrected locally: `region=ap-south-2`, `output=json` for profile `nithin`.
- AWS credentials were subsequently configured locally in `~/.aws/credentials` (outside this repo). `aws sts get-caller-identity` succeeds: Account `945752100047`, Arn `arn:aws:iam::945752100047:user/hasty`. No credential values are recorded here.
- **Security note:** those access keys were shared in a chat transcript and must be rotated (deactivate/delete and create new) after the read-only phase. Do not reuse them long term.
- That IAM user has **no identity-based permissions** beyond STS identity: `ec2:DescribeInstances`, `ec2:DescribeRegions`, `rds:DescribeDBInstances`, `ecr:DescribeRepositories`, `iam:GetUser` all returned `AccessDenied`/`UnauthorizedOperation`. AWS discovery is blocked until policies are attached or the EC2 instance profile is used.

AWS live (completed 2026-12-18):
- `aws sts get-caller-identity`: Account `945752100047`, user `hasty`.
- `aws ec2 describe-instances`: both nodes running, `c7i-flex.large`, same subnet/SG, no IAM instance profile.
- `aws ec2 describe-vpcs/subnets/azs/route-tables/igw/nat-gateways`: default VPC `172.31.0.0/16`, 3 public subnets (one per AZ), IGW, no NAT.
- `aws ec2 describe-security-groups`: SG `sg-02fee16c8cb8b6d11` allows all inbound from itself and `0.0.0.0/0`, all outbound.
- `aws rds describe-db-instances/db-clusters`: both empty.
- RDS engine/orderable options and ap-south-2 price list: captured above.
- `aws ecr describe-repositories`: still **AccessDenied** because of the IAM permissions boundary; needs admin fix before ECR repo creation.

Kubernetes/AWS live (pending):
- Master cluster CIDR / containerd SystemdCgroup check: _pending_
- `kubectl get nodes -o wide`: _pending_
- `kubectl get pods -A`: _pending_
- `kubectl top nodes/pods`: _pending_
- `kubectl get hpa -n claimdesk`: _pending_
- `kubectl get networkpolicy -n claimdesk`: _pending_
- API curl outputs: _pending_
- HPA scale-up/down observations: _pending_
- Network isolation test outputs: _pending_
- Screenshots: none yet (do not invent).

> Rule: do not record successful results until commands are actually run. Document failures and node capacity limits truthfully.
