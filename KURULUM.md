# War Ship | Yeni bilgisayarı kur

## 1. Tek komutla başla

**Proje klasörü Codex’te açıksa** “War Ship’i kur.”

**Boş bilgisayarda NotebookLM MCP bağlıysa** “NotebookLM’de War Ship — Godot 4 defterinin 00 Kurulum notunu uygula.”

**Defter bağlantısı henüz yoksa** “Bu projeyi kur. github.com/bckblt/war-ship. NotebookLM MCP’yi bağla, War Ship — Godot 4 defterindeki 00 Kurulum notunu uygula.”

Sonraki günler için “Bugünün partını yap.” Hem kaynak hem oyun kurallarının hazır olduğu taşınabilir proje paketinde önce ZIP’i aç ve project.godot bulunan klasörü Codex’e seç. Oturum açmak veya işletim sistemi izni gerekirse kullanıcı ilgili ekrandan tamamlar. Parola veya çerez isteme.

## 2. Codex’in uygulayacağı sıra

Bu belge kurulum görevidir. İşletim sistemini, işlemci mimarisini, mevcut sürümleri ve yolları kendin bul. Yalnız gereken bileşenleri resmî dağıtımlardan kur. Kullanıcı kapsamındaki kurulumu tercih et. Çalışan sürümü kaldırma. Farklı sürüm gerekiyorsa yanına kur. Kişisel yapılandırmayı bütünüyle değiştirme. Proje kodunu kurulum için yeniden yazma. Bu görev P01’i başlatmaz.

