# Handshake comparison

OpenSSL: `OpenSSL 3.6.3 9 Jun 2026 (Library: OpenSSL 3.6.3 9 Jun 2026)` · 20 handshakes per case · localhost

| Certificate | Key exchange | Client → server (bytes) | Server → client (bytes) | Mean handshake (ms) |
| --- | --- | ---: | ---: | ---: |
| ecdsa | X25519 | 322 | 832 | 6.5 |
| ecdsa | X25519MLKEM768 | 1500 | 1921 | 6.7 |
| mldsa | X25519MLKEM768 | 1500 | 10284 | 7.8 |

Times include starting a new `openssl` process for every handshake, so read them
relative to each other, not as absolute TLS latency.
