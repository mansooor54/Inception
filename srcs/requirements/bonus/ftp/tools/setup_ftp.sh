#!/bin/sh
set -eu

if [ ! -f /run/secrets/credentials ]; then
	echo "Error: /run/secrets/credentials is missing." >&2
	exit 1
fi

FTP_USER="${FTP_USER:-ftpuser}"
FTP_PASSWORD="$(grep '^FTP_PASSWORD=' /run/secrets/credentials | head -n 1 | cut -d'=' -f2- | tr -d '\r\n')"

if [ -z "${FTP_PASSWORD}" ]; then
	echo "Error: FTP_PASSWORD is not set in /run/secrets/credentials." >&2
	exit 1
fi

mkdir -p /var/run/vsftpd/empty /var/www/wordpress

if ! id "${FTP_USER}" >/dev/null 2>&1; then
	useradd -M -d /var/www/wordpress -s /bin/bash -G www-data "${FTP_USER}"
fi

echo "${FTP_USER}:${FTP_PASSWORD}" | chpasswd
echo "${FTP_USER}" > /etc/vsftpd.userlist

chgrp -R www-data /var/www/wordpress || true
chmod -R g+rwX /var/www/wordpress || true

if [ -n "${FTP_PASV_ADDRESS:-}" ]; then
	if grep -q '^pasv_address=' /etc/vsftpd.conf; then
		sed -i "s|^pasv_address=.*|pasv_address=${FTP_PASV_ADDRESS}|" /etc/vsftpd.conf
	else
		echo "pasv_address=${FTP_PASV_ADDRESS}" >> /etc/vsftpd.conf
	fi
fi

exec /usr/sbin/vsftpd /etc/vsftpd.conf
