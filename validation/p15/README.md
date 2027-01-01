# P15 · Tüccarın iki yönde seyri

1 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · `voyage/Harbor.tscn`

İskeleden denize açıl. Kamerayı tekerlekle uzaklaştırıp doğuya bak. Sabit Brik ile **TÜCCAR** ayrı hedeflerdir. Tüccar 160 gövde puanlı bir T2 Brik. Demirlediğinde bez ve çay taşır. İkinci yönü denemek için Harbor sahnesinde `reverse_merchant_route` seçeneğini aç.

## Rota ve denetim

- Noktalar başlangıçtaki Korvet'e göre yatay X/Z düzleminde A (86, 48) ve B (86, −18) metredir. İlk ters yön denemesinde kuzeydeki sahile temas görüldü. Son rota ticaret iskelesinin güneyinde kalır.
- Geminin ilk pozundan sonra fizik motoru, yelkenler, rüzgâr ve dümen hareketi üretir. Pilot pruvanın hedefle yaptığı açıyı ölçer. Yana sürüklenme ve dönüş hızını hesaba katar. Üçüncü kademeden 30 m kala birinciye iner. 12 m yarıçapa girince geçiş sayılır. İlk geçişten sonra tekrar yelken açar, ikinci geçişten sonra yelkenleri toplar ve demir atar.
- W ve S Korvet'in kademesini 0 → 1 → 0 değiştirdi. A ve D birer saniye basılı tutuldu. İki yönde de oyuncu dümeni −17,39° ve 0,00° ölçüldü. D sonunda tüccar kuzeye giderken −34,89°, güneye giderken +34,89° dümen tuttu. X ile Korvet demirlediğinde tüccarın çapası hâlâ gemide, yelkeni üçüncü kademedeydi.
- Oyuncunun komut yolundan `merchant_brig` adına gönderilen emirler reddedildi. Kamera, deniz takibi ve seyir paneli Korvet'e bağlı kaldı. Tüccarın adı ve sağlığı oyuncunun hedef göstergesinde yer aldı. B noktasında etiketin diğer gemilerin can çubuklarıyla ve top göstergesiyle çakışmadığı sınandı.

## Ölçüm

10 m/s doğu rüzgârı. İskeleden kalkış komutundan itibaren geçen simülasyon süresi saniye cinsindendir. Her yön ayrı seferdir. Seyir sırasında konum veya hız ayarlanmadı.

| Deniz | Yön | İlk nokta | Son nokta | Çarpışma |
|---|---|---|---|---|
| Vulkan FFT | [Kuzey](north.jpg) | A 30,17 | B 61,93 | 0 |
| Vulkan FFT | [Güney](south.jpg) | B 30,22 | A 61,83 | 0 |
| Gerstner | Kuzey | A 30,05 | B 61,75 | 0 |
| Gerstner | Güney | B 30,47 | A 61,25 | 0 |

Her geçişte tüccar birinci yelken kademesindeydi. Son geçişten 9,5 saniye sonra çapa tutuyordu. Güney denemesi bittikten sonra 16 kontrollü isabetle tüccarın batışı sınandı. Bez ve çay tek enkazda kaldı. Sabit hedef ve Korvet yüzmeye devam etti. [P03–P14 ekransız tekrarları](regression.txt) geçti.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p15/merchant.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p15/merchant.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](merchant.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot'un `user://` dizinine yazılır.
