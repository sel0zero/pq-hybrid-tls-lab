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


  


