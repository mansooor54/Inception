FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		python3 \
	&& rm -rf /var/lib/apt/lists/* \
	&& mkdir -p /var/www/website

COPY conf/ /var/www/website/
COPY tools/server.py /usr/local/bin/server.py

RUN chmod +x /usr/local/bin/server.py

EXPOSE 8080

ENTRYPOINT ["python3", "/usr/local/bin/server.py"]
