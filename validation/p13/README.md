# P13 · Çapa zincirini kesme

1 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · `voyage/Harbor.tscn`

Korvet PvE hazırlığından 36 gülle ve bir tuzla denize açılır. Test düzeneği liman konumunu, yakındaki Brig'i ve son geçişin başlangıç konumu ile hızını ayarlar. Demir, iki salvo, batış, yağma, kesme ve çıkış sayaçları oyun kodunda çalışır.

- C bir saniyede bırakıldığında çapa tutmaya ve fener yanmaya devam etti. Normal X toplamasında W kademesi 0 kaldı.
- [Kayıp uyarısı](warning.jpg) sırasında bez gemide, halat aktarımı sürüyor. 119. adımda demir hâlâ tutuyordu. 120. adımda gövdenin dönüşümü, doğrusal ve açısal hızları aynen korundu. Zincir kuvveti sıfıra indi.
- [Kesme sonrası](lost.jpg) liman feneri söndü. Tuz ve bez üç yuva tutuyordu. Halat enkazda kaldı. X, F ve denizde yenileme reddedildi. W birinci kademeyi açtı.
- Batı koridorunda 1.200. adımda tek çıkış isteği oluştu. Çapa hâlâ kayıptı. Limanda yenileme düğmesi prototipte ücretsizdir. Dönüş ekranı ve hesap P14 kapsamındadır.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p13/chain.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p13/chain.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](chain.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot'un `user://` dizinine yazılır.
