# Black Tide | 84 partlık geliştirme planı

**Aktif part [P21 · Avcı korsanı ekleyip kaçış dene](#p21)**

Tamamlanan 20/84 · Sonraki P22 · Üçüncü aşama karşılık veren düşmanlar.

[Oyun tasarımı](BLACK_TIDE_DESIGN.md) · [Kurulum](KURULUM.md) · [War Ship — Godot 4](https://notebooklm.google.com/notebook/b3c773f3-6b1b-4a0e-b0d4-5e97aa615916)

## Günlük çalışma ve tamamlama kuralı

Her çalışma gününde sıradaki tek partı ele al. İlgili bölümün amacı, uygulama adımları ve bitiş testini birlikte oku. Önce mevcut sahneyi, kodu ve önceki sonuçları kontrol et. Ölçüm isteyen partta gerçek ölçüm, oyuncu isteyen partta gerçek oyuncu kaydı gerekir. Hedefleri sonuç gibi yazma. Kapsam büyürse aynı numara altında devam et.

Tamamlama kuralı — Bitiş testinin tamamı geçince tarih, sahne veya sürüm, yapılan değişiklik, test sonucu ve kanıt yolunu partın sonuna ekle. Ardından son satırdaki Açık sözcüğünü yalnızca Yapıldı ile değiştir. Büyük Y ve noktasız ı kullan. İbarenin yanında başka metin, işaret veya nokta bulunmasın. Aynı partın sonunda tek kez yer alsın. Test eksikse, başarısızsa veya yalnızca plan yazıldıysa Açık kalsın. Engeli ve sonraki denemeyi bu satırdan önce yaz.

Bu işlemi BLACK_TIDE_PLAN.md içindeki partta ve NotebookLM’de o aşamanın düzenlenebilir notunda uygula. Günlüğü, tamamlanan sayısını ve ilk açık partı güncelle. İki kaydı yeniden oku. Birine erişilemiyorsa eşitlemenin beklediğini bildir. Birbirini tutmayan kayıtlarda önce test kanıtını incele. Kaynak metinler uygulama tarifidir. Canlı durum için proje günlüğü ile düzenlenebilir notlara bak.

Git kuralı — Her partın bitiş testi geçip Yapıldı kaydı eklendiğinde ayrıca komut beklemeden o partın değişikliklerini, test kanıtlarını ve güncel planı part numarasını içeren bir commit ile kaydet. Commit’i origin/main dalına push et. Uzak dalda doğrula ve commit kimliğini bildir. İlgisiz yerel dosyaları dahil etme. Push başarısız olursa yerel commit’i koru, zorla gönderme ve bekleyen işlemi bildir.

## Oyunun kapsamı

War Ship bir Godot 4 yelkenli gemi oyunudur. Black Tide çalışma adıdır. Her kaptan bir gemiyi yönetir, savaşır, demirleyip ganimet alır ve çıkışa ulaşırsa yükünü korur. İlk 42 part tek oyunculu demoyu, sonraki partlar çevrim içi seferleri ve yayın hazırlığını kapsar. 84 part kapsam tahminidir.

Mevcut sahne main.tscn, deniz water_ext/scenes/FoamScene.tscn, yelken kuvvetleri ocean_v2/sailing, gemiler ship/tiers altındadır. F1 Uskuna, F2 Brik, F3 Korvet, F4 Firkateyn, F5 Hat Gemisi, F6 karşılaştırma gemisi Pinnace. W/S yelken, A/D dümen, X çapa, V kamera sıfırlamadır. HUD ekrandaki oyun göstergelerini, NPC bilgisayarın yönettiği gemiyi ifade eder. PvE çevreye ve bilgisayara karşı, PvPvE diğer kaptanlar ve çevresel tehditlerle birlikte oynanır.

Her partın ilk paragrafı hangi önceki işin kullanılacağını belirtir. Henüz yazılmamış bir bileşeni mevcut sayma. Dosya yolları proje köküne göredir. İlk 42 partta sonucu yerel oyun hesaplar. Çevrim içi aşamada komutu kaptan verir, sonucu sunucu belirler. Orijinal Blender kaynaklarını, ana denizi ve ayrı Ocean V2 önizlemesini koru.

## PvE ve PvPvE

İki mod kalıcıdır. PvE’de tek insan kaptan yalnız botlarla karşılaşır. Parası ve gemisi kalmamış olsa bile ücretsiz, o sefere özel ödünç Uskuna ve temel mühimmatla girebilir. Yalnız başarıyla çıkarılan düşük değerli sıradan yükü tutabilir ve satarak kendi gemisini alabilir. Ödünç araçlar satılmaz, depolanmaz, devredilmez ve PvPvE’ye taşınmaz. PvPvE’de oyuncu kendi gemisiyle diğer kaptanlara ve botlara karşı risk alır. Değerli ve nadir ganimet bu modda kalır. PvE hakkı PvPvE’yi sınırlamaz.

İlk denge önerisi, hesap başına günde 3 PvE seferidir. Kesin sayı ayarlanabilir. Yenilenme için başlangıç önerisi 00.00 UTC. Yerel saatle bir sonraki yenilenmeyi göster. Hak denize çıkış kesinleşince bir kez düşer. Menüden dönmek, başarısız yükleme ve aynı sefere yeniden bağlanmak ek hak harcamaz. Batış ve gönüllü terk kullanılan hakkı geri vermez. Gün değişirken süren sefer ilk gününe yazılır. PvE’de önerilen ödüller odun, bez, halat, tuz ve çaydır. Gümüş, nadir ekipman, özel hazine ve yüksek ödüllü kontratlar hariçtir. Başarılı sıradan seferlerle günlük sınır içinde bir temel Uskuna ve mühimmatı alınabilmesi test edilecek.

P42 yerel demo ayrı bir deneme kaydı kullanır. Tam sürümde her iki modun ekonomik sonuçlarını P53 sunucusu doğrular. Oyuncu profili ortaktır. Yerel demo kazancı çevrim içi hesaba aktarılmaz.

## Sonlu deniz, limanlar ve ada hazineleri

Harita Karadeniz’i andıran, sınırları kıyılarla çevrili tek bir deniz havzasıdır. Gerçek coğrafyayı birebir kopyalama. Dış kıyı, koylar, boğaz, sığlıklar ve adalar yön bulmayı kolaylaştırsın. Deniz görsel olarak kamerayı izlese de oynanabilir alan sabit kalır. Haritanın bir ucundan diğerine geçiş veya sonsuz yolculuk yoktur. Açık deniz çıkışı, sınırın içindeki işaretli boğazda 20 saniye seyrederek tamamlanır.

Kıyıların çoğunda sade kum şeridi, alçak arazi ve doğru çarpışma yeterlidir. Ayrıntı bütçesini fener, iskele, pazar, hazine ipucu ve yol ayrımlarına ayır. İlk bölgede bir ticaret iskelesi, bir hazine adası, Fener Limanı ve boğaz bulunur. Sıradan sahil etkileşim çağrısı göstermez. Haritada ticaret, hazine ve güvenli çıkış simgeleri farklıdır.

**Kıyıdaki karar**  
Oyuncu işaretli noktada yelken toplar, demir atar ve F ile ticareti veya hazine aramasını başlatır. İlk sürüm önerisi mevcut kamerayı koruyan bir kıyı panelidir. Ticarette yerel stok ve fiyatları karşılaştırır. Adada bir ipucuna göre arama noktası seçer, zaman harcar ve bulduğunu ambara taşır. İşlem yarıda kesilirse henüz alınmayan ganimet gemiye geçmez. Ticaret iskelesine yanaşmak seferi bitirmez. Seferdeki mal ve satış geliri yükle birlikte riskte kalır. Kalıcı depoya yalnız başarılı çıkışla geçer. PvE’de ada sandıkları ve ticaret de düşük değerli eşya sınırına uyar.

**Savunmasız gemi**  
Kıyı işlemi sürerken gemi dünyada kalır, dümen ve toplar kullanılamaz. Yaklaşan gemiler ve isabetler panelde bildirilir. Kaptan işlemi iptal edip gemiye dönebilir, ardından çapayı toplayabilir veya zinciri kesebilir. Yalnızca demir atmak, envanter açmak, enkaz yağmalamak veya çıkış sayacı başlatmak kıyı işlemi sayılmaz.

Kaptan aktif kıyı ticaretinde veya ada aramasındayken botlar gemiyi batıramaz. İlk uygulama önerisi bot kaynaklı hasarın o sırada gövdeyi en az 1 puanda bırakmasıdır. Bu koruma botun başlattığı yangın ve çarpma gibi gecikmeli hasarlarda da geçerlidir. PvPvE’de başka bir oyuncu aynı gemiyi batırabilir. Oyuncu kaynaklı hasarı engelleme. Hasarın sahibini ilk darbede kaydet ve her hasar anında geminin geçerli durumuna bak. Oyuncu gemiyi batırırsa kıyı işi biter, P07 ve P14 tek kayıp ve tek enkaz üretir. İptal, bitiş, menzil kaybı, çapa kesme veya bağlantı kopması aktif kıyı durumunu kapatır. Normal seyirde botlar tekrar batırabilir. Kıyı paneli sefer saatini durdurmaz.

## Part seçimi

| Aşama | Hedef | Günlük işler |
|---|---|---|
| 1 | İlk borda savaşı | [P01](#p01) · [P02](#p02) · [P03](#p03) · [P04](#p04) · [P05](#p05) · [P06](#p06) · [P07](#p07) |
| 2 | İlk ganimetle dönüş | [P08](#p08) · [P09](#p09) · [P10](#p10) · [P11](#p11) · [P12](#p12) · [P13](#p13) · [P14](#p14) |
| 3 | Karşılık veren düşmanlar | [P15](#p15) · [P16](#p16) · [P17](#p17) · [P18](#p18) · [P19](#p19) · [P20](#p20) · [P21](#p21) |
| 4 | Sonlu deniz, kıyı etkileşimleri ve fırtına | [P22](#p22) · [P23](#p23) · [P24](#p24) · [P25](#p25) · [P26](#p26) · [P27](#p27) · [P28](#p28) |
| 5 | Kalıcı liman, PvE hakkı ve ekonomi | [P29](#p29) · [P30](#p30) · [P31](#p31) · [P32](#p32) · [P33](#p33) · [P34](#p34) · [P35](#p35) |
| 6 | Tek oyunculu demo | [P36](#p36) · [P37](#p37) · [P38](#p38) · [P39](#p39) · [P40](#p40) · [P41](#p41) · [P42](#p42) |
| 7 | Aynı denizde iki kaptan | [P43](#p43) · [P44](#p44) · [P45](#p45) · [P46](#p46) · [P47](#p47) · [P48](#p48) · [P49](#p49) |
| 8 | Paylaşılan ganimet ve güvenli dönüş | [P50](#p50) · [P51](#p51) · [P52](#p52) · [P53](#p53) · [P54](#p54) · [P55](#p55) · [P56](#p56) |
| 9 | 6–8 kişilik PvPvE testi | [P57](#p57) · [P58](#p58) · [P59](#p59) · [P60](#p60) · [P61](#p61) · [P62](#p62) · [P63](#p63) |
| 10 | Beş gemi ve mürettebat | [P64](#p64) · [P65](#p65) · [P66](#p66) · [P67](#p67) · [P68](#p68) · [P69](#p69) · [P70](#p70) |
| 11 | Ticaret, ada hazineleri ve özel görevler | [P71](#p71) · [P72](#p72) · [P73](#p73) · [P74](#p74) · [P75](#p75) · [P76](#p76) · [P77](#p77) |
| 12 | Yayına hazırlık | [P78](#p78) · [P79](#p79) · [P80](#p80) · [P81](#p81) · [P82](#p82) · [P83](#p83) · [P84](#p84) |

## 1 · P01–P07 · İlk borda savaşı

### P01

**F3 Korvet kalkışını ölç**

F3 Korvet’in ilk yelken kademesinde ne kadar hızlı kalktığını ölç. Önceki 4,95 ve 5,97 knot değerleri F1 Uskuna’ya ait. Bu partta F3’ün referansını çıkar, hız ayarlarına dokunma.

1. main.tscn içinde F3’ü seçip gövde ve profil adını doğrula. Pruvayı kuzeye çevir, gemiyi durdur, çapayı topla. Akıntıyı sıfırla. Doğudan sabit 10 m/s rüzgâr ver. Esintileri ve bölgesel sapmayı kapat, gerçek rüzgârı gemide oku.
2. İlk W komutunu sıfır anı say. Üç saniyelik açılmayı dahil et. horizontal_velocity_through_water_m_s() sonucunu yatay birim pruva ve sancak yönlerine ayrı ayrı izdüşür. m/s değerlerini 3600/1852 ile çarparak knot’a dönüştür.
3. Aynı başlangıcı üç kez kur. Her koşunun 10. ve 15. saniye değerlerini, ileri hızın 5 ve 6 knot hedeflerinden farkını, dalga modelini ve fizik frekansını tabloya yaz. Hedeften sapma P02 için veridir.

**Bitiş testi**  
Üç kalkışın 10. ve 15. saniye ileri ve yan hızları, koşulları ve hedef farkları kayıtlı.

31 Aralık 2026 · main.tscn · F3 Korvet · Git 988e5b6 · Godot 4.7.2 · Jolt 60 Hz · Gerstner

Tekrar çalıştırılabilir kalkış testi eklendi. Üç denemede de F3 gövdesi ve profili doğrulandı. Pruva kuzeyde, gemi duruyor, çapa toplanmış, dümen ortada. Doğudan sabit 10 m/s rüzgâr, sıfır akıntı. İlk W’den itibaren üç saniyelik yelken açılışı ölçüme dahil.

| Koşu | Zaman | İleri (kn) | Yan (kn) | Hedef (kn) | İleri − hedef (kn) |
|---|---|---|---|---|---|
| 1 | 10 sn | 2,840151 | −0,408410 | 5 | −2,159849 |
| 1 | 15 sn | 3,762914 | −0,402715 | 6 | −2,237086 |
| 2 | 10 sn | 2,840151 | −0,408410 | 5 | −2,159849 |
| 2 | 15 sn | 3,762914 | −0,402715 | 6 | −2,237086 |
| 3 | 10 sn | 2,840151 | −0,408410 | 5 | −2,159849 |
| 3 | 15 sn | 3,762914 | −0,402715 | 6 | −2,237086 |

Negatif yan hız iskeleye kaymayı gösterir. İkinci Godot sürecinde aynı 48 satır elde edildi. P01 ölçüm testi geçti. Hızlar hedefin altında kaldı. Ayarlar değiştirilmedi. P02 bu sonuçları başlangıç alacak.

Kanıt dosyaları validation/p01/corvette_launch.csv ve validation/p01/corvette_launch.gd. Tekrar adımları validation/p01/README.md içinde.

Yapıldı

### P02

**İlk kademe ve 1 → 2 ivmesini ayarla**

P01’in üç koşusunu temel alarak F3 Korvet’i ilk W’den sonra yaklaşık 10. saniyede 5, 15. saniyede 6 knot hıza getir. İkinci W komutu ani hız sıçraması yaratmasın.

1. ship/configs/tier3_corvette.tres içindeki düşük hız çarpanını ve ilk grup ileri itiş eğrisini ocean_v2/sailing/sail_aerodynamics.gd ile birlikte incele. Bir seferde tek parametre değiştir. Gereksizse ilk eğriyi koru. İkinci kademeyi aynı rüzgârda ve aynı saniyede aç.
2. Açılmadan önce ve sonra yelken alanı, ileri kuvvet, hız ve yana kaymayı örnekle. Kademeleri art arda açıp topla. Geminin hızını doğrudan atama. Rüzgâr kesildiğinde ek itiş kalmadığını doğrula.
3. İlk ve son eğriyi karşılaştır. F1 → F3 → F1 seçip Uskuna’nın kendi profiline döndüğünü denetle. Ölçüm tablosuna seçilen değerleri ve iki gemideki etkilerini yaz.

**Bitiş testi**  
P01 tekrarlanır. İkinci kademede hız eğrisi kesintisizdir. F1 karşılaştırmasında istenmeyen değişiklik yoktur.

31 Aralık 2026 · main.tscn · F3 Korvet ve F1 Uskuna · Godot 4.7.2 · Jolt 60 Hz · Gerstner

Yalnız Korvet’in ilk yelken grubuna ait ek ileri itiş eğrisi değişti. Başlangıç katsayısı 3,05’ten 8,15’e çıktı. Ara nokta 2,80 m/s’de 3,57. Ek itiş 3,85 m/s’de sıfırlanıyor. Genel 1,5 çarpanı ve üç saniyelik açılma süresi korundu.

| Gemi ve koşul | Önce 10 sn | Sonra 10 sn | Önce 15 sn | Sonra 15 sn |
|---|---|---|---|---|
| F3 Korvet · üç kalkış (kn) | 2,840151 | 4,999429 | 3,762914 | 5,999802 |
| F1 Uskuna (kn) | 4,951163 | 4,951163 | 5,973194 | 5,973194 |
| F1 → F3 → F1 (kn) | 4,951163 | 4,951163 | 5,973196 | 5,973196 |

İkinci W, 15. saniyede verildi. Komut anında hız değişmedi. 15–20 saniye arasında en büyük tek adım farkı 0,002514 kn. 20. saniyede tek kademede 6,474675 kn, ikinci kademede 6,664320 kn ölçüldü. Rüzgâr kesildiğinde pozitif ileri itiş kalmadı. S → W → S → S denemesinde 26. saniyede alan ve kuvvet sıfırlandı.

Kanıtlar validation/p02/README.md, before.csv, after.csv, corvette_launch.csv ve stage_transition.gd dosyalarında. Testler sabit doğu rüzgârı ve sıfır akıntıyla yürütüldü. FFT denizi bu testin dışında kaldı.

Yapıldı

### P03

**F3 ve sabit hedefle ayrı savaş deneme sahnesi kur**

F3 Korvet’in hareketli olduğu, karşısında sabit bir hedefin durduğu bağımsız bir Godot savaş sahnesi hazırla. P04–P07 aynı başlangıçtan tekrar çalışabilsin.

1. main.tscn içindeki okyanus ve Korvet kurulumunu yeniden kullan. ui/ship_switcher_hud.gd içindeki kademe bağlantılarını incele. Hedef için görünür bir gövde, çarpışma şekli ve oyuncudan farklı bir kimlik oluştur. Başlangıç uzaklığı ve tarafı sahneden ayarlanabilsin.
2. Kamera, seyir göstergesi ve klavye yalnız oyuncuya bağlansın. Hedefi oyuncu kontrolleriyle birlikte çoğaltma. Bir komutun hangi gemiye ait olduğunu açıkça taşı. Sahneyi yeniden başlatınca ikinci kamera veya eski hedef kalmasın.
3. Hedefin iki ayrı konumunda yelken aç, dön, demir at ve sahneyi yeniden başlat. Ardından ana sahneyi açıp gemi değiştir. Deneme sahnesinin yolunu, konum ayarlarını ve tuş sonuçlarını kaydet.

**Bitiş testi**  
Oyuncu komutları yalnızca F3'e gider. Hedefin kimliği ayrıdır. Ana sahnede seyir ve gemi seçimi çalışır.

31 Aralık 2026 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Korvet aynı dört yelken kademesiyle başlıyor. Giriş, seyir göstergesi ve oyun kamerası yalnız player_corvette kimliğine bağlı. target_brig kimlikli sabit Brik’in modeli, su maskesi ve çarpışma gövdesi var. Kök düğümde target_side ve target_distance_m ayarlanıyor. Varsayılan konum sancakta 42 m. Backspace sahneyi yeniden başlatıyor.

Her iki dalga modelinde de W, A/D, S, X ve yeniden başlatma testi geçti. Vulkan’da 15. saniyede sancak 42 m denemesinde D ile +14,20°, iskele 52 m denemesinde A ile −21,76° ölçüldü. Brik iki konumda da 0,000 m yer değiştirdi. Fizik ışını hedefe çarptı. Eski hedef ve kamera temizlendi. Ana sahnede F1 → F3 → F2 → F1 ile seyir geçti. P02 kayıtları değişmedi.

İlk FFT dalga hesabındaki okuma sırası düzeltildi. 14 yüklemede ilk yükseklik aynı kaldı. Genel Vulkan kapanış incelemesi P40’ta açık. Kanıtlar validation/p03/README.md, combat_scenario.gd, fft_restart.gd, ölçüm kayıtları ve iki ekran görüntüsünde.

Yapıldı

### P04

**Borda seçimi ve nişan yayını çiz**

P03 sahnesinde kaptana hangi bordayla ateş edebileceğini göster. Bu aşamada sol tık yalnız geçerli bir ateş isteği üretir. Mermiyi P05 ekleyecek.

1. Sağ fare basılıyken imleci kamera ışınıyla deniz düzlemine taşı. Hedef yönünü geminin yatay yerel eksenlerinde değerlendir. ship/ship_axes.gd içinde pruva +Z, sancak −X. İki borda için açıyı ve menzili ayarlanabilir tut. Geçersiz noktada sebebi göster.
2. ship/chase_camera.gd normalde sol sürüklemeyle döner. Nişan açıkken sürüklemeyi kes, arayüz tıklamalarını tüket ve odak kaybında nişanı kapat. Kamerayı çevirmek geminin gerçek iskele ve sancak yönünü değiştirmesin.
3. İki bordada, pruva ve kıçta, menzil dışında ve menü üstünde tıkla. Her durumda seçilen tarafı ve üretilen istek sayısını kaydet. Nişandan çıkınca normal kamera davranışını dene.

**Bitiş testi**  
İskele ve sancak dönüşte doğru tarafta kalır. Pruvada ateş engellenir. Nişan sırasında kamera sürüklenmez.

31 Aralık 2026 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Sağ fare basılıyken iki nişan yayı, mesafe ve geçersiz noktada engelin nedeni gösteriliyor. Her borda için varsayılan menzil 60 m, yarı açı 25°. Gövde merkezine 6 m’den yakın noktalar engellendi. Geçerli sol basış BroadsideAim düğümünden gemi kimliği, borda ve dünya noktası taşıyan tek bir fire_requested sinyali üretiyor. Gülle uçuşu P05’te.

İki testte de 42 m’de iskele ve sancak birer istek üretti. Pruva, kıç, 65 m ve menü tıklamaları sıfır istek üretti. Kamera 180° çevrildiğinde taraflar korundu. Korvet 36° döndüğünde önceki sancak doğrultusu engellendi ve iki yeni borda doğru seçildi. Nişanda sürükleme kamerayı 0,00° oynattı. Odak kaybı, nişandan çıkış, normal kamera sürükleme ve P03 seyir testi geçti.

Kanıtlar validation/p04/README.md, aim_scenario.gd, fft.txt, gerstner.txt ve üç ekran görüntüsünde.

Yapıldı

### P05

**Tek demir gülleyi balistik yörüngede gönder**

P04’te doğrulanan ateş isteğini tek bir demir gülleye dönüştür. Hedefin vurulmasıyla gülle suya düştüğünde çıkan sonuçları sonraki hasar sisteminin ayırt edebilmesini sağla.

1. Seçilen taraftaki namlu noktasından başlangıç yönü, hız ve yerçekimiyle ilerle. Her fizik adımında önceki ve yeni konum arasını tara. Ateş eden gövdeyi hariç tut. Su yüzeyini etkin deniz sağlayıcısından dünya koordinatında örnekle.
2. Aynı adımda hem su hem hedef kesiliyorsa ilk teması seç. Olayda gülle, atıcı, temas tipi, konum ve varsa hedef kimliğini taşı. Temastan sonra tekrar olay üretme. Hiçbir şeye değmeyen gülleye ömür sınırı koy.
3. Yakından isabet, uzağa kısa düşüş, yüksek hızda ince hedef ve kendi gövdesine yakın namlu denemeleri yap. Her gülle için temas kaydını ve sahneden temizlendiğini göster.

**Bitiş testi**  
Gövdeye ilk temas ile suya düşüş ayrı olay üretir. Aynı gülle ikinci kez vurmaz.

1 Ocak 2027 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Her geçerli tıklamada seçili bordadaki altıncı namludan tek gülle çıkıyor. Varsayılan hız 32 m/s, yerçekimi 9,81 m/s² ve ömür 6 s. Gülle kendi gemisini hariç tutuyor. Su veya gövdeyle ilk temasın konumu ve kimlikleri bir kez bildiriliyor. Uçuş izi ve temas işareti eklendi.

İki deniz testinde de sancakta 42 m ve iskelede 20 m isabetleri geçti. 56 m’de hız yalnızca deneme için 18 m/s’ye indirildi. Gülle Brik’in merkezine Gerstner’de 13,968 m, FFT’de 15,257 m kala suya düştü. 2 cm’lik plaka, aynı adımda önce su ve önce gövde, dalga tepesi, atıcının içinden çıkış ve süre aşımı geçti. Her çalıştırmada dokuz gülle, sekiz benzersiz temas, bir temassız süre aşımı ve sahnede sıfır gülle kaydedildi. P04 nişan testi de geçti.

Kanıtlar validation/p05/README.md, ballistics.gd, fft.txt, gerstner.txt ve dört ekran görüntüsünde.

Yapıldı

### P06

**Bağımsız borda dolumu ve salvo ekle**

F3 Korvet’in 24 topunu iki bağımsız borda olarak yönet. P05’in tek gülle uçuşunu her namlu için kullan. Kaptan bir taraf dolarken dönüp diğer tarafı ateşleyebilsin.

1. Modeldeki namlu konumlarını incele. Eksikse özgün modeli değiştirmeden sahneye bağlantı noktaları ekle. Taraf başına namlu listesi, kalan dolum süresi ve hazır bilgisi tut. Atış kabulünde mühimmatı ayır ve dolumu başlat.
2. Her namlunun tüketimini açık tanımla. Mühimmat tam salvoya yetmiyorsa ateşlenecek top sayısını önceden göster. Çift tıklama aynı hazır durumunu iki kez kullanamasın. Boş atış dolumu başlatmasın.
3. İskele ardından sancak ateşle. Dolarken yeniden bas, sonra sınırlı ve sıfır stokla dene. İki sayaç, çıkan gülle sayısı ve mühimmat farkını aynı zaman çizelgesinde kaydet.

**Bitiş testi**  
İskele dolarken sancak ateş eder. Boş mühimmat ve seri tıklama fazladan atış üretmez. İki sayaç okunur.

1 Ocak 2027 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

F3 Korvet’in 24 gerçek namlusu iki ayrı 12 topluk bordaya bağlandı. Başlangıçta 72 ortak demir gülle var. Ateş anında top başına bir gülle ayrılıyor ve yalnız seçilen borda 8 saniye doluyor. İki sayaç, ortak stok, atış öncesi top sayısı ve salvo başına temas sonuçları gösteriliyor.

İki testte de 29 gülleyle iskele 12, 1,50 saniye sonra sancak 12, iskele yeniden hazır olunca son 5 top ateşlendi. Stok 29 → 17 → 5 → 0 oldu. Çift tıklama, dolum sırasında tıklama ve iki boş deneme fazladan atış üretmedi. Boş denemede dolum başlamadı. Brik’e 12 ve suya 17 ayrı temas kaydedildi. Sahnede gülle kalmadı.

Yeniden başlatmada eski sahnenin gecikmiş FFT yanıtı engellendi. 14 yüklemede ilk dalga yüksekliği +0,178206 m kaldı. P04 ve P05 testleri geçti. Kanıtlar validation/p06/README.md, salvo.gd, fft.txt, gerstner.txt, fft_restart.txt ve dört ekran görüntüsünde.

Yapıldı

### P07

**Gövde hasarı ve batışı bağla**

P03’teki hedefi P06’daki salvolarla batırılabilir hale getir. Oyuncu gemisine de aynı gövde kurallarını uygula. Batış daha sonra tek enkaz ve tek kayıp sonucu üretebilsin.

1. Her gövde için azami ve kalan dayanıklılık tanımla. P05’in yalnız geçerli gövde temasını bir kez işle. Hasarı sıfır ile azami değer arasında sınırla. Kalan dayanıklılığı ve ağır hasarı görsel olarak bildir. Her hasarda kaynak türünü ve ilk saldırganı kaydet. P23’te bot ve oyuncu etkileri ayrılacak.
2. Sıfıra ilk geçişte gemi kimliğini, konumu ve taşınan yükü batış olayına ekle. Seyir, ateş ve yeni isabetleri kapat. Görsel batış tamamlanınca gövdeyi temizle. Aynı fizik adımındaki ek gülleler ikinci sonuç doğurmasın.
3. Tam dayanıklılık, son darbede eşit hasar, aşırı hasar ve iki eşzamanlı isabeti dene. Önce seyirle açı kazanıp sonra hedefi batırdığın koşuda dayanıklılık sırasını ve batış olay sayısını kaydet.

**Bitiş testi**  
Seyirden borda açısına girip hedefi batır. Sıfır gövdede tek batış oluşur ve batık tekrar hedeflenemez.

1 Ocak 2027 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Korvet 240, Brik 160 dayanıklılıkla başlıyor. Geçerli gövde isabeti başına 10 puan düşüyor. Kalan dayanıklılık %30 ve altındayken ağır hasar uyarısı çıkıyor. Kaynak türü, saldırgan ve ilk saldırgan kaydediliyor. Sıfırda tek batış olayı sefer ve gemi kimliğini, dünya konumunu, yük kopyasını ve son darbeyi taşıyor. Gövde 5,5 saniyede suya gömülüp sahneden kaldırılıyor.

Sancak ekseninden 32,74° açıyla başlayan Brik’e ilk tıklama gülle harcamadı. Korvet Gerstner’de 14,23 m, FFT’de 13,77 m yol alınca atış açısı kazandı. İki koşuda da 12 + 12 gülle ateşlendi. Brik 160 → 40 → 0 dayanıklılıkla bir kez battı. 16 gövde ve 8 su teması oluştu. Fizik ışını batış sırasında ve sonrasında hedef bulmadı.

Tekrarlı isabet, tam kalan hasar, aynı adımda iki ölümcül darbe, Korvet’e 999 puanlık kontrollü bot hasarı, yük kopyası ve yeniden başlatma denemeleri geçti. P03–P06 ekransız testleri de geçti. Kanıtlar validation/p07/README.md, sinking.gd, fft.txt, gerstner.txt ve dört ekran görüntüsünde.

Yapıldı

## 2 · P08–P14 · İlk ganimetle dönüş

### P08

**Batıkta sandık ve sınırlı ambar oluştur**

P07’deki batışı ödül fırsatına çevir. Savaş deneme sahnesinde suda kalan enkaz ile kaptanın sınırlı ambarı iki ayrı eşya sahibi olsun.

1. Batış olayındaki sefer ve gemi kimliğinden tek enkaz oluştur. Konumunu etkin su yüzeyine bağla. Başlangıç için en az iki farklı yükle dene. Sandık başına benzersiz kimlik, tür, miktar ve kapladığı alan tanımla.
2. Aktarımdan önce ambar kapasitesini ve sandığın hâlâ enkazda olduğunu denetle. Tam sığmayan sandığı bölmeden bırak. Aynı olay tekrar gelirse mevcut enkazı kullan. Toplama komutunu P09’a bırak, burada doğrudan aktarım testi yap.
3. Boş, tam sınırda ve dolu ambarda başlangıç ve bitiş miktarlarını karşılaştır. Enkazı iki kez oluşturmaya çalış. Her sandığın tam bir sahibi olduğunu gösteren envanter dökümünü kaydet.

**Bitiş testi**  
Tek batış tek enkaz verir. Dolu ambara sığmayan sandık suda kalır.

1 Ocak 2027 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Sefer ve gemi kimliğine göre tek enkaz üretiliyor. Batış bitince kırık güverte, üç sandık ve mesafe görünüyor. Ambar 5 birim. Sandık başına kimlik, tür, miktar ve alan tutuluyor. Odun 4 adet ve 3 yer, bez 6 adet ve 2 yer, halat 2 adet ve 2 yer kaplıyor.

İki koşuda da Brik iki salvoda battı. Aynı olay tekrar gelince tek enkaz kaldı. Boş ambara odun aktarıldı. Bir yer boşken bez sığmadı. Kapasite 5’e dönünce bez tam sığdı ve halatın tamamı enkazda kaldı. Her adımda 12 birim yük ve sandık başına tek sahip doğrulandı. 90 karede su yüzeyiyle en büyük yükseklik farkı 0,000002 m oldu. P03–P07 testleri geçti.

Kanıtlar validation/p08/README.md, cargo.gd, fft.txt, gerstner.txt, wreck.jpg ve full.jpg dosyalarında.

Yapıldı

### P09

**Demirdeyken F ile ganimet topla**

P08’deki enkazı yağmalamak için gemiyi savunmasız bırakma kararını kur. Toplama ancak menzilde, yelkenler kapanmış ve çapa tutmuşken çalışsın.

1. ship/anchor_controller.gd içindeki HOLDING durumunu ve yatay uzaklığı izle. Zincirle doğal salınıma izin ver. Yakındaki uygun enkazı vurgula. F ile bir sandık seçip aktarım süresini göster. Tamamlanınca kapasiteyi ve sahipliği yeniden doğrula.
2. Yelken, çapa veya mesafe koşulu bozulursa o anki aktarımı durdur. Bitmiş sandıkları geri alma. Demirdeyken borda ateşini engelleme. Birden fazla enkaz varsa işlem sürerken hedefi kendiliğinden değiştirme.
3. İnişte F’ye bas, tutunca iki sandık toplamaya çalış, ikincinin ortasında X ile çapayı topla. İlk sandığın gemide, ikincinin suda kaldığını ve ateş edebildiğini kaydet.

**Bitiş testi**  
Yelken açıkken veya çapa inerken toplama başlamaz. Tutunca başlar. Ayrılınca yalnız aktarılan sandıklar kalır.

1 Ocak 2027 · combat/CombatTest.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Enkaza olan mesafe 26 m veya daha azken Q / E ile sandık seçiliyor. Toplama için yelkenler tamamen kapalı ve çapa HOLDING durumunda olmalı. F tek sandık için 3 saniyelik aktarım başlatıyor. Yaklaşan başka enkaz hedefi değiştirmiyor. Menzil ve süre Looting düğümünde ayarlanabilir.

İki koşuda da açık yelkende ve çapa inerken F reddedildi. Çapa tutunca 4 odun aktarıldı. Aktarım sırasında iskele bordası 12 gülle ateşledi. Bez aktarımı başladıktan 1,5 saniye sonra X işlemi durdurdu. Gemi 3/5 doluydu. Enkazda 6 bez ve 2 halat kaldı. Son adımda kapasite veya sahiplik değişince sandık alınmadı. Ek Gerstner koşusunda gemi 24,58 m’den 27,37 m’ye sürüklendi ve menzilden çıkınca aktarım kesildi. P03–P08 testleri geçti.

Kanıtlar validation/p09/README.md, looting.gd, fft.txt, gerstner.txt, drift.txt ve dört ekran görüntüsünde.

Yapıldı

### P10

**İskele menüsü ve geçici sefer envanteri kur**

P08 ambarını liman hazırlığına bağla. Oyuncu kalkıştan önce hangi gemiyle neyi riske attığını görsün. P29’a kadar verileri bellekte tut.

1. Basit bir liman menüsünde mevcut gemi, güvenli depo, gemiye ayrılan miktarlar ve boş kapasiteyi göster. Deneme profiline örnek mühimmat ve ticari yük ver. Seçim sırasında geçici liste kullan. İptal edilirse depoyu değiştirme. Seferde PvE veya PvPvE modunu tut. Demo ilk önce yalnız botlu PvE’yi açar.
2. Denize açıl onayında miktarları son kez doğrula, tek sefer kimliği yarat ve yükü bir kez aktar. Açılış başarısız olursa ayrılanları geri ver. Menüden gemi kontrollerine yanlışlıkla tıklama gitmesin.
3. Aynı hazırlığı iptal et, sonra aşırı yükle dene ve geçerli yükle çift tıkla. Başlangıç deposu, kalan depo ve ambarı karşılaştır. Oluşan sefer sayısını kaydet.

**Bitiş testi**  
Limandan seçilen yük bir kez gemiye geçer. Depo ile seferdeki eşyalar ayrıdır.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

F5 ile Korvet ve güvenli depo açılıyor. Taslaktaki tuz ve çay P08 ambarına, 12’lik gülle takımları cephaneliğe gidiyor. Miktarlar savaş sahnesi hazırken tekrar denetleniyor. Sefer kimliği P07 batışı ve P08 sandıklarıyla ortak. Demo yalnız PvE’ye izin veriyor. Profil bellekte tutuluyor.

İki koşuda da iptal, 6/5 yük, geçersiz stok, kilitli mod ve başarısız açılış depoyu değiştirmedi. Çift tıklamada tek sefer açıldı. 96 gülle, 8 tuz ve 4 çaydan gemiye 36 gülle, 1 tuz ve 1 çay geçti. Ambar 3/5 doldu. Menüden atış sızmadı. İlk gerçek salvo sonrası gemide 24 gülle, depoda hâlâ 60 gülle, 7 tuz ve 3 çay vardı. P03–P09 testleri geçti.

Kanıtlar validation/p10/README.md, departure.gd, fft.txt, gerstner.txt, dock.jpg, overload.jpg ve sea.jpg dosyalarında.

Yapıldı

### P11

**Fener Limanı çıkışını ekle**

Ganimeti güvene almanın ilk yolu olarak Fener Limanı’nı kur. P10’dan denize çıkan kaptan koyda 30 kesintisiz saniye demirde kalmayı göze alsın.

1. Koya görünür sınır ve giriş algılayıcısı ekle. Gemi içeride, hayatta ve çapa HOLDING durumundayken kendi sayacını başlat. Yakındaki gemilerin görebileceği fener işaretini ve oyuncunun kalan süresini göster. Ticaret iskelesi ile güvenli çıkışın alanlarını ayır. Ticaret sırasında çıkış sayacı çalışmasın.
2. Çapa geri alınırsa, gemi dışarı sürüklenirse veya batarsa sayacı temizle. Yeniden uygun hale gelmek sıfırdan başlatsın. Tamamlanınca P14’ün kullanacağı çıkış isteğini tek kez gönder. Depoya doğrudan eşya ekleme.
3. 29. saniyede demir al, dışarı çıkıp yeniden gir, ardından 30 saniyeyi tamamla. İşaretin söndüğü anları ve başarılı çıkış isteğinin sayısını kaydet.

**Bitiş testi**  
İşaret yanar. Koyda 30 saniye demirde kalınca başarı oluşur. Erken ayrılınca sayaç sıfırlanır.

1 Ocak 2027 · voyage/Harbor.tscn ve voyage/FenerPort.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

İskele başlangıcının 78 m kuzeyinde 30 m yarıçaplı Fener Limanı kuruldu. Turkuaz şamandıralı koy ve sarı ticaret alanı ayrı. Yaşayan Korvet koyda HOLDING durumuna girince dünyadaki fener ve kaptanın sayacı açılıyor. Başarı Harbor.exit_requested üzerinden sefer kimliği, kaptan kimliği ve fener rotasıyla bir kez bildiriliyor. Depoya aktarım P14’e bırakıldı.

İki denizde de 29. saniyede X işareti söndürdü ve süre sıfırlandı. Ticaret iskelesi, etkin ticaret, çapa tutarken dışarı çıkma ve batış çıkış vermedi. Yeniden giriş sıfırdan başladı. 29,983 saniyede istek yoktu, 30,000 saniyede tek istek geldi. Ambar ve güvenli depo aynı kaldı. Ayrıca iki denizde de iskeleden itibaren gemi konumu değiştirilmeden normal seyirle çıkış tamamlandı. P03–P10 kontrolleri geçti.

Kanıtlar validation/p11/README.md, lighthouse.gd, fft.txt, gerstner.txt, direct-fft.txt, direct-gerstner.txt ve dört ekran görüntüsünde.

Yapıldı

### P12

**Açık deniz kaçışını ekle**

P11’e alternatif olarak çapasız geminin de kaçabildiği açık deniz koridoru yap. Bu rota fırtınada son ana kadar kullanılabilsin.

1. Haritada girişi, dış yönü ve sınırları işaretle. Geminin yatay hareketini dış yöne izdüşür. İleri seyir boyunca 20 saniye say. Sabit duruş ve geri sürüklenme süre kazandırmasın. Koridordan ayrılınca birikimi sil. Koridor haritanın içindeki sonlu boğazda tamamlansın. Harita dışına çıkmayı gerektirme.
2. Rotanın boyunu hızlı geminin 20 saniyeyi tamamlayabileceği şekilde ayarla. Çapa varlığına bakma. HUD’da yön hatasını ve kalan süreyi göster. Başarıyı P11 ile aynı sonuç hattına gönder.
3. İki farklı rüzgârla doğru ve ters yönde dene. 19. saniyede koridordan çıkıp geri gir ve sonra tamamla. Hızı, süreyi ve tek çıkış isteğini kaydet.

**Bitiş testi**  
İşaretli rotada 20 saniye doğru seyirle çıkılır. Ters yön ve koridordan ayrılma ilerletmez. Çapa aranmaz.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Fener koyunun 90 m batısına 260 × 68 m boyutlarında bir boğaz eklendi. Korvet dönüşünü açmak için fener adası koyun doğusuna taşındı. Mavi bayraklar girişi, şamandıralar sınırları, oklar batı yönünü gösteriyor. Panelde yön düzeltmesi, batı bileşeni ve kalan süre var. En az 0,5 m/s batı yönlü hız süre kazandırıyor. Çapa aranmıyor. İki rota tek Harbor.exit_requested sinyalini kullanıyor.

Çapa bağlantısı olmadan 090° yönünden 10 m/s ve 065° yönünden 24 m/s rüzgârda sınandı. Duruş ve ters seyir ilerletmedi. 19. saniyede yan sınırı aşmak sayacı sıfırladı. Tekrar girişten sonra 19,983 saniyede sıfır, 20,000 saniyede tek çıkış isteği vardı. Fırtınada bitişte boğazın sonuna en az 52,10 m kalmıştı. İskeleden normal kontrollerle yapılan iki ayrı koşuda da başarı doğrulandı. Depo ve ambar değişmedi. P03–P11 testleri geçti.

Kanıtlar validation/p12/README.md, strait.gd, fft.txt, gerstner.txt, iki fırtına kaydı, iki iskeleden seyir kaydı ve altı ekran görüntüsünde.

Yapıldı

### P13

**Çapa zincirini kesme seçeneği ver**

Demirli kaptana yaklaşan düşmandan acilen kaçmak için zinciri feda etme seçeneği ver. P09’daki ganimet ve P11’deki liman ilerlemesi bu karardan etkilensin.

1. Normal X komutundan ayrı, basılı tutulan bir eylem tanımla. Onay öncesinde çapanın kaybolacağını ve P12 rotasını göster. Yarım bırakırsan mevcut çapa durumunu aynen koru.
2. Kesme onayında zincir kuvvetini kaldır, çapa sahipliğini gemiden düş ve yelken kilidini aç. Yarım yağmayı ve liman sayacını iptal et. Önceki sandıkları koru. Gemiyi hızlandırma veya konumunu sıçratma.
3. Demirliyken normal toplama ile kesmenin W komutuna etkisini karşılaştır. Kesildikten sonra X ve F ile demir gerektiren işlemleri dene, ardından açık denizden kaç. Kayıp çapanın liman onarımına kadar geri gelmediğini doğrula.

**Bitiş testi**  
Basılı tutunca yelken kilidi kalkar. Aynı seferde yeniden demir atılamaz. Uyarı açık deniz çıkışını gösterir.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Demirliyken C tuşuna iki saniye basınca çapa kaybolur. Uyarı batıdaki açık deniz koridorunu gösterir. Kesme demir kuvvetini, yarım yağmayı ve liman sayacını sıfırlar. Çapa yalnız limanda yenilenebilir.

İki koşuda da bir saniyede bırakmak demiri korudu. Normal X sırasında W kilitli kaldı. Kesme anındaki konum ve hız farkları sıfırdı. Bez gemide, halat enkazda kaldı. X, F ve denizde onarım reddedildi. W hemen yelken açtı. Koridorda 20 saniye sonunda tek çıkış isteği alındı.

Kanıtlar validation/p13/README.md, chain.gd, gerstner.txt, fft.txt, warning.jpg ve lost.jpg dosyalarında.

Yapıldı

### P14

**İlk sefer sonucunu limana işle**

P07–P13 arasındaki parçaları ilk tam sefere bağla. Oyuncu limanda hazırlanabilsin, hedefi batırsın, yük toplasın ve dönüşte gerçek kazancını görsün.

1. Seferi hazırlık, denizde ve sonuçlandı durumlarıyla izle. Liman ve koridor başarılarını aynı işleyiciye gönder. Başarıda kalan yük, gemi ve ekipmanı geri getir. Batışta gemiyi ve üzerindekileri kaybet. Güvenli depoyu koru. P31’den itibaren yalnız sahip olunan donanımı geri ver, ödünç paketi her sonuçta geri al.
2. Sonuçları sefer ve kaptan kimliğiyle bir kez işle. Batış ve çıkış aynı fizik adımındaysa batış önce gelsin. Sonuç ekranını kapatınca bütün geçici sayaçları ve olay bağlantılarını temizle.
3. Ayrı başlangıç profilleriyle liman dönüşü, zincirsiz kaçış ve batışı oyna. Bir sonuç olayını tekrarla. Önceki ve sonraki depo, gemi, çapa ve ganimet farklarını üç satırda karşılaştır.

**Bitiş testi**  
İlk denemede hedefi batır, yağmala ve limana dön. İkincide zinciri kesip açık denizden dön. Üçüncüde bat ve yükü kaybet. Hiçbir ödül çoğalmaz.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Hazırlık, denizde ve sonuçlandı durumları bağlandı. Sefer ve kaptan kimliğine göre tek sonuç işleniyor. Rapor sefer öncesini, yüklenenleri, dönüşü ve net değişimi gösteriyor. Kapatınca aynı oturumdaki depoyla iskeleye dönülüyor.

Üç ayrı profilde başlangıç deposu 96 gülle, 8 tuz, 4 çay ve 0 odun. Fener dönüşünde iki salvo ve yağmadan sonra 72/8/4/4, Korvet, çapa ve 24 top kaldı. Açık deniz dönüşünde 96/8/4/0, Korvet ve 24 top kaldı. Çapa iskelede yenilendi. Çıkış adımındaki batışta 60/7/4/0 korundu, Korvet, çapa, toplar ve yük kaybedildi. Tekrarlanan sinyaller kazancı artırmadı. P10–P13 yeniden geçti.

Kanıtlar validation/p14/README.md, settlement.gd, gerstner.txt, fft.txt, fener.jpg, open_sea.jpg ve sunk.jpg dosyalarında.

Yapıldı

## 3 · P15–P21 · Karşılık veren düşmanlar

### P15

**Tüccar gemisine rota ve yelken emirleri ver**

P14’teki denize açık suda seyreden bir tüccar ekle. Bu ilk hareketli rakip, oyuncu gibi rüzgâr ve dümenle yol almalı.

1. Mevcut gemi profilinden ayrı bir örnek oluştur. Oyuncu girişi ile geminin aldığı seyir komutlarını ayır. ship/rudder_controller.gd, staged_sail_controller.gd ve çapanın klavye dinleyicilerini kontrol et. Tüccara kamera ve oyuncu HUD’ı bağlama.
2. Sıralı iki hedef noktası tanımla. Hedef yönü ile pruva arasındaki yatay açıdan dümen emri üret. Yaklaşınca yelken azalt ve nokta çevresine girince sıradakine geç. Konumu her karede elle taşıma.
3. Rotayı iki yönden başlat. Oyuncuda W, S, A, D ve X kullanırken tüccarın aldığı emirleri gözle. Geçilen noktaları, süreleri ve kontrol sahibini kaydet.

**Bitiş testi**  
Rüzgâr altında iki noktayı kendi dümeniyle geçer. Oyuncunun tuşları onu hareket ettirmez.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Fener’in doğusunda ayrı bir T2 Brik yola çıkıyor. MerchantPilot pruva, yanal sürüklenme ve dönüş hızına göre dümeni yönetiyor. Tüccar noktaya 30 m kala yelken azaltıyor, 12 m içinde geçişi sayıyor ve son noktadan sonra demirliyor. Kamera ve seyir paneli Korvet’te kalıyor.

10 m/s doğu rüzgârında kuzeye A ve B geçişleri FFT’de 30,17 ve 61,93 sn, Gerstner’de 30,05 ve 61,75 sn sürdü. Güneye B ve A geçişleri sırasıyla 30,22 ve 61,83 sn ile 30,47 ve 61,25 sn sürdü. İki yönde de temas olmadı. W, S, A, D ve X yalnız kaptanın gemisini yönetti. Tüccarın batışında kendine ait tek enkaz oluştu. P03–P14 yeniden geçti.

Kanıtlar validation/p15/README.md, merchant.gd, gerstner.txt, fft.txt, regression.txt, north.jpg ve south.jpg dosyalarında.

Yapıldı

### P16

**Tüccara tehdit algısı ve kaçış ekle**

P15 tüccarı tehlikeyi fark ettiğinde yükünü korumak için rotasını terk etsin. Tehdit geçince sıradaki uygun hedefe dönebilsin.

1. Yakındaki silahlı gemiyi ve alınan hasarı tehdit girdisi yap. Algılama yarıçapı, güvenli uzaklık ve bekleme süresini ayarlanabilir tut. Kaçışa girme ve çıkma koşullarını ayırarak sınırda sürekli karar değiştirmeyi önle.
2. Düşmandan uzaklaştıran seyir açılarını rüzgârla karşılaştır. Seçilen açı ilerleme sağlamıyorsa başka açı dene. Tehlike geçince rotayı baştan başlatmak yerine geride kalmayan uygun noktayı seç.
3. Önden yaklaş, arkadan takip et ve rüzgâra karşı sıkıştır. Sonra uzaklaş. Tüccarın durum değişimlerini, mesafe eğrisini, takılma olup olmadığını ve döndüğü rota noktasını kaydet.

**Bitiş testi**  
Yaklaşınca rotadan ayrılır, güvenli mesafede geri döner. Rüzgâra karşı takılı kalmaz.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Tüccar, cephanesi olan Korvet 54 m içine girince veya hasar alınca kaçıyor. 78 m ve ötesinde dört saniye güvende kalınca ilerideki rota noktasına dönüyor. İlerleyemediğinde farklı bir açı deniyor.

Önden ve arkadan yaklaşma, cephanesiz gemi ve uzaktan isabet sınandı. Rüzgâra karşı sıkışınca çapraz seyirde 20 saniyede FFT’de 40,33 m, Gerstner’de 40,10 m yer değiştirdi. A’yı geride bırakıp B’ye ulaştı. P15 tekrar geçti.

Kanıtlar validation/p16/README.md, escape.gd, gerstner.txt, fft.txt ve stern.jpg, wind.jpg dosyalarında.

Yapıldı

### P17

**Devriyenin yaklaşma ve borda kararını kur**

Ticaret rotasını koruyan bir devriye üret. P15’in seyir komutları ile P04–P06’nın oyuncu için geçerli atış kurallarını birlikte kullan.

1. Devriye bölgesini ve hedefi kaybetme mesafesini belirle. Tehdit varsa yaklaş, dolu borda seç ve hedefi ateş yayına sokacak dönüşü hesapla. Önündeki dost gemi veya engel ateş hattını kesiyorsa ateşi ertele.
2. Her salvoda mühimmat ve dolum kurallarını uygula. İki taraf da boşsa manevra yap. Hedef bölgeyi terk ederse takibi bırak. Ağır hasarda güvenli rotaya dönebilmesi için geri çekilme koşulu ekle.
3. Pruvadan, iki yandan ve menzil dışından yaklaş. Atış anındaki açı, mesafe, dolum ve cephaneyi kaydet. Bölge terk edildiğinde devriyenin asıl rotasına döndüğünü göster.

**Bitiş testi**  
Devriye iskele veya sancağını çevirir, yalnız menzil ve açı uygunsa ateş eder.

1 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

Doğu ticaret hattını koruyan F3 devriyesi eklendi. Oyuncunun dümen, atış açısı, gerçek namlu, balistik, cephane ve dolum kuralları kullanıldı. Devriye bölgeden ayrılan hedefi bıraktı, ağır hasarda geri çekildi.

Önden gelen Korvet’e yaklaşık 39° döndükten sonra 26–27 m’de ateş etti. Yan denemede 74 m’de, dost gemi ve engel arkasında ateş edilmedi. İskele, sancak ve tekrar iskele atışlarında 72 gülle 36’ya indi. Aynı taraf 8 saniye bekledi. Aktif ticarette bot hasarı 1 can bıraktı. 100 saniyelik nöbet ve yeniden takip watch.gd ve watch.txt ile doğrulandı.

Kanıtlar validation/p17/README.md, patrol.gd, gerstner.txt, fft.txt ve turn.jpg, friend.jpg dosyalarında.

Yapıldı

### P18

**Zincirli gülle ve yelken hasarı ekle**

Kaçan geminin hızını düşürmek için zincirli gülle ekle. Hasar, gövde canından bağımsız olarak gerçek yelken kuvvetine yansısın.

1. Yelken ve gövde temasını ayıran basit hedef bölgeleri kur. Zincirli gülleye ayrı mühimmat kimliği ver. İsabette geminin yelken kondisyonunu azalt, sınırları koru ve kaybı HUD’da göster. Aynı temas iki bölgeye birden hasar yazmasın.
2. ship/ship_modifiers.gd ile ocean_v2/sailing/sail_aerodynamics.gd arasındaki gerçek kuvvet yolunu izle. Kondisyonu ana kuvvete ve birinci kademe kalkış desteğine birer kez uygula. Sağlam geminin P02 ayarı değişmesin.
3. Aynı rüzgârda sağlam, hasarlı ve onarılmış F3 ile karşılaştırmalı kalkış yap. F1’de de bir isabet dene. Yelken kondisyonu, gövde, kuvvet ve hız farkını kaydet.

**Bitiş testi**  
Aynı rüzgârda hasarlı geminin çekişi düşer. İlk kademe ek itişi hasarı geçersiz kılmaz.

2 Ocak 2027 · voyage/Harbor.tscn ve main.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

1 tuşu demir, 2 tuşu zincirli gülleyi seçiyor. İki stok ayrı tutuluyor ve aynı 72 güllelik cephaneliği paylaşıyor. Yelken isabeti kondisyonu 5 yüzde puanı düşürüyor. Atış kimliği ikinci hasarı önlüyor. HUD kalan kondisyonu gösteriyor. 42 m’den Brik’e 10/12, F1 Uskuna’ya 8/12 yelken isabetinde kondisyon %50 ve %60 oldu. Gövde canları 160 ve 100 kaldı.

10 m/s rüzgârda F3 Korvet’in 15. saniyedeki hızı sağlam, %40 kondisyonlu ve testte onarılmış durumda sırasıyla FFT’de 6,06 / 3,67 / 6,06 kn, Gerstner’de 6,00 / 3,63 / 6,00 kn oldu. Gövde 240 kaldı. Sabit hızda ana itiş ve kalkış desteği ayrı ayrı %40’a indi. P02 hız kaydı birebir korundu. P03–P17 tekrar geçti.

Kanıtlar validation/p18/README.md, chain_shot.gd, gerstner.txt, fft.txt, regression.txt ve load.jpg, flight.jpg, rig.jpg, report.jpg dosyalarında.

Yapıldı

### P19

**Yangın güllesi ve söndürme emri ekle**

Üçüncü mühimmat olarak yangın güllesini ve oyuncunun kullanabileceği söndürme emrini ekle. Ateşin ne zaman başladığı ve devam edip etmediği anlaşılabilsin.

1. 1–3 seçimlerini demir, zincirli ve yangın güllelerine bağla. Seçimi atış anında gülleye kaydet. Uçuş sırasında değiştirilen seçim eski gülleyi etkilemesin. Her tür kendi stoğundan düşsün. Yangın boyunca ilk saldırganın oyuncu veya bot kimliğini sakla.
2. Gövde yanarken belirli aralıklarla P07 hasar yoluna başvur. Yeni isabetin mevcut yangını nasıl uzattığını açıkça tanımla. Aynı gemide denetimsiz sayıda zamanlayıcı oluşmasın. Söndürme ve batış kalan hasarı iptal etsin.
3. Üç türü art arda ateşle. Üst üste iki yangın çıkar, birini söndür, birini batışa bırak. İsabet zamanlarını, hasar aralıklarını, söndürme sonrasını ve stokları kaydet.

**Bitiş testi**  
Yangın aralıklı hasar verir, söndürme durdurur. Üç mühimmatın tüketimi ayrı izlenir.

2 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

3 tuşu yangın güllesini seçiyor. G kendi gemindeki yangını söndürüyor. İlk isabet dört hasar aralığı başlatıyor. Yangın 2 saniyede bir 12 gövde hasarı veriyor. Ek isabet başına bir aralık ekleniyor. Aynı anda en çok altı aralık kalabiliyor. İlk tutuşturanın kimliği ve sıradaki hasarın zamanı değişmiyor. Devriye ikinci salvosunda yangın güllesi kullanıyor.

42 m’den üç salvoda demir, zincirli ve yangın stokları ayrı ayrı 12 azaldı. Uçuşta seçim değiştirmek gülleleri etkilemedi. Brik 17,217 sn’de tutuştu. İlk hasar 19,217 sn’de geldi. Korvet’te 20,667 sn’de G ile söndürülen yangın 228 candan sonra ek hasar vermedi. Brik FFT’de 25,217 sn’de, Gerstner’de 27,217 sn’de battı. İki denemede de tek kayıp ve tek enkaz oluştu. Yerel kıyı testinde botun yangını ticaret sırasında 1 can bıraktı. Diğer oyuncu kimliğiyle başlatılan yangın ölümcül oldu.

Kanıtlar validation/p19/README.md, fire.gd, gerstner.txt, fft.txt, regression.txt, dock.jpg, flight.jpg, burning.jpg, out.jpg ve report.jpg dosyalarında.

Yapıldı

### P20

**Denizde sınırlı onarımı bağla**

Denizde kalmak isteyen kaptana sınırlı onarım ver. Yelken onarımı P18’in kuvvet kaybını düzeltsin. Gövdenin ağır hasarını tamamen gidermek için limana dönmek gereksin.

1. R ile hasarlı bölümü, gerekli odun, bez veya halatı ve tahmini süreyi göster. Malzemeyi gemi ambarından kontrol et. Aynı anda tek onarım başlat. Harcama ve iyileştirme aynı işlemde kesinleşsin.
2. Denizdeki gövde onarım tavanını ayarlanabilir tut. Tavandan sağlıklı gemiyi aşağı çekme. Tamir, yangını kendiliğinden söndürmesin. Batışta işlemi durdur ve sefer bittikten sonra çalışabilecek zamanlayıcı bırakma.
3. Hasarlı yelken, kritik gövde, eksik malzeme ve seri R girişini dene. Önce ve sonra malzeme miktarı, kondisyon, hız ve tavan değerini karşılaştır.

**Bitiş testi**  
R ile malzeme harcanır. Yelken itişi geri gelir. Gövde denizde tam yenilenemez ve malzemesiz işlem başlamaz.

2 Ocak 2027 · voyage/Harbor.tscn · Godot 4.7.2 · Jolt 60 Hz · Vulkan FFT ve ekransız Gerstner

İskelede Onarım sekmesinden odun, bez ve halat yükleniyor. R tek işlem başlatıyor. Yelken 4 saniyede 1 bez ve 1 halatla 60 yüzde puanı kazanıyor. Gövde 5 saniyede 1 odun ve 1 halatla azami canın %25’i kadar iyileşiyor. Denizdeki ayarlanabilir sınır %70. Kritik gövde öncelikli. Devriye açık yelkene zincir atabiliyor.

FFT’de Korvet’in 10. saniyedeki hızı %40 yelkenle 2,615 knot, onarımdan sonra ve sağlamken 5,017 knot ölçüldü. Gerstner’da aynı değerler 2,525 ve 4,920 knot oldu. Seri R tek takım harcadı. Gövde 36’dan 96 cana çıkarken yangın sürdü. İkinci onarım %60 sınırında 144/240’ta durdu. Sınırı düşürmek can azaltmadı. Eksik malzeme, batış ve erken dönüşte yarım işlemden harcama ya da iyileşme çıkmadı. Enkazdan kalan 5 bez ve 1 halat limana döndü. P02–P19 kontrolleri geçti.

Kanıtlar validation/p20/README.md, repair.gd, gerstner.txt, fft.txt, regression.txt, dock.jpg, sails.jpg, hull.jpg, short.jpg ve report.jpg dosyalarında.

Yapıldı

### P21

**Avcı korsanı ekleyip kaçış dene**

Üçüncü düşman rolünü yüklü gemi avcısı olarak ekle. Tüccarın kaçması, devriyenin bölge koruması ve korsanın ganimet peşinde koşması aynı denizde ayırt edilsin.

1. P16 ve P17 kararlarını kullan. Algılanan gemileri mesafe, gözlemlenebilir yük belirtisi ve takip maliyetiyle sırala. Henüz ağırlık sistemi yoksa test ambarındaki doluluğu kullan. Görüş dışında kalan geminin deposunu sorgulama. PvE’ye ikinci insan kaptan kabul etme.
2. Korsan açık hedefe yaklaşsın, borda kazansın ve ağır hasarda ya da hedef kaybolduğunda ayrılsın. İki benzer hedef arasında sürekli gidip gelmesini önle. Tüccar ve devriyenin kararlarını değiştirme.
3. Aynı rotayı önce boş, sonra dolu ambarla geç. Üç geminin hedef ve karar kayıtlarını karşılaştır. Bir kez açık denizden kaç, bir kez bat. P14 sonuçlarını kontrol et.

**Bitiş testi**  
Tüccar kaçarken devriye bölgesini tutar, korsan yüklü gemiyi kovalar. Ganimetle kaçmak ve batmak ayrı sonuç verir.

Açık

## 4 · P22–P28 · Sonlu deniz, kıyı etkileşimleri ve fırtına

### P22

**Sonlu deniz havzası, koylar ve adaları kur**

Karadeniz benzeri, etrafı kıyıyla çevrili sonlu bir oyun alanı kur. Okyanus ağı kamerayla ilerlese de dünya sınırı sabit kalsın. Kıyıları sade bir kum şeridi ve alçak yüzeyle göster. İç bölgelere dekor veya şehir modelleme işi ekleme.

1. Deniz seviyesini ana sahnenin etkin okyanusundan al. Başlangıç koyu, ticaret rotası, dar geçit, açık rota, P11 limanı ve P12 koridorunu yerleştir. Adaların çarpışma yüzeylerini görünen kıyıyla eşleştir. Yerleşimi yeniden üretmek için başlangıç noktalarını sakla. Bir ticaret iskelesi ve bir hazine adasını normal sahilden ayır. Dış kıyı ve boğaz sonunda boşluk kalmasın.
2. F1 ve F3’ü aynı hava ve yükle iki rotada sür. İlk W ile oyuncunun ilk anlamlı hedefi görebildiği an arasını ölç. Kamera yakınlığını ve rüzgârı sabitle. Süreyi harita ölçeğiyle ayarla, P02 fiziğini değiştirme.
3. Her gemi ve rota için mesafeyi, süreyi ve ilk hedefi yaz. İki rotanın da limana veya açık denize dönüş sunduğunu kuşbakışı görüntüyle göster. Dış kıyıya sekiz farklı yönden yaklaş. Görsel sınırdan geçiş, ışınlanma ve harita dışına doğma olmadığını doğrula.

**Bitiş testi**  
F1 ve F3 iki rotayı geçer. İlk karşılaşma 60–90 saniye hedefiyle ölçülür. Geçilebilir açık sınır kalmaz. İşaretli boğaz harita içinde tamamlanır.

Açık

### P23

**Kıyı çarpışması, sığlık ve savunmasız gemi durumunu kur**

P22’deki kıyıya yaklaşmayı gövde seçimiyle ilişkili bir karar haline getir. Küçük gemi dar ve sığ kestirmeyi kullanabilsin, büyük gemi girmeden riski anlayabilsin.

1. Gemi profilinde su çekimini doğrula. Sığ bölgelere geçiş derinliği ve görsel uyarı tanımla. Ada çarpışmalarını gövdeden algıla. Su yüzeyinin yükselip alçalması tek başına her karede hasar üretmesin. İşaretli iskele veya adada çapa HOLDING iken F ile geçici kıyı işlemi başlat. Bu sırada dümeni ve ateşi kilitle. Sadece demir atmak koruma açmasın.
2. Darbeyi kıyıya dik bağıl hız, temas açısı ve kütleyle değerlendir. Hafif sürtünmede ağır hasar verme. Sürekli teması her fizik adımında yeni çarpma sayma. Karaya oturunca geri çıkılabilecek bir manevra bırak. P07’de aktif kıyı işlemi boyunca yalnız bot hasarının ölümcül kısmını durdur. Kaynağa göre bot yangını ve çarpması da buna dahil. Oyuncu hasarı normal kalsın. İptal ve menzil kaybında durumu kapat.
3. F1 ve büyük bir test gövdesiyle geçidi dene. Düşük hızlı sürtünmeyi dik çarpışmayla karşılaştır. Uyarı mesafesini, temas hızını, hasarı ve kurtulma yolunu kaydet. P48 öncesinde iki saldırgan türünü ayrı test girdileriyle taklit et.

**Bitiş testi**  
Kumlukta etkileşim açılmaz. F1 sığ geçidi aşar. Kıyı işi boyunca ölümcül bot vuruşunda gemi yüzer, oyuncu vuruşunda batar. İş bitince bot yeniden batırabilir.

Açık

### P24

**Yapay zekâya ada çevresinde rota ver**

P15–P17’deki tüccar ve devriyeyi P22 takımadasında güvenle dolaştır. Hedefin kuş uçuşu yönü adanın içinden geçse bile gemi uygun yan rotayı seçsin.

1. Seyredilebilir su üzerinde bağlantılı geçiş noktaları kur. P23 derinlik sınırını, gemi genişliğini ve dönüş payını rota seçiminde kullan. Kısa yol kapanınca daha uzun açık rotayı değerlendir. Botlar sahili kestirme olarak kullanmasın, iskeledeki gemiyi seyir engeli olarak algılasın.
2. Hedefe doğru ilerleme belirli süre durursa yolu yeniden hesapla. Rüzgâr nedeniyle gecikme ile fiziksel sıkışmayı ayırt et. Yeniden planlama gemiyi ışınlamasın. Yol bulunamıyorsa güvenli suda bekleyip tekrar dene.
3. İki rolü iki yönde çalıştır. Kestirmeyi geçici engelle kapat ve tekrar aç. Seçilen noktaları, yeniden rota sayısını ve kıyı temaslarını raporla.

**Bitiş testi**  
Tüccar ve devriye iki yönde de kıyıya saplanmadan geçer. Yol kapanınca alternatif seçer.

Açık

### P25

**Fenerleri, pusula işaretlerini ve dürbünü ekle**

İlk kez oynayan kaptan P11 limanı ile P12 açık denizini menüyü araştırmadan ayırt edebilsin. Yakındaki tehlikeleri dürbünle inceleyebilsin.

1. ui/navigation_hud.gd üzerine mevcut yön ölçeğine uyan çıkış sembolleri ve mesafe ekle. İşaretleri dünya konumundan üret. Sadece renge güvenme. Çapa yokken kapalı limanın nedenini ve alternatif yönü göster. Sonlu haritada ticaret iskelesi, hazine adası, çıkış limanı ve boğaz ayrı simgeler kullansın. Kıyıda yaklaşan yelkeni ve geri dön komutunu göster.
2. Boşluk basılıyken ship/chase_camera.gd üzerinden geçici dürbün görünümü ver. Önceki açı ve yakınlığı sakla. Tuş bırakılınca, odak kaybolunca veya menü açılınca geri yükle. Nişan açıkken sol tık çakışmasını önle.
3. Kamerayı farklı açılara getirip pusula işaretlerini doğrula. İlk kez oynayan birinden iki çıkışı göstermesini iste. Bulma süresini ve dürbün öncesi ile sonrası kamera değerlerini kaydet.

**Bitiş testi**  
İlk kez oynayan biri iki çıkışı bulabilir. Dürbünü bırakınca önceki kamera açısı ve yakınlığı döner.

Açık

### P26

**15 dakikalık sefer saatini bağla**

Tek oyunculu demo seferini 15 dakikalık ortak bir zaman çizelgesine bağla. P27 hava olaylarını ve P28 sonuç kararını bu saatten yönetecek.

1. Limandaki hazırlık süresini dışarıda tut. Denize açılma kesinleşince simülasyon saatini başlat. Kalan süreyi HUD’a ilet. Uyarı 600, sert hava 720, liman kapanışı 840 ve bitiş 900. saniyede tetiklensin.
2. Tek bir kare birden fazla eşiği atlarsa geçilen tüm olayları sırayla bir kez gönder. Tek oyunculu duraklatmada saat de dursun. Yeni sefer başlarken önceki tetiklerin ve aboneliklerin kalmadığını kontrol et.
3. Hızlandırılmış testte her eşikten hemen önce ve sonra zamanı oku. Duraklat, devam et ve ikinci sefer aç. Beklenen ve gözlenen olay sırasını, kalan süreyi ve çağrı sayılarını kaydet.

**Bitiş testi**  
Hızlandırılmış testte 10, 12, 14 ve 15. dakika olayları birer kez ve doğru sırada çalışır.

Açık

### P27

**Hava geçişini ve liman kapanışını bağla**

P26 takvimini ana denizin hava sistemine ve Fener Limanı’na bağla. Kaptan liman kapanmadan önce rotasını değiştirecek zamanı ve bilgiyi alabilsin.

1. water_ext/scripts/weather_manager.gd içindeki hava geçişlerini kullan. 10. dakikada görsel ve işitsel uyarı ver, 12’de kademeli sertleşmeyi başlat. Denizdeki dalga gecikmesini gözle. Aynı sırada rastgele hava döngüsünün hedefi değiştirmesini engelle.
2. 14. dakikada yeni liman çıkışını kapat. Tamamlanmamış sayacı durdur ve açık koridoru işaretle. Çapa kesilmişken de rota erişilebilir kalsın. Önceden kesinleşmiş başarıyı geri alma.
3. İki rüzgâr yönünde yüklü Uskuna ve Korvet ile uyarıdan sonra kaçışı dene. Dönüş, koridora varış ve 20 saniyelik çıkış için gereken toplam süreyi kaydet. Zaman yetmiyorsa yerleşimi düzelt.

**Bitiş testi**  
Sesli ve görsel uyarıdan sonra deniz sertleşir. Liman kapanır. Çapasız geminin ulaşabileceği açık deniz rotası kalır.

Açık

### P28

**Son saniye kurallarını ve sefer çeşitliliğini dene**

Farklı sefer düzenlerinde P14 sonuçlarını tek kuralla kesinleştir. Bir gemi son saniyede hem batmış hem kurtulmuş görünmesin.

1. Başlangıç, ticaret gemileri ve ganimet noktalarını tekrar üretilebilir bir sayıdan seç. En az üç düzen oluştur. Çıkış yolunu, kara üzerinde doğmayı ve çapasız rotayı doğrula. Geçersiz düzende güvenli yerleşime dön. PvE’de tüm enkaz ve görev ödüllerini sıradan eşya listesiyle sınırla. Her yerleşimde kıyı işleri erişilebilir olsun. Adalar kalıcı coğrafyayı değiştirmesin.
2. Fizik adımının olaylarını topla. Önce batışı, ardından süresi dolmadan veya tam o anda biten geçerli çıkışı, son olarak süre kaybını işle. Olayın koda ulaşma sırası sonucu değiştirmesin.
3. Bitişten bir adım önce, tam bitişte ve bir adım sonra çıkışı dene. Aynı testi ölümcül isabetle tekrarla. Üç yerleşim numarasını ve her senaryodaki tek sonucu kaydet.

**Bitiş testi**  
Üç farklı yerleşimde çıkış erişilebilir. Aynı adımda batış önce, sonra bitmiş çıkış, sonra süre aşımı işlenir.

Açık

## 5 · P29–P35 · Kalıcı liman, PvE hakkı ve ekonomi

### P29

**Liman kaydına sürüm ve yedek ekle**

P10’un bellekteki limanını oyun kapatıldığında koru. P30’dan önce yalnız güvenli liman durumunu kaydet. Testler için gerçek oyuncudan ayrı bir profil kullan.

1. Godot user:// altında sürüm, profil kimliği, altın, depo, gemi sahipliği, koşul ve takılı donanımı sakla. Sahne nesneleri yerine kararlı eşya kimlikleri kullan. İlk açılışta başlangıç profili oluştur. PvE kullanım gününü, hak sayısını ve hakkı kullanan sefer kimliklerini profile ekle.
2. Yeni kaydı geçici dosyaya yazıp yeniden okuyarak doğrula. Sağlam eski sürümü yedekte koru. Okuma hatasında sessizce boş profil yazma. Desteklenmeyen sürümü kullanıcıya bildir ve dosyayı sakla.
3. Değerleri değiştir, oyunu kapat ve yeniden aç. Test profilinde yarım yazılmış kayıt ile sağlam yedeği dene. Önceki ve yüklenen öğe listelerini, seçilen kayıt sürümünü ve kurtarma sonucunu raporla.

**Bitiş testi**  
Kapatıp açınca altın, depo ve gemi geri gelir. Bozuk kayıtta sağlam yedek korunur.

Açık

### P30

**Sefer başlangıcı ve sonuç kaydını kalıcılaştır**

P14 sefer sonucunu P29 kaydına taşı. Oyun beklenmedik şekilde kapandığında riskteki yük geri kopyalanmasın ve tamamlanan ödül yeniden ödenmesin.

1. Kaptan denize açılmayı onayladığında sefer kimliği, gövde, ekipman ve yükü tek kalıcı başlangıç kaydında ayır. Başlangıç kaydı başarısızsa seferi açma. Sonuçta aynı kimlikle tek kesin kayıt oluştur. PvE günlük hakkını aynı başlangıç işlemiyle bir kez düş. Açılamayan sahnede hakkı ve yükü geri ver.
2. Yerel oyunda kesinleşmemiş açık sefer yeniden yüklendiğinde kayıp kuralını uygula. Bu kuralı kalkıştan önce bildir. Kesinleşmiş başarıyı koru. Çevrim içi kısa kesintiyi P54’te sunucu değerlendirecek.
3. Hazırlıkta, denizde ve sonuç yazıldıktan sonra ayrı test profillerini kapatıp aç. Her birini iki kez yükle. Gemilerin, altının ve yükün nerede kaldığını tabloya geçir.

**Bitiş testi**  
Yeniden açılan yarım sefer için kayıp kuralı açıklanır. Aynı sonuç iki kez işlenmez. Güvenli depo etkilenmez.

Açık

### P31

**Tersane, günlük PvE ve ödünç Uskuna**

Kalıcı PvE’yi gemisi veya yeterli parası olmayan oyuncunun toparlanma yolu yap. Limanda PvE ile PvPvE’yi ayır. PvE tek insan ve botlarla oynanır. PvPvE’ye kendi Uskuna’sı veya Korvet’iyle çıkılır.

1. PvE’de o sefer için ücretsiz temel Uskuna ve mühimmat sun. Gemi veya altın şartı arama. Ödünç malzemeyi satma, depolama, başkasına bırakma veya PvPvE’ye götürme. Sefer sonunda geri al. Yalnız başarıyla çıkarılan odun, bez, halat, tuz ve çay gibi sıradan eşyalar oyuncuda kalır. Ada ve iskele işlemlerinde aynı sınır geçerli.
2. Günlük hakkı ayarlanabilir tut. İlk denemede hesap başına 3 giriş ve 00.00 UTC yenilenmesi kullan. Kalan hakkı göster. P30’da kesinleşen ilk başlangıçta bir hak harca. İptal, yükleme hatası ve tekrar bağlantıda hak düşürme. Batışta hak geri gelmez.
3. Sıfır bakiye ve gemisiz hesapta üç sefer, dördüncü deneme ve yeni gün testini yap. Tersanede satın alma bedeli, mühimmat ve kalan farkı göster. Satıştan sonra kendi gemisiyle PvPvE’ye geçişi P55’te doğrula.

**Bitiş testi**  
Gemi ve altını olmayan kaptan yalnız botlarla denize açılır. Günlük sınır uygulanır. Satılabilir tek kazanç izin verilen ganimettir. Hak bittiğinde ödünç gemiyle yeni sefer açılamaz.

Açık

### P32

**12 eşyayı, liman pazarını ve sefer içi ticareti kur**

P29 deposu ile P31 tersanesinin kullandığı ortak eşya kataloğunu oluştur. Oyuncu her satın alma ve satma işleminden önce elde kalacak miktarı ve bakiyeyi görsün. Güvenli ana liman ile haritadaki ticaret iskelesinin hesaplarını ayır.

1. 12 türü tanımla. Odun, bez, halat tamir içindir. Demir, zincirli ve yangın gülleleri tüketilir. Tuz, çay, baharat ve gümüş ticari yüktür. Hafif çapa ile güçlendirilmiş dümen donanımdır. Her türde kimlik, kategori, fiyat, ağırlık ve yığın sınırı tut.
2. Alış ve satışta miktarı, stok sahibini, kapasiteyi, ödünç eşya kısıtını ve parayı işlemin sonunda tekrar kontrol et. Yetersiz kaynakta hiçbir alanı değiştirme. PvE’deki tüm bot ve sandık ödüllerini P31 listesinden geçir. Nadir ganimeti düşürme. Sıradan yüklerden gelen altın ortak bakiyeye girsin. P23’ün iskele panelinde yerel fiyat ve stok göster. Alım satımda yalnız gemideki malı ve sefer parasını değiştir. Çıkışta kalan parayı bir kez bankaya taşı. Batışta sefer kazancını kaybet.
3. On iki türü listele. Normal işlem, sıfır veya negatif miktar, stok aşımı, çift tık ve yetersiz altını dene. Başlangıç ve bitiş miktarlarını kaydet, yeniden açınca karşılaştır. İki iskele arasında tuz taşı. Bir koşuda çık, diğerinde iskelede bat.

**Bitiş testi**  
Kıyı alışverişinde stok ve gemideki para birlikte değişir. Çıkmadan güvenli depoya gelir yazılmaz. İptal, batış ve başarılı çıkışta toplamlar doğrudur.

Açık

### P33

**Liman tamiri, çapa yenileme ve iki donanımı bağla**

P13’te kaybedilen çapayı ve P20’de kısmen onarılan gövdeyi limanda yenile. İlk iki donanımın etkisini gerçek gemide göster.

1. Fiyatı ve sonucu işlem öncesinde göster. Tam onarım, çapa edinimi ve donanım takmayı ayrı işle. Normal çapa sahipliği ile hafif çapa yükseltmesini ayır. Çapasız tekneye yalnız zaman çarpanı eklemek demir atma hakkı vermesin.
2. ship/ship_modifiers.gd içindeki ayrı kaynak kimliklerini kullan. Hafif çapa geri alma süresini, güçlendirilmiş dümen ise dönüş komutuna tepki hızını etkilesin. Aynı donanımı yeniden takmak mevcut etkiyi güncellesin. Sökme varsayılan değeri geri getirsin.
3. Standart gemide ve yükseltilmiş gemide X ile toplama süresini, aynı dümen açısına ulaşma süresini ölç. Sök, yeniden tak ve kaydı yükle. Bakiyeyi ve çapa durumunu karşılaştır.

**Bitiş testi**  
Hafif çapa ve güçlendirilmiş dümenin etkileri ölçülür. Söküp takmak etkileri katlamaz. Kesilen çapa yenilenebilir.

Açık

### P34

**Yük ağırlığı ve denize kargo atmayı ekle**

Dolu ambarla kaçarken oyuncunun bir sandığı feda edip hız kazanabilmesini sağla. P32’deki ağırlıkları tek kaynaktan hesapla.

1. Her yük değişiminde toplam ağırlığı yeniden hesapla. Kapasiteye oranına göre ayarlanabilir bir hızlanma etkisi uygula. Boş ambar P02 sonucunu korusun. Ana yelken kuvveti ile kalkış desteğinin aynı cezayı iki kez almadığını kontrol et.
2. Denize atma onayında seçilen miktarı düş ve P08’in toplanabilir sandığını güvenli bir noktada oluştur. Oluşturma başarısızsa miktarı iade et. Ödünç ekipmanı sandık olarak atma.
3. Aynı rüzgârda boş, yarı dolu ve dolu kalkış sürelerini ölç. Bir sandığı atıp geri al. Hem ağırlığın hem toplam eşya miktarının beklenen değerlere döndüğünü kaydet.

**Bitiş testi**  
Aynı rüzgârda dolu ve boş kalkış farkı ölçülür. Atılan sandık ambardan düşer, suda bir kez alınabilir.

Açık

### P35

**Ada hazinesi, ilk kontrat ve sefer kazancı**

Kaptana ilk isteğe bağlı kontratı ve seferin net kazancını göster. Örnek görev, PvE’de çayı, PvPvE’de baharatı limana ulaştırmaktır. PvE ödemesini sıradan yükle sınırla.

1. Görevi kalkıştan önce kabul ettir. Gerekli miktarı, ödülü ve teslim koşulunu göster. Depodan getirilen baharatla yeni ganimeti ayır. Yük denize atılırsa ilerlemeyi yeniden değerlendir. Başarıyı P30’un kesin dönüş kaydına bağla. Hazine adasında P23 kıyı paneliyle işaretli ipucunu göster. Kaptan bir noktayı seçsin. Süre dolduğunda alan ve kapasite uygunsa tek sandık ver. P31 sınırını uygula.
2. Satış geliri ve kontrat ödülünü ayrı satırlarda tut. Harcanan mühimmatın bedelini ve fiilî onarımları göster. Tahmini mal değerini banka bakiyesine ekleme. Önceden ödenmiş masrafı yeniden kesme.
3. Başarı, batış, eksik teslim ve aynı sonucun tekrarı için dört koşu yap. Başlangıç altını, gerçek işlemler ve son bakiye eşitliğini kanıtla. Tek ödül kaydını göster. Arama yarıda kesildiğinde adada kalan sandığı ikinci kez dene. Sonucu iki kez verme.

**Bitiş testi**  
Aktif ada aramasında bot batıramaz. Kesilen arama eşya vermez. Tamamlanan arama tek ödül verir. Çıkışla ödül bankaya geçer. Batışta kazanç kaybedilir.

Açık

## 6 · P36–P42 · Tek oyunculu demo

### P36

**Sefer arayüzünü sadeleştir**

P35’e kadar eklenen oyun bilgilerini tek bir sefer arayüzünde düzenle. Kritik kararlar görünür kalsın ve kaptan yanlışlıkla test gemisine geçemesin.

1. ui/navigation_hud.gd ile seyir göstergelerini incele. Yelken kademesi, rüzgâr, dümen ve hızı koru. Gövde, yelken sağlığı, iki borda, mühimmat, ambar, süre ve çıkış bilgisini görevlerine göre grupla. Kapalı bir işlemin nedenini göster. Limanda seçilen modu, PvE haklarını ve sonraki yenilenmeyi göster. Ödünç gemiyi sahip olunanlardan ayır.
2. Geliştirme ve demo açılışlarını ayır. Demoda gemi değiştirme düğmelerini ve F1–F6 girişlerini birlikte kapat. Seferden menüye dönünce eski geminin sinyallerini çöz. Atış istekleri menüden geçmesin. Kıyı panelinde gemi görünür kalsın. Oyuncu tehdidi, dönüş düğmesi ve sefer zamanı kapanmasın.
3. İki ekran oranında yüklü, hasarlı ve çıkış bekleyen gemiyi görüntüle. F1–F6’yı dene. İkinci seferde arayüzün yalnız yeni gemiye bağlı olduğunu kaydet.

**Bitiş testi**  
Gövde, yelken, bordalar, yük, kalan süre ve çıkış durumu okunur. Test panelleri ile F1–F6 değişimi demo seferinde kapalıdır.

Açık

### P37

**Vuruş, batış ve seyir geri bildirimini tamamla**

P05 isabet olaylarını ve P07 batışını oyuncunun uzak kameradan okuyabileceği görsel işaretlere dönüştür. Gemi hızını izinden tahmin edebilsin.

1. Suya düşüşe sıçrama, gövdeye kıymık ve yelken temasına kumaş tepkisi bağla. Efekti temas noktasında başlat. Bir gülle için yalnız bir temas göster. Batış sonrasında eski duman, hedef simgesi veya gövde maskesi kalmasın.
2. water_ext/scripts/ship_wake.gd ve wake_field.gd üzerinden suya göre hızla köpük ilişkisini incele. Efekt yoğunluğunu görsel katmanda ayarla. İstenilen izi elde etmek için gövde kuvvetini değiştirme.
3. Aynı kamera ve denizle 5, 10 ve 15 knot görüntülerini karşılaştır. Üç temas türünü kaydet. Art arda batışlardan sonra kalan efekt sayısını ve kare süresini ölç.

**Bitiş testi**  
Su, ahşap ve yelken isabetleri ayırt edilir. Uzak kamerada 5, 10 ve 15 knot gemi izleri karşılaştırılır.

Açık

### P38

**Sesleri ve ses ayarlarını ekle**

Kaptan bakışını hedeften ayırmadan top, çapa ve fırtına olaylarını ayırt edebilsin. P36 arayüzünden ses düzeylerini yönetebilsin.

1. Kullanım hakkı olan efektleri ve kaynaklarını kaydet. Top çıkışı, ahşap isabet, su, zincir ve rüzgârı olaylara bağla. Geminin konumundan gelen seslerle genel uyarıları ayır. Fırtınanın görsel işaretini koru.
2. Ana ses, ortam ve efekt düzeylerini kullanıcı ayarına kaydet. Tam salvoda aynı seslerin üst üste binip uyarıyı bastırmasını sınırla. Sahne değişince döngüleri ve eski abonelikleri durdur.
3. İki uzaklıkta aynı topu ateşle, çapayı indir ve kaldır. Fırtına anında salvoyla uyarıyı birlikte dinle. Sessize alıp yeniden başlat. Ayar değerlerini ve duyulan sonuçları kaydet.

**Bitiş testi**  
Top, zincir, isabet, rüzgâr ve fırtına uyarısı farklı duyulur. Ayarlar yeniden açılışta korunur.

Açık

### P39

**İlk sefer yönlendirmesini kur**

İlk kez oynayan biri için limandan ilk başarılı çıkışa kadar kısa, atlanabilir bir rehber hazırla. Gerçek oyun olaylarıyla ilerlesin.

1. Uskuna’yı hazırlatma, W ile yelken açma, uygun bordaya dönme, ateş, yelken toplama, X ile demir, F ile yağma ve dönüş sırasını kur. Adımın tamamlanmasını gerçek oyun durumuna bağla. PvE girişinden önce günlük hakkı ve düşük ödülü açıkla.
2. Önceden yapılan hareketleri tanı. Hedef kaçarsa veya çapa kesilirse uygulanabilir bir sonraki yönlendirmeyi sun. Açık deniz çıkışını öğret. Atlayan oyuncuyu aynı seferde tekrar başlangıca gönderme. Rehberi menüden yeniden başlatabilsin.
3. Temiz profilde normal, erken atlama ve çapasız dönüş yollarını dene. Takılan adım, görünen metin ve beklenen oyun olayıyla birlikte ilk sefer kaydını sakla.

**Bitiş testi**  
Yeni kaptan yelken açar, borda çevirir, demirler ve ganimetle döner. Öğretici atlanabilir.

Açık

### P40

**Çok gemili performansı ve kapanışı incele**

PC demosunun aynı anda birden fazla gemi ve fırtına varken nasıl çalıştığını ölç. Önceki Vulkan kapanışındaki bellek hatasının tekrarlanıp tekrarlanmadığını araştır.

1. Cihaz, sürücü, Godot sürümü, çözünürlük, grafik arka ucu, gemi sayısı ve test süresini kaydet. Aynı kamerada sakin seyir, yoğun çatışma ve fırtınayı karşılaştır. Isınmadan sonra kare sürelerini, fizik maliyetini ve bellek değişimini al.
2. Normal kapanışı ve sabit kare sayılı çalıştırmayı ayrı süreçlerde yinele. Çıkış kodlarını ve günlükleri koru. Hata varsa en küçük tekrar koşulunu bul. Grafik aygıtı olmayan testin görsel kararlılığı doğrulamadığını belirt.
3. Karşılaştırma tablosunu ve yeniden üretme komutlarını teslim et. Çökme araştırmasının sonucu kaydedilebilir, çözülmemiş çökme P42 paketinin onayını engeller.

**Bitiş testi**  
Normal ve fırtınada kare süreleri kaydedilir. Vulkan kapanışı normal ve sabit kareli koşulda tekrar denenir. Çökme varsa sürüm engeli açılır.

Açık

### P41

**Baştan sona demo testi yap**

P42 paketinden önce tek oyunculu özelliklerin bir arada çalıştığını doğrula. Her denemeyi ayrı temiz profilden başlat ve aynı sürümde tut.

1. Uskuna ile çapasız kaçış, Korvet ile demirli dönüş, batış ve süre aşımı senaryoları kur. Tüccar, devriye, korsan, üç gülle ve 12 eşya için her birini hangi koşuda sınadığını işaretle. Ödünç Uskuna’yı ve sahip olunan Korvet’i ayrı profillerde dene. PvE ödül listesi dışındaki eşyaları yalnız ayrı mağaza testinde kullan. Bir kumluk, ticaret iskelesi ve hazine adasında etkileşim ile bot hasarını sınayıp boğazdan çık.
2. Her koşuda liman öncesi, deniz ve dönüş envanterini karşılaştır. Tamir, zincir ve kontrat durumlarını kontrol et. Oyunu tamamen kapatıp yeniden aç. Önceki koşudan kalan sayaç ve sandık bulunmamalı.
3. Her satır için beklenen ve gerçek sonucu, kayıt sürümünü ve kanıt yolunu yaz. Eksik senaryoyu geçti sayma. Düzeltmeden sonra ilgili yolu ve bir başarılı dönüşü yeniden çalıştır.

**Bitiş testi**  
Temiz profil ile iki gemi, üç düşman türü, üç mühimmat, 12 eşya, iki çıkış, batış ve yeniden yükleme kontrol edilir.

Açık

### P42

**PC demo adayını paketle**

P41’de sınanan PC demosunu Godot editörü kurulu olmayan temiz ortamda oynanabilecek bir aday olarak paketle. Bu aşamada mağazaya yükleme yapma.

1. Hedef işletim sistemi ve mimariyi belirt. Motor sürümüyle eşleşen dışa aktarma şablonlarını kullan. Ana açılış, çalışma zamanı varlıkları, yerel kayıt klasörü ve başlangıç profili için paket içeriğini denetle. Kaynak Blender dosyaları ve geliştirme erişimleri pakete girmesin.
2. Paketi proje ağacının dışına çıkar. Temiz kullanıcı dizininde başlat, 15 dakikalık akışı gerçek zamanda oyna, yükle dön ve kapat. Yeniden açınca aynı limanı ve kayıt sürümünü kontrol et. Botlarla PvE’nin yerel deneme profiline yazdığını doğrula.
3. Sürüm kimliği, hedef mimari, paket yolu, boyut, açılış ve kapanış sonucu ile P40–P41 engellerini raporla. Editör içinde çalışan bir denemeyle yetinme.

**Bitiş testi**  
Editörsüz temiz kurulumda 15 dakikalık sefer, limana dönüş, kapanış ve tekrar açılış geçer. Bilinen engelleyici hata varsa aday hazır sayılmaz.

Açık

## 7 · P43–P49 · Aynı denizde iki kaptan

### P43

**Ayrı sunucuda deniz örneklemesini dene**

P42’nin tek oyunculu fiziğini çevrim içi sunucuda çalıştırmanın ilk adımı olarak ekransız deniz deneyi yap. Amaç, görüntü üretmeden F3’ün yüzebilmesi ve sunucunun hareket sonucunu belirleyebilmesi.

1. ship/ship_buoyancy.gd içindeki yükseklik, akıntı ve su hızı sorgularını izle. Ana sahnenin yerel GPU okumasına ihtiyaç duymayan bir sağlayıcı seç. Gerstner veya ocean_v2/core örnekleyicisini birim, koordinat ve deniz seviyesi açısından karşılaştır.
2. Sunucu açılışında kamera, görsel köpük ve grafik aygıtına bağlı işlerden ayrıl. Aynı fizik saati ve rüzgârla boşta yüzme, yelken açma ve çapa denemesi yap. Demo denizini değiştirme.
3. P01’in üç kalkışını sunucuda tekrarla. Yükseklik, eğim, ileri ve yanal hızları istemci referansıyla karşılaştır. Farkları ve seçilen sağlayıcının gerekçesini kaydet.

**Bitiş testi**  
Grafik arayüzü olmadan F3 yüzebilir. P01 ile aynı koşullarda ileri ve yan hız farkları kaydedilir.

Açık

### P44

**Ortak sefer saati, rüzgâr ve hava olaylarını bağla**

P43 sunucusuna ortak sefer zamanını ve hava durumunu taşı. İkinci kaptan geç bağlandığında P26 olaylarını baştan yaşamadan doğru denize katılsın.

1. Sunucu sefer kimliğini, fizik adımını, başlangıç zamanını, hava geçişinin başlangıç ve hedef durumunu, rüzgârı ve rastgelelik başlangıcını yayınlasın. İlk istemci ve geç katılan için aynı anlık durum biçimini kullan.
2. İstemci kalan süreyi son sunucu örneğinden göstersin. Saat düzeltmesi yapılırken geçmiş uyarıyı tekrar çalma. Aynı dünya noktasındaki rüzgârı karşılaştır. Farklı konumlardaki bölgesel değişimi eşitleme hatası sanma.
3. Birinci istemciyi başta, ikincisini fırtına geçişinde bağla. İkisinde ve sunucuda aynı adımda kalan süreyi, yönü, hava evresini ve liman durumunu kaydet.

**Bitiş testi**  
Geç bağlanan ikinci istemci aynı fırtına evresini, rüzgâr yönünü ve kalan süreyi görür.

Açık

### P45

**İki oyuncunun kimliklerini ve gemilerini eşleştir**

İki farklı istemcinin aynı seferde kendi gemisine sahip olmasını sağla. P03’te ayrılan komut ve gemi kimliklerini P44 oturumuna bağla.

1. Sunucu her bağlantıyı kaptan kimliğiyle, kaptanı da tek canlı gövdeyle eşlesin. Başlangıç noktalarını güvenli su üzerinde ayır. Gemi yaratma olayını geç katılana da ilet. Aynı olay yinelenirse ikinci gövde üretme.
2. Her istemcide yerel kaptanın kamerası ve HUD’ı etkin olsun. Uzak gemi klavye dinlemesin. Sunucu, komutun hedefiyle bağlantı sahibinin eşleştiğini denetlesin. Yeniden girişte kalıcı sahipliği bağlantı numarasıyla karıştırma.
3. İki ayrı süreç aç. Aynı anda farklı emirler ver ve bir komutu yanlış gemiyle sınayan yerel test çalıştır. Kaptan, bağlantı, gemi, başlangıç konumu ve etkin kamerayı eşleştir.

**Bitiş testi**  
İki istemci farklı doğma noktalarına yerleşir. Her biri yalnız kendi gemisine emir verir.

Açık

### P46

**Dümen, çapa ve yelken komutlarını sunucuda uygula**

P45’teki iki kaptanın seyir komutlarını sunucuda uygula. İstemcilerde gösterilen dümen, yelken, zincir ve konum aynı kabul edilmiş hareketten türesin.

1. Yelken kademe değişimi ve X gibi tek basımları sıra numarasıyla ayır. Dümen basılı kalma durumunu ayrı taşı. Sunucu her fizik adımında geçerli gemi, yelken geçişi, çapa durumu ve kesilmiş zincir kurallarını uygulasın.
2. Geminin dönüşünü ve hızını istemcinin bildirdiği konuma göre doğrudan değiştirme. Son işlenen komutu ve güncel durumu geri gönder. Tekrarlanan komut ikinci kademe açmasın. Bağlantı kesilince dümen sonsuza kadar basılı kalmasın.
3. İki yönde dönüş, yarım yelken geçişi, demirliyken W, toplama ve zincir kesme senaryolarını çalıştır. İki ekrandaki değerlerle sunucu olay sırasını karşılaştır.

**Bitiş testi**  
İki istemci de diğer geminin dönüşünü ve yelken durumunu görür. Çapa kilidi iki tarafta aynı çalışır.

Açık

### P47

**Hareketi gecikme altında yumuşat**

P46’da doğrulanan gemi hareketini gecikmeli bağlantıda okunur hale getir. Görsel yumuşatma fizik sonucunu ve topun çıktığı gerçek noktayı değiştirmesin.

1. Sunucunun zaman damgalı konum ve yön örneklerini kısa bir sırada tut. Uzak gemileri iki örnek arasında göster. Yerel düzeltmelerde küçük sapmaları kademeli kapat. Yeniden doğma ve büyük kopuşlarda eski örnekleri temizle.
2. Geç ve sırasız gelen paketleri ayır. Son onaylanan komutun gerisine dönme. Kameranın ikinci kez yumuşatma yaparak dümeni geciktirip geciktirmediğini incele. Desteklenen gecikme koşullarını denemeden önce yaz.
3. Aynı dönüş ve ani duruşu normal ve gecikmeli bağlantıda tekrarla. Konum ve açı farklarının zamanla kapanmasını, en büyük sapmayı ve görünür sıçramaları önce ve sonra karşılaştır.

**Bitiş testi**  
Gecikmeli bağlantıda aynı manevra denenir. Konum farkı ölçülür. Düzeltilen rota sunucu sonucuna yaklaşır.

Açık

### P48

**Atış ve isabet sonucunu sunucuya taşı**

P04–P07 atışlarını P46’nın yetkili sunucusunda çöz. İki kaptan gülleleri farklı karelerde görse bile hasar, stok ve dolum sonucu aynı olsun.

1. İstek gemi, borda, yön, mühimmat türü ve tekil komut numarası taşısın. Sunucu sahiplik, canlılık, namlu yönü, açı, yük ve hazır durumunu kontrol etsin. Gülleyi kendi fizik konumundan üretsin.
2. Kabul edilen salvo, temas ve hasar olaylarını ortak kimliklerle gönder. İstemci yalnız ses ve görsel tepkiyi oynatsın. Eski veya tekrarlanan komut tekrar cephane düşürmesin. Boş borda isteğinin reddini oyuncuya göster. Sunucu kıyıdayken oyuncu atışını ölümcül olarak uygulayabilsin. Bot saldırısından kalan koruma oyuncu vuruşunu engellemesin.
3. İki yönde atış, suya düşüş, seri tıklama ve gecikmeli aynı isteği dene. Gülle kimliği, hedef, mühimmat farkı ve kalan gövdeyi üç süreçte karşılaştır.

**Bitiş testi**  
Aynı salvo iki ekranda aynı hedefe değer. Mühimmat ve dolum süresi tek kez değişir.

Açık

### P49

**İlk iki oyunculu düelloyu bitir**

P43–P48 bileşenleriyle iki ayrı kaptanın oynadığı ilk tam düelloyu kur. Sonuç ekranına kadar eşleşen olayları ölç. Paylaşılan yağma işlemi P51’de eklenecek.

1. İki temiz istemciyi aynı sunucuya bağla. Önce bir kaptan manevrayla borda açısı kazansın, diğeri karşılık versin. Batışın gerçekleştiği adımı ve P08 enkazını her iki tarafa gönder.
2. İkinci karşılaşmada başlangıç yönlerini ve saldıran tarafı değiştir. Son darbeyle eşzamanlı başka isabet gönder. Batmış geminin atış, kamera ve hedef seçiminden çıktığını ve yinelenen enkaz olmadığını doğrula.
3. Her düello için kazanan, batan gövde, son salvo, batış adımı, enkaz kimliği ve istemci görüntülerini eşleştir. Çelişen sonuç varsa ilgili olayı yeniden üret.

**Bitiş testi**  
İki ayrı istemcide roller değiştirilerek birer düello yapılır. Her seferde aynı gemi batar ve aynı enkaz görünür.

Açık

## 8 · P50–P56 · Paylaşılan ganimet ve güvenli dönüş

### P50

**Yapay zekâ kararlarını sunucuda çalıştır**

P49’daki iki oyunculu denize tüccar, devriye ve korsanı getir. P15–P21 davranışları aynı hedef için her bilgisayarda farklı kararlar üretmesin.

1. Sunucu her NPC’nin rotasını, tehdit listesini, mevcut davranışını ve bir sonraki komutunu belirlesin. Hareketi P46, top atışını P48 üzerinden uygula. İstemciler uzak NPC için ikinci bir karar döngüsü başlatmasın. PvE oturumunda diğer tüm kaptanları botlardan oluştur. PvPvE’de insanların yanına NPC ekle.
2. İki kaptan benzer uzaklıktaysa aynı karar adımında tutarlı hedef seç. Bir oyuncu ayrılınca geçersiz hedefi temizle. Geç bağlanan istemciye var olan NPC’lerin kimlik ve durumlarını ilet. Botun doğrudan atışı, çarpması ve yangını kıyıdaki kaptanı batırmasın. Gemiyi kaldırma, oyuncu hedefleyebilsin.
3. İki kaptan aynı tüccarı farklı yönlerden sıkıştırsın. Devriye müdahalesini ve tüccarın batışını izle. Sunucunun rota, hedef, salvo ve enkaz kayıtlarını iki istemciyle karşılaştır.

**Bitiş testi**  
İki oyuncu aynı tüccarı kovalar. Kaçış rotası, devriye hedefi ve batış iki ekranda tutarlıdır.

Açık

### P51

**Ortak enkaz ve eşzamanlı toplamayı çöz**

P09’un demirli yağmasını paylaşılan enkazda çalıştır. Aynı sandığı iki kaptan istediğinde ağ gecikmesi ne olursa olsun eşyanın tek sahibi kalsın.

1. Her istek sefer, kaptan, enkaz ve sandık kimliği taşısın. Sunucu mesafeyi, HOLDING durumunu, kapasiteyi ve aktarımın tamamlandığını yeniden denetlesin. Geçerli ilk aktarımda sandığı enkazdan çıkarma ve ambara eklemeyi birlikte kesinleştir.
2. İkinci isteğe güncel liste ve anlaşılır bir sonuç dön. İşlem ortasında uzaklaşma, batış veya çapa kesilmesi halinde yarım kalan yükü gemiye verme. Boş enkazı herkesten kaldır.
3. Tek sandıklı enkazda iki isteği aynı adımda gönder. Sonra bir gemi doluyken ve bağlantı kesilirken tekrarla. Başlangıç toplamıyla iki ambar ve kalan enkaz toplamını karşılaştır.

**Bitiş testi**  
Aynı sandık için iki istekten biri kazanır. Diğer ambar değişmez ve boş enkaz iki ekrandan da kalkar.

Açık

### P52

**Oyuncu başına çıkış sayacı oluştur**

Bir kaptanın kaçışı diğer kaptanların seferini bitirmesin. P11 ve P12 çıkış sürelerini oyuncu başına sunucuda izle.

1. Sayaçları sefer, kaptan ve çıkış noktasıyla ilişkilendir. Fener Limanı’nda 30 saniye demir, açık denizde 20 saniye uygun seyir kuralını uygula. Ortak fener sinyalini bölgedeki geçerli gemilerden hesapla.
2. Bir kaptan çapayı keserse yalnız onun liman ilerlemesini temizle. Diğerinin sayacı ve fener uyarısı sürsün. Başarılı çıkışta yalnız ilgili gemiyi denizden al. P28 son saniye önceliğini koru. Çıkış sayacı kıyı koruması açmasın. Ticaret veya ada aramasındayken çıkış gelmesin.
3. İki kaptanı aynı anda koyda başlat. Biri zinciri kesip açık denize gitsin, diğeri limandan çıksın. Ayrı sayaçları, iki sonuç zamanını ve ilk çıkıştan sonra diğer geminin oynanabildiğini kaydet.

**Bitiş testi**  
Bir kaptan limana dönünce diğeri denizde kalır. Demir alma ve zincir kesme yalnız ilgili sayacı iptal eder.

Açık

### P53

**Çevrim içi liman kaydını sunucuya bağla**

P29–P30 kalıcılığını çevrim içi kaptanların sunucu kayıtlarına taşı. İstemci yerel demosundaki parayı veya yükü otomatik olarak çevrim içi hesaba aktarmasın.

1. Kalıcı kaptan kimliğiyle depo, bakiye, gemi ve seferde ayrılmış ekipmanı eşleştir. P52’nin kesin sonucunu sefer ve kaptan çiftiyle işle. Sonucu kaydetme ile ödül veya kayıp işlemini tek kalıcı değişiklik olarak tasarla. Sunucu saatiyle hesap başına PvE haklarını tut. Mod ve ödül listesini sunucu belirlesin. Sıradan yük satışını aynı çevrim içi profildeki gemi alımına aç.
2. Tekrarlanan olayda önceki sonucu döndür. Yeniden başlatma sırasında tamamlanmış işlemi tekrar ödeme. Kayıt yazımı başarısızsa oyuncuya bekleyen işlem durumunu göster, güvenli depoyu sıfırlama.
3. Farklı bakiyeli iki test hesabı aç. Birine başarı, diğerine kayıp uygula. Aynı sonuçları tekrar gönderip sunucuyu yeniden başlat. İki hesabın önceki ve sonraki değerlerini ayrı kaydet. İki cihazdan son hakkı kullanmayı dene. Yalnız bir yeni sefer başlasın.

**Bitiş testi**  
İki kaptanın depoları ayrıdır. Aynı sefer sonucu yeniden işlense de bakiye ve eşya bir kez değişir.

Açık

### P54

**Bağlantı kopması ve geri katılmayı uygula**

Kısa bağlantı kesintisinde kaptan mevcut seferine dönebilsin. Oyundan ayrılmak, gemiyi saldırılardan korumasın veya ikinci bir gemi yaratmasın.

1. Sunucuda yeniden katılma süresini tanımla ve kullanıcıya göster. Kopan gemiyi denizde tut, basılı girişleri bırak ve yarım yağmayı durdur. Çevrim dışıyken hasar, fırtına ve sefer saati işlemeye devam etsin. Kıyı işlemini ve bot korumasını da sonlandır. Onaylanmamış ticareti iptal et.
2. Kaptan geri geldiğinde P53 kimliğine bağlı mevcut gemiyi ve ambarı gönder. Batmış veya çıkmışsa kesin sonucu göster. Süre aşımının kayıp kuralını açıkla. Eski bağlantının komutları yeni gemiye gitmesin. PvE’ye dönüşte ikinci hak yazma.
3. Seyirde, yağmada ve ölümcül isabet öncesinde bağlantıyı kes. Bir kez zamanında bir kez geç dön. Kaptan başına oluşan gövde, envanter ve kesin sonuç sayılarını raporla.

**Bitiş testi**  
Kısa kesintide gemi denizde kalır. Dönen kaptan aynı gemiyi veya kesinleşen batış ekranını görür.

Açık

### P55

**Lobi, hazır olma ve sefer sonunu bağla**

İki kalıcı mod için liman seçimini, ayrı oturumları ve geri dönüşü bağla. PvE’de tek kaptan ve botlar, PvPvE’de başka insan kaptanlar ve botlar yer alır.

1. Bağlı kaptan, seçilen gemi, yük doğrulaması ve hazır bilgisini listele. Oyuncu yükünü değiştirirse hazır bilgisini yenile. Yeterli geçerli katılımcı olduğunda ortak sefer kimliğini ve P44 saatini oluştur. PvE’de başka insan eşleştirme ve hazır oyuncu bekleme. PvPvE’ye ödünç ekipman kabul etme.
2. Çıkan oyuncu sonuç ekranına dönebilsin. Denizde kalanlara ait sahneyi silme. Son kaptan sonuçlandığında veya süre bittiğinde kayıtları tamamla. Yeni seferde sayaçlar, NPC hedefleri, enkazlar ve ağ olaylarını sıfırla.
3. İki kişi hazır olsun, biri yükünü değiştirsin, tekrar başlayıp erken çıksın. İki seferi arka arkaya tamamla. Kimliklerin yenilendiğini ve eski oyuncu emirlerinin taşınmadığını göster.

**Bitiş testi**  
İki kaptan aynı seferi başlatır. Biri erken çıkabilir. Her ikisi ikinci sefere eski olaylar taşınmadan girer.

Açık

### P56

**İki oyunculu tam seferi doğrula**

P50–P55’i tek senaryoda doğrula. İki ayrı kaptan aynı ganimet için mücadele etsin. Kazanım ve kayıp sunucu kapandıktan sonra da doğru kalsın.

1. İki test hesabının başlangıç kayıtlarını al. Lobiden çık, tüccarı birlikte batır ve aynı sandığa talep gönder. Sandığı kazanan gemi kaçarken diğer gemiyi çatışmada batır. Kalan yükün enkaza geçtiğini gözle.
2. Kaptanları tekrar bağla. Bir sonucu yeniden ilet ve sunucuyu normal biçimde yeniden başlat. Her oyuncuda tek sahiplik, tek işlem ve güvenli depodaki korunmuş değerleri kontrol et. Sonra rolleri değiştir.
3. Lobi, sefer ve yeniden giriş için eşya hareket çizelgesi çıkar. Her satırda kaptan, gemi, sandık, bakiye ve sonuç kimliğini göster. Açıklanamayan kayıp veya çoğalma kalmamalı. Ayrıca sadece botlu PvE kazancıyla gemi satın al ve PvPvE’ye taşı. PvE hakkının PvPvE oynarken sabit kaldığını denetle. İki gerçek istemciyle iskele ve ada için ayrı dene. Önce bot hasarıyla ayakta kalan gemiyi ikinci oyuncu batırsın. Tek enkaz ve tek kayıp beklenir.

**Bitiş testi**  
Bir kaptan yükle döner, diğeri batar. Sunucu yeniden açılınca her iki sonuç ve depo içerikleri korunur.

Açık

## 9 · P57–P63 · 6–8 kişilik PvPvE testi

### P57

**Farklı kaptan sayıları için başlangıç noktalarını ayarla**

P55 lobisi iki, altı ve sekiz kaptanla açıldığında güvenli ve dengeli başlangıç yerleri seç. Oyuncu ilk komutunu vermeden rakibin ateş yayında kalmasın.

1. P22 haritasında aday doğma noktaları belirle. Her noktanın derinliğini, kıyı payını, gövde büyüklüğünü, pruva yönünü ve ilk dönüş alanını kontrol et. Seçilen konumları aynı fizik adımında diğer kaptanlara kapat. Dış kıyı sınırının dışını ve sabit ada gövdelerini adaylardan çıkar.
2. Rakiplerin başlangıç menzili ve borda açılarını birlikte değerlendir. Yeterli uygun alan yoksa üst üste gemi yerleştirmek yerine yeni dağılım dene. P54 geri katılımında yeni nokta atama.
3. Her kaptan sayısını farklı yerleşimlerde başlat. En yakın rakip uzaklığı, açık çıkışa rota süresi ve ilk temas sürelerini raporla. Çakışan gövde ve kaçınılmaz ilk salvo olmadığını göster.

**Bitiş testi**  
2, 6 ve 8 başlangıçta gövdeler çakışmaz. Kimse doğrudan düşman bordasında veya karada başlamaz.

Açık

### P58

**Uzak gemilerin güncelleme sıklığını ayarla**

Altı ve sekiz gemili denizde ağ trafiğini azaltırken P49’daki yakın düellonun isabet tutarlılığını koru. Değişiklik yalnız gönderim sıklığını etkilesin.

1. Önce sabit sıklıkta gönderilen veri miktarını ölç. Gemi mesafesi, yaklaşma hızı ve etkileşim menzilinden güncelleme aralığı seç. Yakınlaşan hedefi ateş menziline girmeden önce sık örneklemeye geçir.
2. Sınırda sıklık değişiminin sürekli gidip gelmesini önle. Batış, ganimet sahipliği, çıkış ve hasar gibi kesin olayları mesafe yüzünden kaybetme. Sunucu fiziğinin adımını azaltma.
3. Aynı düelloyu uzaklaşma ve yeniden yaklaşmayla iki kez tekrarla. Önce ve sonra istemci başına saniyelik veri miktarı, konum farkı ve görünen sıçramaları yaz. İsabet sayısını karşılaştır.

**Bitiş testi**  
Yakın düelloda önceki isabet sonucu korunur. Uzak gemiler yaklaşırken aniden belirmez. Ağ trafiği karşılaştırılır.

Açık

### P59

**Çok gemili dalga, iz ve gövde görünümünü sınırla**

Sekiz kaptan ve ek bilgisayar gemileri aynı görüntüye girdiğinde yakındaki gövdelerin içi kuru kalsın. Deniz izleri performansı gereksiz yere tüketmesin.

1. Ana sahnenin water_ext içindeki maske ve iz kullanımını ölç. Ayrı önizlemenin sınırlarını ana denize varsayılan olarak uygulama. Yakındaki gövdeleri, oyuncu gemisini ve görüş alanındaki önemli hedefleri öncele.
2. Uzakta köpük ayrıntısını kademeli azalt. Maske sırası değiştiğinde tek karelik su sızıntısı ve yanlış gemide iz oluşmasını izle. Görsel maliyet için yüzdürme kuvvetlerini veya çarpışmaları kapatma.
3. Sekiz gemi ile NPC’leri aynı koyda ve açık denizde topla. Kamerayı değiştir, bir gemiyi batır ve fırtına başlat. Maske sayısı, kare süresi, kalıcı izler ve yakın gövde görüntülerini kaydet.

**Bitiş testi**  
Sekiz kaptan ve ek NPC'lerle yakın gemilerin içinde su görünmez. Köpük, maske ve kare sürelerinin maliyeti ölçülür.

Açık

### P60

**Altı kaptanla yük testi yap**

P57–P59 sonrasında altı gerçek istemci süreciyle sunucunun seferi tutarlı biçimde bitirebildiğini ölç. Otomatik kontrol kullanılırsa bunu oyuncu testi olarak raporlama.

1. Altı ayrı test profili, bir sunucu ve ortak sefer kimliği oluştur. İstemcilerin hangi cihazlarda çalıştığını yaz. Her birine başlangıç, rota, çatışma ve çıkış hedefi ver. Aynı anda en az iki gemiyi tek enkaza gönder.
2. Bir istemciyi yeniden bağla. Bir gemiyi batır, diğerlerini liman ve açık deniz çıkışlarına böl. P53 ile her profilin ambarını, güvenli deposunu ve kesin sonucunu karşılaştır.
3. Sunucu fizik süresi, istemci gecikmesi, kopma, gönderilen veri ve altı sonucun eşleşmesini tabloya geçir. Tek makinede oluşan istemci yükünü sunucu kapasitesinden ayır.

**Bitiş testi**  
Altı istemcinin olduğu bir seferde atışlar, ortak enkaz, batış ve çıkış sonuçları kayıtlarla eşleşir.

Açık

### P61

**Sekiz kaptanla fırtına testi yap**

P60 deneyini sekiz istemci ve fırtına baskısıyla yinele. Yayında altı mı sekiz mi kaptanın desteklenebileceğine ölçümle karar ver.

1. Aynı sunucu, harita düzeni ve ölçüm aralığını kullan. Önce normal denizde çalıştır. Sonra fırtınada yakın salvolar, ortak enkaz ve kapanan limana aynı anda yaklaşma senaryosunu uygula.
2. Ölçüm öncesi sunucu fizik adımı bütçesini ve hedef istemci kare süresini yaz. Ortalama yanında yavaş kareleri, gecikme dağılımını, bağlantı kayıplarını ve farklılaşan sonuçları incele. Donanım sınırını ayrıca belirt.
3. Altı ve sekiz istemcili sonuçları yan yana getir. Desteklenen kapasiteyi, darboğazı ve yeniden test koşulunu kaydet. Sekiz istemciyi çalıştıramadıysan sekiz kişilik desteği doğrulanmış sayma.

**Bitiş testi**  
Sekiz istemciyle fırtınada sunucu fizik süresi, gecikme, kare süreleri ve kopmalar raporlanır. Desteklenecek kapasite ölçüme göre seçilir.

Açık

### P62

**15, 20 ve 25 dakikalık seferleri karşılaştır**

Farklı sefer uzunluklarında çatışmaya ve dönüşe yeterli vakit kaldığını ölç. P26’nın 15 dakikalık demosunu karşılaştırmanın temel örneği olarak koru.

1. 15, 20 ve 25 dakika için ayrı zaman çizelgeleri tanımla. Uyarı, havanın sertleşmesi, liman kapanışı ve sefer bitişi sıralı olsun. Her düzende açık deniz koridorunun 20 saniyelik seyir şartını hesaba kat.
2. Aynı filo, yük, harita ve başlangıç rüzgârıyla üç süreyi dene. Normal dönüş ve zinciri kesmiş yüklü gemi senaryolarını ayır. Mesafeyi kuş uçuşuyla sınırlama, manevra ve ters rüzgârı ekle.
3. İlk temas, ikinci karşılaşma tercihi, dönüşe kalan süre, başarısız kaçış nedeni ve çıkış oranını örnek sayısıyla yaz. Tercih edilen süreyi gerekçelendir.

**Bitiş testi**  
Kapanış uyarısı, limana mesafe, ilk temas ve kaçış oranları ölçülür. Çapasız kaçış her süre için denenir.

Açık

### P63

**Kapalı PvPvE oyun testi düzenle**

En az altı gerçek kaptanla kapalı bir PvPvE seferi oyna. P60’ın yük testinden farklı olarak oyuncuların ne anladığını ve neden risk aldığını öğren.

1. P61’de desteklenen kapasitede aynı sürümü kullanan hazır katılımcılarla başla. P62’de seçilen süreyi ve başlangıç durumunu kaydet. Her katılımcının gemisini, karşılaşmalarını, ilk yağmasını ve çıkış kararını anonim kodla izle.
2. Sefer sırasında yönlendirmeyi minimumda tut. Sonunda en kritik kararını, çapa kesmenin bedelini ve neden kaybettiğini her kaptanın kendi ifadesiyle al. Teknik arıza ile anlaşılmayan kuralı ayrı sınıflandır. İskeledeki tehlike uyarısını fark edip etmediklerini ve adadan ne zaman gemiye döndüklerini sor.
3. Altı kişilik tamamlanmış seferden olay akışı, geri bildirim ve öncelikli düzeltme listesi çıkar. Katılımcı yoksa gerçek test açık kalır. Bot koşularını ayrı kaydet.

**Bitiş testi**  
Gerçek kaptanlarla en az bir altı kişilik sefer tamamlanır. Oyuncuların neden savaştığı, kaçtığı veya kaybettiği kaydedilir. Bot testi ayrı raporlanır.

Açık

## 10 · P64–P70 · Beş gemi ve mürettebat

### P64

**Brik'i tersaneye ve savaşa ekle**

Mevcut F2 Brik gövdesini tersane ve sefer seçimlerine bağla. Hedef rol hafif rüzgârda çevik avcılık ve ticaret gemilerine refakat.

1. ship/tiers/Tier2Brig.tscn içindeki model, su hattı, dümen ve yelken kademelerini kontrol et. Sahiplik, maliyet ve ambar değerlerini gemi profiline bağla. Geliştirme kısayoluyla seçmeden limandan doğrudan başlat.
2. Toplam 12 topu iki bordada altışar çalıştır. Namlu yönünü, gövdeyi terk ederken kendi gemisine çarpmadığını ve dolum sayaçlarını denetle. P48 sunucu atışlarının aynı namlu listesini kullandığını doğrula.
3. F1, F2, F3 ile aynı yük oranında hafif rüzgâr kalkışı ve dar dönüş dene. Brik’in seyir sonuçlarını, iki borda salvosunu ve dönüşte kaydedilen donanımı göster.

**Bitiş testi**  
12 top, iki borda, hafif rüzgâr performansı ve dar dönüş F1 ile F3'e karşı denenir.

Açık

### P65

**Firkateyn'i takip rolünde dene**

F4 Firkateyn’i uzun takip ve ağır ateş için kullanılabilir yap. Kestirme dönüşlerdeki maliyetini açık deniz gücüyle karşılaştır.

1. ship/tiers/Tier4Frigate.tscn üzerinden 32 topun iki kat ve iki tarafa dağılımını kontrol et. Üst ve alt güverte namlularını gerçek konumlarıyla eşleştir. Aynı tarafın katları ortak salvo emri alsın. Tersanede maliyeti ve yükü göster.
2. Yatışta alt güverte güllelerinin suya veya kendi gemisine değip değmediğini izle. Kıyı ve sığlık paylarını P23’e göre sına. Hız kazanmak için doğrudan konum veya hız düzeltmesi kullanma.
3. F3’ün peşinden aynı mesafede başla. Açık takipte mesafe farkı, dar geçitte dönüş alanı ve iki katın isabetlerini karşılaştır. F4 ile çevrim içi çıkış ve kayıt dene.

**Bitiş testi**  
32 top ve iki katın ateş yönleri doğru çalışır. Uzun takip ve dar geçit sonuçları kaydedilir.

Açık

### P66

**Hat Gemisi'ni ağır sınıf olarak aç**

F5 Hat Gemisi’ni yüksek ateş gücü ve yüksek işletme masrafı olan ağır sınıf olarak ekle. 48 ve 56 top düzenlerinin görsel ve oynanabilir karşılığını doğrula.

1. ship/tiers/Tier5ShipOfTheLine.tscn ve kaynak modeli incele. İki alt katın toplam 40 topuna üst katta 8 veya 16 topun nasıl eklendiğini eşleştir. Eksik yuvaları raporla. Desteklenmeyen düzeni çalışıyor gibi gösterme.
2. Düzeni gemi profilinden seç. Aktif yuvalar, maliyet, mühimmat tüketimi ve tersane açıklaması aynı sayıyı kullansın. P68 gelene kadar deneme profilinde iki varyantı ayrı aç. Sunucu atış sayısını doğrulasın.
3. İki tam salvoyu ve dolumları kaydet. Tam yelkenden toplama sonrası süzülme, dar dönüş, sığlık uyarısı, onarım bedeli ve kare maliyetini F4 ile karşılaştır.

**Bitiş testi**  
48 ve 56 toplu düzenlerin modele uygunluğu incelenir. Tam salvo, uzun süzülme ve bakım bedeli oynanışta görülür.

Açık

### P67

**Beş sınıfı aynı denizde karşılaştır**

Beş geminin ayrı karakterlerini aynı yöntemle ölç. P01’in ilk kademe testiyle buradaki tam yelken deneyinin farklı rüzgâr koşullarını koru.

1. 20 knot sabit rüzgâr, aynı deniz, sıfır akıntı ve aynı doluluk oranı seç. Her gemiyi tam yelkende birkaç rüzgâr açısında çalıştır. En verimli açıyı ve kararlı ileri hızı belirle. F1–F5 hedefleri sırayla 16, 15, 14,5, 15,5 ve 13,5 knot.
2. Aynı dümen emriyle dönüş çapını, yelkenler toplanınca süzülme mesafesini, yan dalgada yatışı ve toparlanmayı ölç. F6 Pinnace yalnız karşılaştırma için kullanılabilir. Hızları zorla hedef değere sabitleme.
3. Gemi başına gerçek hız, açı, sapma ve manevra ölçülerini tek tabloda ver. Fizik ayarı gerekiyorsa değişikliğin diğer sınıfları etkileyip etkilemediğini tekrar sına.

**Bitiş testi**  
20 knot referans rüzgârında hız, dönüş, süzülme, yan yatış ve toparlanma tablosu çıkar. Hedefler gerçek ölçümlerden ayrılır.

Açık

### P68

**Beş sınıfa beşer tersane basamağı bağla**

Her sınıfa beş tersane basamağı ver. Açılmış sınıf ve tarifler kalıcı olsun, batırılan donanımlı gövde ise kaybedilsin.

1. Uskuna 1–5, Brik 6–10, Korvet 11–15, Firkateyn 16–20 ve Hat Gemisi 21–25 aralıklarını veri olarak tanımla. Her basamağa gereken ganimet, tarif, bedel ve açılan seçeneği bağla. Demo profillerinin F1 ve F3 erişimini gözet. Ödünç gemi ücretsiz tarif veya kalıcı seviye açmasın.
2. Sınıf geçişinde önceki gemileri seçilebilir tut. P66’daki standart ve son kademe düzenini envanterle eşleştir. Eksik malzemede kısmi ödeme alma. Kayıt geçişinde eski sahipliği yok sayma.
3. Tüm 25 basamağın koşullarını kontrol et. Her sınıf sınırında yetersiz ve yeterli malzemeyi dene. Son basamağa ulaştıktan sonra bat, tekrar bağlan ve Uskuna’yla sefere çık.

**Bitiş testi**  
1–25 arası tarif ve donanım erişimi sınanır. Batıştan sonra açılan basamaklar korunur. Uskuna seçilebilir kalır.

Açık

### P69

**Mürettebatı yükleme, onarım ve yağmaya dağıt**

Gemiye sınırlı mürettebat ekle. Kaptan top doldurma, onarım ve yağma arasında personel aktararak hangi işin önce biteceğine karar verebilsin.

1. Her gemide toplam, görevdeki ve boş personeli tut. P06, P09 ve P20 sürelerini ayrılan kişi sayısıyla ilişkilendir. Atama değiştiğinde tamamlanan işi koruyup kalan iş hızını yeniden hesapla. Aynı kişiyi iki görevde sayma.
2. İş bitince veya zincir kesilince boşa çıkanları geri ver. Sıfır çalışanla duracak işlemleri açıkça göster. Mürettebat eksikliği çıkışa seyretmeyi tamamen kilitlemesin. Çevrim içi dağıtımı sunucu doğrulasın.
3. Eşit dağılım, doluma öncelik ve yarım yağmada görev değiştirme denemeleri yap. Kişi toplamlarını ve üç görevin süre farklarını aynı tabloda göster.

**Bitiş testi**  
Aynı kişi iki işte sayılmaz. Bir göreve öncelik verildiğinde diğerinin süresindeki fark görülür.

Açık

### P70

**Şarapneli ve mürettebat ikmalini aç**

P69 mürettebatına etki eden dördüncü mühimmatı ve liman ikmalini tamamla. Şarapnelin rolü düşman gemisinin görev verimini azaltmaktır.

1. Cephanelik ve savaş seçimlerine şarapnel ekle. Dördüncü tuşun eski yelken girişleriyle çakışmadığını kontrol et. P48 sunucusu menzili, cephaneyi ve isabeti doğrulasın. Bu vuruşu zincir veya yangın etkisiyle karıştırma.
2. Aktif çalışanlar azalınca P69 dağılımını geçerli sayıya indir. Bitmiş işi geri alma. Yetersiz personelle kalan kaptana açık denizden kaçış şansı bırak. Limanda eksik sayıyı ve ikmal bedelini onay öncesinde göster.
3. Atış öncesi ve sonrası aynı borda dolumunu ölç. Az personelle kaç, ikmal yap ve yeniden bağlan. Bakiye, personel sayısı ve düzelmiş süreyi kontrol et.

**Bitiş testi**  
Dördüncü mühimmat mürettebat verimini azaltır. Limanda ikmal uygulanır. Eksik mürettebatla kaçış hâlâ mümkündür.

Açık

## 11 · P71–P77 · Ticaret, ada hazineleri ve özel görevler

### P71

**Sis geçidini oluştur**

Takımadaya yalnız sis yoğunlaştığında açılan ek çıkış koy. P12’deki garantili açık deniz seçeneği çalışmaya devam etsin.

1. P44 ortak hava değerini kullanarak açılma ve kapanma eşiklerini belirle. Tek istemcinin görüntü ayarı geçidin durumunu değiştirmesin. Başlangıcı, izlenecek şamandıraları ve çıkış çizgisini dünya üzerinde sıralı işaretle.
2. Yönlü seslere yüksek kontrastlı simgeler ekle. Her kaptanın geçtiği son işareti ayrı tut. Son noktaya kestirmeden girme, ters sıra ve sisin dağılması durumlarında oyuncuya neden çıkamadığını göster. Yükü P52 üzerinden kesinleştir.
3. İki yaklaşma yönünden, ses kapalıyken ve sis yarıda dağılırken dene. Şamandıra sırasını, sunucu hava durumunu ve gerçekleşen tek çıkışı kaydet.

**Bitiş testi**  
Yalnız uygun havada açılır. Sesli şamandıra ve görünür işaretlerle iki yönden bulunabilir.

Açık

### P72

**Kaçakçı koyunu aç**

Kaçakçı koyunda yükünün bir bölümünden vazgeçen kaptana kısa bir çıkış sun. Ödenecek bedel ve kalan ganimet kabul öncesinde anlaşılır olsun.

1. P32 fiyatlarını temel alarak yalnız uygun ticari yükten kesilecek payı tanımla. Yuvarlama kuralını belirt. Teklifte alınacak eşya ve miktarı göster. Ödünç gemi parçaları, güvenli depo ve başka kaptanın yükü hesaba katılmasın.
2. Onay sırasında yük değişmişse yeni teklif göster. Yetersiz yükte girişe izin verme. Kesintiyi P53 kesin çıkış kaydıyla aynı işlemde yap. Vazgeçme, batış veya başarısız çıkış ayrı ücret üretmesin.
3. Dört koşulu dene. Yetersiz bakiye, son anda iptal, başarılı kaçış ve aynı onayın yeniden ulaşması. Önceki teklif, kesilen adet ve depoya yazılan yükü karşılaştır.

**Bitiş testi**  
Bedel onaydan önce görünür. Yetersiz yükte işlem reddedilir. Yarım kalan çıkıştan pay kesilmez.

Açık

### P73

**Refakatli ticaret konvoyu ekle**

P50 tüccarıyla devriyesini bir konvoyda birleştir. Oyuncu yükü almak için korumayı oyalayabilsin veya çatışma riskini üstlensin. Bu yüksek ödüllü karşılaşmayı PvPvE’de etkinleştir.

1. Tüccarı rota lideri seç. Refakatçi güvenli yan mesafede, aynı seyir yönünde ilerlesin. Dönüş, sığlık ve ters rüzgârda her gemi kendi fizik ve geçiş kurallarını kullansın. Hedef konumuna doğrudan taşıma yapma.
2. Saldırıda tüccar P16 ile kaçarken refakatçi engelleme manevrasına geçsin. Lider batınca takip kararını yeniden değerlendir. Değerli kargo yalnız taşıyan geminin enkazına yazılsın. Refakatçinin batışında ikinci kez doğmasın.
3. Önce refakatçiyi, sonra ayrı bir koşuda tüccarı hedefle. Ada geçişinde ayrılıp birleşmeyi izle. Düşman kararları, iki enkazın içerikleri ve limana çıkan yükü kaydet.

**Bitiş testi**  
Tüccar ve refakatçi birlikte yol alır. Saldırıda biri kaçarken diğeri yaklaşır. Değerli yük enkaza geçer.

Açık

### P74

**Kıyı kalesi ve ödülünü kur**

Kıyı kalesini yüksek ödüllü ancak çevresinden dolaşılabilir bir karşılaşma yap. Kaptan tehlikeye girmeden önce menzili ve siperleri okuyabilsin. Bu yüksek ödüllü karşılaşmayı PvPvE’de etkinleştir.

1. Kale için sabit top yuvaları, görüş doğrultusu, dolum süresi ve etkisizleştirme koşulu tanımla. Görünen uyarıyla gerçek menzili eşleştir. Mermi hattını P23 kıyı çarpışmalarına karşı denetle. Sunucu görüşü her atışta yeniden sınasın.
2. Oyuncu ada arkasına geçtiğinde kale körlemesine içinden ateş etmesin. Son savunma etkisizleştiğinde tek ödül oluştur. Toplama ve limana dönüş için P51 ve P53’ü kullan. Kaleyi yenmek otomatik kazanç sağlamasın.
3. Menzil dışında, açıkta ve siper arkasında bekle. İki kaptanla son vuruşu paylaş. Ödül sayısını ve yükle çıkma ile ödülü aldıktan sonra batma sonuçlarını karşılaştır.

**Bitiş testi**  
Menzil önceden anlaşılır. Ada arkasından atış geçmez. Ödül ele geçirilse de ancak başarılı çıkışla korunur.

Açık

### P75

**Kraliyet filosu karşılaşmasını kur**

Kraliyet filosunu açık denizde dolaşan ve uzaktan tanınan güçlü bir hedef olarak ekle. Gemisi zayıf bir kaptanın çatışmaya girmeden rota değiştirebilmesi önemli. Bu yüksek ödüllü karşılaşmayı PvPvE’de etkinleştir.

1. P65 veya P66’dan ağır bir amiral gemisi seç. P73 refakat davranışıyla belirli bir devriye yolu kur. Ağır gövdeye uygun derinliği, dönüş alanını ve korumaların aralıklarını kontrol et. Bayrak ve dürbün simgesiyle kimliğini belli et.
2. Takibi filo rotasından sınırsız uzaklaştırma. Geri dönüşte yeniden düzen almasını sağla. Tek açık deniz çıkışını sürekli kapatacak rota seçme. Ödülü yalnız gerçek taşıyıcıya bağla ve P61 performans sınırlarını gözet.
3. Uskuna ile uzaktan dolaş, Korvet ile filoyu üzerine çek ve takibi kır. Görülme mesafesi, takip süresi, yeniden birleşme ve açık kaçış rotasını belgeleyerek bir çatışma da dene.

**Bitiş testi**  
Ağır gemi ve refakatçileri belirli rotada görünür. Yaklaşmadan tehlike okunabilir ve çatışmadan kaçınılabilir.

Açık

### P76

**Lanetli sularda nadir hazine etkinliği ekle**

Lanetli sularda her etkinlikte tek bir nadir sandık için yarış oluştur. Sandığın bulunması ile limanda kalıcı koleksiyona alınması ayrı olaylardır. Bu yüksek ödüllü karşılaşmayı PvPvE’de etkinleştir. P35’in iki modda bulunan normal ada hazinesi bu özel etkinlikten bağımsızdır.

1. Sunucu görünür tehlike sınırını, etkinlik süresini ve benzersiz sandık kimliğini oluştursun. Bölgeye yaklaşırken beklenen tehlike ve çıkış yönünü bildir. Aşırı hava ve görüş kaybı zorunlu kaçış rotasını kullanılamaz yapmasın.
2. P51 ile sahipliği aktar. Taşıyıcı batarsa kurtarılabilir sandığı aynı kimlikle enkaza bırak. Etkinlik kapanınca ikinci kopya üretme. Yalnız başarılı çıkışta P53 üzerinden keşfi ve ödülü bir kez kaydet.
3. İki kaptan aynı sandığa yönelsin. İlk taşıyıcı batsın, diğeri enkazdan alıp çıksın. Olay kimliği boyunca konumu, sahibi ve son koleksiyon kaydını karşılaştır.

**Bitiş testi**  
Tehlike uyarısı, tekil hazine ve bölgeden kaçış aynı seferde denenir. Tek sandık iki ayrı koleksiyona yazılmaz.

Açık

### P77

**Taverna, karaborsa ve koleksiyonu limana bağla**

P35 kontratlarını, P72–P76 özel ödüllerini ve P69 mürettebatını limandaki anlaşılır hizmetlerde topla. Bir oyuncu bir seferin başlangıcından koleksiyonuna kadar aynı yükün izini sürebilsin.

1. Tavernada görev şartlarını ve mürettebat ikmalini göster. Karaborsa nadir eşyanın satış bedelini önceden bildirsin. Kaptan kamarası güvenle çıkarılmış keşifleri listelesin. Bu ekranlar ayrı envanter kopyaları oluşturmasın. PvE’de yüksek ödüllü teslim ve nadir eşya kaynağı açma. Sefer içi ticaretin kasası güvenli limanın kasasından ayrıdır. Farklı iskele fiyatlarıyla kazancı dene.
2. Teslim edilen eşya aynı anda satışa gitmesin. Satılan bir hazinenin tarihsel keşfi kaybolmasın. İptal, yetersiz stok ve iki kez onayda P53’ün tek işlem kuralını koru.
3. Tavernada görev kabul et, nadir yükle geri dön, görevi teslim edip kalan yükü sat. Yeniden girişte kontrat, para, depo ve keşif tarihinin tutarlı olduğunu göster.

**Bitiş testi**  
Bir kontrat alınır, nadir yükle dönülür, satış yapılır ve keşif kaydı tekrar açılışta görünür.

Açık

## 12 · P78–P84 · Yayına hazırlık

### P78

**PvE ile toparlanmayı ve PvPvE ekonomisini dengele**

Kalıcı PvE kurtarma modu ile ana PvPvE ekonomisini birlikte ölç. Parasız ve kendi gemisi olmayan kaptan makul bir başarıyla yeniden Uskuna alabilsin. En değerli kazançlar PvPvE’de kalsın.

1. Sıfır altın, boş depo ve gemisiz üç temiz test profiliyle başla. P31’deki ödünç Uskuna ile yalnız botlara karşı oyna. Günlük ayarlanabilir sınır içinde satılabilen sıradan yükleri, temel ikmal maliyetini ve Uskuna fiyatını kaydet.
2. Başlangıç denge hedefi, günlük hakkı aşmadan başarılı sıradan seferlerle bir Uskuna ve ilk mühimmatı karşılamak. Kaybeden profili, hakkı biten profili ve gün yenilenmesini ayrıca dene. Nadir eşya veya ödünç ekipman üzerinden para üretilemesin.
3. Aynı süre başına PvE ve PvPvE net gelirini, batış ve dönüş oranlarını, sınıf kullanımını ve isabetleri örnek sayılarıyla karşılaştır. Fiyat veya düşen eşya değişirse iki modu da yeniden dene.

**Bitiş testi**  
Parasız kaptan günlük PvE hakkıyla gemi ve mühimmat alabilir. PvPvE daha yüksek kazanç ve kayıp taşır. Sonuçlar sınıf ve mod bazında ölçülür.

Açık

### P79

**Yeni oyuncu ve erişilebilirlik testi yap**

İlk kez oynayan kaptanın yardım almadan uygun modu seçmesini, kumandaları öğrenmesini ve kaçış yolunu bulmasını sına. Bir arayüz sorunu ile oyun kuralının anlaşılmamasını ayır.

1. Temiz profilde PvE günlük hakları, ödünç gemi, PvPvE kayıp riski ve bir sonraki yenilenme zamanı anlaşılır görünsün. Tuş atamalarını, ses düzeylerini, yazı ölçeğini ve yalnız renge dayanmayan uyarıları test et.
2. Katılımcıya hedef ver, hangi tuşa basacağını söyleme. Hakkı bitmiş ve çapasını kesmiş iki örnek göster. Ekran ve giriş ayarlarını değiştirince yönlendirmelerin yeni tuşları göstermesini ve yeniden açılışta korunmasını bekle. Sade kıyı ile etkileşimli adayı, ticaretle çıkışı ve botla oyuncu tehdidini ayırabildiğini gözle.
3. Kaptanın seçtiği yolu, ilk tereddüdü, yanlış anladığı bedeli ve yardımsız çıkış sonucunu kaydet. Düzeltmeden sonra aynı görevi yeni bir kullanıcıyla tekrar sına.

**Bitiş testi**  
İlk kez oynayan biri yardım almadan kaçışı bulur. Tuş, ses, yazı ölçeği ve renkten bağımsız uyarılar kontrol edilir.

Açık

### P80

**Uzun oturumu ve kayıt geçişini sına**

Uzun oturumlarda sınırlı PvE hakkı, PvPvE envanteri ve eski kayıtlar arasında tutarsızlık kalmadığını doğrula. Test profilini ve sunucu yedeğini ayır.

1. Bilinen eski kayıt sürümünden kopya oluştur. Üç seferi arka arkaya tamamla. Birinde PvE yükü sat, birinde PvPvE’de bağlantıyı kesip geri dön, diğerinde bat. Sunucuyu ve istemciyi yeniden başlat.
2. Geçişten önce ve sonra altın, eşya kimlikleri, ödünç gemi durumu, sınıf erişimi, günlük kullanım ve sonuç kimliklerini karşılaştır. Gün sınırında devam eden seferin ikinci kez hak düşürmediğini dene. Bellek ve kalıcı sahne nesnelerini izle.
3. Yükseltme ve yedekten geri dönme adımlarını ayrı test kopyalarında uygula. Kayıp, çift ödeme, sayaç sıfırlama hatası ve kalıcı takılma için her kontrolün sonucunu raporla.

**Bitiş testi**  
Art arda üç sefer, kopma, batış, sunucu yeniden başlatma ve eski kayıt yükleme sonrasında envanter farkı veya kalıcı takılma yoktur.

Açık

### P81

**Steam sayfası için içerik hazırla**

Steam sayfası için iki modun farkını ve oyunun asıl kararını gösteren bir tanıtım paketi hazırla. P61 kapasite sınırını ve P78 ekonomi sonuçlarını esas al.

1. Kısa açıklamada rüzgârla manevrayı, demirli yağmayı ve güvenli dönüşü anlat. Botlara karşı sınırlı PvE ile diğer kaptanlara karşı PvPvE’yi açıkça ayır. Yalnız aday sürümde çalışan özellikleri ve sınanmış oyuncu sayısını kullan.
2. Gerçek oyundan liman seçimi, borda savaşı, ganimet, zincir kesme ve kaçış görüntüleri al. Görsel, model, yazı tipi ve seslerin kaynağı ile kullanım hakkını kaydet. Özel hesap bilgilerini ve geliştirme panellerini kadraj dışında tut.
3. Açıklama metnini, ekran görüntülerini, oynanış videosunu ve hak listelerini dosya yollarıyla teslim et. Her özellik iddiasını ilgili test kaydıyla eşleştir. Bu partta mağazada yayımlama yapma.

**Bitiş testi**  
Kullanım hakları kontrol edilmiş görseller, gerçek oynanış videosu, kısa açıklama ve doğrulanmış özellik listesi hazırdır.

Açık

### P82

**İstemci ve sunucu sürüm adayını paketle**

P42 demosundan farklı olarak birlikte çalışan tam istemci ve sunucu paketlerini üret. İki oyun modu, kayıt geçişi ve geri dönüş yolu temiz ortamda tekrar kurulabilsin.

1. Aynı kaynak sürümünden hedef mimariye uygun iki paket al. Sürüm kimliğini, kayıt biçimini ve ağ uyumluluk numarasını belgeye yaz. Yerel kimlik bilgileri, test profilleri, Blender kaynakları ve geliştirme bağlantıları paket dışında kalsın.
2. Boş dizinde kur. Önce eşleşen sürümle iki modu dene, sonra uyumsuz istemciyle açıklayıcı uyarıyı doğrula. Önceki sürümü güncellerken test yedeği al. Eski sürüme dönüşte ona uygun kayıt yedeğini kullan.
3. Paket yollarını, sürüm çiftlerini, yeniden başlatma ve geri dönüş sonuçlarını kaydet. Kurulumun proje klasörüne veya yerel editöre ihtiyaç duymadığını göster.

**Bitiş testi**  
Temiz kurulum, önceki sürümden güncelleme ve yedekten dönüş denenir. Uyuşmayan sürümler anlaşılır uyarı verir.

Açık

### P83

**Son yayın provasını yap**

P82 paketlerini kullanarak yayın öncesi son provayı gerçek kullanıcı akışıyla yap. Bu kez editör kısayolları veya envanter ekleyen test araçları kullanma.

1. Temiz ve parasız profille sınırlı PvE’ye gir. Ödünç gemiyle sıradan ganimet çıkarıp sat ve kendi Uskuna’nı al. PvPvE’de başka kaptanla karşılaş, yük topla ve güvenli çıkışı tamamla. Bir iskele alışverişi ve ada hazinesi dene. Başka oyuncunun kıyıda gemiye zarar verebildiğini göster.
2. İkinci denemede batış, bağlantı kopması, tekrar giriş ve günü biten PvE hakkını dene. Yük, gemi, günlük kullanım ve bakiye için beklenen değerleri önce yaz. Sunucu kayıtlarıyla oyuncunun gördüğü sonucu karşılaştır.
3. Yapı numaralarını, tekrarlama sırasını ve her adımın kanıtını kaydet. Çökme, açıklanamayan kayıp, çoğaltma veya engellenen ilerleme varsa adayı beklet ve düzeltmeden sonra aynı yolu tekrar oyna.

**Bitiş testi**  
Temiz hesapla liman → savaş → yağma → çıkış → yeniden giriş oynanır. Çökme, eşya kaybı veya çoğaltma varsa yayın bekler.

Açık

### P84

**Yayın kararını ve ilk gün desteğini hazırla**

Tüm testleri ve açık riskleri tek yayın kararında topla. Çıktı, hangi sürümün hangi koşullarda yayına hazır olduğunu ve ilk gün olası soruna nasıl dönüleceğini açıklayan rapordur.

1. P78–P83 kanıtlarını sürüm kimliğiyle eşleştir. PvE hak ve ödül ayarlarını, doğrulanmış PvPvE kapasitesini, bilinen sorunları, mağaza hazırlığını ve geri yükleme denemesini listele. Eksik kanıtı açıkça belirt.
2. Kararı yayıma hazır veya bekle olarak gerekçelendir. İlk gün çökme, bağlantı, tekil ödül ve günlük hak sorunlarını hangi kayıtlardan izleyeceğini yaz. Sorun halinde sorumlu, yedek ve önceki paket yolunu belirt.
3. Raporu sürüm notları ve yeniden deneme sırasıyla teslim et. Hazırlık raporunun tamamlanması oyunun yayımlandığı anlamına gelmez. Gerçek yayın için ayrı karar gerekir.

**Bitiş testi**  
Test sonuçları, bilinen sorunlar, mağaza durumu, sürüm notları ve geri dönüş planı tek raporda yer alır. Yayın kararı ayrıca verilir.

Açık

## Günlük

| Tarih | Part | Sahne veya sürüm | Değişiklik ve ölçülen sonuç | Açık sorun veya sonraki iş |
|---|---|---|---|---|
| 31 Aralık 2026 | Plan | War Ship | 84 uygulama tarifi ve bitiş testi yazıldı. Oyun partlarına başlanmadı. | P01 · Korvet kalkışını ölç. |
| 31 Aralık 2026 | [P01](#p01) | main.tscn · F3 · 988e5b6 | [Üç kalkış ölçüldü](validation/p01/corvette_launch.csv). 10 sn’de 2,840151 kn, 15 sn’de 3,762914 kn. Tekrar testi geçti. | P02 · Hedeflere kalan farklar 2,159849 ve 2,237086 kn. |
| 31 Aralık 2026 | [P02](#p02) | main.tscn · F3 ve F1 | [Korvet eğrisi ayarlandı](validation/p02/README.md). 10 ve 15 sn’de 4,999429 ve 5,999802 kn. İkinci kademe, rüzgâr kesme ve F1 karşılaştırması geçti. | P03 · Korvet ve sabit hedefle savaş sahnesi. |
| 31 Aralık 2026 | [P03](#p03) | [CombatTest.tscn](combat/CombatTest.tscn) · F3 ve sabit Brik | [İki konumda seyir, çapa ve yeniden başlatma geçti](validation/p03/README.md). Brik’in yer değiştirmesi 0,000 m. Ana sahnede gemi seçimi çalıştı. | P04 · Borda seçimi ve nişan yayı. |
| 31 Aralık 2026 | [P04](#p04) | [CombatTest.tscn](combat/CombatTest.tscn) · F3 | [İki bordada nişan ve ateş isteği doğrulandı](validation/p04/README.md). Kamera 180°, gemi 36° döndü. Pruva, kıç, menzil dışı ve menüde istek oluşmadı. | P05 · Tek demir gülle ve ilk temas. |
| 1 Ocak 2027 | [P05](#p05) | [CombatTest.tscn](combat/CombatTest.tscn) · F3 ve sabit Brik | [İki deniz sisteminde dokuzar gülle denendi](validation/p05/README.md). Her birinde sekiz tekil temas, bir süre aşımı ve sahnede sıfır gülle. | P06 · Bağımsız borda dolumu ve salvo. |
| 1 Ocak 2027 | [P06](#p06) | [CombatTest.tscn](combat/CombatTest.tscn) · F3 ve sabit Brik | [İki bağımsız dolum ve 12 + 12 + 5 güllelik salvolar geçti](validation/p06/README.md). Çift tık ve boş stokta ek atış yok. Yeniden başlatmada gecikmiş FFT yanıtı düzeltildi. | P07 · Gövde hasarı ve batış. |
| 1 Ocak 2027 | [P07](#p07) | [CombatTest.tscn](combat/CombatTest.tscn) · F3 ve sabit Brik | [Seyirden sonra iki salvoyla Brik batırıldı](validation/p07/README.md). İki denizde de 160 → 40 → 0, tek batış ve yeniden hedefleme engeli doğrulandı. | P08 · Batıkta sandık ve sınırlı ambar. |
| 1 Ocak 2027 | [P08](#p08) | [CombatTest.tscn](combat/CombatTest.tscn) · Brik enkazı | [İki denizde tek enkaz ve üç sandık doğrulandı](validation/p08/README.md). Odun ve bez ambarı doldurdu. Halat suda kaldı. | P09 · Demirde F ile ganimet. |
| 1 Ocak 2027 | [P09](#p09) | [CombatTest.tscn](combat/CombatTest.tscn) · Demirde ganimet | [İki denizde aktarım ve ateş doğrulandı](validation/p09/README.md). X ikinci sandığı durdurdu. Odun gemide, bez ve halat enkazda kaldı. | P10 · İskele menüsü ve geçici sefer envanteri. |
| 1 Ocak 2027 | [P10](#p10) | [Harbor.tscn](voyage/Harbor.tscn) · İskele | [Çift tıklama tek sefer açtı](validation/p10/README.md). İptal ve başarısız yükleme depoyu korudu. | P11 · Fener Limanı çıkışını ekle. |
| 1 Ocak 2027 | [P11](#p11) | [Harbor.tscn](voyage/Harbor.tscn) · Fener Limanı | [29. saniyede iptal, 30 saniyede tek istek](validation/p11/README.md). İki denizde de tam rota geçti. | P12 · Açık deniz kaçışını ekle. |
| 1 Ocak 2027 | [P12](#p12) | [Harbor.tscn](voyage/Harbor.tscn) · Açık deniz | [İki rüzgârda 19. saniyede sıfırlama ve 20 saniyede tek çıkış doğrulandı](validation/p12/README.md). İskeleden iki seyir de geçti. | P13 · Çapa zincirini kesme seçeneği ver. |
| 1 Ocak 2027 | [P13](#p13) | [Harbor.tscn](voyage/Harbor.tscn) · Acil kaçış | [Zincir kesme](validation/p13/README.md) iki dalga modelinde geçti. Bez korundu, yarım yağma durdu ve çapasız tek çıkış alındı. | P14 · İlk sefer sonucunu limana işle. |
| 1 Ocak 2027 | [P14](#p14) | [Harbor.tscn](voyage/Harbor.tscn) · Tek sefer hesabı | [Üç profilde](validation/p14/README.md) 4 odun getirildi, çapasız dönüldü ve eşzamanlı batışta depo korundu. Ödül tekrarlanmadı. | P15 · Tüccar gemisine rota ve yelken emirleri ver. |
| 1 Ocak 2027 | [P15](#p15) | [Harbor.tscn](voyage/Harbor.tscn) · Tüccar seyri | [İki yönde iki nokta](validation/p15/README.md) 61,25–61,93 saniyede geçildi. Tuşlar Korvet’te kaldı. P03–P14 geçti. | P16 · Tüccara tehdit algısı ve kaçış ekle. |
| 1 Ocak 2027 | [P16](#p16) | [Harbor.tscn](voyage/Harbor.tscn) · Tüccarın kaçışı | [Önden ve arkadan takip](validation/p16/README.md), isabet, yan rüzgârla kaçış ve B’ye dönüş geçti. | P17 · Devriyenin yaklaşma ve borda kararını kur. |
| 1 Ocak 2027 | [P17](#p17) | [Harbor.tscn](voyage/Harbor.tscn) · Devriye ve borda atışı | [İki borda ve devriye](validation/p17/README.md) denemelerinde açı, menzil, dost engeli, dolum, dönüş ve kıyı koruması geçti. | P18 · Zincirli gülle ve yelken hasarı ekle. |
| 2 Ocak 2027 | [P18](#p18) | [Harbor.tscn](voyage/Harbor.tscn) · Zincirli gülle ve yelken hasarı | [Yelken testi](validation/p18/README.md) · FFT’de 15. saniyede sağlam 6,06 kn, hasarlı 3,67 kn, onarılmış 6,06 kn. P02–P17 tekrar geçti. | P19 · Yangın güllesi ve söndürme emri ekle. |
| 2 Ocak 2027 | [P19](#p19) | [Harbor.tscn](voyage/Harbor.tscn) · Yangın güllesi ve söndürme | [İki eşzamanlı yangın](validation/p19/README.md) · Üç stoktan 12’şer gülle harcandı. G sonrası Korvet 228 canda kaldı. Brik tek enkaz bıraktı. P02–P18 tekrar geçti. | P20 · Denizde sınırlı onarımı bağla. |
| 2 Ocak 2027 | [P20](#p20) | [Harbor.tscn](voyage/Harbor.tscn) · Denizde sınırlı onarım | [Onarım testi](validation/p20/README.md) · FFT’de hız 2,615 knottan 5,017 knota döndü. Gövde ayarlanan sınırda durdu. Yarım işlem malzeme harcamadı. P02–P19 tekrar geçti. | P21 · Avcı korsanı ekleyip kaçış dene. |
