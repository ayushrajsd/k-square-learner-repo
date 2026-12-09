# ClaimDesk (claims app)

The claims app for Meridian Mutual, the insurer in Project 1. A small FastAPI service with a Postgres database. It grows a little every day.

## Run it locally (without Docker)

```bash
pip install -r requirements-dev.txt
export DATABASE_URL=postgresql://claims:claims@localhost:5432/claims
uvicorn app.main:app --reload
python scripts/seed.py http://localhost:8000   # adds 4 sample claims
pytest -q
```

Open http://localhost:8000/docs to try the API.

## Endpoints

| Endpoint | What it does |
|---|---|
| `GET /health` | Is the process alive? |
| `GET /ready` | Can it serve requests (is the database reachable)? |
| `GET /info` | Which copy of the app answered (host name, process id) |
| `POST /claims`, `GET /claims`, `GET /claims/{id}` | Create, list and read claims |

## Settings (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `APP_ENV` | `dev` | Name of the environment |
| `DATABASE_URL` | local Postgres | Where the database is |
| `ENABLE_CRASH_ENDPOINT` | `false` | Class demo only: turns on `POST /admin/crash` |

## Day tags

Each day has a start tag and a solution tag. If you fall behind, start the next day from the solution:

```bash
git checkout day-01-solution
```
