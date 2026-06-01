# USER_DOC — Inception

## What services does this stack provide?

The Inception stack runs three services:

- **WordPress** — a website and blog platform, accessible via your browser at `https://cmaubert.42.fr`.
- **MariaDB** — the database storing all WordPress content (posts, users, settings). Not directly accessible from outside the stack.
- **NGINX** — the web server that handles all incoming HTTPS requests and routes them to WordPress. It is the only service reachable from outside the Docker network.

---

## Starting and stopping the project

From the root of the repository:

```bash
make          # start everything (builds images if needed)
make down     # stop all containers (data is preserved)
make clean    # stop containers and delete all persistent data (volumes)
```

> **Warning:** `make clean` deletes the WordPress files and the database. Only run it if you want a full reset.

---

## Accessing the website

Open a browser and go to:

```
https://cmaubert.42.fr
```

Your browser will warn about an untrusted certificate (self-signed). Accept the exception to continue.

To access the **WordPress administration panel**:

```
https://cmaubert.42.fr/wp-admin
```

Log in with the admin credentials defined in `srcs/.env` (`WP_ADMIN_USER` / `WP_ADMIN_PASSWORD`).

---

## Locating and managing credentials

All credentials are stored in `srcs/.env` on the host machine. This file is never committed to git. It contains:

| Variable | Description |
|---|---|
| `MYSQL_USER` | WordPress database user |
| `MYSQL_PASSWORD` | WordPress database password |
| `SQL_ROOT_PWD` | MariaDB root password |
| `WP_ADMIN_USER` | WordPress administrator login |
| `WP_ADMIN_PASSWORD` | WordPress administrator password |
| `WP_USER` | Second WordPress user login |
| `WP_USER_PASSWORD` | Second WordPress user password |

To change a password: update the value in `.env`, then run `make re` to rebuild and reinitialize.

---

## Checking that services are running correctly

```bash
# List running containers and their status
docker ps

# Check logs for a specific service
docker logs nginx
docker logs wordpress
docker logs mariadb

# Verify the healthcheck status of MariaDB
docker inspect mariadb | grep -A5 '"Health"'
```

All three containers should show `Up` status. MariaDB should show `healthy` once its healthcheck passes (can take up to 60 seconds on first start).

If a container is not running, check its logs for errors:
```bash
docker logs <container_name>
```
