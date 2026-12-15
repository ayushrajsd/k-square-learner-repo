# Day 2 – ClaimDesk Deployment on AWS EKS and Kubernetes Failure Testing

## 1. Objective

My objective was to deploy and verify the ClaimDesk application on Amazon Elastic Kubernetes Service (Amazon EKS) using the Docker image stored in Amazon Elastic Container Registry (Amazon ECR).

I worked on configuring Kubernetes resources for the ClaimDesk application and PostgreSQL database. I also explored Kubernetes networking, application connectivity, worker node capacity and pod lifecycle management.

As part of the practical implementation, I tested the application using port forwarding and API requests. I also performed failure experiments by deleting application and database pods to understand Kubernetes self-healing behaviour and the importance of persistent storage.

## 2. What I Achieved

1. Connected to the existing Amazon EKS cluster using AWS CLI and kubeconfig.
2. Verified the registered worker nodes and their Kubernetes status.
3. Inspected the Kubernetes configuration and resource requirements.
4. Configured ConfigMap and Secret resources for ClaimDesk.
5. Configured the PostgreSQL Deployment and its storage.
6. Configured the ClaimDesk Deployment with two desired replicas.
7. Used the optimized Docker image stored in Amazon ECR.
8. Applied the Kubernetes manifests to deploy the application.
9. Inspected Pods, Deployments, ReplicaSets and Services.
10. Investigated Pending pods and worker node scheduling limitations.
11. Accessed ClaimDesk through Kubernetes port forwarding.
12. Verified the application health endpoint.
13. Prepared a Python virtual environment for the database seed script.
14. Installed the required `httpx` dependency.
15. Executed the sample-data initialization workflow.
16. Tested the claims API using curl.
17. Deleted an application pod to observe Kubernetes self-healing.
18. Observed Kubernetes attempting to create replacement application pods.
19. Investigated the impact of limited worker node capacity on replacement pod scheduling.
20. Deleted the PostgreSQL pod to understand database storage behaviour.
21. Identified the limitations of using `emptyDir` for database persistence.

## 3. AWS and Kubernetes Environment

| Resource | Configuration |
|---|---|
| Cloud Provider | Amazon Web Services |
| Region | `ap-southeast-2` |
| EKS Cluster | `vilas-cluster` |
| Node Group | `vilas-nodegroup` |
| Instance Type | `t3.micro` |
| ECR Image | `vilas-nginx:latest` |
| Worker Nodes Observed | 3 |
| ClaimDesk Desired Replicas | 2 |
| Application Container Port | 8000 |
| Kubernetes Service Port | 80 |
| Local Forwarded Port | 8080 |
| Database | PostgreSQL |

## 4. Step-by-Step Implementation

### Step 1: Configure Kubernetes Access

I started by connecting to the existing EKS cluster using the AWS CLI.

I used the `aws eks update-kubeconfig` command to update the local Kubernetes configuration.

```bash
aws eks update-kubeconfig \
  --name vilas-cluster \
  --region ap-southeast-2
```

This command retrieves the cluster connection information and updates the kubeconfig file.

The kubeconfig file allows `kubectl` to communicate with the EKS cluster.

After configuring access, I verified the connection by checking the worker nodes.

```bash
kubectl get nodes -o wide
```

The command displayed the registered worker nodes along with their status, internal IP addresses and other node information.

### Step 2: Verify Kubernetes Resources

After connecting to the cluster, I inspected the existing Kubernetes resources.

```bash
kubectl get nodes
kubectl get pods -o wide
kubectl get deployments
kubectl get services
kubectl get replicasets
```

These commands helped me understand the current cluster state.

I checked whether the worker nodes were ready and whether the application and database pods were running.

I also inspected ReplicaSets to understand how Kubernetes maintains the required number of application replicas.

This was useful during the later failure experiments because the ReplicaSet is responsible for creating replacement pods when an existing managed pod is deleted.

### Step 3: Configure ConfigMap and Secret

I configured the application settings using Kubernetes ConfigMaps and Secrets.

The ConfigMap was named `claimdesk-config` and contained the non-sensitive application configuration.

The application used the `APP_ENV` environment variable to obtain its environment configuration.

I also configured a Kubernetes Secret named `claimdesk-secret` to provide the database connection information.

The `DATABASE_URL` environment variable referenced the Secret.

This approach helped separate application configuration from the Docker image.

It also avoided directly hardcoding database credentials inside the application Deployment.

The configuration resources were applied using:

```bash
kubectl apply -f k8s/config.yaml
```

