FROM alpine:3.20
RUN apk add --no-cache git
COPY sync.sh /usr/local/bin/sync.sh
# Runs as root on purpose: the Integration volume belongs to the SoftdPAC app and is root-owned.
CMD ["/usr/local/bin/sync.sh"]
