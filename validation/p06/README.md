# P06 · Bağımsız borda dolumu ve salvo

1 Ocak 2027 · Godot 4.7.2 · Linux · Jolt 60 Hz · [CombatTest.tscn](../../combat/CombatTest.tscn)

## Oyunda deneme

Sahneyi F6 ile çalıştır. Sağ fare tuşunu basılı tutup iskele tarafındaki açık suya bir kez sol tıkla. İskele dolarken imleci sancakta duran Brik’in gövdesine getir ve yeniden ateş et. Alt panelde iki ayrı sayaç ve ortada ortak gülle stoku var. Sağ tuşu bıraktığında da sayaçlar görünür. Backspace denemeyi başlangıç stokuyla yeniler.

![İskele dolarken sancaktan çıkan 12 gülle ve iki dolum sayacı](salvo.jpg)

[Brik’e 12 isabet](contacts.jpg) · [Son beş topun önizlemesi](partial.jpg) · [Boş stok](empty.jpg)

## Atış kuralı

- [Cannon](../../combat/cannon.gd) üzerinde başlangıç için `ammunition = 72` ve `reload_seconds = 8.0` seçildi. Denge için iki değer de Inspector’dan değiştirilebilir. Her namlu bir demir gülle tüketir. Tam salvo 12 gülle harcar. Eldeki stok daha azsa kalan güllelerin tamamı ateşlenir ve aynı dolum süresi uygulanır.
- F3 modelindeki `Cannon_Port_1…12` ve `Cannon_Starboard_1…12` namlu ağızları ölçüldü. Uç halkasının yerel merkezi 24 topta da yaklaşık `(0, 0.5913, -0.9984)`. Gemi ekseninde iskele +X, sancak −X. Namlu sırası kıçtan başa Z = −12,20…+11,80 m. Ek bağlantı noktası gerekmedi.
- Kısıtlı stokta seçim ortadaki 6 ve 7 numaralı toplardan dışa doğru ilerler. Beş gülleyle 4–8 numaralı toplar çalışır. Yatayda paralel giden atışların ortası imleçteki deniz noktasını hedefler. Her [gülle](../../combat/iron_shot.gd) kendi namlusunun dünya konumundan çıkıp kendi ilk temasını bildirir.
- Atış kabulünde bütün salvo stoktan bir kerede düşer ve seçili borda doluma girer. Bunlar ilk `fired` sinyalinden önce olur. `salvo_fired` aynı emrin güllelerini gruplar. [Gösterge](../../combat/salvo_hud.gd) ile [nişan paneli](../../combat/broadside_overlay.gd) ateşlenebilir top sayısını aynı `salvo_size` hesabından alır.
- [Temas işaretleri](../../combat/shot_feedback.gd) salvo başına tek sonuç başlığında toplanır. P07’de hasar için her gülleye ait `Cannon.impacted` olayının `HULL` türünü ve hedef kimliğini kullan. Görsel başlık hasar kaynağı değildir.

## Bitiş testi

[Senaryo](salvo.gd) ilk açılışta 72 gülleyi doğrular, ardından sadece deneme için stoku 29 yapar. Gerçek fare girdileriyle aynı sahnede ilerler. Aşağıdaki süreler ilk tıklamadan itibaren geçen oyun süresidir. Sayaçlar giriş işlendiği andaki kalan saniyeyi gösterir.

| Zaman | İşlem | İskele | Sancak | Çıkan | Stok |
|---:|---|---:|---:|---:|---:|
| 0,00 | İskele | 8,00 | 0 | 12 | 29 → 17 |
| 0,00 | Aynı adımda ikinci tık | 8,00 | 0 | 0 | 17 |
| 0,75 | İskele dolarken tık | 7,25 | 0 | 0 | 17 |
| 1,50 | Sancak | 6,50 | 8,00 | 12 | 17 → 5 |
| 1,50 | Aynı adımda ikinci tık | 6,50 | 8,00 | 0 | 5 |
| 2,25 | Sancak dolarken tık | 5,75 | 7,25 | 0 | 5 |
| 7,98 | İskele hazır olmadan bir fizik adımı önce | 0,017 | 1,517 | 0 | 5 |
| 8,10 | İskele, önizlemede 5 top | 8,00 | 1,40 | 5 | 5 → 0 |
| 9,58 | Sancak hazırken iki boş tık | 6,517 | 0 | 0 | 0 |

[Vulkan FFT](fft.txt) ve [ekransız Gerstner](gerstner.txt) kayıtlarında aynı sıra görüldü. Brik’e 12, suya 17 ayrı temas kaydedildi. Aynı gülle ikinci olay üretmedi. Sahnede gülle kalmadı. HUD üstündeki tıklama, yanlış atıcı ve geçersiz borda hiçbir gülle harcamadı. Backspace ile yeni sahneye dönüldüğünde her iki borda da hazırdı ve stok 72 idi.

## Yeniden başlatma ve önceki testler

Vulkan’da salvo denemesinden sonra Backspace ile yeniden başlatma sırasında eski denizin gecikmiş GPU yanıtları hataya yol açtı. P05 sürümünde de hatayı yeniden ürettik. [FFT okuma kodunda](../../water_ext/fft/fft_ocean.gd) her isteğin katmanları ve kaynak denize zayıf referansı artık birlikte tutuluyor. Yalnızca hâlâ etkin olan istek su yüksekliğini güncelleyebiliyor.

P05 kopyasına yalnızca bu düzeltme uygulandığında aynı yeniden başlatma hatasız geçti. P06’da yeni sahnede FFT verisinin hazır olduğu ayrıca doğrulandı. [14 yüklemede](fft_restart.txt) ilk dalga yüksekliği her seferinde +0,178206 m ölçüldü. P04 nişan testi ile P05 tek gülle testi de geçti. P05 testi her atış için bir gülle ve 1 saniye dolum kullanarak eski tek namlu denemelerini korur.

## Tekrarlama

İçe aktarma tamamlanınca proje kökünde çalıştır. Grafik testi `--capture` ile dört görüntüyü `user://p06-*.jpg` olarak yazar.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p06/salvo.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p06/salvo.gd -- --capture
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p03/fft_restart.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p04/aim_scenario.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p05/ballistics.gd
```

P06 için çıkış kodu 0, son satır `PASS P06` ile başlıyor ve kayıtta motor hatası bulunmuyor. Bu makinedeki NVIDIA sürüm farkı nedeniyle Vulkan testlerinde yalnızca oyun sürecine çekirdek modülüyle uyumlu 580.196.07 kütüphaneleri verildi.
