# P14 · İlk sefer hesabı

1 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · `voyage/Harbor.tscn`

Her satır bağımsız bir PvE profiliyle başlar. Depo sırası demir gülle, tuz, çay, odun. Her kaptan 36 gülle ve bir tuz yükler. Denize açılınca güvenli depoda 60/7/4/0 kalır.

| Deneme | Depo değişimi | Korvet, çapa, top | Ganimet | Başarılı çıkış |
|---|---|---|---|---|
| [Fener](fener.jpg) | 96/8/4/0 → 72/8/4/4 | 1/1/24 → 1/1/24 | +4 odun | 1 |
| [Açık deniz](open_sea.jpg) | 96/8/4/0 → 96/8/4/0 | 1/1/24 → 1/0/24 | 0 | 1 |
| [Batış](sunk.jpg) | 96/8/4/0 → 60/7/4/0 | 1/1/24 → 0/0/0 | 0 | 0 |

- Test sahnesi koy, hedef ve geçit başlangıç konumlarını ayarlar. İlk seferde iki borda atışıyla Brig batırılır. X ile demir atıp F ile odun sandığını aldıktan sonra 30 saniye dolunca tek hesap oluşur. Sonraki sefere aynı depoyla çıkılır ve eski kimlik reddedilir.
- İkinci seferde C iki saniye basılı tutulur. W ile batı geçidinde 20 saniye ilerlenir. Çapa yalnız iskelede düğmeyle yenilenir.
- Üçüncü seferde gerçek fener sinyali işleyiciye ulaştığı adımda 24 kontrollü P07 isabeti verilir. Batış kazanır. Tuz enkazda kalır. Ödünç gemi P31 kapsamındadır. Bu sürümde gemisiz kalkış engellenir. Yeni deneme profili ayrı bir düğmeyle tüm yerel denemeyi sıfırlar.
- Her denemede yanlış kimlikler ve tekrarlanan iki çıkış isteği sınanır. Rapordan düğmeyle çıkınca eski savaş, sayaçlar ve sonuç ekranı silinir. Depo aynı oyun oturumunda korunur. P11 ve P12 denetimleri de dönüşte yükün tek sahibinin depo olduğunu doğrular.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p14/settlement.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p14/settlement.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](settlement.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot'un `user://` dizinine yazılır.
