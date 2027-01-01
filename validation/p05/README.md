# P05 · Tek demir gülle ve ilk temas

1 Ocak 2027 · Godot 4.7.2 · Linux · Jolt 60 Hz · [CombatTest.tscn](../../combat/CombatTest.tscn)

## Oyunda deneme

Godot’ta sahneyi açıp F6’ya bas. Sağ fare tuşunu basılı tut, sancakta 42 m ileride duran Brik’in gövdesine nişan al ve bir kez sol tıkla. Altın iz gülleyi takip eder. İsabet yerinde **GÖVDEYE İSABET** görünür. Aynı bordada Brik’in yanındaki açık suya ateş edince mavi **SUYA DÜŞTÜ** işareti çıkar. İşaretler 1,35 saniye kalır. Pruvaya nişan aldığında top ateş etmez.

![Korvetten Brik’e doğru uçan gülle](flight.jpg)

[Sancak isabeti](default.jpg) · [İskele isabeti](near.jpg) · [Kısa düşen atış](short.jpg)

## Ölçülen sonuçlar

[Otomatik test](ballistics.gd) hem [ekransız Gerstner](gerstner.txt) hem [Vulkan FFT](fft.txt) ile geçti. Her çalıştırmada dokuz gülle üretildi. Sekiz ayrı gülle birer temas bildirdi, birinin ömrü temassız doldu. Test her atışın ardından gülle nesnesinin silindiğini ve `Cannon` altında gülle kalmadığını doğruladı.

İlk üç atışta test, seyir halindeki Korvet’e fare girdisi gönderdi. Öncesinde geçersiz pruva tıklaması sıfır gülle üretti. Son altı denemede test başlangıç koşullarını doğrudan [IronShot](../../combat/iron_shot.gd) üzerinde belirledi.

| Deneme | Gerstner | FFT |
|---|---|---|
| Sancak, başlangıçta 42 m, 32 m/s | 64 karede Brik | 64 karede Brik |
| İskele, 20 m, 32 m/s | 22 karede Brik | 22 karede Brik |
| Sancak, 56 m, yalnız bu atışta 18 m/s | Su, hedef merkezinden 13,968 m önce | Su, hedef merkezinden 15,257 m önce |
| 1.200 m/s, 2 cm kalınlığında plaka | İlk adımda 6,99 m’de isabet | Aynı |
| Aynı adımda iki kesişim, plaka 7 m’de | Yalnız su | Yalnız su |
| Aynı hız, plaka 4 m’de | Yalnız plaka | Yalnız plaka |
| Adımın iki ucu su üstünde, ortada yapay dalga tepesi | İlk adımda su | İlk adımda su |
| Atıcının gövdesi içinden çıkış | Yalnız Brik | Yalnız Brik |
| Deneme ömrü 0,08 s | 5 karede silindi, sıfır temas | Aynı |

Kısa düşüş mesafesi dünya X ekseninde ölçüldü. Temas anında geminin okuduğu su yüksekliği ile olayın Y koordinatı Gerstner’de 36,97143 ve 36,97141 m, FFT’de 37,92465 ve 37,92464 m idi. Gövde içinden yapılan denemede ön kontrol ışını Korvet’i gördü. Atıcıyı hariç tutan gülle aynı noktadan çıkıp Brik’e ulaştı.

## Sonraki partlar için bağlantılar

- [Cannon](../../combat/cannon.gd), `BroadsideAim.fire_requested` isteğini alır. İki bordada da 12 top var. P05’te iskelede `Cannon_Port_6`, sancakta `Cannon_Starboard_6` kullanılır. Paylaşılan top modelinin uç halkasındaki 88 köşenin merkezi yaklaşık `(0, 0.5913, -0.9984)`. Bu noktayı topun dünya dönüşümüyle çarpmak yalpayı ve geminin yönünü hesaba katar. Gemiye göre namlu merkezi `(±4.685, 4.388, -1.291)`, iskele pozitif X.
- Varsayılan namlu hızı 32 m/s, yerçekimi 9,81 m/s², ömür 6 s. Hedefe ulaşılabiliyorsa alçak yay, aksi durumda 45° seçilir. Gülle ayrıldıktan sonra gemiden bağımsız ilerler. Modelin çapı 17 cm. Çarpışma denetimi her fizik adımında merkezin izlediği doğru parçasını tarar.
- İlk katı yüzeye kadarki su yüksekliği dünya XZ konumunda en fazla 25 cm aralıkla örneklenir. Suya giriş aralığı 12 kez ikiye bölünür. Eşzamanlı temasta su seçilir. Bu testler CombatTest’in Gerstner ve FFT yüzeylerini kapsar.
- P06’da dolum ve stok denetimi ateş isteği ile gülle üretimi arasına girer. `Cannon.fired` çıkan her gülleyi bildirir. P07’de hasar için `Cannon.impacted` üzerinden yalnızca `HULL` işlenir. Olayda yerel `shot_id`, `shooter_id`, `kind`, dünya konumu `position` ve varsa `target_id` bulunur. `WATER` ve kimliksiz engel teması `OBSTACLE` ayrıdır.

## Tekrarlama

İçe aktarma tamamlandıktan sonra proje kökünde çalıştır. Grafik testi görüntüleri `user://p05-*.jpg` dosyalarına yazar.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p05/ballistics.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p05/ballistics.gd -- --capture
godot --headless --path . --fixed-fps 60 --script res://validation/p04/aim_scenario.gd
```

P05 testi başarıda `PASS P05 | 8 unique contacts | no shots left` yazıp 0 ile çıkar. Git’e eklenen dosyalarla hazırlanan temiz kopyada mevcut içe aktarma önbelleği kullanıldı. Ekransız kayıt iki kopyada da aynı çıktı. P04’ün ekransız testi de [önceki kayıtla](../p04/gerstner.txt) birebir eşleşti.

İlk Vulkan açılışında Intel aygıtı bağlantıyı kaybetti. NVIDIA çekirdek modülü 580.196.07, kurulu kullanıcı kütüphanesi 580.196.11 idi. FFT testi ve 120 karelik sahne açılışı RTX 3070 üzerinde yalnızca ilgili sürece 580.196.07 kütüphaneleri verilerek başarılı oldu. Sistem sürücüleri değiştirilmedi.
