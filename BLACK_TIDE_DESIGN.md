# Black Tide | Oyun tasarımı

War Ship · Godot 4 · Tasarım sürümü 2 · 31 Aralık 2026

**Bir sandık daha almak için demirde kalır mısın?** Ufukta beliren firkateyn yaklaşırken çapanı toplamak on saniye sürer. Zinciri kesersen hemen yelken açabilirsin ama limana kadar bir daha demir atamazsın. Hangi çıkışın hâlâ açık olduğunu kontrol et.

Black Tide geçici oyun adı. Her oyuncu izometrik kameradan bir yelkenliyi yönetir. Mürettebat kaptanın emirlerini uygular. İlk oynanabilir sürümün tamamı gemiden ve liman menüsünden yönetilir. İlk hedef 15 dakikalık tek oyunculu bir PvE demosu. Sonraki hedef 6–8 kaptanın ve yapay zekâ gemilerinin aynı takımadada 15–25 dakika geçirdiği PvPvE seferleri. Platform hedefi PC ve Steam. Aşağıdaki süreler ve denge değerleri oyun testlerinde ayarlanacak.

## Kalıcı PvE ve PvPvE modları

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

## Bir sefer

1. **Limanda hazırlan.** Modu seç. PvE’de ödünç Uskuna veya kendi geminle, PvPvE’de kendi geminle başla. Depodan top, gülle ve tamir malzemesi al. Hava tahminini ve açık çıkışları incele. İstersen bir kontrat kabul et. Ayrılmadan önce riske attığın gemi ve yükün değerini gör.
2. **Rota seç.** Yakın koy az kazandırır. Ticaret rotasındaki geminin yükü değerlidir ve devriye gelebilir. İlk anlamlı karşılaşma için hedef 60–90 saniye. Harita boyutunu Uskuna ve Korvet ile gerçek seyir süresinden çıkar.
3. **Bordayı çevir.** Rüzgârı okuyup atış açısı kazan. Atıştan sonra aynı taraf dolarken diğer bordayı çevirebilir veya uzaklaşabilirsin. Rakibi batırmadan yelkenlerini yırtıp kaçmak da başarıdır.
4. **Ganimeti çıkar.** Enkaza yaklaş, yelkenleri topla ve demir at. Mürettebat sandıkları tek tek aktarır. Aktarım sürerken toplar çalışır. Toplama kesilirse sadece ambara geçmiş sandıklar sende kalır. Bir sandığı iki kaptan alamaz.
5. **Devam et veya kaç.** Ağır ambar hızlanmayı azaltır. Denize attığın kargo yeniden alınabilir. Normal çapa toplama sürerken yelkenler kilitlidir. Zinciri kesmek kilidi hemen kaldırır, çapa isteyen tüm işlemler limanda yenisi takılana kadar kapanır. Bu kararı vermeden önce uygun kaçış yolunu göster.
6. **Yükü güvene al.** Başarılı çıkışta kendi gemin ve geçerli yük limana döner. Ödünç malzeme her koşulda iade edilir. Batışta veya süre dolduğunda seferdeki gemi, takılı ekipman, sarf malzemeleri ve yük kaybedilir. Depo, altın, açılmış tarifler, sınıf erişimi ve itibar korunur. Batışta kurtarılabilir yük enkazda kalır. Sonuç yalnızca bir kez işlenir.

## Örnek PvPvE seferi

İlk dakika içinde fenerin doğusunda bir ticaret gemisi görürsün. Zincirli gülleyle yavaşlatıp bordasını geçersin. Enkazdan kumaş ve baharatı alırken bir devriye yaklaşır. Gümüş sandığı hâlâ sudadır. Demirde kalıp savaşmak, iki sandıkla dönmek veya zinciri kesip açık denize kaçmak sana kalır. Dönünce harcadığın gülleleri, tamir bedelini ve net kazancı aynı ekranda görürsün.

## Çıkış ve hava

- **Fener Limanı · demo.** Koy içinde demirleyip 30 saniye bekle. Fenerin işareti yakındaki gemileri uyarır. Demiri almak veya bölgeden çıkmak sayacı iptal eder. Bu liman fırtınayla kapanabilir.
- **Açık deniz · demo.** Harita sınırları içindeki boğazda işaretli koridorda doğru yöne 20 saniye seyret. Koridoru terk edersen ilerleme sıfırlanır. Çapa gerekmez. Son ana kadar erişilebilir bir koridor kalır. Rüzgârı ve dönüş yarıçapını hesaba katarak iki yönden dene.
- **Sis geçidi · genişleme.** Görüş düştüğünde açılan rotayı sesli şamandıralarla bul.
- **Kaçakçı koyu · genişleme.** Kazancın önceden görünen bir payı karşılığında hızla kaç. Ücret yalnızca çıkış kesinleşirse kesilir.

