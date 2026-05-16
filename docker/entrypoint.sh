#!/bin/sh
set -e

# mitmproxy CA-Zertifikat ins System-Bundle eintragen, damit auch Bun-basierte
# Binaries (wie opencode) HTTPS-Requests über mitmproxy verifizieren können.
# NODE_EXTRA_CA_CERTS reicht dafür nicht aus, da Bun BoringSSL verwendet.
if [ -f /etc/mitmproxy/certs/mitmproxy-ca-cert.pem ]; then
  cp /etc/mitmproxy/certs/mitmproxy-ca-cert.pem /usr/local/share/ca-certificates/mitmproxy.crt
  update-ca-certificates --fresh > /dev/null 2>&1 || true
fi

exec docker-entrypoint.sh "$@"
