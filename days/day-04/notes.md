# Day 4 – Kubernetes Application Lifecycle Management

**Status: Successfully Completed**  
**Project:** ClaimDesk  
**Cloud Provider:** AWS  
**Region:** Mumbai (`ap-south-1`)  
**Container Registry:** Docker Hub  
**Repository:** `nithinrock/claimdesk`

---

## 1. Objective

The objective of Day 4 was to understand and implement Kubernetes application lifecycle management.

The assignment covered:
- Building and publishing versioned Docker images.
- Deploying ClaimDesk on Kubernetes.
- Configuring PostgreSQL connectivity using ConfigMaps and Secrets.
- Performing rolling updates and rollbacks.
- Scaling application replicas.
- Testing Kubernetes self-healing.
- Understanding container restarts versus Pod replacement.

All the practical Day 4 application lifecycle tasks were completed successfully.

## 2. Environment Setup

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| Region | `ap-south-1` (Mumbai) |
| OS | Ubuntu 24.04.5 |
| Kubernetes | v1.34.13 |
| Container Runtime | containerd 2.2.1 |
| Master Node | `ip-172-31-9-129` |
| Worker Node | `ip-172-31-9-193` |
| Application | ClaimDesk (FastAPI) |
| Database | PostgreSQL 16 |
| Registry | Docker Hub |

Both Kubernetes nodes successfully joined the cluster and reached the `Ready` state. Flannel networking was installed and Kubernetes system Pods were running.

## 3. Docker Image Versioning

Docker Hub repository:

https://hub.docker.com/r/nithinrock/claimdesk/tags

The following image tags were available:

| Image | Description | Status |
|---|---|---|
| `day1` | Previously built working image | Available |
| `v1` | Original ClaimDesk application | Published successfully |
| `v2` | Updated ClaimDesk application | Published successfully |

### Publishing v1

The existing working image was tagged as v1 and pushed to Docker Hub.

```bash
docker tag nithinrock/claimdesk:day1 nithinrock/claimdesk:v1
docker push nithinrock/claimdesk:v1
```

### Creating v2

The `GET /claims` endpoint was modified to return claim descriptions in lowercase.

The SQL expression used was:

```sql
LOWER(description) AS description
```

This transformation applies only to the API response. It does not modify the original database values.

The v2 image was built using Buildah on the AWS master node:

```bash
sudo buildah bud --format docker -t docker.io/nithinrock/claimdesk:v2 .
```

The image was pushed successfully:

```bash
sudo buildah push docker.io/nithinrock/claimdesk:v2 docker://docker.io/nithinrock/claimdesk:v2
```

## 4. Kubernetes Configuration

The following Kubernetes resources were created and configured:

- ClaimDesk Deployment: `claimdesk`
- ClaimDesk Service: `claimdesk`
- ConfigMap: `claimdesk-config`
- Secret: `claimdesk-secret`
- PostgreSQL Deployment: `postgres`
- PostgreSQL Service: `postgres`

The ConfigMap supplied application environment configuration, while the Secret supplied sensitive database connection configuration.

PostgreSQL was accessible through the Kubernetes Service on port `5432`.

ClaimDesk exposed container port `8000` through its Kubernetes Service on port `80`.

The initial ClaimDesk Deployment used two replicas, and PostgreSQL ran as one replica.

## 5. Application API Testing

The application was accessed using port-forwarding:

```bash
kubectl port-forward service/claimdesk 8000:80 --address 127.0.0.1
```

The following API endpoints were tested:

| Endpoint | Result |
|---|---|
| `GET /health` | HTTP 200 – Healthy |
| `GET /ready` | HTTP 200 – Database ready |
| `GET /claims` | HTTP 200 – Claims retrieved |
| `POST /claims` | HTTP 201 – Claim created |

A test claim was successfully created with ID `1`.

The record remained accessible during the v1-to-v2 update and subsequent rollback.

## 6. Deploying v1

The ClaimDesk Deployment was updated to use the v1 Docker Hub image:

```bash
kubectl set image deployment/claimdesk claimdesk=docker.io/nithinrock/claimdesk:v1
kubectl rollout status deployment/claimdesk
```

The rollout completed successfully.

Both application replicas became ready, and the existing claim record was retrieved successfully.

## 7. Rolling Update: v1 to v2

The Deployment was updated to v2:

```bash
kubectl set image deployment/claimdesk claimdesk=docker.io/nithinrock/claimdesk:v2
kubectl rollout status deployment/claimdesk
```

The rolling update completed successfully.

The application continued running with two ready replicas.

The `GET /claims` endpoint returned the claim description in lowercase:

```json
{
  "id": 1,
  "description": "vehicle accident claim"
}
```

The previously created claim record remained accessible after the update.

## 8. Rollback: v2 to v1

The application was rolled back using:

```bash
kubectl rollout undo deployment/claimdesk
kubectl rollout status deployment/claimdesk
```

The rollback completed successfully.

The Deployment returned to v1, and the original description format was restored:

```json
{
  "id": 1,
  "description": "Vehicle accident claim"
}
```

The existing database record remained accessible.

