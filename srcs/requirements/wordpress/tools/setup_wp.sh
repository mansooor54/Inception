#!/bin/sh
set -eu

WP_PATH="/var/www/wordpress"

if [ ! -f /run/secrets/db_password ] || [ ! -f /run/secrets/credentials ]; then
	echo "Error: Required WordPress secret files are missing in /run/secrets/." >&2
	exit 1
fi

DB_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_password)"
WP_ADMIN_PASSWORD="$(grep '^WP_ADMIN_PASSWORD=' /run/secrets/credentials | head -n 1 | cut -d'=' -f2- | tr -d '\r\n')"
WP_USER_PASSWORD="$(grep '^WP_USER_PASSWORD=' /run/secrets/credentials | head -n 1 | cut -d'=' -f2- | tr -d '\r\n')"

if echo "${WP_ADMIN_USER}" | grep -iq "admin"; then
	echo "Error: WP_ADMIN_USER must not contain 'admin' or 'administrator'." >&2
	exit 1
fi

mkdir -p /run/php "${WP_PATH}"

echo "Waiting for MariaDB to accept connections..."
READY=0
for _ in $(seq 1 30); do
	if mariadb-admin ping -h mariadb -u"${MYSQL_USER}" -p"${DB_PASSWORD}" --silent >/dev/null 2>&1; then
		READY=1
		break
	fi
	sleep 1
done

if [ "${READY}" -ne 1 ]; then
	echo "Error: Timed out waiting for MariaDB." >&2
	exit 1
fi

if [ ! -f "${WP_PATH}/wp-config.php" ]; then
	echo "Configuring WordPress in ${WP_PATH}..."

	if [ ! -d "${WP_PATH}/wp-includes" ]; then
		wp core download --path="${WP_PATH}" --allow-root
	fi

	wp config create \
		--path="${WP_PATH}" \
		--dbname="${MYSQL_DATABASE}" \
		--dbuser="${MYSQL_USER}" \
		--dbpass="${DB_PASSWORD}" \
		--dbhost="mariadb:3306" \
		--allow-root

	wp config set WP_REDIS_HOST "${REDIS_HOST:-redis}" --path="${WP_PATH}" --allow-root
	wp config set WP_REDIS_PORT "${REDIS_PORT:-6379}" --raw --path="${WP_PATH}" --allow-root
	wp config set WP_CACHE true --raw --path="${WP_PATH}" --allow-root
fi

if ! wp core is-installed --path="${WP_PATH}" --allow-root >/dev/null 2>&1; then
	echo "Installing WordPress site and users..."

	wp core install \
		--path="${WP_PATH}" \
		--url="https://${DOMAIN_NAME}" \
		--title="${WP_TITLE}" \
		--admin_user="${WP_ADMIN_USER}" \
		--admin_password="${WP_ADMIN_PASSWORD}" \
		--admin_email="${WP_ADMIN_EMAIL}" \
		--skip-email \
		--allow-root

	if ! wp user get "${WP_USER}" --path="${WP_PATH}" --allow-root >/dev/null 2>&1; then
		wp user create \
			"${WP_USER}" \
			"${WP_USER_EMAIL}" \
			--role=author \
			--user_pass="${WP_USER_PASSWORD}" \
			--path="${WP_PATH}" \
			--allow-root
	fi

	wp plugin install redis-cache --activate --path="${WP_PATH}" --allow-root || true
	wp redis enable --path="${WP_PATH}" --allow-root || true
fi

chown -R www-data:www-data "${WP_PATH}"
chmod -R g+rwX "${WP_PATH}"

exec /usr/sbin/php-fpm8.2 -F
