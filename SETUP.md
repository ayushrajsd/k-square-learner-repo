# Setup: your Google Cloud workspace for the program

Everything in this program runs on **Google Cloud (GCP)** in your own account. You type all commands in **Cloud Shell**, a terminal inside your browser that already has Docker, kubectl and gcloud installed. You install nothing on your laptop.

You will create:

- your own **Kubernetes cluster** (GKE) called `fde`, with 2 small machines, in Mumbai;
- your own **image registry** (Artifact Registry) called `claimdesk`, where your app's images are stored;
- a small **Python space** for helper scripts.

**Time:** about 20 minutes, most of it waiting for the cluster.

---

## 1. Open Cloud Shell

1. Sign in to https://console.cloud.google.com with the Google account you use for this program.
2. At the top of the page, pick your project in the project selector. Note its **Project ID** (shown in the selector, for example `fde-priya-12345`).
3. Click the **Activate Cloud Shell** button (the `>_` icon, top right). A terminal opens at the bottom of the page. Click **Authorize** if asked.

Tip: click the **Open in new window** icon on the Cloud Shell bar to get a full-size terminal.

## 2. Point Cloud Shell at your project

Replace `YOUR_PROJECT_ID` with your Project ID:

```
gcloud config set project YOUR_PROJECT_ID
gcloud config get-value project
```

The second line prints your Project ID.

## 3. Switch on the services we use

```
gcloud services enable container.googleapis.com artifactregistry.googleapis.com
```

Takes 1 to 2 minutes. It ends with "Operation ... finished successfully".

## 4. Create your Kubernetes cluster

```
gcloud container clusters create fde --zone asia-south1-a --num-nodes 2 --machine-type e2-standard-2
```

This takes **5 to 8 minutes**. Leave it running and do steps 5 to 7 in a second Cloud Shell tab: click the **+** on the Cloud Shell bar.

## 5. Get the code (in the new tab)

```
git clone https://github.com/ayushrajsd/k-square-learner-repo fde
cd fde
```

## 6. Python space for helper scripts

```
python3 -m venv ~/fde-venv
source ~/fde-venv/bin/activate
pip install -r claims-app/requirements-dev.txt
```

Your prompt now starts with `(fde-venv)`. **In every new Cloud Shell tab**, run `cd ~/fde` and `source ~/fde-venv/bin/activate` first.

## 7. Create your image registry

```
gcloud artifacts repositories create claimdesk --repository-format=docker --location=asia-south1
gcloud auth configure-docker asia-south1-docker.pkg.dev --quiet
```

The first line creates the registry; the second lets Docker push to it.

## 8. Connect kubectl to your cluster

When step 4 has finished (back in the first tab, it shows your cluster with STATUS RUNNING):

```
gcloud container clusters get-credentials fde --zone asia-south1-a
kubectl get nodes
```

You should see **2 nodes** with STATUS **Ready**.

## 9. Run the check

```
cd ~/fde
bash scripts/check-setup.sh
```

All lines should say **OK**. **Post "ready" in the cohort channel.**

---

## Every day: starting and stopping

Your cluster's machines cost money while they run. At the **end of each day**, scale them to zero:

```
gcloud container clusters resize fde --zone asia-south1-a --num-nodes 0 --quiet
```

At the **start of the next day**, bring them back (takes 2 to 3 minutes):

```
gcloud container clusters resize fde --zone asia-south1-a --num-nodes 2 --quiet
```

Scaling to zero removes everything running in the cluster. Your code, your images and the cluster itself are kept.

**Cloud Shell sessions end** after about an hour without use. Your files are kept. When you reopen it:

```
cd ~/fde
source ~/fde-venv/bin/activate
gcloud container clusters get-credentials fde --zone asia-south1-a
```

---

## If a check fails

| What you see | What to do |
|---|---|
| `The project property is set to the empty string` or the wrong project | Run step 2 again with your Project ID. |
| `Billing must be enabled` / `requires billing` | Your project has no active billing. Tell a mentor; do not create a new billing account yourself. |
| `PERMISSION_DENIED` | You are in the wrong project, or your account lacks access. Check step 2, then tell a mentor. |
| Cluster creation fails with a **quota** message | Try `--zone asia-south1-b`, and use that zone in every command after. Tell a mentor. |
| `kubectl`: `connection refused` or `no configuration` | Run the `get-credentials` line from step 8 again. |
| `No module named httpx` | Run `source ~/fde-venv/bin/activate` in this tab. |
| `denied: Permission ... artifactregistry` when pushing an image | Run the `configure-docker` line from step 7 again. |

Still stuck after 15 minutes? Post in the cohort channel with: the command, the full error, and your Project ID.
