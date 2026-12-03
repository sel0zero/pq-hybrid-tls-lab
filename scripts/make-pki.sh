#!/usr/bin/env bash
# Builds a small PKI for the lab: a root CA and a server certificate signed by it.
# Usage: scripts/make-pki.sh [mldsa|ecdsa|ed25519]   (default: mldsa)
set -euo pipefail

MODE="${1:-mldsa}"
CNF="config/openssl.cnf"
OUT="out/pki-$MODE"

case "$MODE" in
  mldsa) KEYGEN=(-algorithm ML-DSA-65) ;;                         # post-quantum signature (FIPS 204)
  ecdsa) KEYGEN=(-algorithm EC -pkeyopt ec_paramgen_curve:P-256) ;; # classic signature, for comparison
  ed25519) KEYGEN=(-algorithm ED25519) ;;                           # classic, used for quick local tests
  *) echo "unknown mode: $MODE (use mldsa, ecdsa or ed25519)" >&2; exit 1 ;;
esac

mkdir -p "$OUT"

echo "[1/4] Root CA key ($MODE)"
openssl genpkey "${KEYGEN[@]}" -out "$OUT/ca.key"

echo "[2/4] Self-signed root CA certificate"
openssl req -x509 -new -config "$CNF" -extensions v3_ca \
  -key "$OUT/ca.key" -subj "/CN=PQ Lab Root CA ($MODE)" -days 365 \
  -out "$OUT/ca.crt"

echo "[3/4] Server key and signing request"
openssl genpkey "${KEYGEN[@]}" -out "$OUT/server.key"
openssl req -new -config "$CNF" \
  -key "$OUT/server.key" -subj "/CN=localhost" \
  -out "$OUT/server.csr"

echo "[4/4] Server certificate signed by the root CA"
openssl x509 -req -in "$OUT/server.csr" \
  -CA "$OUT/ca.crt" -CAkey "$OUT/ca.key" -CAcreateserial -days 90 \
  -extfile "$CNF" -extensions v3_server \
  -out "$OUT/server.crt"

openssl verify -CAfile "$OUT/ca.crt" "$OUT/server.crt"
echo "Done. Files are in $OUT/"
echo "Certificate sizes (bytes, DER):"
for c in ca server; do
  printf "  %-7s %s\n" "$c" "$(openssl x509 -in "$OUT/$c.crt" -outform DER | wc -c)"
done
