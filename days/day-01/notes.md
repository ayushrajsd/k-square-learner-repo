# ClaimDesk – Day 1 Deployment Documentation

## 1. Project Overview

**Project:** ClaimDesk  
**Task:** Run ClaimDesk like a production application using Docker.  
**Server:** AWS EC2 – Ubuntu  
**Working Directory:** `~/fde/claims-app`  
**Docker Hub Username:** `nithinrock`  
**Docker Hub Repository:** `nithinrock/claims-app`  
**Image Tag:** `latest`

### Objective

The objective is to containerize the ClaimDesk application, build a Docker image, and publish it to Docker Hub so that it can be deployed consistently across environments.

---

## 2. Files Modified and Added

| File | Operation | Description |
|---|---|---|
| Dockerfile | Created/modified | Defines the Docker image build process |
| .dockerignore | Created/modified | Excludes unnecessary files from Docker build context |
| notes.md | Added | Documents the deployment process |

No confirmed application source-code changes are included in this documentation.

---

## 3. Dockerfile

### Purpose

The Dockerfile contains instructions required to package the ClaimDesk application and its dependencies into a Docker image.

### Dockerfile design

The Dockerfile discussed for ClaimDesk uses:

- Python 3.12 slim base image.
- Multi-stage Docker build.
- Virtual environment for Python dependencies.
- Non-root application user (`appuser`).
- Application and scripts copied into the runtime image.
- Port 8000 exposed.
- Health check using `/health`.
- Uvicorn to start the application.

### Dockerfile content

The following is a reconstructed version of the discussed design. Compare it with your actual `Dockerfile` before replacing anything.

```dockerfile
# Stage 1: Build dependencies
FROM python:3.12-slim AS builder

WORKDIR /app

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN python -m venv /opt/venv

ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt


# Stage 2: Runtime image
FROM python:3.12-slim AS runtime

WORKDIR /app

ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

COPY --from=builder /opt/venv /opt/venv

RUN groupadd --gid 10001 appuser && \
    useradd --uid 10001 --gid 10001 \
    --create-home --shell /usr/sbin/nologin appuser

COPY --chown=appuser:appuser app ./app
COPY --chown=appuser:appuser scripts ./scripts

USER appuser

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s \
    --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

**Important:** Check your actual application entry point, requirements file and directory structure. The above is a documentation reconstruction, not a verified copy of the file on your EC2 server.

---

## 4. .dockerignore

### Purpose

The `.dockerignore` file prevents unnecessary files from being included in the Docker build context.

### File content

```dockerignore
.git

tests/

k8s/

__pycache__/

*.pyc

.env

.env.*

