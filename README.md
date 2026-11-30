# Knowledge Hub Docker Compose setup

This Compose stack runs the currently available application components together:

1. `frontend`: Flask dashboard with the Entra ID integration.
2. `backend`: Existing CS2 Flask REST API.
3. `database`: Local PostgreSQL 16 database.

The frontend and backend communicate over a private Compose network. The backend and database communicate over a separate network. The frontend cannot connect directly to PostgreSQL.

## Important: reuse the existing PostgreSQL data

The existing standalone PostgreSQL container was created with the named volume `knowledgehub_pgdata`. This Compose file reuses that external volume so existing local measurements are preserved.

Before starting Compose:

1. Confirm the volume exists:

   ```powershell
   docker volume inspect knowledgehub_pgdata
   ```

2. Stop the existing standalone database container:

   ```powershell
   docker stop knowledgehub-postgres
   ```

Do not use `docker rm -v`, `docker volume rm`, or `docker compose down -v`. The database volume contains the existing local data.

The root `.env` must use the same DB password that was set when the existing PostgreSQL volume was first initialized. Changing `POSTGRES_PASSWORD` in Compose does not change the password inside an already initialized database volume.

## Prepare environment files

1. Copy the root `.env.example` to `.env`.
2. Enter the existing local PostgreSQL password in `DBPASSWORD`.
3. Make sure `frontend/.env` exists. It should contain the Entra ID values already configured for the local frontend, including `CLIENT_ID`, `TENANT_ID`, `CLIENT_SECRET`, `FLASK_SECRET_KEY` and `ALLOWED_USERS`.
4. Keep both `.env` files out of GitHub.

Merge the contents of `gitignore-additions.txt` into the repository's existing `.gitignore`. Do not overwrite other existing ignore rules.

## Build and start all three services

Run these commands from the repository root, where `docker-compose.yml` is located:

```powershell
docker compose config --quiet
docker compose up --build -d
docker compose ps
```

Open the dashboard at:

`http://localhost:5001`

The registered Entra redirect URI must remain:

`http://localhost:5001/getAToken`

The backend is also published to localhost port 5000 for local testing. The database is published only to localhost port 5432. The frontend uses `http://backend:5000` internally, not `localhost`, because services address one another by Compose service name.

## Useful commands

```powershell
docker compose logs -f
docker compose logs -f backend
docker compose logs -f frontend
docker compose ps
docker compose down
```

`docker compose down` stops and removes the Compose containers and networks. It does not remove the external `knowledgehub_pgdata` volume.

## Why the frontend Dockerfile application bind address changed

Inside a container, Flask must listen on `0.0.0.0` so Docker can forward the published host port to it. The browser still uses `http://localhost:5001`.

## Data collector

The existing MON01 `monitor.py` collector is not included in this initial Compose package because its actual source file has not been supplied for inspection in this chat. The assignment requires the data collection component to be containerized as well. Add the real script and its dependencies before treating Task 3 as complete. Do not replace it with an invented collector without checking its current behaviour.

## Development and security notes

This is a local development setup. The database password and Entra client secret are provided through local environment files. Do not commit these files. The Flask frontend currently uses local HTTP for development. Do not expose it to an external network until HTTPS and production session and secret management have been configured.
