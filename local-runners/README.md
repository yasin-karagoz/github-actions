# Local GitHub Actions Runners on Mac with Docker Desktop

Run self-hosted GitHub Actions runners locally on macOS using Docker Desktop — no cloud VMs needed.

---

## Prerequisites

- **Docker Desktop for Mac** — [download here](https://www.docker.com/products/docker-desktop/)
- **Docker Compose** (bundled with Docker Desktop)
- A GitHub repo or org where you have **admin access**

---

## Setup Steps

### 1. Install & Start Docker Desktop

Download and install Docker Desktop for Mac. Once running, verify:

```bash
docker --version
docker compose version
```

> On Apple Silicon (M1/M2/M3), Docker Desktop handles the ARM/x64 translation automatically.

---

### 2. Get a Runner Registration Token

#### For a repository:
1. Go to your repo on GitHub
2. **Settings** → **Actions** → **Runners**
3. Click **New self-hosted runner**
4. Select **Linux** / **x64**
5. Copy the token from the `--token` line in the config snippet

#### For an organization:
1. Go to your org on GitHub
2. **Settings** → **Actions** → **Runners**
3. Click **New runner** → **New self-hosted runner**
4. Same steps as above

> Tokens expire after **1 hour**. Regenerate if you get an auth error.

---

### 3. Configure Environment

```bash
cd local-runners
cp .env.example .env
```

Edit `.env`:

```env
GITHUB_URL=https://github.com/your-org/your-repo
RUNNER_TOKEN=<paste token here>
RUNNER_NAME=local-runner-1
RUNNER_LABELS=local,docker,mac
```

---

### 4. Build and Start the Runner

```bash
# Build the image
docker compose build

# Start one runner (foreground, to see logs)
docker compose up

# Or start in the background
docker compose up -d

# Check logs
docker compose logs -f gh-runner
```

The runner will:
1. Register itself with GitHub using the token
2. Start listening for jobs
3. Auto-deregister cleanly on shutdown (SIGTERM/SIGINT)

---

### 5. Verify in GitHub

Go back to **Settings → Actions → Runners** in your repo/org. You should see your runner listed as **Idle**.

---

### 6. Use the Runner in a Workflow

In your workflow file, set `runs-on` to match your runner labels:

```yaml
jobs:
  build:
    runs-on: [self-hosted, local, docker]
    steps:
      - uses: actions/checkout@v4
      - run: echo "Running on local runner!"
```

See `example-workflow.yml` for a complete example.

---

## Scaling: Multiple Runners

To run a second concurrent runner (each runner handles one job at a time):

```bash
# Start both runners
docker compose --profile scale up -d

# Or manually scale (uses same image, different container names)
RUNNER_NAME=local-runner-2 RUNNER_TOKEN=<new-token> docker compose up -d gh-runner-2
```

> Each runner instance needs its **own** registration token.

---

## Stopping & Cleanup

```bash
# Stop runners (auto-deregisters from GitHub)
docker compose down

# Remove image as well
docker compose down --rmi local
```

---

## Docker Socket Access

The runner mounts `/var/run/docker.sock` so workflows can run `docker` commands.

**On Mac:** Docker Desktop exposes the socket at `/var/run/docker.sock` by default. If you see a permission error:
1. Open Docker Desktop → **Settings** → **Advanced**
2. Enable **Allow the default Docker socket to be used**

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `Token expired` error | Regenerate token in GitHub Settings |
| Runner shows as offline | Check `docker compose logs gh-runner` |
| Docker commands fail in workflow | Verify Docker socket is mounted and Docker Desktop socket sharing is enabled |
| Apple Silicon: image pull errors | Add `platform: linux/amd64` to the service in `docker-compose.yml` |
| Runner not picking up jobs | Confirm `runs-on` labels match `RUNNER_LABELS` in `.env` |

---

## File Overview

```
local-runners/
├── Dockerfile            # Runner image (Ubuntu 22.04 + GH runner binary)
├── entrypoint.sh         # Registers runner, starts it, deregisters on exit
├── docker-compose.yml    # Compose service definition
├── .env.example          # Environment variable template
├── example-workflow.yml  # Sample workflow targeting local runner
└── README.md             # This file
```
