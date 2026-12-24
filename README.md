*This project has been created as part of the 42 curriculum by malmarzo.*

# Inception

## Description

**Inception** is a system administration project focused on building a containerized web infrastructure from scratch using Docker and Docker Compose inside a virtual machine. Every service runs in its own dedicated container built from custom Dockerfiles based on `debian:bookworm` (the penultimate stable Debian release, while the host VM runs Debian 13 "Trixie").

### Project Description & Architecture

The stack orchestrates **3 mandatory services** and **5 bonus services** connected over a private Docker bridge network (`inception`), with persistent Docker named volumes stored under `/home/malmarzo/data`:

| Service | Layer | Image / Base | Role |
| :--- | :--- | :--- | :--- |
| `nginx` | Mandatory | `nginx` (`debian:bookworm`) | Sole HTTPS entrypoint on port `443` (TLSv1.2 & TLSv1.3 only), FastCGI gateway to WordPress, and reverse proxy for bonus web services. |
| `wordpress` | Mandatory | `wordpress` (`debian:bookworm`) | Runs `php-fpm8.2` in the foreground (PID 1), automates WordPress installation and two-user provisioning via WP-CLI, and connects to MariaDB and Redis. |
| `mariadb` | Mandatory | `mariadb` (`debian:bookworm`) | Dedicated relational database server bootstrapped from Docker Secrets and persisted in `mariadb_data`. |
| `redis` | Bonus | `redis` (`debian:bookworm`) | In-memory LRU object cache (`256mb`) integrated with WordPress via `phpredis` and the `redis-cache` plugin. |
| `ftp` | Bonus | `ftp` (`debian:bookworm`) | Authenticated, chrooted `vsftpd` server pointing directly to the shared `wordpress_data` volume (ports `21` and `21100-21110`). |
| `website` | Bonus | `website` (`debian:bookworm`) | Pure HTML5/CSS3/JavaScript showcase site served by a lightweight Python 3 HTTP server (no PHP), accessible at `/site/`. |
| `adminer` | Bonus | `adminer` (`debian:bookworm`) | Lightweight web-based MariaDB database administration UI, accessible at `/adminer/`. |
| `portainer` | Bonus | `portainer` (`debian:bookworm`) | Container management UI (5th bonus service of choice) enabling visual inspection of containers, logs, networks, and volumes at `/portainer/`. |

### Main Design Choices

- **Penultimate stable base image (`debian:bookworm`)**: Debian 13 (Trixie) is the current stable release installed on the VM, making Debian 12 (`debian:bookworm`) the penultimate stable version. No `:latest` tags and no prebuilt application images from Docker Hub are used.
- **Proper PID 1 process handling**: Every entrypoint script hands control over to the main foreground service with `exec` (`nginx -g "daemon off;"`, `php-fpm8.2 -F`, `mariadbd --console`, `redis-server`, `vsftpd`, `python3`, `php8.2 -S`, `portainer`), avoiding hacky background loops (`tail -f`, `sleep infinity`, `while true`).
- **Healthcheck-driven startup ordering**: `mariadb` and `redis` expose Docker healthchecks so dependent services (`wordpress`, `adminer`) wait for true readiness before initializing.
- **Portainer CE as the custom bonus service**: Managing an 8-container infrastructure via CLI alone slows down diagnostics; Portainer CE provides a real-time web interface for inspecting container health, logs, named volumes, and bridge network topology, pre-configured securely via `--admin-password-file` and served over HTTPS behind NGINX.

### Key Architectural Comparisons

#### Virtual Machines vs Docker

| Aspect | Virtual Machines | Docker Containers |
| :--- | :--- | :--- |
| **Virtualization layer** | Virtualizes physical hardware via a hypervisor; each VM runs a full guest OS and kernel. | Uses Linux kernel primitives (namespaces and cgroups) to isolate processes sharing the host kernel. |
| **Footprint & startup** | Gigabytes of RAM/disk; boots in tens of seconds to minutes. | Megabytes of overhead; starts in milliseconds to seconds. |
| **Isolation** | Strong hardware-level isolation suitable for untrusted multi-tenant workloads or different OS kernels. | Lightweight process-level isolation ideal for microservices deployed on a shared Linux host. |
| **Role in Inception** | The Debian 13 VM provides a clean, isolated host environment. | Docker packages each service (NGINX, WordPress, MariaDB, etc.) reproducibly inside that VM. |

#### Secrets vs Environment Variables

| Aspect | Docker Secrets | Environment Variables (`.env`) |
| :--- | :--- | :--- |
| **Storage at runtime** | Mounted as read-only files in an in-memory `tmpfs` under `/run/secrets/<name>`. | Injected into the container's process environment (`ENV`). |
| **Exposure risk** | Not visible in `docker inspect`, process listings, or accidental environment dumps. | Easily leaked via `docker inspect`, `printenv`, crash dumps, or child processes. |
| **Usage in Inception** | All passwords (`db_root_password.txt`, `db_password.txt`, `credentials.txt`). | Non-sensitive configuration (`DOMAIN_NAME`, usernames, emails, hostnames, ports) in `srcs/.env`. |

#### Docker Network vs Host Network