1. Proje kökünde project.godot, main.tscn, ship, water_ext ve assets/ships olmalı. Mevcut Git dizininde önce git status --short --branch, git remote -v ve git fetch origin çalıştır. Doğru depo bckblt/war-ship, dal main. Yerel çalışma korunuyorsa git pull --ff-only origin main uygula. Çakışma varsa zorla sıfırlama, yeni yan klasörde temiz kopyayla devam et.
2. Proje yoksa Git’i hazırla. Kullanıcının yetkili olduğu yöntemle git clone --depth 1 --branch main https://github.com/bckblt/war-ship.git kullan. Hazır SSH erişimi varsa git@github.com:bckblt/war-ship.git de kullanılabilir. Kişisel anahtar, parola veya erişim belirtecini dosyalara ekleme. Erişim yoksa mevcut proje ZIP’ini ayrı dizine aç. ZIP’in Git geçmişi içermemesi normaldir.
3. NotebookLM defteri [War Ship — Godot 4](https://notebooklm.google.com/notebook/b3c773f3-6b1b-4a0e-b0d4-5e97aa615916). notebook_list ile kimliği doğrula, note_list ile 00 Kurulum, 00 Proje dosyaları, Proje yol haritası ve güncel durum ile P01–P84 aralığını kapsayan 12 notu oku. Git kopyasında yeni belgeler henüz yoksa aşağıdaki geri kurma adımını kullan. Mevcut daha yeni bir belgeyi ezme.
4. Godot 4.7.2 Standard ve Blender 5.3.1 proje referanslarıdır. [Godot arşivi](https://godotengine.org/download/archive/4.7.2-stable/) ve [Blender sürümleri](https://download.blender.org/release/Blender5.3/) üzerinden hedef platform ve işlemciye uygun kararlı paketi seç. İndirmeyi ve varsa yayımlanan dosya özetini doğrula. Godot GDScript kullanıyor. .NET gerekmez. Blender referans sürümü yoksa [resmî indirme sayfasında](https://www.blender.org/download/) uyumlu sürümü kontrol et. Kaynağı dönüştürmeden kopya üzerinde dene. İlgili mimari için paket yoksa hangi uygulamanın engellendiğini açıkça bildir.
5. Yalnız kendi platformuna ait aşağıdaki bölümü uygula. Sonra model kontrolü, Godot ve üç MCP bağlantısı ile devam et. Komutlardaki yolları bu bilgisayarda çözülen mutlak yollarla değiştir.

## 3. Windows

- PowerShell ile işletim sistemi mimarisini ve Get-Command üzerinden git, codex, node, uvx, py ve python yollarını belirle. Eksik araç için resmî dağıtım ya da doğrulanmış Windows paket yöneticisi kaydını kullan. Windows ARM64 ile x64 paketini karıştırma.
- Godot Standard ZIP’ini Expand-Archive ile kullanıcı profilindeki ayrı bir sürüm klasörüne aç. Konsol testinde varsa konsollu çalıştırıcıyı, editörde normal Godot .exe dosyasını seç. Blender’ın resmî Windows ZIP dağıtımını kullanıcı klasörüne aç veya mevcut Blender kurulumundaki blender.exe dosyasını kullan.
- Projeyi kısa, yazılabilir bir klasörde tut. PowerShell’de yolları tek tek değişken olarak geçir. Boşluk içeren yol için çalıştırma operatörü & kullan. Windows’taki proje d3d12 seçiyor. Donanım desteğini denetle. Gerekirse tek çalıştırmada --rendering-driver vulkan ile karşılaştır. Ayarı kendiliğinden kalıcı değiştirme.

```powershell
# $Project, $Godot ve $Blender bulunan tam yollardır.
Set-Location -LiteralPath $Project
& $Godot --version
& $Blender --version
py -3 tools/kurulum_kontrol.py --godot "$Godot" --blender "$Blender" --import-assets
& $Godot --editor --path "$Project"
```

## 4. macOS

- uname -m ve gerekiyorsa donanım bilgisinden Apple Silicon ile Intel’i ayırt et. Godot macOS Universal ZIP’ini ditto -x -k ile yeni bir sürüm klasörüne aç. Godot.app paketini kullanıcı Applications dizinine yerleştir. Paket içindeki Contents/MacOS/Godot çalıştırıcısını doğrula.
- Blender için mimariye uygun resmî DMG’yi hdiutil attach -readonly ile bağla, Blender.app paketini ditto ile kopyala ve diski ayır. Contents/MacOS/Blender yolunu denetle. Mevcut bir uygulamanın üzerine yazma. Uyumlu Intel paketi bulunmazsa dosyaları eski Blender’da yeniden kaydetme.
- Gatekeeper veya ilk açılış onayı çıkarsa macOS’un normal izin akışını kullan. Güvenlik korumalarını kapatma. Godot’un Forward+ açılışını sistemde desteklenen grafik arka ucuyla test et. Windows d3d12 bayrağını kullanma.

```bash
cd "$PROJECT"
"$GODOT" --version
"$BLENDER" --version
python3 tools/kurulum_kontrol.py --godot "$GODOT" --blender "$BLENDER" --import-assets
"$GODOT" --editor --path "$PROJECT"
```

## 5. Linux

- uname -m ve /etc/os-release ile sistemi tanı. command -v ile araçları ara. Godot’un proje dizininin bir üstünde taşınabilir dosya halinde bulunabileceğini de kontrol et. İkiliyi bulduğunda --version ile gerçekten çalıştığını doğrula.
- Gerekirse mimariye uygun Godot Standard ZIP’ini ve Blender tar.xz arşivini kullanıcının ~/.local/opt altında ayrı sürüm klasörlerine aç. Godot dosyasına gerekirse chmod u+x ver. Blender’ın yanındaki kütüphane ve veri klasörlerini birlikte tut. Snap başlatıcısı izin hatası verirse resmî taşınabilir dağıtımı dene.
- Gerçek oyunu masaüstü oturumunda ve Vulkan uyumlu sürücüyle dene. Uzak veya ekransız makinede kaynak testi yeterli olabilir, denizin görüntülendiğini söylemek için grafik testi gerekir.

```bash
cd "$PROJECT"
"$GODOT" --version
"$BLENDER" --version
python3 tools/kurulum_kontrol.py --godot "$GODOT" --blender "$BLENDER" --import-assets
"$GODOT" --editor --path "$PROJECT"
```

## 6. Blender, içe aktarma ve oyun testi

1. tools/kurulum_kontrol.py Python 3.9 ve üstüyle ek modül kurmadan çalışır. --import-assets ilk kurulumda ve aynı proje editörde kapalıyken kullanılır. Sonraki kontrolde bu seçeneği kaldır. Kod 0 kaynaklar yüklendi, 1 kontrol hatası, 2 kaynaklar açıldı ancak içe aktarma hatası var anlamına gelir. İlk hata günlüğünü koru.
2. Blender kaynakları assets/ships/source_blend altındaki beş tier dosyası ve fleet_showcase.blend. Bu klasörün .gdignore dosyasını koru. Oyun, assets/ships altındaki sınıf klasörlerinde bulunan beş GLB’yi ve Pinnace için assets/pirate_ship/model/ship_pinnace_1k.fbx dosyasını kullanır. Toplu yeniden dışa aktarma yapma. Korvet’i görsel incelemek için Blender’da tier3_corvette.blend aç. Orijinali kaydetme. Değişiklik gerekirse ayrı çalışma kopyası al.
3. Godot’ta project.godot kökünü aç. [Komut satırı rehberindeki](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) --headless --import varlıkları hazırlar. Sadece kaynak kontrolü için sahneleri yükle. FFT dalgaları grafik aygıtı ister. Oyunu --headless ile çalıştırmak görüntü testi sayılmaz. Projenin ana sahnesi main.tscn, renderer Forward+, fizik Jolt, ana deniz water_ext/scenes/FoamScene.tscn. Ocean V2 ayrı önizlemedir.
4. Editörde ana sahneyi normal olarak çalıştır. F1 Uskuna, F3 Korvet seçimi, W/S, A/D, V ve yelkenler kapalıyken X’i dene. Geminin ve köpüğün göründüğünü, girdilerin etkisini, oyundan dönüşü ve kapanış günlüğünü ayrı raporla. Çalışan kullanıcı editörünü zorla kapatma.
5. Temiz Linux kopyasında 988e5b6 sürümüyle Pinnace FBX aktarımı sırasında üç surfaces.is_empty kaydı görüldü. Yedi sahne ile altı Blender dosyası açıldı. Vulkan’da gemi ve deniz görüntülendi. Kapanışta 134 ve bellek bozulması görüldü. Bu belirtileri yeni makinede ayrıca kontrol et. Aynı sorun varsa P40 kaydına sürüm ve günlük ekle. Sıfır çıkış koduyla birlikte gelen SCRIPT ERROR satırlarını da raporla.

## 7. Codex bağlantıları

Önce bağlı araçları ve codex mcp list sonucunu kontrol et. Aynı sunucuyu ikinci kez ekleme. Çalışan kullanıcı ayarlarını, tokenları ve diğer projeleri koru. Uygulamalara ait yerel köprüleri yalnız güvenilen bilgisayarda kullan. Gerekirse [uv](https://docs.astral.sh/uv/getting-started/installation/) ve Node.js LTS kur. Codex CLI yoksa aynı stdio komutlarını uygulamadaki MCP ayarlarına gir. Grafik arayüzünün bulamadığı komutlarda çalıştırıcıların mutlak yolunu kullan. Windows’ta npx yerine gerekirse node.exe ile kurulu paketin dist/index.js dosyasını doğrudan çalıştır.

**NotebookLM.** Tarayıcıda defterin açık olması ile MCP bağlantısı ayrı kontrollerdir. Önce notebook_list dene. Bu projede [notebooklm-mcp-server](https://github.com/moodRobotics/notebooklm-mcp-server) kullanılıyor. Bağlantı eksikse kurulu uyumlu sürümü kullan veya npm üzerinden paketi doğrula. Oturum gerekirse kullanıcı Google girişini tarayıcıda kendi yapar. Sonra refresh_auth ve notebook_list çalıştır.

```text
npx -y notebooklm-mcp-server auth
codex mcp add notebooklm -- npx -y notebooklm-mcp-server start
```

**Godot.** Proje eklentisi addons/godot_mcp/plugin.cfg içinde ve project.godot’ta etkin. [Godot Editor MCP](https://github.com/hybridindie/godot-mcp) için önce eklenti sürümünü oku. Bu kopyayla kullanılan sunucu godot-editor-mcp 2026.11.4b2. PyPI’da aynı dağıtımı doğrula ve uyumlu sürümü kullan. Yer tutucular çalıştırılmadan önce gerçek yollara çevrilir.

```text
codex mcp add godot-mcp --env "GODOT_MCP_GODOT_BIN=<GODOT>" --env "GODOT_MCP_PROJECT_DIR=<PROJECT>" -- uvx --from godot-editor-mcp==2026.11.4b2 godot-editor-mcp
```

Editör bu projede açıkken sırayla godot_get_server_info, godot_list_toolsets ve gerekirse godot_enable_toolset çalıştır. Sonra godot_inspection_get_project_info ile WarShip ve doğru dizini doğrula. Birden fazla açık editörde yanlış projeyi değiştirme.

**Blender.** [MCP for Blender](https://pypi.org/project/mcp-for-blender/) sunucusu ve Blender içindeki eklenti birlikte gereklidir. Çalışan kurulumu tekrarlama. Eksikse aşağıdaki adımları uygula. Blender’da Edit → Preferences → Add-ons içindeki MCP for Blender’ı etkinleştir. Bağlantı başlamazsa 3D görünümde N panelini kontrol et. Eklentiyi kontrol için açılan temiz arka plan sürecinde değil kullanıcının olağan Blender oturumunda doğrula.

```text
uvx mcp-for-blender install-addon
codex mcp add blender -- uvx mcp-for-blender
```

Gerekirse Codex’i yeniden açtıktan sonra get_addon_status ve get_scene_info ile dosya ve sahne adını kontrol et. Kaydedilmemiş başka sahnenin üstüne Korvet’i açma. [Codex proje talimatları](https://learn.chatgpt.com/docs/agent-configuration/agents-md) ve [MCP ayarları](https://developers.openai.com/codex/mcp/) bu akışı açıklar.

## 8. Yeni Git kopyasında eksik belgeleri geri kur

Yerel dosyalar zaten varsa koru. Eksikse bu 00 Kurulum notunun metnini KURULUM.md olarak kaydet. 00 Proje dosyaları notundaki dosya ayraçlarını kullanarak AGENTS.md, BLACK_TIDE_DESIGN.md ve tools/kurulum_kontrol.py içeriğini belirtilen sabit göreli yollara ayrı yaz. Betiği önce incele. Kullanıcının sağladığı proje dışında bir konuma not içeriği yazma.

BLACK_TIDE_PLAN.md eksikse 00 Proje dosyaları içindeki plan başlığını kullan. Düzenlenebilir 12 aşama notunu P01’den P84’e sırala. Ortak açıklamayı bir kez al. Her partın başlığı, amacı, üç adımı, testi, kanıtı ve tek satırlık Açık veya Yapıldı durumunu koru. Kimlikleri, sayıyı ve güncel durum notunu doğrula. Eksik kanıtı doldurmak için sonuç uydurma. NotebookLM kapalıysa eldeki çalışma kopyasıyla bağımsız kontrolleri tamamla ve eşitleme eksiğini açıkça yaz.

## 9. Kurulum teslimi

Sürüm ve yolları yalnız yerel sonuçta göster. Git sürümü, Godot içe aktarımı, yedi sahne, altı Blender kaynağı, görüntü, kontroller, kapanış ve üç MCP bağlantısını ayrı satırlarda geçti, sorunlu veya sınanmadı diye belirt. Yeni bilgisayarda bir izin veya hesap ekranı kaldıysa tam olarak nerede kaldığını yaz. Günlük partlar kendiliğinden başlamaz.
