# P12 · Açık deniz kaçışı

1 Ocak 2027 · [Harbor.tscn](../../voyage/Harbor.tscn) · Godot 4.7.2 · Linux · Jolt 60 Hz

## İskeleden boğaza

F5 ile iskeleyi açıp **Denize açıl** düğmesine bas. Sağ üst panel her iki çıkışın pusula yönünü ve uzaklığını gösterir. Mavi kapı Fener Limanı’nın 90 m batısında. Turkuaz koyun batı tarafında Korvet’in dönebilmesi için [fener adası koyun doğusuna alındı](port.jpg). Ticaret iskelesinin ve demirli çıkışın yerleri aynı.

1. **W** tuşuna bir kez bas. **A** ile dümeni tam iskeleye getirip bırak. Dümen açısı bıraktığın yerde kalır.
2. Pusula yaklaşık **273°** gösterince **D** ile dümeni 0° civarına geri getir. Gerekirse kamerayı tekerlekle uzaklaştır.
3. [Mavi bayraklar arasından](gate.jpg) geç ve okları izleyerek batıya, 270° yönüne ilerle. Sağ üstteki yön düzeltmesi geminin su üzerindeki yatay hareketine göre hesaplanır. Sayaç 20 saniyeyi doldurunca çıkış isteği gönderilir.

![Açık deniz koridorunda kalan süre ve yön düzeltmesi](progress.jpg)

## Kurallar

- [Boğaz](../../voyage/strait.gd) 260 m uzunluğunda, 68 m genişliğinde. XZ düzleminde gemi merkezinin girişe göre boyuna ve enine uzaklığı ölçülür. Uzunluk hesabında 16 knot tasarım hedefi 20 saniyede yaklaşık 165 m yapar. Hızlı seyir ve dalgalar için pay bırakıldı.
- Batıya doğru hız bileşeni saniyede en az 0,5 m olduğunda süre ilerler. Bu ilk eşik küçük salınımları eler. Durmak, yana kaymak ve [ters seyir](reverse.jpg) süre kazandırmaz. Koridorun herhangi bir kenarından ayrılmak birikimi siler.
- Boğaz çapa ve hava koşulu aramaz. [Harbor](../../voyage/harbor.gd) hem Fener Limanı hem açık deniz için aynı çıkış isteğini sefer ve kaptan kimliğiyle tek kez iletir. Bu rotanın anahtarı `open_sea`. [Başarıdan](exit.jpg) sonra sahne açık kalır. Depoya aktarım ve seferin kapatılması P14 kapsamındadır.

## Bitiş deneyi

[Senaryo](strait.gd) iki deniz sisteminde üçer koşu yaptı. Oyun saniyesi 60 fizik adımı. Tablodaki hız, çıkış anındaki batı bileşeni. Kalan mesafe boğazın sonuna kadar.

| Deneme | Rüzgârın geldiği yön ve hız | Çıkış hızı | Kalan mesafe | Çıkış isteği |
|---|---|---:|---:|---:|
| [Gerstner](gerstner.txt) | 090° · 10 m/s | 5,32 m/s | 130,70 m | 1 |
| [Vulkan FFT](fft.txt) | 090° · 10 m/s | 5,28 m/s | 131,27 m | 1 |
| [Gerstner, fırtına](storm-gerstner.txt) | 065° · 24 m/s | 11,10 m/s | 52,10 m | 1 |
| [Vulkan FFT, fırtına](storm-fft.txt) | 065° · 24 m/s | 11,16 m/s | 52,40 m | 1 |
| [İskeleden Gerstner](direct-gerstner.txt) | 090° · 10 m/s | 3,51 m/s | 189,51 m | 1 |
| [İskeleden Vulkan FFT](direct-fft.txt) | 090° · 10 m/s | 3,53 m/s | 189,73 m | 1 |

İlk dört koşuda test kodu çapayı gemiden ayırdı ve denemelerin başlangıç konumlarıyla hızlarını belirledi. Kontrollerde gerçek gemi fiziği, su ve rüzgâr çalıştı. Hareketsizken ve ters seyirde sayaç sıfırda kaldı. 19. saniyede gemi sınırın hemen içinde yana sürüklenmeye başladı. Yanal hareket süre eklemedi. Gemi 34 m sınırını aşınca sayaç sıfırlandı. Yeniden girişte 8,23 m/s ilk hızla başlayıp 19,983 saniyede henüz istek olmadığını ve 20,000 saniyede bir istek geldiğini doğruladık. Aynı sefer için ayrıca gönderilen Fener Limanı bildirimi ikinci bir çıkış üretmedi. Ambar ile depo değişmedi.

Son iki koşuda iskeleden itibaren konum ve hız müdahalesi olmadan normal oyun kontrolleri kullanıldı. W ile kalkıştan kapıya Gerstner’da 49,32 sn, FFT’de 49,35 sn geçti. P03–P11 kontrolleri de geçti.

[Boğazda fırtına görüntüsü](storm.jpg)

## Tekrarlama

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p12/strait.gd
godot --headless --path . --fixed-fps 60 --script res://validation/p12/strait.gd -- --storm
godot --headless --path . --fixed-fps 60 --script res://validation/p12/strait.gd -- --direct
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p12/strait.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p12/strait.gd -- --storm --capture
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p12/strait.gd -- --direct --capture
```

Başarıda son satır `PASS P12` ile başlar. Görüntüler `user://p12-*.jpg` konumuna yazılır. Her grafikli koşu aynı adlı görüntüleri yeniler.
