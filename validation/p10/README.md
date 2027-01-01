# P10 · İskele ve sefer yükü

1 Ocak 2027 · [Harbor.tscn](../../voyage/Harbor.tscn) · Godot 4.7.2 · Jolt 60 Hz · Linux

F5 ile iskele açılır. Korvet’in cephaneliği 72 gülle, ambarı 5 yer alır. Gülleleri 12’şer seç. Tuz sandığı 1, çay sandığı 2 yer kaplar. Artı ve eksi düğmeleri yalnız taslağı değiştirir. İptal seçimleri sıfırlar. Demo yalnız PvE’ye izin verir. PvPvE seçimi kapalıdır.

![Örnek yükle iskele](dock.jpg)

[Deneme](departure.gd) gerçek menüye fare olayları verir. [Vulkan FFT](fft.txt) ve [ekransız Gerstner](gerstner.txt) aynı sonuçları verdi. Aşağıdaki üçlüler gülle, tuz, çay sırasındadır.

| Adım | Güvenli depo | Taslak | Gemide | Sefer |
|---|---|---|---|---:|
| Başlangıç | 96 / 8 / 4 | 36 / 1 / 0 | — | 0 |
| Seçim ve iptal | 96 / 8 / 4 | 0 / 0 / 0 | — | 0 |
| [Aşırı yük](overload.jpg) | 96 / 8 / 4 | 0 / 0 / 3 | — | 0 |
| Sahne bağlantısı yok | 96 / 8 / 4 | 36 / 1 / 1 | — | 0 |
| [Denize açıl düğmesine çift tıklama](sea.jpg) | 60 / 7 / 3 | 0 / 0 / 0 | 36 / 1 / 1 | 1 |
| Bir salvo | 60 / 7 / 3 | 0 / 0 / 0 | 24 / 1 / 1 | 1 |

Kilitli mod ve stoktan fazla mühimmat istekleri de reddedildi. Menü tıklaması atış başlatmadı. Başarılı açılışta P08 ambarı 3/5 doldu. Aynı seferde ikinci onay hiçbir miktarı değiştirmedi.

[Harbor](../../voyage/harbor.gd) arayüz olayını bitirdikten sonra savaş sahnesini kurar. [Manifest](../../voyage/manifest.gd) hazır gemide miktarları tekrar doğrular. Depo ancak o zaman azalır. Güllelerin sahibi Cannon, ticari sandıkların sahibi Korvet gövdesidir. Sefer kimliği P07 ve P08 ile ortaktır. Deneme profili bellekte tutulur ve Backspace demoyu sıfırlar. Eski seyir sahnesi ve savaş deneyi F6 ile ayrı çalıştırılabilir.

## Tekrarlama

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p10/departure.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p10/departure.gd -- --capture
```

Başarıda son satır `PASS P10` ile başlar. Görüntüler `user://p10-*.jpg` olarak kaydedilir.
