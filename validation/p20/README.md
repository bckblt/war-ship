# P20 · Denizde sınırlı onarım

2 Ocak 2027 · [Harbor.tscn](../../voyage/Harbor.tscn) · Godot 4.7.2 · Jolt 60 Hz

## Oyunda deneme

1. İskelede [Onarım](dock.jpg) sekmesini aç. Deneme deposunda her malzemeden dörder birim var. Malzemeler gemiye kendiliğinden yüklenmiyor. Varsayılan tuzun yanına 1 odun, 1 bez ve 2 halat alırsan ambar 5/5 olur. İki bölümü de birer kez onarabilirsin.
2. Hasar alınca ambar panelinde seçilen bölümü, malzemeleri ve süreyi kontrol et. **R** tek onarım başlatır. Gövde %30 veya altındaysa önce gövde, aksi halde önce yelken seçilir. İlk seçenek için malzeme yoksa diğer hasarlı bölüm denenir.
3. [Yelken](sails.jpg) için 1 bez ve 1 halat gerekir. 4 saniyede kondisyon 60 yüzde puanı artar ve en fazla %100 olur. [Gövde](hull.jpg) için 1 odun ve 1 halat gerekir. 5 saniyede azami canın %25’i eklenir. Denizde varsayılan üst sınır %70, Korvet için 168/240. Bu oran [CombatTest.tscn](../../combat/CombatTest.tscn) içindeki Repairs düğümünün `hull_limit` alanından ayarlanır.
4. **G** yangını ayrıca söndürür. [Malzeme eksikse](short.jpg) işlem başlamaz. [Onarım kodu](../../combat/repairs.gd) bitiş anında ihtiyaç ve iki malzemeyi tekrar kontrol eder. Yalnız o anda ambarı ve kondisyonu birlikte değiştirir. [Dönüşte](report.jpg) kullanılmayan malzemeler depoya geçer.

## İtiş ve hız ölçümü

[Otomatik senaryo](repair.gd) yedi ayrı sefer açar. İlk üçünde aynı Korvet, 90° yönünden 10 m/s rüzgâr ve sıfır akıntı kullanıldı. İki hasarlı denemede savaş sistemine 12 kontrollü zincir isabeti verildi. Her seferde 240 fizik adımından sonra W ile aynı yelken kademesi açıldı. Tabloda 10. saniyede suya göre ileri hız ve ilk 10 saniyedeki toplam ileri itki yer alıyor.

| Deniz | Yelken | Hız (knot) | İtki (N·s) |
| --- | --- | ---: | ---: |
| Vulkan FFT | Sağlam | 5,017 | 1 375 115,3 |
| Vulkan FFT | %40 | 2,615 | 703 215,7 |
| Vulkan FFT | Onarılmış | 5,017 | 1 375 115,3 |
| Gerstner | Sağlam | 4,920 | 1 347 343,3 |
| Gerstner | %40 | 2,525 | 679 281,4 |
| Gerstner | Onarılmış | 4,920 | 1 347 343,3 |

İki denizde de onarılmış gemi ile sağlam gemi arasındaki hız farkı 0,1 knotun, itki farkı %1’in altında kaldı. Sekiz hızlı R girişinin ardından 150. adımda bir kez daha R verildi. 239. adımda yelken %40, ambar 3/5 ve iki malzeme hâlâ gemideydi. 240. adımda yelken %100 oldu ve yalnızca tuz kaldı.

## Gövde, iptal ve ganimet

- 18 demir isabeti ve yangınla başlayan denemede art arda 10 kez R verildi. 299. adımda gövde 36/240, ambarda 2 odun ve 2 halat vardı. 300. adımda gövde 96/240 oldu. Birer malzeme kaldı ve yangın sürdü. G ile söndürüldü.
- İkinci onarım %60 sınırında 144/240’ta durdu. Sınır %50’ye indirilince can azalmadı. %70’e dönünce depoda ikişer birim olmasına rağmen boşalan gemi stoklarıyla işlem başlamadı.
- İki bölüm de hasarlıyken kritik gövde seçildi. 299. adımda halat test tarafından kaldırılınca odun harcanmadı ve can 60 kaldı. Halat geri konup onarım yeniden başlatıldı. 120 adım sonra gemi batırıldı. Dört sandık tek enkazda kaldı. Sonraki 360 adımda işlem tekrar çalışmadı.
- Başka bir seferde 239. adımda limanın çıkış sinyali doğrudan tetiklendi. 250 adım sonra yelken hâlâ %50, depo tamdı. Bu kontrol sefer kapanışını sınar. Seyir ve çıkış koşulları P11–P14 testlerindedir.
- Son seferde Brik batırıldı. Yaklaşma ve bekleme süresi atlanarak enkazdan iki sandık oyun koduyla ambara aktarıldı. Devriyenin açılıştaki demir ve yangın atışları yapılmış kabul edildi. Korvet 44 metrede sabitlendi ve yelken açıldı. Devriye cephanesi toplam 72 gülleyle sınırlı, başlangıçta 48 demir, 12 yangın ve 12 zincir var. Devriye kendi kararıyla zincirli salvo attı. Gerçek mermi çarpışmaları yelkeni %40’a indirdi, gövde 240 kaldı. R ile 6 bez ve 2 halattan 5 bez ve 1 halat kaldı. Kısmen dolu iki sandıkla ve tuzla ambar hâlâ 5/5’ti. Dönüşte depo 9 bez ve 5 halata ulaştı.

## Tekrarlama

İçe aktarılmış projenin kökünde iki komutu ayrı ayrı çalıştır. Grafik testi ekran görüntülerini Godot kullanıcı dizinine kaydeder.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p20/repair.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p20/repair.gd -- --capture
```

[FFT kaydı](fft.txt) · [Gerstner kaydı](gerstner.txt) · [P02–P19 kontrolleri ve yerel karşılaştırma](regression.txt)
