# Day 2 – Deploying ClaimDesk on Kubernetes using AWS EKS

**Project:** ClaimDesk – Claims Management Application  
**Cloud Provider:** Amazon Web Services (AWS)  
**Date:** 15 December 2026  
**Status:** Completed

---

## 1. Objective

The objective of Day 2 was to deploy the ClaimDesk application on Kubernetes using Amazon Elastic Kubernetes Service (EKS).

On Day 1, the application was containerized using Docker and an optimized Docker image was created.

On Day 2, that image was deployed to Kubernetes to understand how applications run, communicate, scale, and recover from failures in a cloud environment.

The main objectives were:

- Set up and access an AWS EKS cluster.
- Use Amazon ECR as the container image registry.
- Deploy ClaimDesk using Kubernetes Deployments.
- Run two ClaimDesk application replicas.
- Deploy PostgreSQL separately.
- Configure application settings using ConfigMaps and Secrets.
- Establish communication between ClaimDesk and PostgreSQL.
- Test application functionality through its API.
- Verify Kubernetes self-healing.
- Understand database data loss without persistent storage.

## 2. AWS Infrastructure and Environment

The following AWS infrastructure was used.

| Component | Configuration |
|---|---|
| Cloud provider | AWS |
| Compute service | Amazon EC2 |
| Kubernetes service | Amazon EKS |
| AWS Region | us-east-1 |
| AWS Account ID | 945752100047 |
| EKS Cluster | vilas-cluster |
| Node Group | vilas-nodegroup |
| Kubernetes Namespace | vilas |
| Container Registry | Amazon ECR |
| ECR Repository | dev/claimdesk |
| Kubernetes Version | 1.37 |

### Architecture overview

The application was deployed using the following architecture:

```text
                    Developer
                        |
                        |
                   AWS CLI
                        |
                        v
                 Amazon EKS Cluster
                        |
             Namespace: vilas
                        |
          +-------------+-------------+
          |                           |
          v                           v
   ClaimDesk Service            PostgreSQL Service
          |                           |
          v                           v
   ClaimDesk Deployment         PostgreSQL Deployment
          |                           |
     +----+----+                      |
     |         |                      |
     v         v                      v
   Pod 1     Pod 2                PostgreSQL Pod
     |         |                      |
     +----+----+----------------------+
          |
          v
    Application API
```

The application image was stored in Amazon ECR and pulled by the EKS worker nodes during deployment.

## 3. Reusing the Docker Image from Day 1

The optimized ClaimDesk Docker image created on Day 1 was used for the Kubernetes deployment.

**Amazon ECR image:**

```text
945752100047.dkr.ecr.us-east-1.amazonaws.com/dev/claimdesk:latest
```

The image included:

- Multi-stage Docker build.
- Python 3.12 slim base image.
- Installed application dependencies.
- Non-root execution using `appuser`.
- Optimized image size.

The image was reused instead of rebuilding the application for Kubernetes.

## 4. Accessing the EKS Cluster

Configured the AWS region and connected to the EKS cluster.

```bash
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=$AWS_REGION

aws eks update-kubeconfig \
  --region $AWS_REGION \
  --name vilas-cluster
```

Verified Kubernetes connectivity:

```bash
kubectl get nodes
```

This confirmed that the Kubernetes cluster was accessible through `kubectl`.

## 5. Creating the Kubernetes Namespace

Created a dedicated namespace for the ClaimDesk application.

```bash
kubectl create namespace vilas
```

Verified the namespace:

```bash
kubectl get namespaces
```

The namespace was used to organize and isolate the application's Kubernetes resources.

## 6. ConfigMaps and Secrets

Kubernetes ConfigMaps and Secrets were used to provide configuration to the application and database.

### ConfigMap

A ConfigMap was used to store non-sensitive configuration.

Example:

```yaml
APP_ENV: dev
```

### Secret

A Kubernetes Secret was used to store the PostgreSQL credentials.

The database connection was configured using the Kubernetes Service DNS name:

```text
postgres:5432
```

The application database URL followed this format:

