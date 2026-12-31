# P01 · F3 Korvet kalkışını tekrarlama

[Ölçüm tablosu](../../BLACK_TIDE_PLAN.md#p01) · [Ham veriler](corvette_launch.csv) · [Godot testi](corvette_launch.gd)

31 Aralık 2026 tarihinde Git `988e5b6` üzerindeki oyun dosyalarıyla Godot 4.7.2 Standard ve Jolt kullanıldı. Bu ölçüm, P02 ayarları öncesindeki referanstır. Bir sonraki karşılaştırmada CSV’yi farklı adla kaydet.

## Çalıştırma

İlk açılışta Godot’un proje kaynaklarını içe aktarmasını bekle. Proje kökünde `godot` yerine gerektiğinde editörün çalıştırılabilir dosyasının yolunu kullan.

```sh
godot --headless --fixed-fps 60 --path . --script res://validation/p01/corvette_launch.gd -- user://p01-repeat.csv
```

Son argüman çıktı yoludur. Betik başarılı olduğunda `P01 OK` ile 48 satır bildirir. Her kalkış için 0–15 saniye arasında saniyede bir kayıt vardır. Başarı koşulu ölçümün geçerliliğidir. 5 ve 6 knot hedefleriyle farklar ayrıca hesaplanır.

## Koşullar ve yöntem

- Her kalkışta main.tscn yeniden oluşturulur. Test ana sahnenin bellekteki kopyasında Gerstner dalgalarını kullanır. Böylece ekransız ortamda GPU gerektiren FFT çalışmaz. Sonuçlar bu deniz modeli için geçerlidir.
- F3 tuş olayıyla Tier3Corvette.tscn ve tier3_corvette.tres seçilir. Gemi sahnedeki ilk konumunda (271,681 · 37,29969 · −58,25687 m), kuzeye bakarak durur. Doğudan 10 m/s rüzgâr batıya eser. Otomatik hava değişimi, esinti, bölgesel ve zamana bağlı rüzgâr değişimi kapalıdır. Akıntı sıfırdır.
- İlk W girişinden başlayarak 600 ve 900 fizik adımı sayılır. Pruva, grandi ve mizana gabya yelkenleri 180. adımda tamamen açılır. Kontrolcüye ikinci bir kademe emri verilmez. Çapa, dümen, rüzgâr, akıntı ve yelken açıklığı her adımda kontrol edilir.
- Suya göre yatay hız, o anki pruva ve sancak eksenlerinin yatay birim vektörleriyle ayrı ayrı çarpılır. Her eksen için `(vx × eksen_x + vz × eksen_z) × 3600 / 1852` knot değerini verir. Yan hızda eksi iskeleye, artı sancağa doğrudur. Son sütun ölçülen ileri hızdan hedefi çıkarır.
- Aynı başlangıçla üç tekrar aynı sonucu verdi. Bağımsız ikinci Godot sürecinin çıktısı ilk CSV ile bayt düzeyinde eşleşti. Kaydedilen dünya hızları ve eksenlerden 48 örneğin iki hız bileşeni tekrar hesaplanarak kontrol edildi.