I learned that ConfigMaps and Secrets allow applications to receive configuration values at runtime without requiring a new Docker image for every configuration change.

### Step 4: Deploy PostgreSQL

Next, I configured and deployed PostgreSQL as a separate Kubernetes workload.

PostgreSQL acts as the database for the ClaimDesk application and stores the claim-related records.

I applied the PostgreSQL manifest using:

```bash
kubectl apply -f k8s/postgres.yaml
```

I checked the database pod status using:

```bash
kubectl get pods -o wide
```

I also examined the database storage configuration.

The PostgreSQL data directory was mounted using an `emptyDir` volume at:

`/var/lib/postgresql/data`

An `emptyDir` volume provides temporary storage associated with a pod.

I understood that this storage is not suitable for database data that must survive pod deletion because the volume is removed along with the pod.

This configuration became important during the PostgreSQL failure experiment.

### Step 5: Deploy ClaimDesk Application

After configuring PostgreSQL and the application settings, I deployed ClaimDesk using its Kubernetes Deployment manifest.

The application Deployment was named `claimdesk` and was configured with two desired replicas.

It used the Docker image stored in Amazon ECR.

```text
123329680452.dkr.ecr.ap-southeast-2.amazonaws.com/vilas-nginx:latest
```

The container exposed port `8000`.

The Deployment also referenced the ConfigMap and Secret to obtain the required environment variables.

I applied the application manifest using:

```bash
kubectl apply -f k8s/app.yaml
```

I then checked the application pods and Deployment status.

```bash
kubectl get deployments
kubectl get pods -o wide
```

This helped me verify whether Kubernetes had created the application pods and whether they had reached the Running and Ready states.

### Step 6: Inspect Worker Node Capacity and Pending Pods

While inspecting the application Deployment, I observed that some replacement application pods remained in the Pending state.

To understand the reason, I inspected the worker node details.

```bash
kubectl describe nodes
```

The output showed the pod capacity configured for each worker node.

I also inspected the individual pod details.

```bash
kubectl describe pod <pod-name>
```

The scheduling information indicated that the available worker nodes could not accommodate additional pods because of pod capacity limitations.

The scheduler reported:

```text
0/3 nodes are available: 3 Too many pods.
```

This helped me understand that a pod can be successfully created as a Kubernetes resource but may still remain Pending if no suitable worker node is available.

I also understood the difference between the desired replica count and the number of replicas that are actually ready.

The Deployment controller attempts to maintain the desired number of replicas, but the scheduler still requires sufficient worker node capacity to run them.

### Step 7: Access ClaimDesk Using Port Forwarding

After deploying the application, I tested its connectivity through the Kubernetes Service.

The ClaimDesk Service exposed port `80` and forwarded requests to the application container port `8000`.

I used port forwarding to access the Service locally.

```bash
kubectl port-forward svc/claimdesk 8080:80
```

This established the following connection:

```text
Localhost:8080
       |
       v
ClaimDesk Kubernetes Service:80
       |
       v
ClaimDesk Application Pod:8000
```

I kept the port-forwarding process active and used another terminal to send requests.

First, I verified the application health endpoint.

```bash
curl http://localhost:8080/health
```

The response was:

```json
{
  "status": "ok"
}
```

This confirmed that the health endpoint was accessible through the Kubernetes Service.

It also helped verify the connection between the local environment, Kubernetes Service and application pod.

### Step 8: Prepare Python Virtual Environment

While preparing to execute the database seed script, I encountered a missing Python dependency.

The initial execution reported that the `httpx` module was not available.

I first used `python3` because the default `python` command was unavailable in the environment.

I also encountered a restriction while attempting to install packages directly into the system-managed Python environment.

To avoid modifying system Python packages, I created an isolated virtual environment.

```bash
python3 -m venv .venv
```

I activated the virtual environment using:

```bash
source .venv/bin/activate
```

After activation, I installed the required dependency.

```bash
python -m pip install httpx
```

The virtual environment allowed me to install the project dependency separately from the operating system's Python packages.

This helped me understand the importance of dependency isolation when working with Python applications on Ubuntu.

### Step 9: Execute Database Seed Script

After preparing the Python environment and installing `httpx`, I proceeded with the sample-data initialization workflow.

The seed script was executed using:

```bash
python scripts/seed.py http://localhost:8080
```

The script was designed to communicate with the ClaimDesk application through its API endpoint.

This step was intended to initialize sample claim records for testing.

The local application URL was passed as an argument so that the script could communicate with the application through the active port-forwarding connection.

