# Day 1 – ClaimDesk Containerization, Docker Image Optimization and Security Hardening

## 1. Executive Summary

As part of Day 1 of the FDE training assignment, I worked on containerizing the ClaimDesk application using Docker and improving its image efficiency and runtime security.

The primary objective was to understand how an application can be packaged into a Docker image, optimized for deployment, and executed using production-oriented container practices.

I initially built the application using the original Dockerfile to establish a baseline. I then modified the Dockerfile by introducing a lightweight Python base image, multi-stage build techniques, selective file copying, non-root execution, and a container health-check configuration.

The resulting optimized image demonstrated a significant reduction in image size while also supporting non-root execution.

## 2. Objectives

The major objectives of this task were:

- Set up an Ubuntu environment on AWS EC2.
- Clone and explore the ClaimDesk application repository.
- Build the original Docker image and establish a baseline.
- Optimize the Dockerfile to reduce image size.
- Exclude unnecessary files using `.dockerignore`.
- Improve container security by avoiding root-user execution.
- Configure a Docker health check.
- Compare the original and optimized images.
- Prepare the optimized image for distribution through Docker Hub.

## 3. Environment and Infrastructure Setup

I created an Ubuntu-based Amazon EC2 instance and connected to it through the AWS console.

The EC2 instance provided the Linux environment required to execute Docker commands and work with the application repository.

**Environment details:**

| Component | Configuration |
|---|---|
| Cloud provider | AWS |
| Compute service | Amazon EC2 |
| Operating system | Ubuntu 24.04 |
| Container platform | Docker |
| Application | ClaimDesk |
| Source control | GitHub |
| Image registry target | Docker Hub |

**Repository:**

`https://github.com/binduchandanam/k-square-learner-repo.git`

**Commands used:**

```bash
git clone https://github.com/binduchandanam/k-square-learner-repo.git
cd k-square-learner-repo/claims-app
ls
```

The `claims-app` directory contains the Dockerfile, application source, dependencies, tests, Kubernetes configuration, and supporting scripts.

## 4. Building the Original Docker Image

Before making any optimization changes, I built the application using its original Dockerfile.

This established a baseline that could be compared against the optimized image.

**Commands:**

```bash
docker build -t claimdesk:before .
docker images
```

The original image was recorded with the following measurements:

- Disk usage: 1.75 GB
- Content size: 456 MB

This baseline helped quantify the impact of the subsequent Dockerfile improvements.

## 5. Dockerfile Optimization

After establishing the baseline, I modified the Dockerfile to improve image efficiency, reduce unnecessary dependencies in the final image, and strengthen container security.

The following improvements were introduced:

### 5.1 Lightweight Base Image

Changed the Python base image from:

`python:3.12`

to:

`python:3.12-slim`

The slim variant provides a smaller starting image by excluding many packages and utilities that are not required by the application.

### 5.2 Multi-Stage Build

Introduced a multi-stage Docker build to separate dependency installation from the final runtime image.

This approach helps avoid carrying unnecessary build-related components into the final application image.

### 5.3 Selective File Copying

Configured the Docker build to copy only the required application files into the final image.

This reduces unnecessary content and helps keep the runtime environment focused on application execution.

### 5.4 Non-Root User Execution

Created a dedicated application user and configured the container to execute under that user instead of the default root user.

This follows the principle of least privilege and reduces the security risks associated with running application processes with unnecessary privileges.

### 5.5 Port Configuration

Added port 8000 as the application's container port declaration.

### 5.6 Health Check

Added a Docker `HEALTHCHECK` instruction to check the application's health through its `/health` endpoint.

This provides Docker with a mechanism to determine whether the application is healthy.

## 6. Creating the .dockerignore File

Created a `.dockerignore` file to prevent unnecessary files and directories from being included in the Docker build context.

The following entries were added:

```text
.git
tests/
k8s/
__pycache__/
*.pyc
```

**Why this matters:**

- Avoids copying Git history into the build context.
- Excludes test files from the runtime image build context.
- Excludes Kubernetes configuration files that are not required by the application image.
- Prevents Python cache files from being included.
- Reduces unnecessary build-context content.

This helps make Docker builds cleaner and more efficient.

## 7. Building the Optimized Docker Image

After modifying the Dockerfile and creating `.dockerignore`, I built a new image.

**Command:**

```bash
docker build -t claimdesk:day1 .
```

Then I inspected the available images:

```bash
docker images
```

The image measurements recorded during the latest verification were:

- Original image (`claimdesk:before`): 1.75 GB disk usage.
- Optimized image (`claimdesk:day1`): 278 MB disk usage.

The Docker image listing also showed content sizes of 456 MB and 66.6 MB, respectively.

## 8. Runtime Security Verification

To verify that the optimized image was configured to run as a non-root user, I executed:

```bash
docker run --rm claimdesk:day1 whoami
```

**Output:**

```text
service
```

This confirmed that the optimized container executes under the `service` user rather than the root user.

Running containers with a dedicated non-root user is an important container security practice.

## 9. Docker Image Comparison

The following table compares the original and optimized images using the Docker CLI measurements.

| Metric | Original | Optimized |
|---|---:|---:|
| Image tag | `claimdesk:before` | `claimdesk:day1` |
| Disk usage | 1.75 GB | 278 MB |
| Content size | 456 MB | 66.6 MB |

**Disk usage reduction:**

Approximately 84.1%.

This demonstrates the impact of using a lightweight base image, multi-stage builds, and selective file copying.

## 10. Docker Hub Image Distribution

Docker Hub was selected as the target image registry for publishing the optimized container image.

The intended workflow is:

1. Authenticate with Docker Hub.
2. Tag the local optimized image using the Docker Hub repository name.
3. Push the tagged image to the remote repository.

**Commands:**

```bash
docker login -u binduchandanam

docker tag claimdesk:day1 binduchandanam/claimdesk:day1

docker push binduchandanam/claimdesk:day1
```

The optimized image should be considered published only after the push completes successfully.

## 11. Key Learnings

Through this assignment, I gained practical experience in:

- Creating and connecting to an AWS EC2 instance.
- Working with Ubuntu Linux.
- Cloning and exploring a GitHub repository.
- Understanding Docker images and containers.
- Building Docker images using Dockerfiles.
- Reducing image size through lightweight base images.
- Applying multi-stage Docker builds.
- Using `.dockerignore` to exclude unnecessary files.
- Running containers using non-root users.
- Configuring Docker health checks.
- Comparing Docker image sizes.
- Understanding image tagging and container registry workflows.

## 12. Pending Work and Scope

The work documented above was performed using AWS EC2 and Docker.

The original assignment also specifies Google Cloud infrastructure components, including:

- Google Cloud VM.
- Google Kubernetes Engine (GKE).
- Google Artifact Registry.

These Google Cloud-specific deliverables remain separate from the AWS EC2 and Docker Hub work documented here.

The next stage is to complete the remaining infrastructure and deployment requirements specified in the official assignment.

## Conclusion

Day 1 provided hands-on experience in containerizing the ClaimDesk application and improving its Docker image efficiency.

The most important outcome was the reduction in Docker image disk usage from 1.75 GB to 278 MB, along with verification that the optimized container executes using a non-root user.

This exercise helped establish a foundation for understanding container optimization, security practices, and application deployment workflows.