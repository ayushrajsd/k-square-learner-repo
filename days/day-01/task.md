# Day 1 task: run ClaimDesk the way production runs

**Client situation.** Meridian Mutual's IT head, Ramesh Iyer: "Your claims app runs on your laptop. Ours has to run for 40 claims handlers, every working day. Show me it can."

**Where you work:** Cloud Shell, in your own Google Cloud project.
**Time:** about 3 hours.

## Step 0: setup (first 20 minutes)

Follow [SETUP.md](../../SETUP.md). You are ready when `bash scripts/check-setup.sh` shows all OK and `kubectl get nodes` shows 2 nodes Ready.

Then:

```
cd ~/fde
git checkout day-01-start
cd claims-app
source ~/fde-venv/bin/activate
```

All commands below run from `~/fde/claims-app`. Wherever you see `YOUR_PROJECT_ID`, use your own Project ID (`gcloud config get-value project` prints it).

## What to build

1. **A production-ready image.** Fix the Dockerfile in `claims-app/` so that:
   - it uses a small base image and a multi-stage build (tools to build in one stage, only what is needed to run in the final stage);
   - only the files the app needs are copied (add a `.dockerignore`);
   - the app runs as a non-root user;
   - Docker can tell if the app is alive (a `HEALTHCHECK` that calls `/health`).
2. **Build and check it locally, then send it to your registry:**
   ```
   docker build -t claimdesk:day1 .
   gcloud builds submit --tag asia-south1-docker.pkg.dev/YOUR_PROJECT_ID/claimdesk/claimdesk:day1 .
   ```
   The first line builds the image in Cloud Shell, so you can check its size and user. The second sends your folder to Google's Cloud Build, which builds the same image on Google's machines and stores it in your registry (1 to 2 minutes, ends with `SUCCESS`). We use Cloud Build because `docker push` from Cloud Shell to the registry is blocked.
3. **Kubernetes files** in `claims-app/k8s/`:
   - a Secret with the database password and a ConfigMap with `APP_ENV`;
   - Postgres: a Deployment and a Service;
   - the app: a Deployment with 2 copies (replicas) that uses your image from the registry, and a Service.
4. **Deploy and prove it.** Apply the files, open the app with `kubectl port-forward svc/claimdesk 8080:80`, and in a second Cloud Shell tab add the sample claims with `python scripts/seed.py http://localhost:8080`.

## Show that it works

Write `days/day-01/notes.md` with:
- the size of your image before and after (from `docker images`), and the user it runs as (`docker run --rm <image> whoami`);
- the output of `kubectl get pods -o wide` before and after you delete one app pod, and one sentence on what happened (look at the NODE column too);
- one sentence on what happens to the claims if the Postgres pod is deleted, and why (you will fix this on Days 2 and 4).

## Done when

- [ ] Image is multi-stage, runs as a non-root user and has a health check
- [ ] Your image is in your `claimdesk` registry (`gcloud artifacts docker images list asia-south1-docker.pkg.dev/YOUR_PROJECT_ID/claimdesk`)
- [ ] `kubectl get pods` shows 2 app pods and 1 Postgres pod running
- [ ] `GET /claims` through port-forward returns the 4 sample claims
- [ ] A deleted app pod is replaced without you doing anything
- [ ] `notes.md` answers the three questions above

## Before you log off

Scale your cluster to zero so it does not cost money overnight (see "Every day" in SETUP.md):

```
gcloud container clusters resize fde --zone asia-south1-a --num-nodes 0 --quiet
```

## If you are stuck

15 minutes on your own (SETUP.md, the Known issues page), then the cohort channel with the help template, then a mentor. The solution is tagged `day-01-solution` and is where Day 2 starts.
