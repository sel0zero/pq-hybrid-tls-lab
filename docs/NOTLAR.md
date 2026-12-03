# Çalışma notlarım

Her oturumdan sonra öğrendiklerimi kendi cümlelerimle yazıyorum.

## Oturum 1 — TLS ne işi yarar,kuantum neyi kırar,neden hibrit?


- İnternetteki verinin yolculuğu.
  Bir siteye girdiğimizde gönderdiğimiz veri doğrudan siteye gitmez onlarca cihazın elinden geçen küçük paketlere bölünür
  Bu cihazların her biri, lprunmayan veriyi okuyabilir veya değiştirebilir.
  Örnek;
Evden example.com sitesine bağlandığmızda:
  1- Bilgisayar --> Wifi üzerinden modeme.
  2- Modem --> internet servis sağlayacısına
  3- Servis sağlayacı --> Routera
  4- Router --> Sitenin sunucusuna

  Şifreleme olmasaydı bu yoldaki herkes paketlerin içeriğini okuyabilirdi.Şifresiz bir HTTP ile bir giriş formu yolladığımızda paketin
  içeri şu şekilde gözükür.
  POST /login HTTP/1.1
  Host: example.com

  kullanici=selim&sifre=Gizli123

Securityde saldırganlardan gelen üç ayrı tehlike ayrı ayrı sınıflandırılır.TLS'in görevi üçüne birden bir çözüm sunmaktır ***

---

## Proje adım adım: laboratuvarı kurarken öğrendiklerim

Her adımın altındaki "Ön bilgi" kutusu, o adımı anlamak için bilmem gereken temel kavram.

### 1. Kendi sertifika otoritemi (CA) kurdum — `make-pki.sh`

> **Ön bilgi:** Asimetrik kriptografide her tarafın bir **açık anahtarı** (herkese verilir) ve bir
> **özel anahtarı** (sadece sahibinde) var. **Dijital imza** özel anahtarla atılır, açık anahtarla
> doğrulanır; "bunu ben yazdım ve kimse değiştirmedi" demenin yolu.

- **Sertifika** = "bu açık anahtar şu siteye ait" diyen ve bir **CA**'nın imzaladığı belge. Olmasaydı
  araya giren biri kendi açık anahtarını gönderip beni kandırabilirdi.
- Tarayıcılar sertifikaya **güven zinciri** ile güveniyor: site sertifikasını ara CA, ara CA'yı kök CA
  imzalıyor, kök de tarayıcıda önceden yüklü. Benim kök CA'm hiçbir tarayıcıda olmadığı için istemciye
  `-CAfile` ile kendim verdim.
- `openssl.cnf`'teki uzantılar sertifikanın ne yapabileceğini kısıtlıyor: kök `CA:TRUE` (sertifika
  imzalayabilir), sunucu `CA:FALSE` ve `serverAuth` (sadece TLS sunucusu olabilir).
- Özel anahtarlar (`*.key`) `.gitignore`'da; GitHub'a giderse herkes benim adıma imza atabilir.
- **En çarpıcı sonuç:** ML-DSA sunucu sertifikası **5.587 bayt**, ECDSA **461 bayt**, yani ~12 kat.
  Sebep: ML-DSA-65'te açık anahtar 1.952, imza 3.309 bayt; ECDSA'da ikisi de 100 baytın altında.

### 2. İlk hibrit TLS bağlantımı kurdum — `server.sh` / `client.sh`

> **Ön bilgi:** TLS iki iş yapar. **(1) Anahtar değişimi:** iki taraf, dinleyen birinin öğrenemeyeceği
> ortak bir sır üretir. **(2) Kimlik doğrulama:** sunucu sertifika ve imzayla kim olduğunu kanıtlar.
> Sonra veri, o ortak sırdan türetilen anahtarla **AES** (simetrik şifreleme) ile şifrelenir.
> Kuantum bilgisayardaki **Shor algoritması** RSA ve eliptik eğrileri, yani bugünkü anahtar
> değişimini (X25519) ve imzaları (ECDSA) kırıyor.

Çıktıyı satır satır okumayı öğrendim:

| Satır | Anlamı |
| --- | --- |
| `Negotiated TLS1.3 group: X25519MLKEM768` | Anahtar değişimi **hibrit**: X25519 + ML-KEM-768 birlikte |
| `Signature type: mldsa65` | Sunucu kimliğini **post-kuantum imzayla** kanıtladı |
| `Verification: OK` | Sertifika zinciri benim CA'mla doğrulandı |
| `Ciphersuite: TLS_AES_256_GCM_SHA384` | Veri AES-256 ile şifreli. **Bu kısım değişmedi**, çünkü kuantum (Grover) AES'i sadece yarı güce indiriyor; AES-256 için bu hâlâ 128 bit, yeterli |
| `Hash used: UNDEF` | Hata değil: ML-DSA mesajı ayrı bir hash'ten geçirmeden imzalıyor |

