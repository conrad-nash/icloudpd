FROM icloudpd/icloudpd:latest

COPY run_sync.sh /usr/local/bin/run_sync.sh
COPY icon.png /app/icon.png
RUN chmod +x /usr/local/bin/run_sync.sh

LABEL net.unraid.docker.icon="https://raw.githubusercontent.com/conrad-nash/icloudpd/main/icon.png"

ENTRYPOINT ["/bin/sh"]
CMD ["/usr/local/bin/run_sync.sh"]
