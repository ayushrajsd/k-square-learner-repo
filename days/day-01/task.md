# Day 1 task: run ClaimDesk the way production runs

**Client situation.** Meridian Mutual's IT head, Ramesh Iyer: "Your claims app runs on your laptop. Ours has to run for 40 claims handlers, every working day. Show me it can."

**Where you work:** the terminal of your VM (`fde-vm`), in your own Google Cloud project. Open it with the **SSH** button in Compute Engine, VM instances.
**Time:** about 2.5 hours.

## Step 0: get ready (5 minutes)

**Setup not done yet?** Follow [SETUP.md](../../SETUP.md) first (about 40 minutes, much of it waiting). You are ready when `bash scripts/check-setup.sh` shows all OK and `kubectl get nodes` shows 2 nodes Ready. Then continue below.

**Setup already done?** Skip SETUP.md. In the Google Cloud website, open **Compute Engine**, then **VM instances**. Tick `fde-vm`, click **Start / Resume**, wait for the green tick, then click **SSH**. In the VM terminal, run one command at a time:

```
gcloud container clusters resize fde --zone asia-south1-a --num-nodes 2 --quiet
```

```
cd ~/fde
```

```
git fetch --tags --force
```

```
git checkout day-01-start
```

```
cd claims-app
```

You are ready when `kubectl get nodes` shows 2 nodes Ready. If anything fails, run `bash ~/fde/scripts/check-setup.sh` and see [SETUP.md](../../SETUP.md).

All commands below run from `~/fde/claims-app`. Wherever you see `YOUR_PROJECT_ID`, use your own Project ID (`gcloud config get-value project` prints it).

## What to build

**How to edit files:** `nano FILENAME` opens a file in the terminal. Use the arrow keys to move, type to change, **Ctrl + O** then **Enter** to save, and **Ctrl + X** to close. To create a new file, use `nano` with the new name.

1. **First, measure the starter image.** Before you change anything, build the starter Dockerfile:
   ```
   docker build -t claimdesk:before .
   ```
   ```
   docker images
   ```
   Note the SIZE of `claimdesk:before`. You need it for notes.md.

   **Then fix the Dockerfile** in `claims-app/` so that:
   - it uses a small base image and a multi-stage build (tools to build in one stage, only what is needed to run in the final stage);
   - only the files the app needs are copied (add a `.dockerignore`);
   - the app runs as a non-root user;
   - Docker can tell if the app is alive (a `HEALTHCHECK` that calls `/health`).

   **Hints**, in the order the lines appear in your new Dockerfile (this is the one shown in class):
   - Stage 1: `FROM python:3.12-slim AS build`, then copy only `requirements.txt` and install the packages into a separate folder: `RUN pip install --no-cache-dir --prefix=/install -r requirements.txt`.
   - Stage 2: `FROM python:3.12-slim` again and `WORKDIR /app`, then `COPY --from=build /install /usr/local` to bring over only the installed packages.
   - Copy only the code: `COPY app ./app` and `COPY scripts ./scripts`.
   - Add a user and switch to it: `RUN useradd --create-home appuser`, then `USER appuser`.
   - `EXPOSE 8000`, then the health check. The slim image has no curl, so use Python:
     ```
     HEALTHCHECK --interval=30s --timeout=3s CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health', timeout=2)" || exit 1
     ```
   - Keep the last line (`CMD ["uvicorn", ...]`) as it is.
   - `.dockerignore` is a new file next to the Dockerfile. List what the image does not need, one per line: `.git`, `tests/`, `k8s/`, `__pycache__/`, `*.pyc`.
2. **Build and check it locally, then send it to your registry:**
   ```
   docker build -t claimdesk:day1 .
   ```
   This builds your fixed image on your VM, so you can check its size and user.
   ```
   docker images
   ```
   Note the SIZE of `claimdesk:day1` and compare it with `claimdesk:before`.
   ```
   docker run --rm claimdesk:day1 whoami
   ```
   This starts the image once and prints the user it runs as. It should not say `root`.
   Now send it to your registry. First give the image its full registry address (a second name for the same image):
   ```
   docker tag claimdesk:day1 asia-south1-docker.pkg.dev/$(gcloud config get-value project)/claimdesk/claimdesk:day1
   ```
   ```
   docker push asia-south1-docker.pkg.dev/$(gcloud config get-value project)/claimdesk/claimdesk:day1
   ```
   The push uploads the image to your registry in Mumbai and ends with a `digest: sha256:...` line. If it says `unauthenticated` or `denied`, run `gcloud auth configure-docker asia-south1-docker.pkg.dev --quiet` and push again.
3. **Kubernetes files.** The starter files are in `claims-app/k8s/`, the same ones shown in class. Open each one with `nano` (for example `nano k8s/config.yaml`) and read its comments. There are **3 TODO lines** to complete:
   - `k8s/config.yaml` (a ConfigMap and a Secret): **TODO 1**, choose a database password and put it in both places marked `CHANGE_ME`. Use only letters and numbers.
   - `k8s/postgres.yaml` (the database): complete already. Read it; nothing to change.
   - `k8s/app.yaml` (the app): **TODO 2**, set `replicas` to 2. **TODO 3**, put your Project ID in the image address. This command does TODO 3 for you:
     ```
     sed -i "s/YOUR_PROJECT_ID/$(gcloud config get-value project)/" k8s/app.yaml
     ```
   Check that no `CHANGE_ME` or `YOUR_PROJECT_ID` is left (this should print nothing):
   ```
   grep -rn "CHANGE_ME\|YOUR_PROJECT_ID" k8s/
   ```
