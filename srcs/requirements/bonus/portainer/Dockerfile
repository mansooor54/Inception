FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive
ARG PORTAINER_VERSION=2.45.6

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		curl \
		ca-certificates \
		tar \
	&& rm -rf /var/lib/apt/lists/* \
	&& ARCH="$(dpkg --print-architecture)" \
	&& mkdir -p /opt /data \
	&& curl -fsSL "https://github.com/portainer/portainer/releases/download/${PORTAINER_VERSION}/portainer-${PORTAINER_VERSION}-linux-${ARCH}.tar.gz" \
		-o /tmp/portainer.tar.gz \
	&& tar -xzf /tmp/portainer.tar.gz -C /opt \
	&& rm -f /tmp/portainer.tar.gz \
	&& chmod +x /opt/portainer/portainer

COPY tools/setup_portainer.sh /usr/local/bin/setup_portainer.sh
RUN chmod +x /usr/local/bin/setup_portainer.sh

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup_portainer.sh"]
