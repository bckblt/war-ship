# P09 · Demirde ganimet toplama

1 Ocak 2027 · [CombatTest.tscn](../../combat/CombatTest.tscn) · Godot 4.7.2 · Linux · Jolt 60 Hz

## Oynayış

Sahneyi F6 ile aç. Sancaktaki Brik’i batır. Normal sahne 42 m’den başlar. Enkazla arandaki mesafe 26 m veya altına inene kadar yaklaş. Seçili enkazın etiketi menzilde turkuaz olur.

1. **S** ile bütün yelkenleri topla. **X** ile demir at. [Çapa inerken](descent.jpg) verilen toplama emri beklemeye alınmaz.
2. [Çapa tutunca](ready.jpg) **Q / E** ile sandığı seç. **F** tuşuna bir kez bas. Her sandık için ayrı emir ver. Süre dolana kadar top kullanabilirsin.
3. Ayrılmak için **X** ile çapayı topla. [Yarım kalan sandık](cancel.jpg) enkazda kalır. Tamamlanan sandık geminin ambarındadır.

![Odun aktarılırken 12 top ateşlendi, iskele bordası yeniden doluyor](loading.jpg)

## Test sonuçları

[Senaryo](looting.gd) Brik’i 18 m sancağa alıp iki salvoyla batırır. Klavye ve fare olayları savaş sahnesine gider. [Vulkan FFT](fft.txt) ve [ekransız Gerstner](gerstner.txt) sonuçları aşağıda.

| Kontrol | Sonuç |
|---|---|
| Açık yelken, toplanmış çapa, bırakma, iniş | F dört durumda da reddedildi. Çapa tutunca yeni F gerekti. |
| Q / E ve F | Seçim iki yönde değişti. Aktarım sırasında tekrar basmak hedefi veya süreyi değiştirmedi. |
| Odun aktarılırken iskele bordası | 1,33 saniyede ateş edildi. 48 gülleden 36 kaldı. |
| İlk sandık | 179. adımda ambar boştu. 180. adımda 4 odun ambara geçti. Doluluk 3/5 oldu. |
| Zincirde hareket | Üç saniyede yatay yer değiştirme FFT’de 0,497 m, Gerstner’da 0,709 m oldu. |
| İkinci sandıkta X | Bez aktarımı 1,50 saniyede durdu. Çapa tamamen toplandığında 4 odun gemide, 6 bez ve 2 halat enkazdaydı. 12 birimin tümü korundu. |

[Sürüklenme koşusunda](drift.txt) ilk yelken kademesi tamamen açıldı. Yelkenler toplandıktan sonra çapa tuttuğunda uzaklık 24,58 m idi. F kabul edildi. Korvet zincirde salınarak 26 m dışına çıkınca aktarım kesildi. Üç saniye sonunda mesafe 27,37 m idi. Üç sandık da suda kaldı.

Ek kontrollerde test kodu daha yakında ikinci bir enkaz gösterdi. Devam eden işlem ona geçmedi. Son fizik adımından önce kapasite düşürüldüğünde veya seçili sandık listeden çıkarıldığında aktarım yapılmadı. Çapanın normal yelken kilidini koruyarak, test içinde yelken açıklığını zorla değiştirmek de aktarımı durdurdu. Bunlar yerel durum değişiklikleriyle sınandı. P03–P08 testleri de geçti.

## Ayarlar ve tekrar

[Looting](../../combat/looting.gd) üzerindeki `range_m` ve `transfer_seconds` ilk denge değerleridir. Menzil gemi merkeziyle enkazın XZ mesafesinden hesaplanır. [Çapanın](../../ship/anchor_controller.gd) `HOLDING` durumu ve tam kapalı yelkenler her fizik adımında kontrol edilir. [Salvage](../../combat/salvage.gd) sandık kimliğini ve kapasiteyi aktarımdan hemen önce tekrar doğrular.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p09/looting.gd
godot --headless --path . --fixed-fps 60 --script res://validation/p09/looting.gd -- --drift
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p09/looting.gd -- --capture
```

Başarıda son satır `PASS P09` ile başlar ve çıkış kodu 0 olur. Grafikli koşu görüntüleri `user://p09-*.jpg` olarak kaydeder.