4. **Deploy and prove it.** Send the settings and the database first:
   ```
   kubectl apply -f k8s/config.yaml -f k8s/postgres.yaml
   ```
   Then the app:
   ```
   kubectl apply -f k8s/app.yaml
   ```
   ```
   kubectl get pods -o wide
   ```
   Run it again until all 3 pods show `Running` (about a minute). Then open a tunnel to the app:
   ```
   kubectl port-forward svc/claimdesk 8080:80
   ```
   port-forward keeps running in this window; leave it open. Open a second terminal: click **SSH** on `fde-vm` again. Run these in the new window:
   ```
   cd ~/fde/claims-app
   ```
   ```
   python scripts/seed.py http://localhost:8080
   ```
   ```
   curl localhost:8080/claims
   ```
   You should see the 4 sample claims.
5. **Break it on purpose** (second SSH window). Delete one app pod, using a NAME from `kubectl get pods`:
   ```
   kubectl delete pod NAME
   ```
   ```
   kubectl get pods -o wide
   ```
   Then delete the database pod the same way (its NAME starts with `postgres`), and read the claims again:
   ```
   kubectl delete pod NAME
   ```
   ```
   curl localhost:8080/claims
   ```
   If curl says `Couldn't connect to server`, port-forward stopped (it does when the pod it was attached to is deleted). Run it again in the first SSH window, then repeat the curl.

## Show that it works

Keep notes as you go (in a text file on your laptop, or anywhere you like). You hand them in at the end. Your notes answer three things:
- the size of your image before and after (from `docker images`), and the user it runs as (`docker run --rm claimdesk:day1 whoami`);
- the output of `kubectl get pods -o wide` before and after you delete one app pod, and one sentence on what happened (look at the NODE column too);
- what happened to the claims when you deleted the Postgres pod, and why (you will fix this on Days 2 and 4).

## Done when

- [ ] Image is multi-stage, runs as a non-root user and has a health check
- [ ] Your image is in your `claimdesk` registry (`gcloud artifacts docker images list asia-south1-docker.pkg.dev/YOUR_PROJECT_ID/claimdesk`)
- [ ] `kubectl get pods` shows 2 app pods and 1 Postgres pod running
- [ ] `GET /claims` through port-forward returns the 4 sample claims
- [ ] A deleted app pod is replaced without you doing anything
- [ ] `notes.md` answers the three questions above
- [ ] Your work is in your own copy of the repo on GitHub (next section)

## Hand in your work (on github.com, about 5 minutes)

**How this is graded:** the AI Companion grades your Day 1 work from your fork: `days/day-01/notes.md` and the files below. Use these exact file names: a missing file has nothing to grade.

You do this in your browser, on your own copy (fork) of the repo, not in the VM terminal. If you have not made your fork yet, see "Your own copy on GitHub" in SETUP.md.

1. Open your fork: `https://github.com/YOUR_GITHUB_USERNAME/k-square-learner-repo`.
2. **Your notes:** click **Add file**, then **Create new file**. Name it `days/day-01/notes.md`, paste your notes, and click **Commit changes**.
3. **Your Dockerfile:** open `claims-app/Dockerfile`, click the pencil icon (**Edit**), replace everything with your Dockerfile, and click **Commit changes**. To copy it: run `cat Dockerfile` in the VM terminal, and select the text it prints with your mouse: in the SSH window, selecting text copies it. (Do not press Ctrl + C in the terminal: there it stops a command.)
4. **Your .dockerignore:** click **Add file**, then **Create new file**. Name it `claims-app/.dockerignore`, paste yours (copy it the same way, with `cat .dockerignore`), and click **Commit changes**.
5. **Your app.yaml:** open `claims-app/k8s/app.yaml`, click the pencil icon, replace everything with yours (`cat k8s/app.yaml`), and click **Commit changes**. If the file is not in your fork, use **Add file**, then **Create new file**, with the name `claims-app/k8s/app.yaml`. Do not upload `config.yaml`: it holds your password.
6. Share the link to your fork as your program team asks.

## Before you log off

Stop your cluster's machines and your VM so they do not cost money overnight (see "Every day" in SETUP.md). Stop the port-forward first (Ctrl + C in its window), then:

```
gcloud container clusters resize fde --zone asia-south1-a --num-nodes 0 --quiet
```

```
sudo poweroff
```

## If you are stuck

1. Read the error message: it usually names the problem.
2. Check the troubleshooting table at the end of SETUP.md.
3. A pod is not `Running`? Run `kubectl describe pod NAME` and read the last lines (Events). `ImagePullBackOff` means the image address in `k8s/app.yaml` is wrong; `CrashLoopBackOff` means the app keeps failing, so check `kubectl logs NAME`.
4. Still stuck after 15 minutes? Ask for help, and share the command you ran, the full error message and your Project ID.

The solution is tagged `day-01-solution` and is where Day 2 starts.
