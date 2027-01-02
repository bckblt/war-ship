# P19 · Yangın güllesi ve söndürme emri

2 Ocak 2027 · Godot 4.7.2 · Jolt 60 Hz · [Liman](../../voyage/Harbor.tscn)

## Oyunda deneme

İskelede varsayılan yük 36 demir, 12 zincirli ve 12 yangın güllesidir. Üçü de 72 güllelik cephanelikte yer kaplar. Denizde **1** demir, **2** zincir, **3** yangın seçer. Sağ tuşla bordayı hedefin gövdesine doğrultup sol tuşla ateş et. Her borda kendi sekiz saniyelik dolumunu sürdürür.

Devriye ilk salvoda demir kullanır. İkinci salvoda 12 yangın güllesini harcar, ardından demire döner. Yangın çıkınca geminin üstünde alev ve duman, can göstergesinde kalan süre ve sıradaki hasara kadar ilerleyen bir çizgi görünür. **G** kendi gemindeki yangını hemen söndürür. Söndürme can yenilemez. Yeni bir isabet tekrar yangın çıkarabilir.

## Hasar ve süre

[Gövde hasarı](../../combat/hull_combat.gd) her gemide tek yangın tutar. İlk yangın güllesi gövdeye isabet edince 8 saniye boyunca her 2 saniyede 12 can götürür. İlk hasar isabetten 120 fizik adımı sonra gelir. Her ek isabet bekleyen hasar sayısını bir artırır. En çok altı hasar bekleyebilir. Böylece kalan süre 12 saniyeyi aşmaz. Tekrar gelen isabet sıradaki hasarın zamanını veya ilk tutuşturan kaptanı değiştirmez. Aynı atış kimliği ikinci kez işlenmez.

İlk tutuşturan geminin kimliği ve oyuncu ya da bot olduğu bilgisi yangında saklanır. Her hasar anında P07 gövde kodu güncel kıyı durumuna bakar. Ateş eden gemi sahneden silinse de hasar kaynağı korunur. Yangın bitince, söndürülünce veya hedef batınca bekleyen hasar iptal edilir. [Güverte efekti](../../combat/deck_fire.gd) yalnızca görsel geri bildirim sağlar.

## 42 m mesafeden üç salvo

Test, [iskelede](dock.jpg) ikinci bir yangın takımı seçerek cephaneliği doldurur. Her salvoyu Godot’un gerçek giriş sistemiyle sancaktan ateşler. Gülleler uçarken türü değiştirip tekrar ateş etmeyi dener. Test hem sıradaki salvonun dolumu beklediğini hem de 36 güllenin ilk seçilen türleri koruduğunu doğrular.

| Tür | Atış (sn) | İlk temas FFT / Gerstner (sn) | Kalan demir | Kalan zincir | Kalan yangın |
| --- | ---: | ---: | ---: | ---: | ---: |
| Demir | 0,000 | 1,050 / 1,050 | 24 | 12 | 24 |
| Zincir | 8,083 | 9,217 / 9,200 | 24 | 0 | 24 |
| [Yangın](flight.jpg) | 16,167 | 17,217 / 17,217 | 24 | 0 | 12 |

- Brik’in ilk iki salvodan sonra FFT’de 40, Gerstner’de 50 canı kaldı. İlk yangın hasarı iki denemede de 19,217 sn’de geldi. Brik FFT’de 25,217 sn’de dördüncü hasarla, Gerstner’de 27,217 sn’de beşinci hasarla battı. İki denemede de tek kayıp ve tek enkaz kaydedildi.
- [İki yangını birlikte sınamak](burning.jpg) için test, Korvet’e 18,283 sn’de Brik’ten ve 19,283 sn’de devriyeden kontrollü gövde isabetleri verdi. İkinci isabetten sonra 9 sn ve beş hasar kaldı. Korvet 20,283 sn’de 12 hasar aldı. 20,667 sn’de [G ile söndürüldü](out.jpg). İkinci G etkisiz kaldı. 31,267 sn’de Korvet hâlâ 228 candaydı. Devriyenin kendi toplarıyla yangın çıkarması [P17 senaryosunda](../p17/patrol.gd) ayrıca sınanır.
- Test, [dönüş raporu](report.jpg) için liman çıkış sinyalini verdi. Depoda 84 demir, 24 zincir ve 12 yangın güllesi kaldı. Sefer başına göre her türden 12’şer gülle tüketildi.

## Kıyı ve hasar sahibi

Ayrı bir yerel testte bot ve oyuncu kaynakları kullanıldı. İki yangını da karşı türden bir saldırgan uzattı. Bot gemisi ilk hasardan önce sahneden kaldırıldı. Ticaret durumunda botun yangını 10 canı 1’e indirdi. Oyuncununki 10 canı sıfırladı. Ticaret kapatıldığında botun sonraki hasarı da ölümcül oldu. Bu kontrol ağ bağlantısı veya ikinci bir insan oyuncu gerektirmeyen bir hasar testi olarak çalışır.

Başka bir hedefte ilk hasardan önce demir gülleyle batış sağlandı ve bekleyen yangın hiç hasar vermedi. Ek isabet almayan son yangın dört kez 12 hasar verdi, canı 90’dan 42’ye indirdi ve kendiliğinden söndü.

## Tekrar çalıştırma

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p19/fire.gd
godot --path . --windowed --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://validation/p19/fire.gd -- --capture
```

Süreler simülasyon zamanıdır. İkinci komut ekran görüntülerini Godot’un `user://` dizinine yazar.

[Test betiği](fire.gd) · [Gerstner kaydı](gerstner.txt) · [Vulkan FFT kaydı](fft.txt) · [Önceki partların testleri](regression.txt)
