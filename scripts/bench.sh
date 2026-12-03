#!/usr/bin/env bash
# Compares classic and post-quantum TLS 1.3 handshakes: bytes on the wire and time.
# Usage: scripts/bench.sh            (N=20 handshakes per case by default)
#        N=50 scripts/bench.sh
# Writes the results table to results/handshake.md
set -euo pipefail

N="${N:-20}"
PORT="${PORT:-8543}"
OUT="results/handshake.md"
# Each case: certificate, key exchange
CASES="${CASES:-ecdsa:classic ecdsa:hybrid mldsa:hybrid}"

group_for() {
  case "$1" in
    hybrid)  echo "X25519MLKEM768" ;;
    classic) echo "X25519" ;;
  esac
}

wait_for_port() {
  for _ in $(seq 1 25); do
    (echo > "/dev/tcp/127.0.0.1/$PORT") 2>/dev/null && return 0
    sleep 0.2
  done
  echo "server did not start on port $PORT" >&2; exit 1
}

mkdir -p results
TMP="$(mktemp)"
{
  echo "# Handshake comparison"
  echo
  echo "OpenSSL: \`$(openssl version)\` · $N handshakes per case · localhost"
  echo
  echo "| Certificate | Key exchange | Client → server (bytes) | Server → client (bytes) | Mean handshake (ms) |"
  echo "| --- | --- | ---: | ---: | ---: |"
} > "$TMP"

for c in $CASES; do
  PKI="${c%%:*}"; KEX="${c##*:}"; GROUP="$(group_for "$KEX")"
  DIR="out/pki-$PKI"
  [ -f "$DIR/server.crt" ] || scripts/make-pki.sh "$PKI" >/dev/null

  scripts/server.sh "$PKI" "$KEX" "$PORT" >/dev/null 2>&1 &
  SRV=$!
  wait_for_port

  CLIENT=(openssl s_client -connect "localhost:$PORT" -servername localhost -tls1_3
          -CAfile "$DIR/ca.crt" -verify_return_error -groups "$GROUP")

  # One handshake to count bytes: "SSL handshake has read X bytes and written Y bytes"
  LINE="$("${CLIENT[@]}" </dev/null 2>/dev/null | grep 'SSL handshake has read')"
  READ="$(awk '{print $5}' <<<"$LINE")"
  WRITTEN="$(awk '{print $9}' <<<"$LINE")"

  # N handshakes to time them
  START="$(date +%s%N)"
  for _ in $(seq 1 "$N"); do "${CLIENT[@]}" </dev/null >/dev/null 2>&1; done
  END="$(date +%s%N)"
  MS="$(awk -v s="$START" -v e="$END" -v n="$N" 'BEGIN{printf "%.1f", (e-s)/n/1e6}')"

  kill "$SRV" 2>/dev/null; wait "$SRV" 2>/dev/null || true

  echo "| $PKI | $GROUP | $WRITTEN | $READ | $MS |" >> "$TMP"
  echo "done: $PKI + $GROUP"
done

{
  echo
  echo "Times include starting a new \`openssl\` process for every handshake, so read them"
  echo "relative to each other, not as absolute TLS latency."
} >> "$TMP"

mv "$TMP" "$OUT"
echo
cat "$OUT"