Demo için başlangıç ayarı 10. dakikada uyarı, 12. dakikada sertleşen hava, 14. dakikada limanın kapanması ve 15. dakikada seferin bitmesi. Rüzgâr, yağış, sis ve dalga geçişleriyle tehlikeyi önceden göster. Kapanış duyurusu, kalan rotaya dönüş ve çıkış için yeterli süre vermeli. Çıkış tam son anda tamamlanırsa başarı sayılır. Aynı fizik adımında batan gemi kurtulamaz.

## Savaş ve kontroller

- Mevcut W/S yelken kademesi, A/D dümen, X çapa, V kamera sıfırlama ve tekerlekle yakınlaştırma korunur. Normal seyirde sol tuşla sürükleme kamerayı döndürür. Sağ tuş basılıyken nişan açılır, sol tuş ateş eder ve kamera sürükleme almaz. Arayüz tıklaması ateş etmez.
- Hedeflenen yeni kontroller 1–3 mühimmat, R tamir, F etkileşim, boşluk dürbün. Zinciri kesmek için basılı tutma ve bedeli belirten uyarı kullan. F1–F6 gemi değişimi yalnızca geliştirme sahnesinde kalır.
- İki borda ayrı dolar. Demir gülle gövdeyi deler. Zincirli gülle yelken itişini azaltır. Yangın güllesi zamanla hasar verir. Mürettebat sistemi geldiğinde şarapnel dördüncü seçenektir. Gövde sıfıra inince gemi bir kez batar.
- Denizde geçici onarım sarf malzemesi tüketir. Ağır hasarın kalıcı onarımı ve çapa değişimi limanda yapılır. Ses, duman, su sıçraması ve gövde kıymıkları oyuncunun isabeti anlamasını sağlar.

## Filo ve ilerleme

| Gemi | Top | Rol | 20 knot rüzgârda tam yelken hız hedefi |
|---|---:|---|---:|
| Uskuna | 6 | Dar geçit, hızlı yağma ve kaçış | 16 kn |
| Brik | 12 | Çevik avcı ve refakat | 15 kn |
| Korvet | 24 | Dengeli düello | 14,5 kn |
| Firkateyn | 32 | Uzun takip ve ağır borda | 15,5 kn |
| Hat Gemisi | 48–56 | Yüksek ateş gücü, pahalı bakım, geniş dönüş | 13,5 kn |

Hızlar her sınıfın uygun rüzgâr açısındaki tasarım hedefleridir. F6 Pinnace karşılaştırma gemisidir. Beş sınıf ve her sınıftaki beş basamak önceki teknik rehberden korunur. Demo F1 ve F3 ile açılır. Tam sürüm için 1–25 basamaklarını ganimetle edinilen donanım ve tersane tariflerine bağla. Erişim kalıcıdır, denize çıkarılan gövde kaybedilebilir. Küçük sınıfların sığ rotalara ve düşük masrafa dayanan avantajı sürer.

Gemi alamayan kaptan PvE’de ödünç Uskuna kullanır. Bu hak kalıcı bir gemi vermez. İlk depo için 12 tür planlandı. Odun, bez ve halat tamirde kullanılır. Üç gülle türü tüketilir. Tuz, çay, baharat ve gümüş satılır. Hafif çapa ile güçlendirilmiş dümen takılabilir. Sonraki tercihler arasında ipek yelken, hız bedeli olan zırh, geniş ambar ve uzun menzilli dürbün var.

Limanda tersane, depo ve cephanelik ilk ihtiyaçları karşılar. Taverna kontratları ve mürettebatı, karaborsa nadir eşyaları, kaptan kamarası koleksiyonu kapsar. İlk üç rakip kaçarak yükünü koruyan tüccar, rotasını savunan devriye ve yüklü gemiyi kovalayan korsandır. PvPvE’de konvoylar, kıyı kalesi, kraliyet filosu ve lanetli sular daha yüksek riskli hedefler sunar.

## Gemi modelleri ve sanat yönü

| Sınıf | Boy ve genişlik | Kütle | Direk ve yelken | Borda başına top |
|---|---|---|---|---|
| F1 Uskuna | 22 × 6,2 m | 140 t | 2 direk, 4 yelken | 3 |
| F2 Brik | 28,5 × 8 m | 320 t | 2 direk, 8 yelken | 6 |
| F3 Korvet | 35,5 × 9,6 m | 500 t | 3 direk, 11 yelken | 12 |
| F4 Firkateyn | 46 × 12,2 m | 1.200 t | 3 direk, 15 yelken | 16 |
| F5 Hat Gemisi | 60 × 16,2 m | 2.600 t | 3 direk, 16 yelken | 24 veya 28 |