### Step 10: Verify Claims API

After the seed operation, I used the claims endpoint to test the application.

```bash
curl http://localhost:8080/claims
```

This request helped me verify whether the application could process an API request through the Kubernetes Service.

The request flow was:

```text
curl command
     |
     v
localhost:8080
     |
     v
Kubernetes Service
     |
     v
ClaimDesk Application
     |
     v
PostgreSQL Database
```

This test helped me understand that checking the pod status alone is not sufficient to confirm application functionality.

An application-level API request is also required to verify that the service is accessible and can handle requests.

### Step 11: Test Application Pod Failure and Self-Healing

After completing the application verification activities, I performed a failure experiment.

The objective was to understand how Kubernetes responds when an application pod is deleted.

The ClaimDesk Deployment was configured with two desired replicas.

I deleted an existing application pod using:

```bash
kubectl delete pod <claimdesk-pod-name>
```

After deleting the pod, I checked the pod list again.

```bash
kubectl get pods -o wide
```

I observed that Kubernetes detected the missing application pod and attempted to create a replacement.

This behaviour is managed through the ReplicaSet controller.

The ReplicaSet continuously compares the actual number of matching pods with the desired replica count.

When a pod is deleted, the actual count decreases, so the ReplicaSet attempts to create another pod.

The replacement pod receives a new identity and may also receive a different IP address.

During this experiment, some replacement pods remained in the Pending state because of the worker node capacity limitation.

This demonstrated that Kubernetes self-healing and successful pod scheduling are separate operations.

The controller can create a replacement pod, but the scheduler still requires an available worker node with sufficient capacity.

### Step 12: Investigate Replacement Pod Scheduling

I further inspected the application Deployment and ReplicaSet status.

```bash
kubectl get deployments
kubectl get replicasets
kubectl get pods -o wide
```

I observed that the new ReplicaSet was attempting to maintain the desired replica count.

However, some newly created pods could not be scheduled because of the available pod capacity on the worker nodes.

This helped me understand why a Deployment rollout may not complete even when Kubernetes has successfully created replacement pod objects.

I also learned that deleting additional Pending pods does not solve a scheduling problem because the ReplicaSet simply attempts to create replacements again.

The correct approach is to inspect scheduling events and available node resources.

### Step 13: PostgreSQL Pod Failure Experiment

After the application pod experiment, I performed a similar test on PostgreSQL.

The objective was to understand whether the database data would remain available after the database pod was deleted.

I inspected the PostgreSQL pod and its storage configuration.

The PostgreSQL data directory used an `emptyDir` volume.

I deleted the existing PostgreSQL pod using:

```bash
kubectl delete pod <postgres-pod-name>
```

I then checked the database pod status.

```bash
kubectl get pods -o wide
```

Kubernetes attempted to create a replacement PostgreSQL pod through its managing controller.

This demonstrated that database pods can also be recreated when they are managed by Kubernetes Deployments.

However, pod recreation does not automatically guarantee database data recovery.

### Step 14: Understand the Impact of emptyDir Storage

During the PostgreSQL experiment, I examined the role of the `emptyDir` volume.

The volume was mounted at:

`/var/lib/postgresql/data`

An `emptyDir` volume is associated with the lifetime of the pod.

When the pod is deleted, its associated `emptyDir` storage is also deleted.

When a replacement pod is created, it receives a new empty volume.

Therefore, data stored only in the original `emptyDir` volume is not preserved across pod deletion.

This helped me understand the difference between application availability and database durability.

Kubernetes may successfully recreate a database pod, but the previous database records cannot be recovered from a deleted temporary volume.

### Step 15: Understand Persistent Storage

Based on the database failure experiment, I understood why persistent storage is important for database workloads.

Kubernetes provides PersistentVolumes and PersistentVolumeClaims for managing persistent storage.

A PersistentVolume represents storage available to the cluster.

A PersistentVolumeClaim is a request made by an application for persistent storage.

For Amazon EKS, Amazon EBS can be integrated through the EBS CSI driver.

The general storage flow is:

```text
PostgreSQL Pod
      |
      v
PersistentVolumeClaim
      |
      v
PersistentVolume
      |
      v
Persistent Storage
```

Using persistent storage helps database data survive pod replacement when the storage is configured and attached correctly.

This is an important consideration when moving from a basic learning deployment to a production database architecture.

## 5. Issues Encountered and Troubleshooting

### 5.1 Pending Application Pods

