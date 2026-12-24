FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		php8.2-cli \
		php8.2-mysql \
		curl \
		ca-certificates \
	&& rm -rf /var/lib/apt/lists/* \
	&& mkdir -p /var/www/adminer/adminer \
	&& curl -fsSL https://www.adminer.org/latest.php -o /var/www/adminer/adminer/index.php \
	&& printf '<?php header("Location: /adminer/"); exit;\n' > /var/www/adminer/index.php

COPY tools/setup_adminer.sh /usr/local/bin/setup_adminer.sh
RUN chmod +x /usr/local/bin/setup_adminer.sh

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/setup_adminer.sh"]
