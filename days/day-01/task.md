# Day 1 task: run ClaimDesk the way production runs

**Client situation.** Meridian Mutual's IT head, Ramesh Iyer: "Your claims app runs on your laptop. Ours has to run for 40 claims handlers, every working day. Show me it can."

**Start:** `git checkout day-01-start` (the app plus a basic Dockerfile).
**Time:** about 3 hours.

## Step 0: setup (first 15 minutes)

Follow [SETUP.md](../../SETUP.md). You are ready when the check passes and `kubectl get nodes` shows your `fde` node as Ready.
If your laptop is not ready after 15 minutes, use Option B (Codespaces) from SETUP.md and carry on; a mentor will help you fix your laptop later.

All commands below run from the `claims-app` folder, with your Python space active.

## What to build

1. **A production-ready image.** Fix the Dockerfile in `claims-app/` so that:
   - it uses a small base image and a multi-stage build (tools to build in one stage, only what is needed to run in the final stage);
   - only the files the app needs are copied (add a `.dockerignore`);
   - the app runs as a non-root user;
   - Docker can tell if the app is alive (a `HEALTHCHECK` that calls `/health`).
2. **Kubernetes files** in `claims-app/k8s/` for your local kind cluster:
   - a Secret with the database password and a ConfigMap with `APP_ENV`;
   - Postgres: a Deployment and a Service;
   - the app: a Deployment with 2 copies (replicas) and a Service.
3. **Deploy and prove it.** Load your image into kind, apply the files, open the app with `kubectl port-forward`, and add the sample claims with `scripts/seed.py`.

## Show that it works

Write `days/day-01/notes.md` with:
- the size of your image before and after (from `docker images`), and the user it runs as (`docker run --rm <image> whoami`);
- the output of `kubectl get pods` before and after you delete one app pod, and one sentence on what happened;
- one sentence on what happens to the claims if the Postgres pod is deleted, and why (you will fix this on Days 2 and 4).

## Done when

- [ ] Image is multi-stage, runs as a non-root user and has a health check
- [ ] `kubectl get pods` shows 2 app pods and 1 Postgres pod running
- [ ] `GET /claims` through port-forward returns the 4 sample claims
- [ ] A deleted app pod is replaced without you doing anything
- [ ] `notes.md` answers the three questions above

## If you are stuck

15 minutes on your own (README, the Known issues page), then the cohort channel with the help template, then a mentor. The solution is tagged `day-01-solution` and is where Day 2 starts.
