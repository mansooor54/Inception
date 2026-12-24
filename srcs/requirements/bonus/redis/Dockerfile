FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		redis-server \
	&& rm -rf /var/lib/apt/lists/*

COPY conf/redis.conf /etc/redis/redis.conf
COPY tools/setup_redis.sh /usr/local/bin/setup_redis.sh

RUN chmod +x /usr/local/bin/setup_redis.sh \
	&& mkdir -p /var/lib/redis /run/redis \
	&& chown -R redis:redis /var/lib/redis /run/redis /etc/redis

EXPOSE 6379

ENTRYPOINT ["/usr/local/bin/setup_redis.sh"]
