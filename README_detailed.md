*This project has been created as part of the 42 curriculum by cmaubert.*

# Inception — Detailed README

## Description

Inception is a 42 school system administration project. Its goal is to deepen knowledge of Docker by building a complete web infrastructure from scratch inside a virtual machine. Every service runs in its own container, built from a custom Dockerfile based on the penultimate stable version of Debian or Alpine. No pre-built images are pulled from Docker Hub (except the base OS images).

The infrastructure exposes a WordPress website over HTTPS (TLSv1.2/1.3), backed by a MariaDB database, with NGINX as the sole entry point.

---

## Instructions

### Prerequisites

- A Linux virtual machine (Debian recommended)
- Docker Engine and Docker Compose installed
- `make` available
- The domain `cmaubert.42.fr` pointing to the VM's local IP in `/etc/hosts`:
  ```
  127.0.0.1   cmaubert.42.fr
  ```

### Setup

1. Clone the repository.
2. Create the data directories on the host:
   ```bash
   mkdir -p /home/cmaubert/data/wordpress
   mkdir -p /home/cmaubert/data/mariadb
   ```
3. Fill in the `srcs/.env` file (see `srcs/.env.example` if provided):
   ```env
   DOMAIN_NAME=cmaubert.42.fr
   MYSQL_DATABASE=wordpress
   MYSQL_USER=wpuser
   MYSQL_PASSWORD=<your_password>
   SQL_ROOT_PWD=<your_root_password>
   WP_ADMIN_USER=cmaubert_wp
   WP_ADMIN_PASSWORD=<your_wp_admin_password>
   WP_ADMIN_EMAIL=cmaubert@student.42.fr
   WP_USER=regularuser
   WP_USER_PASSWORD=<your_wp_user_password>
   WP_USER_EMAIL=user@student.42.fr
   ```
4. Run the project:
   ```bash
   make        # build images and start all containers
   ```

### Available Makefile targets

| Target | Effect |
|---|---|
| `make` | Build images and start containers in detached mode |
| `make down` | Stop and remove containers, networks |
| `make clean` | Stop containers and delete named volumes |
| `make fclean` | Full clean including built images |
| `make re` | `fclean` then `make` |

### Accessing the project

- WordPress site: `https://cmaubert.42.fr`
- WordPress admin panel: `https://cmaubert.42.fr/wp-admin`
- Credentials are stored in the `.env` file (never committed to git)

---

## Project Description

### Infrastructure overview

```
Internet (HTTPS port 443)
        │
        ▼
┌────────────────────────────────────────────────────┐
│  Virtual Machine (host)                            │
│                                                    │
│  ┌──────────────────────────────────────────────┐  │
│  │  Docker network: inception (bridge)          │  │
│  │                                              │  │
│  │  ┌──────────┐   FastCGI   ┌──────────────┐  │  │
│  │  │  nginx   │ ──:9000───► │  wordpress   │  │  │
│  │  │ :443 TLS │             │  + php-fpm   │  │  │
│  │  └──────────┘             └──────┬───────┘  │  │
│  │                                  │ :3306     │  │
│  │                           ┌──────▼───────┐  │  │
│  │                           │   mariadb    │  │  │
│  │                           └──────────────┘  │  │
│  └──────────────────────────────────────────────┘  │
│                                                    │
│  /home/cmaubert/data/wordpress  ◄── volume wp      │
│  /home/cmaubert/data/mariadb    ◄── volume db      │
└────────────────────────────────────────────────────┘
```

### Container details

**nginx**
- Sole entry point into the infrastructure, listening on port 443 only.
- TLSv1.2 or TLSv1.3 enforced via a self-signed certificate generated at build time.
- Serves WordPress static files directly from the shared volume and proxies PHP requests to the `wordpress` container on port 9000 using FastCGI (`fastcgi_pass wordpress:9000`).
- No MariaDB access — nginx only knows about WordPress.

**wordpress**
- Runs php-fpm (no nginx inside this container).
- WordPress is installed and configured at startup via a `wp-config.php` generated from environment variables.
- The WordPress database user and admin user are created automatically at first boot using WP-CLI.
- Communicates with MariaDB using the service name `mariadb` as the hostname (Docker DNS resolution within the network).
- Waits for MariaDB to be healthy before starting (via `depends_on: condition: service_healthy`).

