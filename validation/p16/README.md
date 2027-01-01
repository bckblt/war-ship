# P16 · Tüccarın kaçışı

1 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · `voyage/Harbor.tscn`

Silahlı Korvet 54 m içine girince veya Korvet’ten isabet alınca Brik’in **KAÇIŞ** işareti görünür. Tekrar rotaya girmek için en az 78 m uzakta kesintisiz dört saniye gerekir. Bu üç ayar `voyage/merchant.gd` içindedir. Fener’in doğusundaki Brik’i izlemek için kamerayı uzaklaştır.

Pilot, kaçış doğrultusunu rüzgâr ve pruvayla karşılaştırır. Altı saniyede seçilen doğrultuda 1,5 m ilerleyemezse önceki açıdan farklı bir seyir dener. Demirliyse önce demiri toplar. Yalnızca çapa, dümen ve yelken komutları verir.

## Deneme düzeneği

Test Korvet’i belirli mesafelerde konumlandırır ve uzaktan tek bir kontrollü P07 isabeti verir. Brik'in konumuna ve hızına müdahale etmez. Kayıtlardaki mesafeler iki geminin merkezleri arasındadır. Dönüşte seçilen harf P15 rotasındaki gerçek hedefi gösterir.

- Pruva tarafından 48 m mesafedeki boş cephanelik kaçışı başlatmadı. 36 gülle yüklenince rota terk edildi. İlk açı yetersiz kaldığında yeniden seçim yapıldı.
- [Kıçtan takipte](stern.jpg) 55, 52, 65 ve 72 m sınandı. Kaçış kesilmedi. Güvenli uzaklıkta 239. adımda kaçış sürdü, dört saniye dolduğunda A rotasına dönüldü.
- Yaklaşık 106 m mesafeden gelen isabet yeni kaçışı başlattı. [Doğrudan rüzgâra karşı sıkıştırıldığında](wind.jpg) doğuya doğru kaçışın 60° açığındaki kuzeydoğu yönü seçildi. 20 saniyedeki yer değiştirme FFT’de 40,33 m ve Gerstner’de 40,10 m oldu. Korvet uzaklaşınca A geride kalmıştı. Tüccar B’yi seçti ve iki denemede de B’nin 12 m çevresine girdi. P15 çift yön seyir testi de geçti.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p16/escape.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p16/escape.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](escape.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot'un `user://` dizinine yazılır.
