#!/bin/sh
set -eu

mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld /var/lib/mysql

if [ ! -f /run/secrets/db_root_password ] || [ ! -f /run/secrets/db_password ]; then
	echo "Error: Required MariaDB secret files are missing in /run/secrets/." >&2
	exit 1
fi

DB_ROOT_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_root_password | sed "s/'/''/g")"
DB_PASSWORD="$(tr -d '\r\n' < /run/secrets/db_password | sed "s/'/''/g")"

if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo "Initializing MariaDB system tables..."
	mariadb-install-db --user=mysql --datadir=/var/lib/mysql --skip-test-db >/dev/null
fi

if [ ! -f "/var/lib/mysql/.inception_initialized" ]; then
	echo "Bootstrapping MariaDB database and users..."
	mariadbd --user=mysql --bootstrap <<EOF
USE mysql;
FLUSH PRIVILEGES;
DROP USER IF EXISTS ''@'localhost';
DROP USER IF EXISTS ''@'%';
DROP DATABASE IF EXISTS test;
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
EOF
	touch /var/lib/mysql/.inception_initialized
	chown mysql:mysql /var/lib/mysql/.inception_initialized
	echo "MariaDB initialization complete."
fi

exec mariadbd --user=mysql --console