- Sadece hibrit teklif eden istemci, sadece klasik bilen sunucuya bağlanamadı: **`SSL alert number 40`**
  (handshake failure, ortak yöntem yok). Gerçek tarayıcılar ikisini birden teklif ediyor, sunucu
  bilmiyorsa klasiğe düşüyor.
- `Connection refused` ise TLS hatası değil, karşıda dinleyen sunucu yok demek (sunucuyu kapatmıştım).

### 3. Neden hibrit, neden şimdi?

> **Ön bilgi:** Henüz kriptografiyi kırabilecek bir kuantum bilgisayar yok ve ne zaman geleceği belirsiz.

- **Şimdi kaydet, sonra çöz:** Saldırgan bugünkü trafiği kaydedip ileride kuantumla çözebilir. Bu
  yüzden **anahtar değişimi** acil. **İmzalar** daha az acil, çünkü sahte imza sadece bağlantı anında
  işe yarar.
- **Mosca teoremi:** veri kaç yıl gizli kalmalı (x) + geçiş kaç yıl sürer (y) > kuantuma kaç yıl var (z)
  ise geç kalmışız.
- **Neden hibrit:** ML-KEM yeni. 2022'de NIST'in son turlarındaki SIKE, normal bir bilgisayarla
  yaklaşık bir saatte kırıldı. Hibritte saldırganın **ikisini birden** kırması lazım.

### 4. Klasik ve hibrit bağlantıyı ölçtüm — `bench.sh`

| Kurulum | İstemci → sunucu | Sunucu → istemci | Süre |
| --- | ---: | ---: | ---: |
| ECDSA + X25519 | 322 B | 832 B | 6,5 ms |
| ECDSA + hibrit | 1.500 B | 1.921 B | 6,7 ms |
| ML-DSA + hibrit | 1.500 B | 10.284 B | 7,8 ms |

- **Hibrit anahtar değişimi ucuz:** her yöne ~1 KB, ~0,2 ms. Chrome bu yüzden varsayılan olarak
  kullanıyor.
- **Pahalı olan post-kuantum sertifika:** sunucunun gönderdiği veri 12 katına çıkıyor. Ara CA da
  eklenirse ~15 KB olur, TCP'nin ilk turda gönderebildiği ~14,6 KB'ı aşar ve bağlantıya bir tur
  ekler. Sektör bu yüzden önce anahtar değişimini, sonra sertifikaları değiştiriyor.
- Süreler her denemede yeni `openssl` süreci açmayı da içeriyor; mutlak değil, göreceli okunmalı.

### 5. El sıkışmayı paket olarak yakaladım — tshark

> **Ön bilgi:** TLS el sıkışması **ClientHello** (istemcinin teklifi ve anahtar payı) ve
> **ServerHello** (sunucunun seçimi ve anahtar payı) ile başlar. Bu iki mesaj şifresiz gider.

| Mesaj | Grup | Anahtar payı | İçinde ne var |
| --- | --- | ---: | --- |
| ClientHello | 4588 (0x11EC) | 1.216 B | ML-KEM açık anahtarı 1.184 + X25519 anahtarı 32 |
| ServerHello | 4588 (0x11EC) | 1.120 B | ML-KEM şifreli metni 1.088 + X25519 anahtarı 32 |

- Hibriti paketin içinde gördüm: iki algoritmanın payı yan yana gidiyor. Klasik X25519'da pay sadece 32 bayt.
- Bu paylar şifresiz gittiği için "şimdi kaydet, sonra çöz" saldırganı tam olarak bunları kaydeder.

### 6. Yol boyunca karşılaştığım hatalar

| Hata | Sebep | Çözüm |
| --- | --- | --- |
| `Author identity unknown` | Git'e adımı ve e-postamı tanıtmamıştım | `git config --global user.name / user.email` |
| `tshark: command not found` | Paket kurulu değildi | `sudo apt install tshark` |
| `Unable to locate package gh` | Paket listesi eskiydi | `sudo apt update`, olmazsa GitHub'ın resmi deposu |
| `gh` girişi tamamlanmadı | Tarayıcıda onaylamadan terminalde `Ctrl+C`'ye bastım, bekleyen giriş iptal oldu | Kodu girip onaylayana kadar terminali beklemede bırakmak |
| `Connection refused` | Sunucu çalışmıyordu | Önce sunucuyu başlatmak |

Windows klasöründe WSL ile çalışırken `core.fileMode false` gerekti; yoksa Git her dosyayı
"çalıştırılabilir" diye değişmiş sanıyor.