```text
postgresql://<username>:<password>@postgres:5432/claims
```

**Important:** Actual database passwords are intentionally excluded from this documentation.

### Why were ConfigMaps and Secrets used?

- ConfigMaps separate application configuration from container images.
- Secrets provide a Kubernetes resource for sensitive configuration.
- The same container image can be deployed with different environment-specific settings.

## 7. Deploying PostgreSQL

PostgreSQL was deployed as a separate Kubernetes workload.

The database was configured to work with the ClaimDesk application.

Verified the PostgreSQL pod:

```bash
kubectl get pods -n vilas
```

The application connected to PostgreSQL through its Kubernetes Service rather than using `localhost`.

### Important learning

Inside Kubernetes, `localhost` refers to the current pod or container network context, not another independent database pod.

Therefore, the application used:

```text
postgres:5432
```

This allowed ClaimDesk to resolve and communicate with the PostgreSQL Service using Kubernetes DNS.

## 8. Deploying ClaimDesk Application

Applied the Kubernetes application configuration:

```bash
kubectl apply -n vilas -f k8s/app.yaml
```

The ClaimDesk Deployment was configured with two replicas.

Verified the Deployment:

```bash
kubectl get deployments -n vilas
```

Verified the pods:

```bash
kubectl get pods -n vilas -o wide
```

### Final pod verification

The final running state was:

| Pod | Status | Ready |
|---|---|---|
| claimdesk-64649bdc68-7tv94 | Running | 1/1 |
| claimdesk-64649bdc68-85q9t | Running | 1/1 |
| postgres-5b8785d7fd-czhhq | Running | 1/1 |

All three required pods were running successfully.

The two ClaimDesk replicas were scheduled on different EC2 worker nodes.

This demonstrated that Kubernetes could distribute application workloads across the available worker nodes.

## 9. Troubleshooting Kubernetes Pod Scheduling

During deployment, one application pod remained in the Pending state.

The scheduler reported:

```text
0/3 nodes are available: 3 Too many pods
```

### Cause

The available worker nodes had reached their pod capacity.

### Resolution

An unused `vilas-nginx` Deployment was deleted to free pod capacity.

After removing the unused workload, Kubernetes was able to schedule the required ClaimDesk pods.

Verified the final state:

```bash
kubectl get pods -n vilas -o wide
```

All required pods eventually reached the Running state.

**Learning:** Kubernetes scheduling depends on available node resources and pod capacity. A pod can remain Pending even when the application image and configuration are correct.

## 10. Accessing the ClaimDesk Application

Used Kubernetes port forwarding to access the application locally.

```bash
kubectl port-forward -n vilas svc/claimdesk 8080:80
```

This forwarded local port `8080` to port `80` on the ClaimDesk Service.

Verified the application health endpoint:

```bash
curl http://localhost:8080/health
```

Verified the claims API:

```bash
curl http://localhost:8080/claims
```

The application was accessible through the forwarded port.

## 11. Seeding and Verifying Claim Data

Executed the provided seed script:

```bash
python scripts/seed.py http://localhost:8080
```

Successfully created four sample claims:

1. Priya Nair
2. Arjun Mehta
3. Fatima Shaikh
4. Rahul Verma

Retrieved the records using:

```bash
curl http://localhost:8080/claims
```

The API returned the four seeded claim records successfully.

This verified that:

- ClaimDesk was running.
- The API was accessible.
- The application could communicate with PostgreSQL.
- Data could be inserted and retrieved.

## 12. Testing Kubernetes Self-Healing

### Objective

Verify that Kubernetes automatically replaces an application pod when it is deleted.

### Procedure

First, checked the running ClaimDesk pods:

```bash
kubectl get pods -n vilas
```

Deleted one ClaimDesk pod:

```bash
kubectl delete pod claimdesk-64649bdc68-44dgk -n vilas
```

Monitored the pods:

```bash
kubectl get pods -n vilas -w
```

### Observation

