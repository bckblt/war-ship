# P02 · Korvet kalkışı ve ikinci yelken kademesi

31 Aralık 2026 · Godot 4.7.2 Standard · Jolt 60 Hz · main.tscn · Gerstner

P01 ile aynı koşullarda gemi kuzeye dönük ve hareketsiz başladı. Doğudan 10 m/s sabit rüzgâr esti. Akıntı, bölgesel sapma, ani esintiler ve dümen girdisi yoktu. Süre ilk W ile başladı ve ilk grubun üç saniyelik açılışını içerdi. Hızlar suya göredir. Eksi yan hız iskele yönünü gösterir. GPU ile üretilen FFT denizindeki süreler bu deneyde ölçülmedi.

## İlk kademe

| Koşul | 10 sn ileri (kn) | 10 sn yan (kn) | 15 sn ileri (kn) | 15 sn yan (kn) |
|---|---:|---:|---:|---:|
| F3 önce | 2,840151 | −0,408410 | 3,762914 | −0,402715 |
| F3 sonra · üç tekrarın her biri | 4,999429 | −0,353797 | 5,999802 | −0,323292 |
| F1 önce ve sonra | 4,951163 | −0,593728 | 5,973194 | −0,513837 |
| F1 → F3 → F1 önce ve sonra | 4,951163 | −0,593729 | 5,973196 | −0,513837 |

Korvet’in hedeflerden sapması −0,000571 ve −0,000198 kn. Uskuna’ya ait önceki ve sonraki kayıtlar her iki seçim yolunda da aynı. [P01 ham verisi](../p01/corvette_launch.csv) korundu. [Yeni üç kalkış](corvette_launch.csv) ayrı kaydedildi.

## Ayar

Yalnız [Korvet profili](../../ship/configs/tier3_corvette.tres) değişti. Genel düşük hız çarpanı 1,5 olarak kaldı. İlk grubun pozitif ileri kuvvetine eklenen payı belirleyen eğride başlangıç değeri 3,05’ten 8,15’e çıktı. İki noktalı eğride örneğin 12 başlangıç değeri, 10 sn’de 5,0684 kn ve 15 sn’de 5,7344 kn verdi. Bu nedenle ara hızdaki desteği ayrı ayarladık.

Yeni eğrinin 2,80 m/s noktasındaki değeri 3,57, sağ ve sol eğimleri −3,5. Başlangıç ve 3,85 m/s bitiş eğimleri sıfır. Bu hızın üzerinde ek itiş kalmaz. İkinci grubun alanı açıldıkça mevcut aerodinamik kuvveti artar. Tuş olayı doğrudan hız veya ek bir itki atamaz.

## İkinci W ve geri toplama

İkinci W, 15. saniyedeki ölçümün hemen ardından gönderildi. Her fizik adımında yelken alanı ve hız kontrol edildi. İlk ve son örneklerin yanında geçiş ortası da kaydedildi.

| Zaman (sn) | Alan (m²) | İleri kuvvet (N) | İleri (kn) | Yan (kn) |
|---|---:|---:|---:|---:|
| 14,983 | 410,00 | 50.606 | 5,998326 | −0,323410 |
| 15,000 | 410,00 | 50.652 | 5,999802 | −0,323292 |
| 15,017 | 410,04 | 50.702 | 6,001279 | −0,323175 |
| 16,500 | 617,50 | 64.910 | 6,168373 | −0,342487 |
| 18,000 | 825,01 | 64.678 | 6,377590 | −0,423523 |
| 20,000 | 825,01 | 61.232 | 6,664320 | −0,532264 |

- Komut anında yelken açıklığı ve hız aynı kaldı. 15–20 sn arasında en büyük tek adım hız farkı 0,002514 kn. İlk kademede kalan kontrol koşusu 20. saniyede 6,474675 kn ölçtü. İkinci kademenin kazancı 0,189645 kn.
- Kontrol koşusunda 20. saniyede rüzgâr kesilince ilk adımda ileri kuvvet +48.979 N’dan −966 N’a indi. Hareketten kaynaklanan hava direnci sürerken pozitif itiş kayboldu.
- Geçiş koşusunda 20, 21, 22 ve 23. saniyelerde S, W, S, S gönderildi. 26. saniyede yelken alanı ve kuvvet sıfıra indi. Gemi ataletle süzüldü.

## Tekrar

Godot içe aktarımı tamamlandıktan sonra proje kökünde çalıştır. Gerekirse `godot` yerine yerel çalıştırıcının yolunu kullan. Karşılaştırma için P01’in üç kalkış testini de çalıştır.

```sh
godot --headless --fixed-fps 60 --path . --script res://validation/p02/stage_transition.gd -- user://p02-check.csv
godot --headless --fixed-fps 60 --path . --script res://validation/p01/corvette_launch.gd -- user://p02-launch.csv
```

[Geçiş testi](stage_transition.gd) için 10 ve 15 sn hız toleransı 0,01 kn, tek fizik adımındaki sıçrama eşiği 0,02 kn. Bunlar test için seçilen sınırlar. F1 yeniden seçiminde ileri ve yan hız vektörünün farkı en çok 0,0001 kn olabilir. İkinci W’den önceki F3 kontrolü ile geçiş koşusu da aynı sınırla karşılaştırılır.

[Önceki değerler](before.csv) Git 988e5b6 profilinde, çıktı yolunun ardından `--baseline` eklenerek alındı. Bu seçenek yalnız F3 hedef toleransı denetimini atlar. Eski profili kendiliğinden yüklemez. [Sonraki değerler](after.csv) yeni profille alındı. İkinci Godot sürecinde aynı çıktı tekrar üretildi.
