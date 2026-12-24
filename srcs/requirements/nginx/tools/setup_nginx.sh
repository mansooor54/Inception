#!/bin/sh
set -eu

export DOMAIN_NAME="${DOMAIN_NAME:-malmarzo.42.fr}"
DOMAIN="${DOMAIN_NAME}"
CERT_FILE="/etc/nginx/ssl/inception.crt"
KEY_FILE="/etc/nginx/ssl/inception.key"

mkdir -p /etc/nginx/ssl

if [ ! -f "${CERT_FILE}" ] || [ ! -f "${KEY_FILE}" ]; then
	echo "Generating self-signed TLS certificate for ${DOMAIN}..."
	openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
		-keyout "${KEY_FILE}" \
		-out "${CERT_FILE}" \
		-subj "/C=AE/ST=AbuDhabi/L=AbuDhabi/O=42AbuDhabi/OU=Inception/CN=${DOMAIN}" \
		-addext "subjectAltName=DNS:${DOMAIN},DNS:localhost,IP:127.0.0.1"
	chmod 600 "${KEY_FILE}"
fi

envsubst '${DOMAIN_NAME}' < /etc/nginx/templates/inception.conf.template > /etc/nginx/conf.d/inception.conf

nginx -t

exec nginx -g "daemon off;"
