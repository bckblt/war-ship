# P11 · Fener Limanı

1 Ocak 2027 · [Harbor.tscn](../../voyage/Harbor.tscn) · Godot 4.7.2 · Linux · Jolt 60 Hz

## Koya giriş

1. F5 ile iskeleyi aç ve **Denize açıl** düğmesine bas. Deneme koyunun merkezi başlangıçtan 78 m kuzeyde. Sağ üstteki panel hedefin pusula yönünü ve merkeze uzaklığı gösterir.
2. **W** tuşuna bir kez bas. Başlangıç yönünü koru. İstersen tekerleği üç kademe geri çevir. Turkuaz şamandıralara girince **S** ile yelkenleri topla. Tamamen kapandıklarında **X** ile demir at.
3. Çapanın tutmasını bekle. Fener yanınca 30 saniye boyunca geminin merkezi içeride kalmalı. Demir alırsan veya sınırı aşarsan sayaç sıfırlanır. Yakındaki sarı şamandıralar [ticaret iskelesini](trade.jpg) gösterir.

![Fener yanarken şamandıralar ve kalan süre](beacon.jpg)

## Uygulama

[FenerPort](../../voyage/FenerPort.tscn) gerçek deniz seviyesinde iki farklı Area3D kullanır. Çıkış yarıçapı 30 m, ticaret yarıçapı 16 m, merkezler arası mesafe 85 m. Gövde çarpışması alanla örtüşmeli ve geminin merkezi yatay sınır içinde kalmalı. [Kıyı](../../voyage/coast.gd) şamandıraları etkin denizden örnekler. Fener ışığı ve tarama huzmesi dünyadaki gemilerden görülebilir. [Sayaç](../../voyage/port_hud.gd) kaptanın ekranındadır.

[Çıkış denetimi](../../voyage/fener_port.gd) top ve çapa fizik adımlarından sonra çalışır. Demir alındığında ve batış bildiriminde sayaç hemen temizlenir. İleride ticaret ekranı açılıp kapanırken `port.trading` güncellenecek. İskele alanı şimdiden çıkıştan ayrıdır. Ticaret işlemleri P32 kapsamındadır.

Başarıda `Harbor.exit_requested(raid_id, captain_id, route)` bir kez yayınlanır. Rota `fener`, kaptan mevcut demo kimliği `player_corvette`, sefer kimliği P10’daki kimliktir. P14 sonuç işleyicisi bu sinyali kullanacak. Bu aşamada güvenli depo ile ambar değişmez ve sahne açık kalır.

## Bitiş deneyi

[Senaryo](lighthouse.gd) P10 menüsünden başlar. [FFT](fft.txt) ve [Gerstner](gerstner.txt) koşularında ilk varış klavye girdileriyle yapılır. İptal sonrasındaki sınır ve batış kontrollerinde test kodu gemiyi belirli konumlara yerleştirir. 60 fizik adımı bir oyun saniyesi olarak ölçülür.

| Olay | Fener ve sayaç | Toplam istek |
|---|---|---:|
| Çapa iniyor | Sönük, 0 sn | 0 |
| Çapa tuttu | Yanıyor, ilk adım 0,017 sn | 0 |
| [29. saniyede X](reset.jpg) | Aynı anda sönük, 0 sn | 0 |
| Ticaret iskelesinde demir veya etkin ticaret durumu | Sönük, 0 sn | 0 |
| Çapa tutarken 32 m dışarı çıkış | Sönük, 0 sn | 0 |
| Tekrar giriş ve 1.799 adım | Yanıyor, 29,983 sn | 0 |
| [1.800. adım](exit.jpg) | 30,000 sn tamamlandı, ışık söndü | 1 |
| Bekleme ve yeniden X | Sönük | 1 |
| Ayrı seferde sayaç sürerken P07 üzerinden 24 isabet | Batışta sönük, 0 sn | 1 |

## Konum müdahalesi olmadan tam rota

Ayrıca [FFT](direct-fft.txt) ve [Gerstner](direct-gerstner.txt) ile iskeleden itibaren aynı rotayı yalnız oyun girdileriyle tamamladık. W komutundan ilk sayaç adımına iki koşuda da 30,68 sn geçti. Hedef merkeze kalan mesafe, çıkış anında FFT’de 17,73 m ve Gerstner’da 20,19 m oldu. Her ikisinde 30 saniye sonunda bir istek geldi. Güvenli depoda 60 gülle, 7 tuz ve 4 çay, gemide 1 tuz sandığı kaldı. P03–P10 kontrolleri de geçti.

## Tekrarlama

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p11/lighthouse.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p11/lighthouse.gd -- --capture
godot --headless --path . --fixed-fps 60 --script res://validation/p11/lighthouse.gd -- --direct
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p11/lighthouse.gd -- --direct
```

Başarı satırı `PASS P11` ile başlar. Ekran görüntüleri `user://p11-*.jpg` konumuna kaydedilir.