Dockerfile.original
```

### Explanation

| Entry | Purpose |
|---|---|
| `.git` | Excludes Git history and repository metadata |
| `tests/` | Excludes test files |
| `k8s/` | Excludes Kubernetes configuration files |
| `__pycache__/` | Excludes Python cache directories |
| `*.pyc` | Excludes compiled Python files |
| `.env` | Excludes environment variables |
| `.env.*` | Excludes environment-specific files |
| `Dockerfile.original` | Excludes the original backup Dockerfile |

**Security:** Environment files should not be copied into Docker images because they may contain passwords, API keys and database credentials.

---

## 5. Navigate to the ClaimDesk directory

Command:

```bash
cd ~/fde/claims-app
```

Verify the current directory:

```bash
pwd
```

List project files:

```bash
ls -la
```

---

## 6. Docker Installation Verification

Check Docker version:

```bash
docker --version
```

Check Docker information:

```bash
docker info
```

These commands verify that Docker is installed and accessible.

---

## 7. Docker Image Building

Build the ClaimDesk Docker image:

```bash
docker build -t claims-app:latest .
```

### Explanation

- `docker build`: Builds a Docker image.
- `-t`: Assigns a name and tag.
- `claims-app`: Image name.
- `latest`: Image tag.
- `.`: Uses the current directory as the build context.

Verify available images:

```bash
docker images
```

### Images observed during the task

| Image | Tag |
|---|---|
| claim | latest |
| claimdesk | day1 |
| claims-app | latest |

The image selected for the Docker Hub workflow was:

```text
claims-app:latest
```

---

## 8. Docker Network Creation

A Docker network was created for ClaimDesk:

```bash
docker network create claim-network
```

Docker returned a network ID, confirming that the network was created.

Verify the network:

```bash
docker network ls
```

Inspect the network:

```bash
docker network inspect claim-network
```

### Why do we need a Docker network?

A Docker network allows containers to communicate with one another.

For example:

- ClaimDesk application container.
- PostgreSQL database container.
- Other supporting services.

Containers attached to the same user-defined bridge network can communicate using container names.

---

## 9. Docker Hub Authentication

### Docker Hub username

```text
nithinrock
```

Login command:

```bash
docker login -u nithinrock
```

At the password prompt, enter your Docker Hub Personal Access Token.

Successful login:

```text
Login Succeeded
```

**Security note:** Never store your Docker Hub access token in this documentation or upload it to GitHub. Revoke any token exposed in chat or other public locations and generate a replacement.

---

## 10. Tagging the Docker Image

Docker Hub image naming format:

```text
USERNAME/REPOSITORY:TAG
```

Tag the ClaimDesk image:

```bash
docker tag claims-app:latest nithinrock/claims-app:latest
```

Verify the tagged image:

```bash
docker images
```

Expected image name:

```text
nithinrock/claims-app:latest
```

---

## 11. Pushing the Image to Docker Hub

Push the image:

```bash
docker push nithinrock/claims-app:latest
```

Docker uploads the image layers to Docker Hub.

Verify the repository:

https://hub.docker.com/repositories

Expected repository:

```text
nithinrock/claims-app
```

---

## 12. Pulling the Image from Docker Hub

To download the published image:

```bash
docker pull nithinrock/claims-app:latest
```

This verifies that the image can be retrieved from Docker Hub.

---

## 13. Useful Docker Commands

| Command | Purpose |
|---|---|
| `docker --version` | Check Docker version |
| `docker info` | Display Docker configuration |
| `docker images` | List available images |
| `docker ps` | List running containers |
| `docker ps -a` | List all containers |
| `docker network ls` | List Docker networks |
| `docker network inspect claim-network` | Inspect the ClaimDesk network |
| `docker login` | Authenticate with Docker Hub |
| `docker build` | Build an image |
| `docker tag` | Tag an image |
| `docker push` | Upload an image |
| `docker pull` | Download an image |

---

## 14. Troubleshooting

### Problem 1: gedit cannot open display

Error:

```text
Gtk-WARNING: cannot open display
```

Reason:

The EC2 server is accessed through SSH without a graphical desktop.

Solution:

Use Nano:

```bash
nano Dockerfile
```

Save using `Ctrl + O`, press Enter, and exit using `Ctrl + X`.

### Problem 2: Docker Hub authentication failure

Check:

```bash
docker login -u nithinrock
```

Use a valid Personal Access Token with the required permissions.

### Problem 3: Docker image not found

Check:

```bash
docker images
```

Rebuild if necessary:

```bash
docker build -t claims-app:latest .
```

### Problem 4: Docker push permission denied

Verify:

- Correct Docker Hub username.
- Correct repository name.
- Valid access token.
- Required write permissions.

---

## 15. Day 1 Completion Checklist

- [x] Connected to AWS EC2 Ubuntu server.
- [x] Navigated to the ClaimDesk project directory.
- [x] Worked on the Dockerfile.
- [x] Worked on the .dockerignore file.
- [x] Built Docker images.
- [x] Inspected available Docker images.
- [x] Created the `claim-network` Docker network.
- [x] Logged in to Docker Hub.
- [x] Tagged the ClaimDesk image for Docker Hub.

- [x] Confirm successful Docker Hub push.
- [x] Verify the repository on Docker Hub.
- [x] Confirm successful image pull.

---

## 16. Next Stage

### Kubernetes Deployment

Kubernetes is the next stage of the ClaimDesk deployment workflow.

The next stage will cover:

1. Kubernetes architecture.
2. Kubernetes cluster setup.
3. Deployments and ReplicaSets.
4. Running multiple ClaimDesk Pods.
5. PostgreSQL deployment.
6. Kubernetes Services.
7. Pod failure testing.
8. Automatic Pod recovery.

**Note:** Kubernetes implementation is intentionally excluded from these Day 1 Docker notes.

---

## 17. Final Summary

During Day 1, the ClaimDesk application was prepared for containerized deployment.

The Docker workflow included:

- Preparing Docker configuration files.
- Building Docker images.
- Creating a Docker network.
- Authenticating with Docker Hub.
- Tagging the application image.
- Publishing the image to Docker Hub.

The published image is intended to be used in the next stage of deployment with Kubernetes.
