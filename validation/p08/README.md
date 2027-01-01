# P08 · Enkaz ve sınırlı ambar

1 Ocak 2027 · Godot 4.7.2 · Linux · Jolt 60 Hz · [CombatTest.tscn](../../combat/CombatTest.tscn)

F6 ile sahneyi çalıştır. Sancaktaki Brik’i batırınca kırık güverte ve sandıklar su yüzeyinde kalır. Sol üstte kendi ambarın, enkaz üzerinde mesafe ve sandık sayısı görünür. P08 testi aktarımı doğrudan çağırır. F ile süreli toplama P09 kapsamındadır.

![Batış konumunda üç sandık ve boş ambar](wreck.jpg)

## Miktar ve sahiplik

[Test](cargo.gd) Brik’i 24 m sancağa yerleştirir ve iki gerçek salvo ateşler. [Gerstner](gerstner.txt) ve [Vulkan FFT](fft.txt) kayıtlarında aynı sonuçlar alındı. Kayıtlardaki kimlikler o çalıştırmaya aittir.

| Deneme | Dolu / toplam yer | Korvet | Enkaz | Toplam miktar |
|---|---|---|---|---:|
| Başlangıç | 0 / 5 | Boş | 4 odun, 6 bez, 2 halat | 12 |
| Odun alındı, aynı kimlik tekrar istendi | 3 / 5 | 4 odun | 6 bez, 2 halat | 12 |
| Kapasite geçici olarak 4, bez sığmadı | 3 / 4 | 4 odun | 6 bez, 2 halat | 12 |
| Bez tam sığdı, halat reddedildi, batış yeniden işlendi | 5 / 5 | 4 odun, 6 bez | 2 halat | 12 |

[Son durumda dolu ambar ve kalan sandık](full.jpg)

Her adımda her kimliğin gemiler ve enkazlar arasında tam bir sahibi olduğu doğrulandı. Aynı batışın gövde silinmeden önce ve aktarım sonrasında tekrarlanması ikinci enkaz veya yeni sandık üretmedi. Enkaz yatay konumunu korudu. Dalgayla birlikte değişen yüksekliği 90 karede geminin okuduğu yüzeyle karşılaştırıldı. İki deniz sisteminde de en büyük fark 0,000002 m ölçüldü.

## Uygulama

- [Salvage](../../combat/salvage.gd) sefer ve gemi kimliğiyle tek [enkaz](../../combat/wreck.gd) oluşturur. Gemi yükü enkaza geçince eski gövdenin yük listesi boşalır. P07’nin batış kaydı bağımsız bir kopya olarak kalır. Enkaz 5,5 saniyelik batış tamamlanınca görünür.
- Sandık anahtarı ilk sefer, gemi ve sıra numarasından oluşur. `kind` mal türü, `units` miktar, `space` bütün sandığın kapladığı yerdir. `captain.cargo` oyuncunun seferdeki ambarıdır. `Salvage.capacity` varsayılan olarak 5. Bir sandık tamamen sığmıyorsa iki liste de değişmez.
- `can_transfer(wreck, id)` önizlemede kullanılabilir. `transfer(wreck, id)` önce tüm kontrolleri yeniden yapar. Başarılı aktarımda aynı kimlik enkazdan silinerek ambara geçer.

## Tekrarlama

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p08/cargo.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p08/cargo.gd -- --capture
```

Görüntüler `user://p08-wreck.jpg` ve `user://p08-full.jpg` olarak yazılır. Başarıda son satır `PASS P08` ile başlar ve çıkış kodu 0 olur.
