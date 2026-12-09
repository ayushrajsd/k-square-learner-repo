# Setup: get your machine ready for Day 1

You need four things: **Docker**, **kind** (Kubernetes on your laptop), **kubectl** (the command that talks to Kubernetes) and **Python** with one small package.

There are two ways to get them:

- **Option A, your own laptop (do this first).** You probably already have Docker from Round 1, so this takes about 15 minutes.
- **Option B, GitHub Codespaces (backup).** If your laptop setup is not working after 15 minutes, use this so you are not blocked. A mentor will help you fix your laptop later.

---

## Option A: your own laptop

Do the steps for your computer: **Mac** or **Windows**. Run each command, one line at a time.

### 1. Check Docker

Open Docker Desktop and wait until it says it is running. Then, in a terminal (Mac: **Terminal**; Windows: **PowerShell**):

```
docker run --rm hello-world
```

You should see **"Hello from Docker!"**. If not, see "If a check fails" below.

### 2. Install kind and kubectl

**Mac** (needs Homebrew; get it from brew.sh if `brew --version` fails):

```
brew install kind kubectl
```

**Windows** (PowerShell):

```
winget install -e --id Kubernetes.kind
winget install -e --id Kubernetes.kubectl
```

Close PowerShell and open it again so it finds the new commands.

**Check:** `kind version` and `kubectl version --client` both print a version number.

### 3. Get the code

```
git clone https://github.com/ayushrajsd/k-square-learner-repo fde
cd fde
```

### 4. Python and its one package

This makes a private Python space inside the project folder.

**Mac:**

```
python3 -m venv .venv
source .venv/bin/activate
pip install -r claims-app/requirements-dev.txt
```

**Windows (PowerShell):**

```
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r claims-app/requirements-dev.txt
```

If Windows says running scripts is disabled, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`, answer Y, and try again.

**Every time you open a new terminal** for this program, go to the `fde` folder and run the activate line again (Mac: `source .venv/bin/activate`; Windows: `.venv\Scripts\Activate.ps1`). Your prompt then starts with `(.venv)`.

### 5. Run the check

**Mac (or Windows with Git Bash):**

```
bash scripts/check-setup.sh
```

**Windows PowerShell:** run these four and check each one works:

```
docker info
kind version
kubectl version --client
python -c "import httpx; print('httpx ok')"
```

### 6. Create your Kubernetes cluster

```
kind create cluster --name fde
kubectl get nodes
```

The first command takes 1 to 3 minutes. You should see **fde-control-plane** with STATUS **Ready**.

**Done. Post "ready" in the cohort channel.**

---

## Option B: GitHub Codespaces (backup)

Codespaces gives you a ready computer in your browser with everything installed.

1. Sign in to GitHub and open https://github.com/ayushrajsd/k-square-learner-repo
2. Click the green **Code** button, then the **Codespaces** tab, then **Create codespace on main**.
   If you are offered a machine type, pick **4-core**.
3. Wait 3 to 5 minutes. When the terminal at the bottom shows "Setup finished", run:

```
bash scripts/check-setup.sh
kind create cluster --name fde
kubectl get nodes
```

You should see all checks **OK** and the node **Ready**. Post "ready (Codespaces)" in the cohort channel.

**Good to know:**

- Your personal GitHub account includes free Codespaces hours each month, enough for a few days of this program. Use it as a backup while you fix your laptop, not for the whole program.
- A Codespace stops by itself after 30 minutes without use. To stop it yourself: github.com/codespaces, then the three dots next to it, then **Stop codespace**. Your files are kept.
- When you open it again, start the cluster again if `kubectl get nodes` fails: `kind create cluster --name fde`.

---

## If a check fails

| What you see | What to do |
|---|---|
| `Cannot connect to the Docker daemon` | Open Docker Desktop and wait until it is running. |
| Docker Desktop on Windows asks for **WSL** | Follow its prompt to install or update WSL, restart the computer, and try again. If it still fails after 15 minutes, switch to Option B. |
| Docker Desktop is not installed and you cannot install it (no admin rights) | Use Option B and tell a mentor. |
| `kind` or `kubectl`: command not found | Close the terminal, open a new one, and try again. On Mac, check `brew install` finished without errors. |
| `No module named httpx` | You forgot to activate the Python space. Go to the `fde` folder and run the activate line from step 4. |
| `kind create cluster` is very slow or fails | Docker may not have enough memory. In Docker Desktop, Settings, Resources: give it at least 4 CPUs and 6 GB of memory. On a laptop with less than 8 GB of RAM, use Option B. |

Still stuck after 15 minutes? Switch to Option B, then post in the cohort channel with: what you ran, the error, and your computer (Mac or Windows, and its RAM).
