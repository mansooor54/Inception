#!/bin/sh
set -eu

if [ ! -f /run/secrets/credentials ]; then
	echo "Error: /run/secrets/credentials is missing." >&2
	exit 1
fi

PORTAINER_PASSWORD="$(grep '^PORTAINER_PASSWORD=' /run/secrets/credentials | head -n 1 | cut -d'=' -f2- | tr -d '\r\n')"

if [ -z "${PORTAINER_PASSWORD}" ]; then
	echo "Error: PORTAINER_PASSWORD is not set in /run/secrets/credentials." >&2
	exit 1
fi

umask 077
printf '%s' "${PORTAINER_PASSWORD}" > /run/portainer_admin_pwd

exec /opt/portainer/portainer \
	--data /data \
	--bind :9000 \
	--base-url /portainer \
	--http-enabled \
	--admin-password-file /run/portainer_admin_pwd