| Aspect | Docker Bridge Network (`inception`) | Host Network (`network_mode: host`) |
| :--- | :--- | :--- |
| **Isolation** | Containers receive private virtual IPs on an isolated bridge; only explicitly published ports reach the host. | Containers share the host's network namespace directly; every listening port is exposed on the host. |
| **Service discovery** | Built-in Docker DNS (`127.0.0.11`) resolves container names like `mariadb`, `wordpress`, and `redis`. | No container name DNS resolution; services communicate over `localhost` and risk port collisions. |
| **Security** | Enforces least exposure (MariaDB, PHP-FPM, Redis, Adminer, Website, and Portainer stay internal). | Violates network isolation and is explicitly forbidden by the Inception subject. |

#### Docker Volumes vs Bind Mounts

| Aspect | Docker Named Volumes | Bind Mounts |
| :--- | :--- | :--- |
| **Management** | Created and tracked by Docker (`docker volume ls`, `docker volume inspect`), decoupled from container lifecycle. | Maps an arbitrary host path directly into the container filesystem (`./dir:/path`). |
| **Portability & safety** | Easier to back up, share across containers (`wordpress_data` shared by `wordpress`, `nginx`, and `ftp`), and manage via Compose. | Tightly coupled to host directory structure and permissions. |
| **Usage in Inception** | Uses Docker named volumes (`mariadb_data`, `wordpress_data`, `portainer_data`) configured with `driver: local` and `driver_opts` (`type: none`, `o: bind`) so Docker manages them as named volumes while storing data in `/home/malmarzo/data`. | Forbidden for the persistent WordPress and MariaDB data storages. |

## Instructions

### Prerequisites

- A Linux Virtual Machine (e.g., Debian 13.8.0) with **Docker Engine**, **Docker Compose v2+**, **GNU Make**, and **OpenSSL** installed.
- Local domain resolution configured in `/etc/hosts`:
  ```bash
  echo "127.0.0.1 malmarzo.42.fr" | sudo tee -a /etc/hosts
  ```

### Setup & Launch

1. Clone the repository and enter the project root:
   ```bash
   cd Inception
   ```
2. Generate local non-secret `.env` and secret files (ignored by Git):
   ```bash
   make setup
   ```
   *(You may customize `srcs/.env` and files inside `secrets/` before building.)*
3. Build all Docker images and start the infrastructure:
   ```bash
   make
   ```
4. Check running containers:
   ```bash
   make ps
   ```

### Accessing the Services

- **WordPress website**: `https://malmarzo.42.fr`
- **WordPress Admin panel**: `https://malmarzo.42.fr/wp-admin`
- **Static showcase website (non-PHP)**: `https://malmarzo.42.fr/site/`
- **Adminer (MariaDB web UI)**: `https://malmarzo.42.fr/adminer/`
- **Portainer CE (Docker management UI)**: `https://malmarzo.42.fr/portainer/`
- **FTP server**: `ftp://malmarzo.42.fr:21` (passive ports `21100-21110`)

### Stopping & Cleaning

```bash
make stop    # Pause containers without removing them
make down    # Stop and remove containers and network (keeps data)
make clean   # Remove containers, networks, named volumes, and built images
make fclean  # Full cleanup including /home/malmarzo/data and Docker build cache
make re      # Full rebuild from scratch
```

For end-user operations see [USER_DOC.md](USER_DOC.md); for full developer setup and debugging commands see [DEV_DOC.md](DEV_DOC.md).

## Resources

### Technical Documentation & References

- [Docker Official Documentation](https://docs.docker.com/) — Dockerfiles, multi-container Compose, volumes, secrets, and bridge networking.
- [Docker Compose Specification](https://docs.docker.com/compose/compose-file/) — `healthcheck`, `depends_on`, `secrets`, and `driver_opts`.
- [NGINX Documentation](https://nginx.org/en/docs/) — TLS configuration (`ssl_protocols`), `fastcgi_pass`, and reverse proxying with WebSockets.
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/documentation/) — `mariadbd --bootstrap`, `mariadb-install-db`, and server configuration.
- [WP-CLI Handbook](https://developer.wordpress.org/cli/commands/) — Unattended WordPress installation, user management, and Redis plugin setup.
- [Redis Configuration Reference](https://redis.io/docs/latest/operate/oss_and_stack/management/config/) — Memory limits and LRU eviction policies.
- [vsftpd Configuration Manual](https://security.appspot.com/vsftpd/vsftpd_conf.html) — Passive mode and chroot jail setup.
- [Adminer Documentation](https://www.adminer.org/) — Single-file PHP database management.
- [Portainer CE Documentation](https://docs.portainer.io/) — CLI flags (`--http-enabled`, `--admin-password-file`) and reverse-proxy deployment.

### Use of AI

AI assistance was used during this project for the following specific tasks:

- **Infrastructure scaffolding**: Drafting the `Makefile`, `srcs/docker-compose.yml`, and individual `debian:bookworm` Dockerfiles and shell entrypoint scripts for both mandatory and bonus services.
- **Configuration tuning**: Writing the NGINX TLSv1.2/TLSv1.3 configuration with dynamic Docker DNS resolution (`127.0.0.11`) and `^~` reverse-proxy routing for bonus services, as well as MariaDB `--bootstrap` initialization.
- **Static showcase website & documentation**: Authoring the non-PHP HTML/CSS/JS showcase page and structuring `README.md`, `USER_DOC.md`, and `DEV_DOC.md` to meet the Inception v5.4 specification.

All generated configurations, scripts, security settings (Docker Secrets, `.gitignore`, non-admin WP username enforcement, PID 1 `exec` semantics), and documentation were reviewed and verified against the project subject requirements.