## 9. Manual Scaling

### Scaling from 2 to 5 replicas

```bash
kubectl scale deployment/claimdesk --replicas=5
kubectl rollout status deployment/claimdesk
kubectl get deployment claimdesk
```

**Result:** Successfully scaled to 5/5 ready replicas.

### Scaling from 5 to 1 replica

```bash
kubectl scale deployment/claimdesk --replicas=1
kubectl rollout status deployment/claimdesk
kubectl get deployment claimdesk
```

**Result:** Successfully scaled to 1/1 ready replica. The application continued working.

### Restoring 3 replicas

```bash
kubectl scale deployment/claimdesk --replicas=3
kubectl rollout status deployment/claimdesk
```

**Result:** Successfully restored the Deployment to three replicas.

## 10. Kubernetes Pod Self-Healing

With three ClaimDesk replicas running, one application Pod was deliberately deleted:

```bash
kubectl delete pod claimdesk-684bb4c64f-9kgtk
```

Kubernetes automatically created a replacement Pod with a new name.

The Deployment returned to its desired state of three replicas.

**Learning:** Kubernetes Deployments continuously maintain the desired number of Pods. When a managed Pod is deleted, the controller creates a replacement.

## 11. Container Restart Test

The crash endpoint was enabled for the test.

A port-forward connection was opened to the selected application Pod:

```bash
kubectl port-forward pod/claimdesk-684bb4c64f-f95rr 8001:8000 --address 127.0.0.1
```

The crash endpoint was invoked:

```bash
curl -i -X POST http://127.0.0.1:8001/admin/crash
```

The application process exited, and Kubernetes restarted the container inside the same Pod.

The Pod description confirmed:

- The same Pod name remained.
- The previous container state was `Terminated`.
- The current container state returned to `Running`.
- The restart count increased to `1`.
- The Pod became ready again.

**Learning:** Container restart and Pod replacement are different events.

- Container restart: The container restarts inside the existing Pod.
- Pod replacement: Kubernetes creates a new Pod when a managed Pod is deleted.

Both behaviours were successfully demonstrated.

## 12. Final Kubernetes Verification

The following commands were used for final verification:

```bash
kubectl get deployment claimdesk
kubectl get pods -l app=claimdesk -o wide
kubectl get services
kubectl get pods -l app=postgres -o wide
kubectl describe pod claimdesk-684bb4c64f-f95rr
```

Final observed state:

- ClaimDesk Deployment: `3/3` replicas ready.
- Three ClaimDesk Pods: `Running` and `Ready`.
- One application container showed one restart from the crash test.
- PostgreSQL Pod: `Running` and `Ready`.
- ClaimDesk and PostgreSQL Services were available.
- ClaimDesk was using v1 after rollback.

## 13. Important Concepts Learned

1. **Docker image versioning:** Maintaining separate image tags such as v1 and v2.
2. **ConfigMaps:** Managing non-sensitive application configuration.
3. **Secrets:** Managing sensitive configuration such as database credentials.
4. **Deployments:** Maintaining the desired number of application replicas.
5. **Services:** Providing stable network access to Pods.
6. **Rolling updates:** Gradually updating application Pods.
7. **Rollbacks:** Returning to a previously deployed application version.
8. **Scaling:** Increasing and decreasing application replicas.
9. **Self-healing:** Automatically replacing deleted Pods.
10. **Container restarts:** Restarting failed containers within existing Pods.

## 14. Database Storage Note

The PostgreSQL manifest used an `emptyDir` volume for this lab.

The application update and rollback tests confirmed that the existing claim record remained accessible while the PostgreSQL Pod stayed running.

A PostgreSQL Pod deletion and recreation persistence test was not performed as part of the recorded Day 4 verification.

Since `emptyDir` is tied to the Pod lifecycle, it is not suitable for durable database storage across Pod replacement. Production deployments should use persistent storage, such as a PersistentVolumeClaim.

## 15. Assignment Completion Checklist

| Task | Status |
|---|---|
| Publish v1 image | Completed |
| Modify application for v2 | Completed |
| Build and publish v2 image | Completed |
| Deploy v1 on Kubernetes | Completed |
| Configure ConfigMap and Secret | Completed |
| Configure PostgreSQL connectivity | Completed |
| Test application health and readiness | Completed |
| Create and retrieve a claim | Completed |
| Perform rolling update v1 → v2 | Completed |
| Verify lowercase descriptions | Completed |
| Verify existing records after update | Completed |
| Roll back v2 → v1 | Completed |
| Scale 2 → 5 replicas | Completed |
| Scale 5 → 1 replica | Completed |
| Restore 3 replicas | Completed |
| Delete a Pod and observe replacement | Completed |
| Trigger application crash | Completed |
| Verify container restart | Completed |
| Verify final cluster state | Completed |

---

## Final Result

**Day 4 – Kubernetes Application Lifecycle Management: SUCCESSFULLY COMPLETED.**

The ClaimDesk application was successfully built, versioned, published, deployed, updated, rolled back, scaled, and tested for Kubernetes self-healing on the AWS Mumbai Kubernetes cluster.
