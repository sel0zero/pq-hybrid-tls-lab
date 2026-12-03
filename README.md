# pq-hybrid-tls-lab

A small, reproducible lab for **post-quantum TLS 1.3**: an ML-DSA certificate chain and a
hybrid X25519 + ML-KEM-768 key exchange, compared against a classic ECDSA / X25519 setup.

> Status: work in progress. Built as a learning project while studying the move to
> post-quantum cryptography.

## Why

Traffic recorded today can be decrypted later once large quantum computers exist
("harvest now, decrypt later"). Hybrid key exchange combines a classic algorithm with a
post-quantum one, so the connection stays safe as long as **either** of them holds.

## Requirements

- Linux or WSL (tested on Kali Linux under WSL2)
- OpenSSL **3.5 or newer** (`openssl version`) — ML-KEM and ML-DSA landed in 3.5

## Quick start

```bash
scripts/make-pki.sh mldsa   # post-quantum CA + server certificate
scripts/make-pki.sh ecdsa   # classic CA + server certificate, for comparison
```

## Roadmap

- [x] ML-DSA-65 root CA and server certificate
- [ ] TLS 1.3 server and client with X25519MLKEM768
- [ ] Classic vs hybrid comparison: handshake size and time
- [ ] Packet capture of the hybrid key share
- [ ] Results table

## Layout

| Path | What it is |
| --- | --- |
| `config/openssl.cnf` | Certificate extensions for the CA and the server |
| `scripts/make-pki.sh` | Builds the CA and server certificate |
| `docs/NOTLAR.md` | My study notes (Turkish) |