**mariadb**
- Runs a single MariaDB instance.
- The database, users, and passwords are initialized from environment variables via an entrypoint script.
- Only accessible within the Docker network (no exposed port to the host).
- A healthcheck using `mysqladmin ping` ensures WordPress only connects once the database is ready.

### Volumes

Both volumes use the `local` driver with a bind-style `device` path, mapping directly to the host filesystem. This satisfies the subject requirement that data is stored under `/home/cmaubert/data/`.

```yaml
volumes:
  mariadb:
    driver: local
    driver_opts:
      device: /home/cmaubert/data/mariadb
      o: bind
      type: none
  wordpress:
    driver: local
    driver_opts:
      device: /home/cmaubert/data/wordpress
      o: bind
      type: none
```

Data persists across container restarts and rebuilds as long as these directories exist on the host.

### Security

- No passwords or secrets are present in any `Dockerfile`.
- All sensitive values are injected via the `.env` file, which is listed in `.gitignore`.
- The `.env` file is never committed to the repository.
- Secrets files (if used) are stored in a `secrets/` directory, also gitignored.

---

## Key design comparisons

### Virtual Machines vs Docker

A virtual machine emulates complete hardware and runs a full OS kernel. It provides strong isolation but consumes significant resources (RAM, disk, boot time). Docker containers share the host kernel and isolate only the filesystem and process namespace. They start in milliseconds, use far less memory, and are well-suited for running one service per container. For this project, Docker is used *inside* a VM as required by the subject — combining the isolation of a VM for the overall environment with the lightweight efficiency of containers for each service.

### Secrets vs Environment Variables

Environment variables (`.env`) are convenient and widely supported but are visible in the process environment and can accidentally end up in logs or `docker inspect` output. Docker secrets store sensitive values as files mounted inside the container at a specific path (`/run/secrets/`), never exposed as environment variables. The subject strongly recommends using secrets for confidential data. In this project, passwords are passed via `.env` (loaded by Docker Compose) and never written into any `Dockerfile`. Moving to full Docker secrets would mount password files and have each service read them at startup.

### Docker Network vs Host Network

`network: host` removes all network isolation — the container shares the host's network stack directly, meaning any port the container opens is immediately exposed on the host. This is explicitly forbidden by the subject. A Docker bridge network (`inception`) creates a private virtual network where containers communicate by service name (DNS resolution handled by Docker's embedded DNS). Only the nginx container has an explicit port mapping (`443:443`) to the host. All inter-container traffic (nginx→wordpress, wordpress→mariadb) stays inside the bridge, invisible to the outside.

### Docker Volumes vs Bind Mounts

A bind mount directly maps a host path into the container — simple but tightly coupled to the host filesystem layout. A Docker named volume is managed by Docker itself; it has a lifecycle independent of any specific host path. The subject requires named volumes for WordPress files and the database, and bind mounts are explicitly forbidden. In practice the volumes here use `driver_opts` with `o: bind` under the hood, which keeps them as named volumes while storing data at the required `/home/cmaubert/data/` location.

---

## Resources

### Documentation

- [Docker Engine docs](https://docs.docker.com/engine/)
- [Docker Compose file reference](https://docs.docker.com/compose/compose-file/)
- [Dockerfile best practices](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [NGINX FastCGI configuration](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)
- [MariaDB Docker image reference](https://mariadb.com/kb/en/installing-and-using-mariadb-via-docker/)
- [WP-CLI documentation](https://wp-cli.org/)
- [PID 1 problem in containers](https://cloud.google.com/architecture/best-practices-for-building-containers#signal-handling)
- [OpenSSL self-signed certificate](https://www.openssl.org/docs/manmaster/man1/openssl-req.html)
- [Docker healthcheck](https://docs.docker.com/engine/reference/builder/#healthcheck)
- [php-fpm configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [TLS 1.2/1.3 in NGINX](https://nginx.org/en/docs/http/ngx_http_ssl_module.html)

### AI usage

Claude (claude.ai) was used for the following tasks during this project:

- Reviewing the `docker-compose.yml` for compliance with subject rules (volumes, network, restart policy, healthcheck).
- Explaining the difference between Docker named volumes with `driver_opts` and plain bind mounts.
- Drafting and proofreading this README and the companion documentation files.
- Helping debug a MariaDB healthcheck timing issue.

All Dockerfiles, entrypoint scripts, and NGINX/php-fpm configuration files were written independently and are fully understood. No AI-generated code was copy-pasted without review.
