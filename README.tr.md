# pq-hybrid-tls-lab

[English](README.md) · **Türkçe**

**Post-kuantum TLS 1.3** için küçük ve tekrarlanabilir bir laboratuvar: ML-DSA ile imzalanmış
bir sertifika zinciri ve hibrit X25519 + ML-KEM-768 anahtar değişimi, klasik ECDSA / X25519
kurulumuyla karşılaştırmalı olarak.

> Post-kuantum kriptografiye geçişi öğrenirken hazırladığım bir öğrenme projesi.

## Neden

Bugün kaydedilen şifreli trafik, büyük kuantum bilgisayarlar ortaya çıktığında çözülebilir
("şimdi kaydet, sonra çöz" / harvest now, decrypt later). Hibrit anahtar değişimi klasik bir
algoritmayı post-kuantum bir algoritmayla birleştirir; ikisinden **biri** sağlam kaldığı
sürece bağlantı güvende kalır.

## Gereksinimler

- Linux veya WSL (WSL2 üzerinde Kali Linux ile test edildi)
- OpenSSL **3.5 veya üstü** (`openssl version`) — ML-KEM ve ML-DSA 3.5 sürümüyle geldi

## Hızlı başlangıç

```bash
scripts/make-pki.sh mldsa          # post-kuantum CA + sunucu sertifikası
scripts/make-pki.sh ecdsa          # karşılaştırma için klasik CA + sunucu sertifikası

scripts/server.sh mldsa hybrid     # 1. terminal: TLS 1.3 sunucusu
scripts/client.sh mldsa hybrid     # 2. terminal: bağlan ve nelerin seçildiğini göster

scripts/bench.sh                   # tüm kurulumları karşılaştır, results/handshake.md dosyasına yazar
```

Başarılı bir hibrit bağlantının çıktısı:

```
Signature type: mldsa65
Verification: OK
Negotiated TLS1.3 group: X25519MLKEM768
```

Yalnızca hibrit grubu teklif eden bir istemci, yalnızca X25519 bilen bir sunucuyla
anlaşamaz (`SSL alert number 40`, el sıkışma hatası). Gerçek istemciler ikisini birden
teklif ettiği için klasik yönteme geri döner.

## Sonuçlar

Kali Linux (WSL2), OpenSSL 3.6.3, her kurulum için 20 el sıkışma, localhost üzerinde ölçüldü.
Tam tablo: [`results/handshake.md`](results/handshake.md).

| Sertifika | Anahtar değişimi | İstemci → sunucu | Sunucu → istemci | Ortalama el sıkışma |
| --- | --- | ---: | ---: | ---: |
| ECDSA P-256 | X25519 | 322 B | 832 B | 6,5 ms |
| ECDSA P-256 | X25519MLKEM768 | 1.500 B | 1.921 B | 6,7 ms |
| ML-DSA-65 | X25519MLKEM768 | 1.500 B | 10.284 B | 7,8 ms |

Rakamların gösterdikleri:

- **Hibrit anahtar değişimi ucuz.** Bir yöne 1.178 B, diğer yöne 1.089 B ekliyor — bunlar
  ML-KEM-768 açık anahtarı (1.184 B) ve şifreli metni (1.088 B) — ve yaklaşık 0,2 ms.
- **Asıl maliyet post-kuantum sertifikalarda.** ML-DSA-65, sunucunun gönderdiği veriye
  yaklaşık 8,4 KB ekliyor: daha büyük bir sertifika (açık anahtar 1.952 B, imza 3.309 B) ve
  el sıkışmadaki 3.309 B'lık imza. Zincirde bir ara CA da olsaydı, sunucunun ilk gönderimi
  TCP'nin ilk turda gönderebildiği ~14,6 KB'ı (10 segmentlik başlangıç penceresi) aşar ve
  gerçek ağlarda bağlantıya bir tur gidiş-dönüş eklerdi.
- Bu, sektörün izlediği yolla örtüşüyor: önce hibrit anahtar değişimi, çünkü kaydedilen
  trafik bugünden risk altında; post-kuantum sertifikalar sonra, çünkü daha pahalılar ve
  sahte imza üretmek için kuantum bilgisayarın bağlantı anında var olması gerekiyor.

Süreler her el sıkışmada yeni bir `openssl` sürecinin başlatılmasını da içeriyor; bu yüzden
mutlak gecikme olarak değil, birbirleriyle karşılaştırarak okunmalı.

### Paketin içinde

Bir hibrit el sıkışmanın paket kaydı
[`results/hybrid-handshake.pcapng`](results/hybrid-handshake.pcapng) dosyasında (Wireshark ile
açılabilir). Anahtar paylarını kayıttan okumak için:

```bash
tshark -r results/hybrid-handshake.pcapng -Y "tls.handshake.type == 1 || tls.handshake.type == 2" \
  -T fields -e tls.handshake.type -e tls.handshake.extensions_key_share_group \
  -e tls.handshake.extensions_key_share_key_exchange_length
```

| Mesaj | Grup | Anahtar payı |
| --- | --- | ---: |
| ClientHello (1) | 4588 = 0x11EC, X25519MLKEM768 | 1.216 B |
| ServerHello (2) | 4588 = 0x11EC, X25519MLKEM768 | 1.120 B |

İstemcinin payı, ML-KEM-768 açık anahtarı (1.184 B) ve ardından X25519 açık anahtarından
(32 B) oluşuyor; sunucu ML-KEM-768 şifreli metni (1.088 B) ve kendi X25519 anahtarıyla
(32 B) cevap veriyor. İki ortak sır birleştiriliyor; yani saldırganın iki algoritmayı da
kırması gerekiyor. Klasik X25519'da pay her iki yönde de 32 B.

## Yol haritası

- [x] ML-DSA-65 kök CA ve sunucu sertifikası
- [x] X25519MLKEM768 ile TLS 1.3 sunucusu ve istemcisi
- [x] Klasik ve hibrit karşılaştırması: el sıkışma boyutu ve süresi
- [x] Hibrit anahtar payının paket kaydı

## Dosya yapısı

| Yol | Ne olduğu |
| --- | --- |
| `config/openssl.cnf` | CA ve sunucu sertifikalarının uzantıları |
| `scripts/make-pki.sh` | CA ve sunucu sertifikasını oluşturur |
| `scripts/server.sh`, `scripts/client.sh` | TLS 1.3 test sunucusu ve istemcisi |
| `scripts/bench.sh` | El sıkışma boyutu ve süresi karşılaştırması |
| `results/handshake.md` | Son ölçüm çıktısı |
| `results/hybrid-handshake.pcapng` | Bir hibrit el sıkışmanın paket kaydı |
| `docs/NOTLAR.md` | Çalışma notlarım |
