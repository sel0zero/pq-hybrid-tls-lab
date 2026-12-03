# pq-hybrid-tls-lab

**English** · [Türkçe](README.tr.md)

A small, reproducible lab for **post-quantum TLS 1.3**: an ML-DSA certificate chain and a
hybrid X25519 + ML-KEM-768 key exchange, compared against a classic ECDSA / X25519 setup.

> Built as a learning project while studying the move to post-quantum cryptography.

## Why

Traffic recorded today can be decrypted later once large quantum computers exist
("harvest now, decrypt later"). Hybrid key exchange combines a classic algorithm with a
post-quantum one, so the connection stays safe as long as **either** of them holds.

## Requirements

- Linux or WSL (tested on Kali Linux under WSL2)
- OpenSSL **3.5 or newer** (`openssl version`) — ML-KEM and ML-DSA landed in 3.5

## Quick start

```bash
scripts/make-pki.sh mldsa          # post-quantum CA + server certificate
scripts/make-pki.sh ecdsa          # classic CA + server certificate, for comparison

scripts/server.sh mldsa hybrid     # terminal 1: TLS 1.3 server
scripts/client.sh mldsa hybrid     # terminal 2: connect and show what was negotiated

scripts/bench.sh                   # compare all setups, writes results/handshake.md
```

A successful hybrid connection prints:

```
Signature type: mldsa65
Verification: OK
Negotiated TLS1.3 group: X25519MLKEM768
```

A client that offers only the hybrid group cannot talk to a server that knows only X25519
(`SSL alert number 40`, handshake failure). Real clients offer both, so they fall back.

## Results

Measured on Kali Linux (WSL2), OpenSSL 3.6.3, 20 handshakes per case, localhost.
Full table: [`results/handshake.md`](results/handshake.md).

| Certificate | Key exchange | Client → server | Server → client | Mean handshake |
| --- | --- | ---: | ---: | ---: |
| ECDSA P-256 | X25519 | 322 B | 832 B | 6.5 ms |
| ECDSA P-256 | X25519MLKEM768 | 1,500 B | 1,921 B | 6.7 ms |
| ML-DSA-65 | X25519MLKEM768 | 1,500 B | 10,284 B | 7.8 ms |

What the numbers show:

- **Hybrid key exchange is cheap.** It adds 1,178 B one way and 1,089 B the other — the
  ML-KEM-768 public key (1,184 B) and ciphertext (1,088 B) — and about 0.2 ms.
- **Post-quantum certificates are the expensive part.** ML-DSA-65 adds about 8.4 KB to
  what the server sends: a larger certificate (public key 1,952 B, signature 3,309 B) plus
  a 3,309 B handshake signature. With an intermediate CA in the chain, the server's first
  flight would pass the ~14.6 KB that TCP sends in its first round trip (initial window of
  10 segments), adding a round trip on real networks.
- This matches how the industry is moving: hybrid key exchange first, because recorded
  traffic is at risk today; post-quantum certificates later, because they cost more and
  forging a signature needs a quantum computer at connection time.

Times include starting a new `openssl` process per handshake, so compare them with each
other rather than reading them as absolute latency.

### On the wire

A capture of one hybrid handshake is in
[`results/hybrid-handshake.pcapng`](results/hybrid-handshake.pcapng) (open it in Wireshark).
Reading the key shares out of it:

```bash
tshark -r results/hybrid-handshake.pcapng -Y "tls.handshake.type == 1 || tls.handshake.type == 2" \
  -T fields -e tls.handshake.type -e tls.handshake.extensions_key_share_group \
  -e tls.handshake.extensions_key_share_key_exchange_length
```

| Message | Group | Key share |
| --- | --- | ---: |
| ClientHello (1) | 4588 = 0x11EC, X25519MLKEM768 | 1,216 B |
| ServerHello (2) | 4588 = 0x11EC, X25519MLKEM768 | 1,120 B |

The client's share is an ML-KEM-768 public key (1,184 B) followed by an X25519 public key
(32 B); the server answers with an ML-KEM-768 ciphertext (1,088 B) and its own X25519 key
(32 B). Both shared secrets are combined, so an attacker has to break both algorithms.
A classic X25519 share is 32 B in each direction.

## Roadmap

- [x] ML-DSA-65 root CA and server certificate
- [x] TLS 1.3 server and client with X25519MLKEM768
- [x] Classic vs hybrid comparison: handshake size and time
- [x] Packet capture of the hybrid key share

## Layout

| Path | What it is |
| --- | --- |
| `config/openssl.cnf` | Certificate extensions for the CA and the server |
| `scripts/make-pki.sh` | Builds the CA and server certificate |
| `scripts/server.sh`, `scripts/client.sh` | TLS 1.3 test server and client |
| `scripts/bench.sh` | Handshake size and time comparison |
| `results/handshake.md` | Latest benchmark output |
| `results/hybrid-handshake.pcapng` | Packet capture of one hybrid handshake |
| `docs/NOTLAR.md` | My study notes (Turkish) |
