# P17 · Devriye ve borda atışı

1 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · `voyage/Harbor.tscn`

Doğudaki ticaret hattında ayrı bir F3 Korvet devriye gezer. Koruma bölgesi, kalkışa göre X/Z düzleminde (154, 34) m noktasının çevresinde 100 m yarıçaplıdır. Hedefi 86 m içinde izlemeye başlar. Hedef veya devriye bölgeden çıkarsa ya da mesafe 114 m’yi aşarsa takip biter. Devriye rota ucunda demirler. Tehdit geldiğinde tekrar açılır. Gövde %30 veya altındaysa ya da cephane tükenirse geri çekilir.

Dümen P15–P16’daki komut yolunu kullanır. İki gemide de atış çözümü, 6–60 m menzil, borda ekseninden en çok 25° sapma, fiziksel namlular, gülle uçuşu ve bağımsız 8 saniyelik dolum ortaktır. Devriye her namlunun balistik yolunu sekiz parçada tarar. Dost gövde veya katı engel çıkarsa bütün salvoyu erteler. Hareketli hedefler için kontrol atış anındaki konumlara dayanır.

## Testler

Test kaptanın gemisini seçilen açılarda sabitler. Devriyenin hızı, konumu, dümeni ve ateş kararı oyuna aittir.

- [Pruva](turn.jpg) denemesinde yaklaşık 82 m mesafeden yaklaşıldı. 60 m içine ilk girişte açı uygun değildi. Devriye yaklaşık 39° döndükten sonra 26–27 m mesafede sancaktan 12 gülle attı. Korvet 80 hasar aldı. Korvet bölge dışına alındığında takip sonlandı. Sekiz saniyede rota noktasına mesafe FFT’de 43,58 → 37,52 m, Gerstner’de 43,04 → 36,83 m oldu.
- [Yan yaklaşmada](friend.jpg) 74 m’de, sonra 48 m’de dost gemi ve ayrı bir engel arkasında cephane 72 kaldı. Hat açılınca 1,02 sn’de iskele, 2,78 sn’de sancak ve 9,02 sn’de tekrar iskele ateş etti. Stok 60, 48 ve 36 oldu. İki borda dolarken manevra sürdü.
- İlk denemede ikinci tam salvo sabit Korvet’i batırabildi. Koruma testi için ikinci salvo öncesi kıyı ticareti durumu açıldı. Üçüncü salvo uçarken Korvet’in canı en fazla 10 olacak şekilde ayarlandı. Bot hasarı gemiyi 1 puanda bıraktı. Devriyenin canı 72/240’a ayarlandığında takip ve atış durdu.
- [Ekransız nöbet testi](watch.gd) 100 saniye boyunca her 10 saniyede bölgeyi ve çapayı kontrol eder. Ardından 75 m’deki tehdide karşı demir toplanır ve yeniden yelken açılır. [Nöbet kaydı](watch.txt) için aşağıdaki ilk komutta `patrol.gd` yerine `watch.gd` kullan.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p17/patrol.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p17/patrol.gd -- --capture
```

[Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Test betiği](patrol.gd)

Süreler simülasyon zamanıdır. Görüntüler ikinci komutta Godot'un `user://` dizinine yazılır.
