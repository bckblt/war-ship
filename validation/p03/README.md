# P03 · Korvet ve sabit Brik

31 Aralık 2026 · Godot 4.7.2 Standard · Linux · Jolt 60 Hz · Git tabanı 988e5b6

## Deneme

Godot’ta [CombatTest.tscn](../../combat/CombatTest.tscn) dosyasını açıp **F6** ile çalıştır. **F5** projenin ana sahnesini açar. Korvet kuzeye bakar. Doğudan 10 m/s sabit rüzgâr eser, akıntı sıfırdır. Brik’in üzerindeki etiket iki gövde merkezi arasındaki yatay uzaklığı metreyle gösterir.

Kök düğümde **Target Side** ile Sancak (+1) veya İskele (−1), **Target Distance M** ile başlangıç uzaklığını seç. Sahneyi kaydedip yeniden çalıştır. Hedef yalnız başlangıçta yerleşir. Dönüş sırasında Korvet’i takip etmez.

| Tuş | Doğrulanan davranış |
|---|---|
| W / S | Korvet’te tek basışla bir yelken kademesi açılır veya toplanır. |
| A / D | Dümen iskeleye veya sancağa döner. Bırakınca açı korunur. |
| X | Yelken açıkken demir atılmaz. Tam toplandıktan sonra demir tutar ve W kilitlenir. |
| Backspace | Kaydedilen taraf ve mesafe yeniden yüklenir. Eski gövde, hedef ve kamera silinir. |
| F1–F6 | Deneme sahnesinde gemi değişmez. Ana sahnede gemi seçimi açıktır. |

## Sonuçlar

[Otomatik test](combat_scenario.gd) Godot’un giriş sistemine tuş basma ve bırakma olayları gönderir. W’den beş saniye sonra X’i dener, dümeni iki saniye basılı tutar. İlk W’den 15 saniye sonra pruva açısını ve başlangıçtan yatay uzaklığı ölçer. Ardından S’ye basar, dört saniye bekler, X ile demir atar ve yedi saniye sonra demirin tuttuğunu doğrular. Son olarak W kilidini ve Backspace ile yeniden başlatmayı sınar.

| Deniz | Brik | Dümen | Kuzeye göre pruva | Korvet’in yer değiştirmesi | Brik’in yer değiştirmesi |
|---|---|---|---:|---:|---:|
| Vulkan FFT | [Sancak 42 m](starboard.jpg) | D +35° | +14,20° | 25,44 m | 0,000 m |
| Vulkan FFT | [İskele 52 m](port.jpg) | A −35° | −21,76° | 26,18 m | 0,000 m |
| Ekransız Gerstner | Sancak 42 m | D +35° | +15,17° | 25,34 m | 0,000 m |
| Ekransız Gerstner | İskele 52 m | A −35° | −21,20° | 26,16 m | 0,000 m |

[FFT kaydı](fft.txt) ve [Gerstner kaydı](gerstner.txt) iki farklı dalga modeliyle alındı. Ekran görüntüleri W’den yaklaşık beş saniye sonra, dümen hareketinin başında alındı.

- [Sahne kodu](../../combat/combat_test.gd) ana sahnedeki gemi seçiciyi bir kez kullanır. F3’ün dört yelken kademesini oradan alır. Kamera, seyir göstergesi, okyanus ve serpinti etkin oyuncu gövdesini izler. Su derinliği kameraları ayrı görüntü alanlarındadır.
- Çarpışma gövdelerinin `combat_id` değerleri `player_corvette` ve `target_brig`. `issue_order` hedefe veya bilinmeyen kimliğe gönderilen seyir komutlarını reddetti. Korvet hariç tutularak gönderilen fizik ışını her iki tarafta da Brik’e çarptı.
- Ana sahnede F1 → F3 → F2 → F1 sırasında her gemi W ile seyre geçti. [P02 deneyi](../p02/stage_transition.gd) tekrarlandığında üretilen dosya [önceki sonuçla](../p02/after.csv) bayt düzeyinde aynıydı.

## Yeniden yükleme ve Vulkan

İlk grafik testinde art arda yükleme sırasında hatalı bir dalga yüksekliği Korvet’in konumunu bozdu. Spektrum üretimiyle bu spektrumu kullanan GPU işlemi arasına [eşzamanlama adımı](../../water_ext/fft/wave_generator.gd) eklendi. [Tekrar testinde](fft_restart.gd) ilk yükleme ve 13 yeniden yüklemenin her birinde Korvet’in doğduğu noktada [ilk FFT yüksekliği +0,178206 m](fft_restart.txt) ölçüldü.

Düzeltmeden önce hatalı dalgayı yakalayan tanı süreci erken çıkarken belleğin iki kez serbest bırakıldığı uyarısıyla kapandı (134). Düzeltmeden sonraki iki tam Vulkan seyir testi, 14 yüklemelik test ve doğrudan 120 karelik açılış sıfır koduyla kapandı. Genel Vulkan kapanış incelemesi P40’ta açık kalıyor.

## Tekrar çalıştırma

Proje kökünde, ilk içe aktarma tamamlandıktan sonra çalıştır. Son üç komut için grafik aygıtı gerekir. İsteğe bağlı `--capture` görüntüleri `user://p03-starboard.jpg` ve `user://p03-port.jpg` olarak kaydeder.

```sh
godot --headless --path . --fixed-fps 60 --script res://validation/p03/combat_scenario.gd
godot --path . --windowed --audio-driver Dummy --disable-vsync --fixed-fps 60 --script res://validation/p03/combat_scenario.gd -- --capture
godot --path . --windowed --resolution 960x540 --audio-driver Dummy --disable-vsync --fixed-fps 60 --script res://validation/p03/fft_restart.gd
godot --path . --windowed --resolution 960x540 --audio-driver Dummy --quit-after 120 res://combat/CombatTest.tscn
```
