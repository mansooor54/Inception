#!/bin/sh
set -eu

ROOT_DIR="$(cd "$(dirname "$0")/../../.." && pwd)"
SECRETS_DIR="${ROOT_DIR}/secrets"
ENV_FILE="${ROOT_DIR}/srcs/.env"
ENV_EXAMPLE="${ROOT_DIR}/srcs/.env.example"

generate_secret() {
	openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 20
}

mkdir -p "${SECRETS_DIR}"
chmod 700 "${SECRETS_DIR}"

if [ ! -f "${SECRETS_DIR}/db_root_password.txt" ]; then
	generate_secret > "${SECRETS_DIR}/db_root_password.txt"
	chmod 600 "${SECRETS_DIR}/db_root_password.txt"
	echo "Created ${SECRETS_DIR}/db_root_password.txt"
fi

if [ ! -f "${SECRETS_DIR}/db_password.txt" ]; then
	generate_secret > "${SECRETS_DIR}/db_password.txt"
	chmod 600 "${SECRETS_DIR}/db_password.txt"
	echo "Created ${SECRETS_DIR}/db_password.txt"
fi

if [ ! -f "${SECRETS_DIR}/credentials.txt" ]; then
	WP_ADMIN_PWD="$(generate_secret)"
	WP_USER_PWD="$(generate_secret)"
	FTP_PWD="$(generate_secret)"
	PORTAINER_PWD="$(generate_secret)"
	cat <<EOF > "${SECRETS_DIR}/credentials.txt"
WP_ADMIN_PASSWORD=${WP_ADMIN_PWD}
WP_USER_PASSWORD=${WP_USER_PWD}
FTP_PASSWORD=${FTP_PWD}
PORTAINER_PASSWORD=${PORTAINER_PWD}
EOF
	chmod 600 "${SECRETS_DIR}/credentials.txt"
	echo "Created ${SECRETS_DIR}/credentials.txt"
fi

if [ ! -f "${ENV_FILE}" ]; then
	cp "${ENV_EXAMPLE}" "${ENV_FILE}"
	chmod 600 "${ENV_FILE}"
	echo "Created ${ENV_FILE} from template"
fi