- Some replacement ClaimDesk pods remained in the Pending state.
- I inspected worker node details using `kubectl describe nodes`.
- I also inspected individual pods using `kubectl describe pod`.
- The scheduler reported `Too many pods`.
- I understood that worker node pod capacity was limiting additional scheduling.
- This demonstrated that replacement pod creation does not guarantee immediate execution.

### 5.2 Kubernetes Rollout Limitation

- The ClaimDesk Deployment did not complete its rollout immediately.
- The old and new ReplicaSets showed different readiness states.
- I inspected the ReplicaSet and pod status to understand the situation.
- I learned that Deployment readiness and individual pod readiness must be checked separately.

### 5.3 Python Dependency Installation

- The initial seed script execution reported a missing `httpx` module.
- The default `python` command was unavailable.
- I switched to `python3`.
- Direct installation into system Python encountered the externally managed environment restriction.
- I created a Python virtual environment.
- I activated it and installed `httpx` inside the isolated environment.

### 5.4 PostgreSQL Storage Limitation

- PostgreSQL used an `emptyDir` volume for its data directory.
- The storage was temporary and associated with the pod lifecycle.
- Deleting the PostgreSQL pod removed its associated temporary storage.
- I understood that persistent storage is required when database data must survive pod replacement.

## 6. Important Commands Used

### Kubernetes resource management

```bash
kubectl apply -f k8s/config.yaml
kubectl apply -f k8s/postgres.yaml
kubectl apply -f k8s/app.yaml

kubectl get nodes -o wide
kubectl get pods -o wide
kubectl get deployments
kubectl get services
kubectl get replicasets
```

### Kubernetes inspection and troubleshooting

```bash
kubectl describe nodes
kubectl describe pod <pod-name>
kubectl describe deployment claimdesk
kubectl rollout status deployment/claimdesk
```

### Application connectivity and testing

```bash
kubectl port-forward svc/claimdesk 8080:80

curl http://localhost:8080/health
curl http://localhost:8080/claims
```

### Python environment setup

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install httpx
```

### Application and database failure testing

```bash
kubectl delete pod <claimdesk-pod-name>
kubectl delete pod <postgres-pod-name>
kubectl get pods -o wide
```

## 7. Important Concepts Learned

| Concept | Understanding |
|---|---|
| Amazon EKS | Managed Kubernetes service used to run containerized applications. |
| Amazon ECR | Container registry used to store Docker images. |
| Worker Node | EC2 instance that provides resources for Kubernetes workloads. |
| Pod | Smallest deployable unit in Kubernetes. |
| Deployment | Maintains the desired number of application replicas. |
| ReplicaSet | Ensures that the required number of matching pods exists. |
| Service | Provides a stable network endpoint to access application pods. |
| ConfigMap | Stores non-sensitive application configuration. |
| Secret | Stores sensitive configuration values. |
| Scheduler | Assigns pending pods to suitable worker nodes. |
| Pending Pod | A pod that has not yet reached the Running state. |
| Port Forwarding | Allows local access to a Kubernetes resource. |
| Virtual Environment | Provides an isolated Python dependency environment. |
| API Testing | Verifies application functionality through HTTP requests. |
| Self-Healing | Kubernetes attempts to replace missing or failed managed pods. |
| emptyDir | Temporary storage associated with a pod's lifetime. |
| PersistentVolume | Represents persistent storage available to the cluster. |
| PersistentVolumeClaim | Requests persistent storage for an application. |

## 8. Final Outcome

By the end of Day 2, I gained practical experience working with Kubernetes resources on Amazon EKS.

I configured the ClaimDesk application and PostgreSQL deployments, connected the application to its required configuration resources and accessed it through the Kubernetes Service.

I also prepared the Python environment required for the seed script and worked on API-level verification.

The application pod failure experiment helped me understand how Kubernetes uses ReplicaSets to create replacement pods. It also showed me how worker node capacity can affect the scheduling of replacement pods.

The PostgreSQL failure experiment helped me understand why temporary storage is not suitable for database workloads that require durable data.

Overall, I gained practical knowledge of Kubernetes deployments, networking, configuration management, troubleshooting, scheduling, self-healing and persistent storage.

## 9. Conclusion

Day 2 helped me understand the practical process of deploying and managing an application using Kubernetes on AWS.

I learned that deploying an application involves more than creating containers. It also requires correct configuration, networking, resource allocation, application verification and storage management.

The failure experiments were particularly useful because they helped me understand how Kubernetes responds to pod deletion and why database persistence must be handled separately from pod availability.

This exercise strengthened my understanding of container orchestration and gave me practical exposure to managing application workloads on Amazon EKS.