Bunlar sınıf rehberinin referans değerleridir. Ölçü ve bağlantı için gerçek sahne, gemi profili ve GLB iskeletini doğrula. F1 iki, F2–F5 dört yelken kademesi kullanır. F3’te ilk W üç gabya yelkenini açar. F5’in 48 toplu standart ve 56 toplu son düzeni P66’da modelle sınanacak.

| Tier | Gövde Ahşabı & Boya Karakteri | Sualtı Kaplaması | Süsleme & Metal İşçiliği |
| --- | --- | --- | --- |
| Tier 1 · Uskuna | Ham & yıpranmış · Tuzdan ağarmış, koyu katranlı, mat (yüksek pürüzlülük) eski kalaslar (\`old_wood_floor\`). Boyasız, sade çalışma teknesi hissi. | Kirli beyaz kireç/yağ (tallow) alt kaplama | Sıfır yaldız, yalnızca paslı/koyu dökme demir çember ve menteşeler |
| Tier 2 · Brik | Bakımlı devriye ahşabı · Daha düzgün yağlanmış koyu meşe/ceviz gövde + tek ince mat krem/hardal borda şeridi | Hafif yosunlu/eski mat bronz-bakır geçişi | Sade koyu ahşap kıç aynası, küçük demir/bronz detaylar |
| Tier 3 · Korvet | Profesyonel donanma boyası · Pürüzsüz antrasit-lacivert (\`Prussian Navy\`) dış gövde + keskin fildişi/okre şerit | Perçinli, yeşil patinalı bakır levha kaplama | İnce bronz küpeşte çıtaları, daha özenli kıç pencereleri ve temiz ahşap işçiliği |
| Tier 4 · Firkateyn | Elit savaş gemisi · Zengin derin abanoz/kraliyet laciverti + ikonik parlak Nelson altın-okre top güvertesi kuşağı + kırmızı içli lumbuz kapakları | Daha temiz, hafif metalik parıltılı bakır levhalar | Yaldızlı çift borda çıtaları, oyma altın burun figürü, 2 katlı yaldızlı kıç galerisi & yan balkonlar |
| Tier 5 · Hat Gemisi (Flagship) | Yüzen saray / Amiral gemisi · Cilalı koyu abanoz-lacivert + çift katlı zengin altın-sarı Nelson şeritleri + borda boyunca çoklu altın kabartma kuşaklar | Lüks parlak yeni bakır levha kaplama | Büyük yaldızlı baş heykeli, 3 katlı tamamen yaldızlı sütunlu kıç galerisi, 3 büyük altın amiral feneri, tüm korkuluk ve top namlularında pirinç/altın detaylar |

## Projenin başlangıç noktası

- Ana sahne main.tscn içinde water_ext/scenes/FoamScene.tscn denizini ve ocean_v2/sailing altındaki yelken sistemini kullanıyor. OceanShipPreview ayrı kalır. Gemi seçimi, seyir HUD'ı, fizik, kamera ve orijinal modeller korunur.
- Çapa için ship/anchor_controller.gd ve ship/ship_physics_config.gd referanstır. Varsayılan bırakma ve iniş toplamı 6 saniye, geri toplama 10 saniyedir. Gemi fiziksel olarak zincir etrafında salınabilir. Etkileşim, sabit hız sıfırı aramak yerine çapanın tutma durumunu ve menzili izler.
- Gemi yerel eksenleri ship/ship_axes.gd içinde pruva +Z, sancak −X. Yelken hasarı ve yük, ana sahnenin fiilen kullandığı sail_aerodynamics.gd kuvvetleri ve ek kalkış itişiyle birlikte test edilir. ShipModifiers içindeki eski itiş çarpanı tek başına yeterli sayılmaz.
- İlk prototipte bile kontrol komutu ile kesin sonuç ayrılır. Önce yerel oyun, sonra sunucu atışı, rüzgârı, hareketi, hasarı, ganimeti ve çıkışı belirler. Farklı makinelerin yerel GPU su örneklerinin birebir eşleşeceği varsayılmaz. Sunucuda grafik kartı gerektirmeyen dalga örneklemesi erken sınanır.
- Uskuna için kayıtlardaki 4,95 ve 5,97 knot değerleri Korvet doğrulaması yerine geçmez. Sabit kareli bazı çalıştırmalarda bildirilen Vulkan kapanış hatası da yeniden test edilecek.

Günlük sıra ve her işin bitiş testi BLACK_TIDE_PLAN.md dosyasında. Bu belge tasarımı tanımlar. Tamamlanan uygulamalar ve ölçümler günlük plana kaydedilir.
