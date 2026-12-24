# Developer Documentation — Inception

This document describes how a developer can set up the **Inception** environment from scratch, build and launch the stack, manage containers and volumes, and inspect data persistence.

## 1. Setting Up the Environment from Scratch

### Virtual Machine Prerequisites

This project is designed to run inside a Linux Virtual Machine (for example, **Debian 13.8.0 "Trixie"**). Container images themselves are built from `debian:bookworm` (Debian 12), which is the penultimate stable Debian release as required by the subject.

1. **Install base utilities and Docker Engine + Docker Compose plugin** on Debian:
   ```bash
   sudo apt-get update
   sudo apt-get install -y ca-certificates curl gnupg make openssl git
   sudo install -m 0755 -d /etc/apt/keyrings
   curl -fsSL https://download.docker.com/linux/debian/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
   sudo chmod a+r /etc/apt/keyrings/docker.gpg
   echo \
     "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/debian \
     $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
     sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
   sudo apt-get update
   sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
   ```

2. **Grant your user access to the Docker daemon** (re-login after running):
   ```bash
   sudo usermod -aG docker "$USER"
   newgrp docker
   ```

3. **Configure local domain resolution** in `/etc/hosts`:
   ```bash
   echo "127.0.0.1 malmarzo.42.fr" | sudo tee -a /etc/hosts
   ```

### Repository Layout

```text
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── .gitignore
├── secrets/                          # Local secrets (gitignored)
│   ├── db_root_password.txt
│   ├── db_password.txt
│   └── credentials.txt
└── srcs/
    ├── .env                          # Local non-secret config (gitignored)
    ├── .env.example                  # Tracked template
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/                  # Mandatory: MariaDB 10.11
        ├── nginx/                    # Mandatory: NGINX TLSv1.2/1.3
        ├── wordpress/                # Mandatory: WordPress + PHP-FPM 8.2 + WP-CLI
        ├── tools/
        │   └── setup_secrets.sh      # Generates local .env and secrets
        └── bonus/
            ├── redis/                # Bonus: Redis object cache
            ├── ftp/                  # Bonus: vsftpd targeting wordpress_data
            ├── website/              # Bonus: Python 3 static showcase (no PHP)
            ├── adminer/              # Bonus: Adminer web UI
            └── portainer/            # Bonus: Portainer CE Docker UI
```

### Configuration Files and Secrets

Run `make setup` to bootstrap `srcs/.env` (from `srcs/.env.example`) and generate strong random credentials in `secrets/`:

- `secrets/db_root_password.txt` — MariaDB root password (single line).
- `secrets/db_password.txt` — MariaDB WordPress database user password (single line).
- `secrets/credentials.txt` — Contains `WP_ADMIN_PASSWORD`, `WP_USER_PASSWORD`, `FTP_PASSWORD`, and `PORTAINER_PASSWORD` (each >= 16 characters; Portainer requires at least 12 characters).
- `srcs/.env` — Non-secret configuration (`DOMAIN_NAME`, `DATA_PATH`, `MYSQL_DATABASE`, `MYSQL_USER`, `WP_TITLE`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`, `WP_USER`, `WP_USER_EMAIL`, `REDIS_HOST`, `REDIS_PORT`, `FTP_USER`, `FTP_PASV_ADDRESS`).

> **Important:** `WP_ADMIN_USER` must never contain `admin` or `administrator` (enforced by `setup_wp.sh`). Both `srcs/.env` and `secrets/` are listed in `.gitignore` and must never be committed.

## 2. Building and Launching the Project

### Using the Makefile

- `make` / `make up`: Runs `setup`, creates host directories under `/home/malmarzo/data/{mariadb,wordpress,portainer}`, builds all custom Dockerfiles, and starts the stack via `docker compose -f srcs/docker-compose.yml up -d --build`.
- `make build`: Builds all images without starting containers.
- `make down`: Stops and removes containers and the `inception` network.
- `make clean`: Stops the stack and deletes Compose-managed volumes and locally built images.
- `make fclean`: Complete wipe — removes containers, networks, volumes, images, `/home/malmarzo/data/*`, and prunes the Docker build cache.
- `make re`: Runs `make fclean` followed by `make all`.

### Using Docker Compose Directly

```bash
# Validate interpolated compose configuration
docker compose -f srcs/docker-compose.yml config

# Build a single service without cache
docker compose -f srcs/docker-compose.yml build --no-cache wordpress

# Launch only mandatory services for isolated testing
docker compose -f srcs/docker-compose.yml up -d --build mariadb wordpress nginx

# Recreate a single service after editing its configuration
docker compose -f srcs/docker-compose.yml up -d --build --force-recreate nginx
```

### Startup & Dependency Flow

1. `mariadb` initializes system tables (`mariadb-install-db`) and bootstraps the database/users (`mariadbd --bootstrap`) once, then runs `mariadbd --console` as PID 1. Its healthcheck passes once authenticated ping succeeds.
2. `redis` starts `redis-server` as PID 1 and exposes a `redis-cli ping` healthcheck.
3. `wordpress` waits for `mariadb` and `redis` to become healthy, installs WordPress + two users + `redis-cache` via WP-CLI on first boot, then runs `php-fpm8.2 -F` as PID 1 on port `9000`.
4. `nginx` generates a self-signed certificate for `malmarzo.42.fr`, substitutes `DOMAIN_NAME` into its config, verifies syntax with `nginx -t`, and runs `nginx -g "daemon off;"` as PID 1 on port `443`.
5. Bonus containers (`ftp`, `website`, `adminer`, `portainer`) attach to the same `inception` bridge network.

## 3. Managing Containers, Networks, and Volumes

```bash
# List running containers and ports
docker ps

# Follow logs for a specific service
docker compose -f srcs/docker-compose.yml logs -f wordpress

# Open an interactive shell inside a container
docker exec -it wordpress bash
docker exec -it mariadb bash

# Verify PID 1 inside every container (should be the main service, never bash/tail/sleep)
for c in nginx wordpress mariadb redis ftp website adminer portainer; do
  echo "=== $c ==="
  docker exec "$c" ps -p 1 -o pid,comm,args
done

# Inspect the custom Docker bridge network
docker network ls
docker network inspect inception

# Inspect Docker named volumes and verify host mount devices
docker volume ls
docker volume inspect mariadb_data wordpress_data portainer_data

# Verify image names match service names and no :latest base images are used
docker images
```

## 4. Data Storage and Persistence

Persistent storage is implemented using **Docker named volumes** (not Compose bind mounts) configured in `srcs/docker-compose.yml` with `driver: local` and `driver_opts` (`type: none`, `o: bind`):

| Named Volume | Container Mount Path | Host Storage Path | Shared By |
| :--- | :--- | :--- | :--- |
| `mariadb_data` | `/var/lib/mysql` | `/home/malmarzo/data/mariadb` | `mariadb` |
| `wordpress_data` | `/var/www/wordpress` | `/home/malmarzo/data/wordpress` | `wordpress`, `nginx`, `ftp` |
| `portainer_data` | `/data` | `/home/malmarzo/data/portainer` | `portainer` |

### How Persistence Works

- **Idempotent initialization**:
  - `mariadb` writes a marker file `/var/lib/mysql/.inception_initialized` after first bootstrap. Subsequent restarts skip re-initialization and retain all tables and records.
  - `wordpress` checks for `/var/www/wordpress/wp-config.php`. If present, it preserves existing posts, themes, uploads, and users.
  - `portainer` stores its BoltDB state in `/data` (`portainer_data`).
- **Surviving restarts and rebuilds**: Running `make down` or `docker compose restart` stops/removes containers while leaving `/home/malmarzo/data/*` intact. Bringing the stack back up with `make up` immediately restores the previous site state, database content, and uploaded files.
- **Full reset**: Only `make fclean` deletes the contents under `/home/malmarzo/data/` to allow a clean initial provisioning.
