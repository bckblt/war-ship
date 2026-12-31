# P04 · Borda seçimi ve nişan yayı

31 Aralık 2026 · Godot 4.7.2 · Linux · Jolt 60 Hz · [CombatTest.tscn](../../combat/CombatTest.tscn)

## Deneme

Sahneyi Godot’ta açıp F6 ile çalıştır. Sağ fare tuşunu basılı tut ve imleci 42 m uzaktaki Brik’in gövdesine getir. Turkuaz yay geçerli bordayı, kesikli çizgi hedef doğrultusunu gösterir. Sol tuşa bir kez basınca **Atış istendi** yazar. Turuncu nişangâh çıktığında üst panel engelin nedenini gösterir. Sağ tuşu bırakınca sol sürükleme yeniden kamerayı döndürür.

![Korvetin sancak bordasından Brik’e nişan](starboard.jpg)

[Geçersiz pruva açısı](bow.jpg) · [Dönüş sonrası iskele isteği](port.jpg)

## Ayarlar ve P05 bağlantısı

[Ateş isteği sinyali](../../combat/broadside_aim.gd) sahnenin `BroadsideAim` düğümünde tanımlıdır. `fire_requested(ship_id, side, aim_point)` geçerli her sol basışta bir kez yayımlanır. Gönderen `player_corvette`, iskele −1 ve sancak +1. Son değer, kamera ışınıyla okyanusun ortalama yükseklik düzleminin kesiştiği dünya noktasıdır. P05’te namlu ve balistik hesap bu isteği kullanacak.

- Inspector’da `port_half_angle_deg` ve `starboard_half_angle_deg` başlangıçta 25° seçildi. Her yayın toplam açısı 50°. `port_range_m` ve `starboard_range_m` ayrı ayrı 60 m. Korvet’in 9,6 m genişliği için gövde merkezinin 6 m çevresindeki noktalar engellendi.
- [Yay çizimi](../../combat/broadside_overlay.gd) ve açı denetimi aynı yatay gemi eksenlerini kullanır. Pruvanın deniz düzlemindeki yönü ve yukarı yönün vektörel çarpımı sancaktır. Kamera açısı ve yalpa tarafı değiştirmez.

## Ölçülen sonuçlar

[Otomatik senaryo](aim_scenario.gd) fare olaylarını Godot görüntü alanına, seyir tuşlarını giriş sistemine gönderir. Her kabulde göndereni, bordayı ve hedef noktasını denetler. [Vulkan FFT](fft.txt) ve [ekransız Gerstner](gerstner.txt) testlerinin her birinde toplam 10 geçerli istek oluştu.

| Deneme | Seçilen borda | İstek |
|---|---|---:|
| 42 m sağ ve sol | Sancak ve iskele | Birer |
| Pruva, kıç, geminin merkezi | Yok | 0 |
| Sancak 65 m | Sancak, menzil dışında | 0 |
| İskele 60 m | İskele, tam sınırda | 1 |
| Sancak menzilini 30 m yapıp 42 m seçme | Sancak, menzil dışında | 0 |
| İskele yarı açısını 10° yapıp yayın önünü seçme | Yok | 0 |
| Aynı ayarlarda iskele 42 m ve geçerli sancak açısı | İskele ve sancak | Birer |
| Geçerli sancak noktasındaki menü düğmesi | Yok, düğme bir tıklama aldı | 0 |
| Kamera 180° döndükten sonra dünya +X ve −X | Sancak ve iskele | Birer |
| Nişanda sol tuşu basılı tutarak sürükleme | Sancak | 1 |
| Korvet döndükten sonra önceki sancak doğrultusu | Yok, pruva tarafında kaldı | 0 |
| Yeni iki bordaya 28 m uzaklıkta tıklama | Sancak ve iskele | Birer |

Korvet W ve D ile Vulkan’da +36,03°, Gerstner’de +36,00° baş açısına ulaştı. Sabit imlecin geçerliliği gemi dönerken değişti. Nişanda sol sürükleme iki kamera açısını da 0,00° değiştirdi. Fare tekerleği, V ile sıfırlama, açık sürüklemeyi kesme, sağ tuşu menüde bırakma, pencerenin odak kaybı sinyali ve nişandayken Backspace ile yeniden başlatma geçti. P03’ün ekransız seyir çıktısı [önceki kayıtla](../p03/gerstner.txt) birebir aynı kaldı.

## Tekrar çalıştırma

Proje kökünde çalıştır. İkinci komut grafik aygıtı gerektirir. İsteğe bağlı `--capture` görüntüleri `user://p04-starboard.jpg`, `user://p04-bow.jpg` ve `user://p04-port.jpg` yollarına kaydeder.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p04/aim_scenario.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p04/aim_scenario.gd -- --capture
godot --headless --path . --fixed-fps 60 --script res://validation/p03/combat_scenario.gd
```
