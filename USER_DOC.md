# User Documentation — Inception

This guide explains how an end user or system administrator can operate, access, and verify the **Inception** infrastructure.

## 1. Provided Services

The stack provides a complete self-hosted WordPress environment along with caching, file transfer, database administration, a static showcase site, and container management:

- **WordPress (`https://malmarzo.42.fr`)**: Public website and CMS powered by PHP-FPM 8.2.
- **NGINX**: Secure HTTPS reverse proxy on port `443` enforcing TLSv1.2 and TLSv1.3 only.
- **MariaDB**: Internal relational database storing all WordPress content, settings, and users.
- **Redis**: In-memory object cache accelerating WordPress database queries.
- **FTP Server (`malmarzo.42.fr:21`)**: Authenticated FTP access to the WordPress website files.
- **Static Website (`https://malmarzo.42.fr/site/`)**: Standalone non-PHP showcase page describing the stack.
- **Adminer (`https://malmarzo.42.fr/adminer/`)**: Web-based interface to inspect and manage the MariaDB database.
- **Portainer CE (`https://malmarzo.42.fr/portainer/`)**: Visual dashboard for inspecting Docker containers, logs, networks, and volumes.

## 2. Starting and Stopping the Project

Run all commands from the root of the repository:

| Action | Command | Effect |
| :--- | :--- | :--- |
| Initialize config & secrets (first run) | `make setup` | Creates `srcs/.env` and random secret files under `secrets/` if they do not exist. |
| Build and start everything | `make` (or `make up`) | Creates `/home/malmarzo/data/*`, builds all images, and starts all containers in the background. |
| Pause containers | `make stop` | Stops running containers without removing them. |
| Resume paused containers | `make start` | Starts previously stopped containers. |
| Stop and remove containers | `make down` | Stops and removes containers and the Docker network while preserving persistent data. |
| Restart the stack | `make restart` | Runs `make down` followed by `make up`. |
| Full reset (destructive) | `make fclean` | Deletes containers, images, volumes, and all stored data under `/home/malmarzo/data`. |

## 3. Accessing the Website and Administration Panels

Make sure `127.0.0.1 malmarzo.42.fr` is present in `/etc/hosts` on the machine where you open your browser.

> **Note on self-signed TLS certificate:** Because the certificate is self-signed for `malmarzo.42.fr`, your browser will display a security warning on first visit. Proceed/accept the certificate to continue over HTTPS.

- **Main WordPress Site**: `https://malmarzo.42.fr`
- **WordPress Administration Panel**: `https://malmarzo.42.fr/wp-admin`
  - Sign in using `WP_ADMIN_USER` (`malmarzo`) and `WP_ADMIN_PASSWORD` from `secrets/credentials.txt`.
  - A second standard author account (`editor42`) is also configured with `WP_USER_PASSWORD`.
- **Static Showcase Website**: `https://malmarzo.42.fr/site/`
- **Adminer (Database UI)**: `https://malmarzo.42.fr/adminer/`
  - **System**: `MySQL`
  - **Server**: `mariadb`
  - **Username**: value of `MYSQL_USER` (`wp_user`)
  - **Password**: contents of `secrets/db_password.txt`
  - **Database**: value of `MYSQL_DATABASE` (`wordpress`)
- **Portainer CE (Docker Dashboard)**: `https://malmarzo.42.fr/portainer/`
  - **Username**: `admin`
  - **Password**: value of `PORTAINER_PASSWORD` in `secrets/credentials.txt`
- **FTP Server**:
  - **Host**: `malmarzo.42.fr`
  - **Port**: `21` (Passive mode, ports `21100-21110`)
  - **Username**: value of `FTP_USER` (`ftpuser`)
  - **Password**: value of `FTP_PASSWORD` in `secrets/credentials.txt`

## 4. Locating and Managing Credentials

All sensitive credentials are stored locally in the `secrets/` directory (excluded from Git via `.gitignore`) and mounted read-only into containers under `/run/secrets/`:

| File | Contents | Used By |
| :--- | :--- | :--- |
| `secrets/db_root_password.txt` | MariaDB `root` password | `mariadb` |
| `secrets/db_password.txt` | MariaDB WordPress user password | `mariadb`, `wordpress` |
| `secrets/credentials.txt` | Key-value pairs for `WP_ADMIN_PASSWORD`, `WP_USER_PASSWORD`, `FTP_PASSWORD`, and `PORTAINER_PASSWORD` | `wordpress`, `ftp`, `portainer` |

Non-secret settings (domain name, usernames, emails, database name, Redis/FTP config) are stored in `srcs/.env` (also gitignored; see `srcs/.env.example` for the template).

### Rotating Credentials

- **FTP password**: Update `FTP_PASSWORD` in `secrets/credentials.txt` and restart the FTP container (`docker compose -f srcs/docker-compose.yml restart ftp`).
- **WordPress / MariaDB / Portainer passwords**: Because database and application accounts are initialized on first boot into persistent volumes, change them either through their respective admin panels (WordPress Users, Adminer/SQL `ALTER USER`, Portainer My Account) or perform a clean re-initialization with `make fclean && make` after updating the files in `secrets/`.

## 5. Checking That Services Are Running Correctly

1. **Check container status and health**:
   ```bash
   make ps
   ```
   All 8 containers (`nginx`, `wordpress`, `mariadb`, `redis`, `ftp`, `website`, `adminer`, `portainer`) should show status `Up` (with `mariadb` and `redis` reporting `(healthy)`).

2. **Inspect container logs**:
   ```bash
   make logs
   ```
   Or inspect a single service:
   ```bash
   docker logs nginx
   docker logs wordpress
   docker logs mariadb
   ```

3. **Verify HTTPS and TLS version**:
   ```bash
   curl -kI https://malmarzo.42.fr
   openssl s_client -connect malmarzo.42.fr:443 -tls1_2 </dev/null | grep Protocol
   openssl s_client -connect malmarzo.42.fr:443 -tls1_3 </dev/null | grep Protocol
   ```
   Confirm HTTP port 80 is closed:
   ```bash
   curl -I http://malmarzo.42.fr
   ```
   *(Expected: connection refused.)*

4. **Verify WordPress & Redis Object Cache**:
   ```bash
   docker exec wordpress wp user list --path=/var/www/wordpress --allow-root
   docker exec wordpress wp redis status --path=/var/www/wordpress --allow-root
   docker exec redis redis-cli ping
   ```
   *(Expected: two WordPress users including `malmarzo`, Redis status `Connected`, and `PONG`.)*

5. **Verify MariaDB**:
   ```bash
   docker exec mariadb mariadb -u wp_user -p"$(cat secrets/db_password.txt)" -e "SHOW DATABASES;"
   ```

6. **Verify bonus web endpoints**:
   ```bash
   curl -kI https://malmarzo.42.fr/site/
   curl -kI https://malmarzo.42.fr/adminer/
   curl -kI https://malmarzo.42.fr/portainer/
   ```
