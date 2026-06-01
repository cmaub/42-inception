<div align="center">

# Inception

![Score](img/score.png)

</div>

---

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
3. Create `srcs/.env` (see `srcs/.env.example`):

4. Run the project:
   ```bash
   make        # build images and start all containers
   ```

```bash
# Clone the repository, then from the root:
make        # builds images and starts all containers
make down   # stops and removes containers
make clean  # stops containers and removes volumes
make re     # full rebuild
```

The site is accessible at `https://cmaubert.42.fr` (port 443, TLSv1.2/1.3 only).

---

## Project Description

### Architecture

Three containers communicate over a dedicated Docker bridge network (`inception`):

- **nginx** — sole entry point, port 443, TLS only, serves static files and proxies PHP requests to WordPress via FastCGI on port 9000.
- **wordpress** — WordPress + php-fpm, no web server, communicates with MariaDB on port 3306.
- **mariadb** — database only, not exposed outside the Docker network.

Two named volumes persist data on the host at `/home/cmaubert/data/`:
- `wordpress` — WordPress files
- `mariadb` — database files

---

## Resources

- [Docker documentation](https://docs.docker.com)
- [Docker Compose reference](https://docs.docker.com/compose/)
- [NGINX + php-fpm setup](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)
- [MariaDB Docker best practices](https://mariadb.com/kb/en/installing-and-using-mariadb-via-docker/)

