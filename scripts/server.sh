#!/usr/bin/env bash
# Starts a TLS 1.3 test server on localhost.
# Usage: scripts/server.sh [mldsa|ecdsa] [hybrid|classic] [port]
#   certificate: mldsa (post-quantum) or ecdsa (classic)   default: mldsa
#   key exchange: hybrid (X25519MLKEM768) or classic (X25519) default: hybrid
set -euo pipefail

PKI="${1:-mldsa}"
KEX="${2:-hybrid}"
PORT="${3:-8443}"
DIR="out/pki-$PKI"

case "$KEX" in
  hybrid)  GROUP="X25519MLKEM768" ;;  # X25519 + ML-KEM-768 (FIPS 203)
  classic) GROUP="X25519" ;;
  *) echo "unknown key exchange: $KEX (use hybrid or classic)" >&2; exit 1 ;;
esac

[ -f "$DIR/server.crt" ] || { echo "missing $DIR — run scripts/make-pki.sh $PKI first" >&2; exit 1; }

echo "Listening on localhost:$PORT  (certificate: $PKI, key exchange: $GROUP)"
echo "Stop with Ctrl+C."
exec openssl s_server -accept "$PORT" -tls1_3 \
  -cert "$DIR/server.crt" -key "$DIR/server.key" \
  -groups "$GROUP" -www
