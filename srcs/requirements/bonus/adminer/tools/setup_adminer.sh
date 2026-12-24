#!/bin/sh
set -eu

exec php8.2 -S 0.0.0.0:8080 -t /var/www/adminer
