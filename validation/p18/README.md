# P18 · Zincirli gülle ve yelken hasarı

2 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · [Liman](../../voyage/Harbor.tscn) ve [seyir sahnesi](../../main.tscn)

## Zincirli gülleyi deneme

İskelede iki mühimmatı 12’li takımlarla 72 gülle kapasiteli ortak cephaneliğe yükle. Varsayılan yük 36 demir ve 12 zincirli gülle. Denizde **1** ile gövdeye demir, **2** ile yelkene zincir seç. Sağ tuşla hedefin su çizgisine nişan al ve sol tuşla ateş et. Zincir seçildiğinde topçu nişan yüksekliğini 15 m artırır. Her yelken isabeti 5 yüzde puanı götürür. Hedef etiketi kalan kondisyonu mavi renkte gösterir.

Gövdenin üzerindeki yelken hedefi, gemi sınıfına göre boyutlandırılan bir kutudur. Toplanmış yelkenlerin donanımı da bu alandadır. Kutu gemilerin hareketini engellemez. Demir gülle bu alanı görmez. Zincirli gülle gövdeye denk gelirse gövde canını eksiltmez. Aynı atış kimliği ikinci hasarı üretemez.

## Atış ve stok testi

- [İskelede](load.jpg) önce 48 demir ve 24 zincir ile kapasite sınırı doğrulandı. Sonra 36 demir ve 24 zincir yüklendi. [İlk salvo](flight.jpg) havadayken demir seçildi. Sancak topları dolmadan yeniden ateşlenemedi. Havada kalan 12 gülle de zincirli türünü korudu.
- 42 m mesafede [Brik’e](rig.jpg) 10/12 yelken isabeti geldi. Kondisyon %50, gövde 160/160 kaldı. Diğer bordada aynı mesafeye yerleştirilen F1 Uskuna’da 8/12 isabetle kondisyon %60, gövde 100/100 oldu. Aynı isabet gövde teması olarak yeniden gönderildiğinde reddedildi.
- [Dönüş raporu](report.jpg) için test limanın çıkış sinyalini tetikledi. İki salvonun toplam maliyeti 24 zincirli gülle. Depoda 12 zincir ve 96 demir kaldı. Liman çıkış koşulları P11 testinde ayrıca sınandı.

## F3 kalkışı

Her kalkış için yeni bir Korvet kullanıldı. Doğudan sabit 10 m/s rüzgâr, sıfır akıntı ve tek W komutu verildi. Hasarlı ve onarılmış denemelerde 12 kontrollü yelken isabeti P07 hasar yolundan işlendi. Onarım, testte `set_sail_condition(1.0)` çağrısı ile yapıldı. Oyuncunun denizde onarım yapabilmesi P20’ye planlandı. Üç koşulda da gövde 240/240 kaldı.

| Deniz | Kondisyon | 3 sn (kn) | 10 sn (kn) | 15 sn (kn) | 15 sn ileri itki (kN·s) |
| --- | --- | ---: | ---: | ---: | ---: |
| FFT | Sağlam %100 | 1,165 | 4,879 | 6,064 | 1 759,94 |
| FFT | Hasarlı %40 | 0,495 | 2,499 | 3,669 | 1 021,33 |
| FFT | Onarılmış %100 | 1,165 | 4,878 | 6,064 | 1 759,94 |
| Gerstner | Sağlam %100 | 1,133 | 4,999 | 6,000 | 1 745,31 |
| Gerstner | Hasarlı %40 | 0,476 | 2,614 | 3,632 | 1 013,49 |
| Gerstner | Onarılmış %100 | 1,133 | 4,999 | 6,000 | 1 745,31 |

Ana kuvvetle kalkış desteği, kondisyonla bir kez ölçeklenen ortak rüzgâr basıncını kullanıyor. Geminin hızı, yönü ve yelken açısı sabitken FFT’de ana kuvvet 37 734 N’dan 15 094 N’a, destek 205 021 N’dan 82 009 N’a düştü. Her ikisi de sağlam değerin %40’ına indi. %0’da ikisi de sıfırlandı. Test ayrıca 0–1 dışındaki girişlerin sınırlandığını doğruladı.

Serbest seyirde yavaş gemi daha uzun süre kalkış desteği alır. Gerstner’de 15. saniyedeki anlık toplam kuvvet bu yüzden hasarlı gemide daha yüksekti. Hasar etkisini ölçmek için test eşit hızdaki kuvvetleri, 900 fizik adımındaki toplam itkiyi ve üç ayrı andaki seyir hızlarını karşılaştırıyor.

[1 Ocak tarihli test sonuçları](regression.txt) P02’nin sağlam gemi hız kaydıyla birebir eşleştiğini ve P03–P17 denemelerinin geçtiğini gösteriyor.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p18/chain_shot.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p18/chain_shot.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](chain_shot.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot’un `user://` dizinine yazılır.
