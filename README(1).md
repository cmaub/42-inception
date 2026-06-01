*This project has been created as part of the 42 curriculum by cmaubert.*

# Inception

## Description

Inception is a system administration project built around Docker. The goal is to set up a small infrastructure composed of three services — NGINX, WordPress+php-fpm, and MariaDB — each running in its own container, orchestrated with Docker Compose inside a virtual machine.

## Instructions

**Prerequisites:** Docker, Docker Compose, and `make` installed on the VM.

```bash
# Clone the repository, then from the root:
make        # builds images and starts all containers
make down   # stops and removes containers
make clean  # stops containers and removes volumes
make re     # full rebuild
```

The site is accessible at `https://cmaubert.42.fr` (port 443, TLSv1.2/1.3 only).

## Project Description

### Architecture

Three containers communicate over a dedicated Docker bridge network (`inception`):

- **nginx** — sole entry point, port 443, TLS only, serves static files and proxies PHP requests to WordPress via FastCGI on port 9000.
- **wordpress** — WordPress + php-fpm, no web server, communicates with MariaDB on port 3306.
- **mariadb** — database only, not exposed outside the Docker network.

Two named volumes persist data on the host at `/home/cmaubert/data/`:
- `wordpress` — WordPress files
- `mariadb` — database files

### Key design comparisons

| Topic | Choice made | Why |
|---|---|---|
| VMs vs Docker | Docker containers | Lighter, faster to start, one process per container |
| Secrets vs Env vars | `.env` + secrets files | Passwords never hardcoded in Dockerfiles or the repo |
| Docker network vs host | Docker bridge network | Isolation between containers; `network: host` is forbidden |
| Named volumes vs bind mounts | Named volumes | Required by subject; bind mounts are explicitly forbidden |

## Resources

- [Docker documentation](https://docs.docker.com)
- [Docker Compose reference](https://docs.docker.com/compose/)
- [NGINX + php-fpm setup](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)
- [MariaDB Docker best practices](https://mariadb.com/kb/en/installing-and-using-mariadb-via-docker/)
- [PID 1 and Docker](https://cloud.google.com/architecture/best-practices-for-building-containers#signal-handling)

**AI usage:** Claude was used to review the `docker-compose.yml` for compliance issues and to help draft this documentation. All configuration files and Dockerfiles were written and understood independently.
