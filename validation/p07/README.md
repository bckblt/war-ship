# P07 · Gövde hasarı ve batış

1 Ocak 2027 · Godot 4.7.2 · Linux · Jolt 60 Hz · [CombatTest.tscn](../../combat/CombatTest.tscn)

## Deneme

Sahneyi Godot’ta F6 ile çalıştır. Sağ fare tuşunu basılı tutup sancaktaki Brik’in gövdesine nişan al. Bir kez sol tıkla. Tam isabetli bir salvo Brik’in dayanıklılığını 160’tan 40’a düşürür. Sancak 8 saniyede yeniden dolunca ikinci salvoyu ateşle. Dalga bazı gülleleri gövdeye ulaşmadan kesebilir. Sonuçta kaç gülle isabet ettiğini ve kaçının suya düştüğünü ayrı görebilirsin. Backspace iki gemiyi ve mühimmatı sıfırlar.

![İlk salvodan sonra ağır hasarlı Brik](heavy.jpg)

[Son isabetler](breach.jpg) · [Batış](sinking.jpg) · [Batış sonrası](clear.jpg)

## Ölçülen seyir ve ateş

[Test](sinking.gd) normal sahnedeki 42 m sancak mesafesini koruyup sabit Brik’i başlangıçta 27 m ileri yerleştirir. Bu yerleşim yalnızca deneme için kullanılır. Başlangıç açısı 25° sınırının dışında kalır. İlk tıklama gülle harcamaz. Test W ile yelken açar, iskele veya sancak yönünü modelden hesaplar, Brik sancak yayına girince S ile yelken toplar. Hedefin merkezinden 2 m öteye, gövdenin uzak yarısına nişan alıp iki kez ateş eder. İkinci salvo için 484 fizik adımı bekler.

| Ölçüm | [Gerstner](gerstner.txt) | [Vulkan FFT](fft.txt) |
|---|---:|---:|
| İlk açı, sancak eksenine göre | +32,74° | +32,74° |
| Birinci atıştaki açı | +15,95° | +15,96° |
| Seyir süresi | 10,48 sn | 10,30 sn |
| Korvet’in yatay yer değiştirmesi | 14,23 m | 13,77 m |
| İkinci atıştaki açı | −13,29° | −13,13° |
| Brik’in dayanıklılığı | 160 → 40 → 0 | 160 → 40 → 0 |
| Gülle stoku | 72 → 60 → 48 | 72 → 60 → 48 |
| Gövde ve su temasları | 16 ve 8 | 16 ve 8 |
| Brik batış olayı | 1 | 1 |

İlk Vulkan denemesinde gövde merkezine nişan alırken bir gülle suya düştü. Brik 50 puanda kaldı ve ağır hasar kontrolü geçmedi. Yukarıdaki ölçümler yelken toplama ve uzak yarıya nişan alma eklendikten sonraki koşuya ait. Her isabetin ardından kalan puanlar iki kayıtta da yer alıyor.

## Hasar ve kayıp kuralları

- [HullCombat](../../combat/hull_combat.gd) her seferde oyuncuyu ve hedefi aynı kurallarla kaydeder. Sahnedeki `player_max_health` 240 ve `target_max_health` 160. `HullCombat.iron_damage` 10. [Gösterge](../../combat/hull_meter.gd) dayanıklılık %30 ve altına inince kırmızı **AĞIR HASAR** uyarısı verir.
- `Cannon.impacted` geçerli bir gövde temasını ilettiğinde `damage_by_shot` gülle kimliği başına bir kayıt saklar. Kaynak türü, o gülleyi ateşleyen gemi, ilk saldırgan, vurulan gemi, dünya noktası, uygulanan hasar ve kalan dayanıklılık bulunur. Brik sabit hedeftir. Bot kaynaklı atış bu partta kontrollü bir olayla sınandı.
- İlk sıfırda çarpışma ve hedef kimliği kapanır. [Batış](../../combat/sinking.gd) sırasında gövde isabet yönüne yatar ve suya gömülür. 5,5 saniye sonunda fizik gövdesi sahneden çıkar. Test aynı konumdan hem batış sırasında hem de sonrasında ışın geçirerek boş kaldığını denetler.
- P08 için [sahnede](../../combat/combat_test.gd) `HullCombat.sunk(loss)` sinyalini dinle. Yerel sefer ve gemi anahtarı `(loss.raid_id, loss.ship_id)`. İlk sıfır anındaki dünya konumu `loss.position`, yükün bağımsız kopyası `loss.cargo`, son darbe `loss.final_hit`. Sefer kimliği çalışan Godot sürecindeki karşılaşmaya aittir. P07 gemilerinin varsayılan yükü boş. Enkaz ve ambar P08’de eklenecek.

## Sınır durumları

1. Kontrollü iki saldırganda 20 → 10 → 0 dizisi gözlendi. Tekrar gelen gülle, su, engel, kendi gemisi ve bilinmeyen kimlikler reddedildi. Son 10 puana aynı adımda iki ayrı 10 puanlık darbe geldi. Tek batış oluştu ve ilk saldırganın kimliği korundu.
2. Oyuncuya 999 puanlık bot darbesi ve aynı adımda ikinci darbe iletildi. Uygulanan hasar 240’ta kaldı. Tek batış kaydındaki deneme yükü, gemideki iç içe yük verisi değiştirildiğinde değişmedi. Seyir ve atış komutları reddedildi. Stok 72 kaldı. Gövde temizlendikten sonra kamera korundu. Backspace ile tam dayanıklılık ve boş hasar geçmişi geri geldi.
3. Temiz Git kopyasında P03 seyir, P04 nişan, P05 tek gülle ve P06 salvo testleri ekransız çalıştırıldı. Dördü de geçti.

## Tekrarlama

İçe aktarma tamamlandıktan sonra proje kökünde çalıştır. İkinci komut dört kareyi `user://p07-*.jpg` olarak kaydeder.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p07/sinking.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p07/sinking.gd -- --capture
```

Başarıda son satır `PASS P07` ile başlar ve çıkış kodu 0 olur. NVIDIA sürüm farkı nedeniyle bu makinede Vulkan koşusu yalnızca oyun sürecine yüklenen 580.196.07 kütüphaneleriyle yapıldı.
