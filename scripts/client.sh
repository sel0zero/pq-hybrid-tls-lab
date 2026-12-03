#!/usr/bin/env bash
# Connects to the test server, verifies its certificate and prints what was negotiated.
# Usage: scripts/client.sh [mldsa|ecdsa] [hybrid|classic] [port]
set -euo pipefail

PKI="${1:-mldsa}"
KEX="${2:-hybrid}"
PORT="${3:-8443}"
DIR="out/pki-$PKI"

case "$KEX" in
  hybrid)  GROUP="X25519MLKEM768" ;;
  classic) GROUP="X25519" ;;
  *) echo "unknown key exchange: $KEX (use hybrid or classic)" >&2; exit 1 ;;
esac

openssl s_client -connect "localhost:$PORT" -servername localhost -tls1_3 \
  -CAfile "$DIR/ca.crt" -verify_return_error \
  -groups "$GROUP" -brief </dev/null