- Kubernetes detected that one application pod was missing.
- The Deployment controller created a replacement pod.
- The replacement pod was initially Pending because of pod capacity.
- After freeing capacity, the replacement pod reached Running status.
- The Deployment returned to its desired replica count of two.

### Result

Kubernetes self-healing was successfully demonstrated.

**Key learning:** A Kubernetes Deployment maintains the desired number of application replicas. If a managed pod is deleted, the Deployment controller creates a replacement automatically.

## 13. Testing PostgreSQL Pod Deletion and Data Loss

### Objective

Understand what happens to database data when a PostgreSQL pod is deleted without persistent storage.

### Procedure

Checked the PostgreSQL pod:

```bash
kubectl get pods -n vilas
```

Deleted the existing PostgreSQL pod:

```bash
kubectl delete pod postgres-5b8785d7fd-lsjvc -n vilas
```

Monitored the replacement:

```bash
kubectl get pods -n vilas -w
```

Kubernetes automatically created a replacement PostgreSQL pod.

After the replacement started, checked the claims API again:

```bash
curl http://localhost:8080/claims
```

### Observation

The API returned:

```json
[]
```

The previously inserted claim records were no longer available.

### Explanation

PostgreSQL was deployed without a PersistentVolume and PersistentVolumeClaim.

The database data was stored in temporary container storage.

When the original PostgreSQL pod was deleted, that storage was lost. The replacement pod started with a fresh database.

### Result

Database data loss was successfully demonstrated.

**Key learning:** Kubernetes can recreate a database pod, but recreating the pod does not automatically restore its data. Persistent storage is required to retain database data across pod replacement.

## 14. Important Kubernetes Concepts Learned

| Concept | Practical Understanding |
|---|---|
| Kubernetes Cluster | Environment used to manage containerized applications |
| Amazon EKS | AWS-managed Kubernetes control plane |
| EC2 Worker Nodes | Machines that run Kubernetes workloads |
| Namespace | Logical separation of Kubernetes resources |
| Pod | Smallest deployable Kubernetes unit |
| Deployment | Manages application pods and replicas |
| Replicas | Multiple instances of the application |
| ConfigMap | Stores non-sensitive configuration |
| Secret | Stores sensitive configuration data |
| Service | Provides stable networking for pods |
| Kubernetes DNS | Enables service-to-service communication |
| Port Forwarding | Provides local access to a Kubernetes Service |
| Scheduler | Assigns pods to available worker nodes |
| Self-Healing | Recreates deleted pods managed by a Deployment |
| Persistent Storage | Preserves data beyond the lifetime of a pod |

## 15. Day 2 Completion Checklist

- [x] Accessed the AWS EKS cluster.
- [x] Verified Kubernetes worker nodes.
- [x] Created and used the `vilas` namespace.
- [x] Reused the optimized Docker image from Day 1.
- [x] Configured Kubernetes ConfigMaps and Secrets.
- [x] Deployed PostgreSQL.
- [x] Deployed ClaimDesk using a Kubernetes Deployment.
- [x] Configured two ClaimDesk replicas.
- [x] Connected ClaimDesk to PostgreSQL using Kubernetes Service DNS.
- [x] Resolved the pod scheduling capacity issue.
- [x] Verified application health.
- [x] Seeded four sample claims.
- [x] Retrieved claims through the API.
- [x] Deleted an application pod and verified self-healing.
- [x] Deleted the PostgreSQL pod and observed data loss.
- [x] Verified the replacement PostgreSQL pod started with an empty database.

## 16. Final Conclusion

Successfully deployed the ClaimDesk application on Amazon EKS using the optimized Docker image created on Day 1.

Configured Kubernetes Deployments, Services, ConfigMaps, Secrets, and PostgreSQL. Verified application functionality by inserting and retrieving sample claims through the API.

Tested Kubernetes self-healing by deleting an application pod and observing its automatic replacement.

Also tested PostgreSQL pod deletion and demonstrated why persistent storage is necessary for database workloads.

This practical exercise provided hands-on experience with deploying and managing containerized applications in a cloud-based Kubernetes environment.

**Day 2 – Kubernetes on AWS EKS: COMPLETED.**