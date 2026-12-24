FROM debian:bookworm

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
	&& apt-get install -y --no-install-recommends \
		vsftpd \
	&& rm -rf /var/lib/apt/lists/* \
	&& mkdir -p /var/run/vsftpd/empty /var/www/wordpress

COPY conf/vsftpd.conf /etc/vsftpd.conf
COPY tools/setup_ftp.sh /usr/local/bin/setup_ftp.sh

RUN chmod +x /usr/local/bin/setup_ftp.sh

EXPOSE 21 21100-21110

ENTRYPOINT ["/usr/local/bin/setup_ftp.sh"]
