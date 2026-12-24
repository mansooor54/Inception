FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		nginx \
		openssl \
		ca-certificates \
		gettext-base \
	&& rm -rf /var/lib/apt/lists/* \
	&& rm -f /etc/nginx/sites-enabled/default \
	&& mkdir -p /etc/nginx/ssl /etc/nginx/templates /var/www/wordpress

COPY conf/nginx.conf /etc/nginx/templates/inception.conf.template
COPY tools/setup_nginx.sh /usr/local/bin/setup_nginx.sh

RUN chmod +x /usr/local/bin/setup_nginx.sh

EXPOSE 443

ENTRYPOINT ["/usr/local/bin/setup_nginx.sh"]
