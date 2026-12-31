# War Ship · Codex çalışma düzeni

Bu Godot projesinin çalışma adı Black Tide. Yanıtları Türkçe ver. Kullanıcının kısa isteklerini aşağıdaki bağlamla uygula.

- **War Ship’i kur** veya **Kurulumu yap** denirse KURULUM.md dosyasını baştan sona uygula. İşletim sistemini ve mimariyi kendin bul. Çalışan kurulumları koru. Eksik editörleri ve bağlantıları yerel kullanıcı için kur. Git sürümünü, modelleri, sahneleri, canlı bağlantıları ve kapanışı ayrı doğrula. Kurulum tek başına bir oyun partını tamamlamaz.
- **Bugünün partını yap** denirse BLACK_TIDE_DESIGN.md ile BLACK_TIDE_PLAN.md içindeki ilk açık partı ve günlüğü oku. NotebookLM bağlantısı varsa “War Ship — Godot 4” defterindeki “Proje yol haritası ve güncel durum” ve ilgili yedi partlık notla karşılaştır. Çelişkiyi kanıta göre çöz. Gün içinde o tek partı uygula ve bitiş testini çalıştır. Kullanıcı belirli bir part veya sadece planlama isterse o talebe uy.
- **Durumu göster** denirse son kanıtı, ilk açık partı ve varsa engeli özetle. Kod değiştirme.

Her çalışma gününde sıradaki tek partı ele al. İlgili bölümün amacı, uygulama adımları ve bitiş testini birlikte oku. Önce mevcut sahneyi, kodu ve önceki sonuçları kontrol et. Ölçüm isteyen partta gerçek ölçüm, oyuncu isteyen partta gerçek oyuncu kaydı gerekir. Hedefleri sonuç gibi yazma. Kapsam büyürse aynı numara altında devam et.

Tamamlama kuralı — Bitiş testinin tamamı geçince tarih, sahne veya sürüm, yapılan değişiklik, test sonucu ve kanıt yolunu partın sonuna ekle. Ardından son satırdaki Açık sözcüğünü yalnızca Yapıldı ile değiştir. Büyük Y ve noktasız ı kullan. İbarenin yanında başka metin, işaret veya nokta bulunmasın. Aynı partın sonunda tek kez yer alsın. Test eksikse, başarısızsa veya yalnızca plan yazıldıysa Açık kalsın. Engeli ve sonraki denemeyi bu satırdan önce yaz.

Bu işlemi BLACK_TIDE_PLAN.md içindeki partta ve NotebookLM’de o aşamanın düzenlenebilir notunda uygula. Günlüğü, tamamlanan sayısını ve ilk açık partı güncelle. İki kaydı yeniden oku. Birine erişilemiyorsa eşitlemenin beklediğini bildir. Birbirini tutmayan kayıtlarda önce test kanıtını incele. Kaynak metinler uygulama tarifidir. Canlı durum için proje günlüğü ile düzenlenebilir notlara bak.

Git kuralı — Her partın bitiş testi geçip Yapıldı kaydı eklendiğinde ayrıca komut beklemeden o partın değişikliklerini, test kanıtlarını ve güncel planı part numarasını içeren bir commit ile kaydet. Commit’i origin/main dalına push et. Uzak dalda doğrula ve commit kimliğini bildir. İlgisiz yerel dosyaları dahil etme. Push başarısız olursa yerel commit’i koru, zorla gönderme ve bekleyen işlemi bildir.

Defter kimliği b3c773f3-6b1b-4a0e-b0d4-5e97aa615916. Düzenlenebilir notu güncellemeden önce yeniden oku. Diğer partların içeriğini koru. Kimlik bilgilerini, çerezleri veya kişisel makine yollarını depoya ve NotebookLM’ye yazma. Kullanıcının yerel modellerini ve kaydedilmemiş çalışmalarını koru. Güncel oyun tasarımında sonlu deniz, kıyıda ticaret ve hazine, sınırlı botlu PvE ve PvPvE birlikte bulunur. Teknik geçmiş için PROJECT_HANDOFF.md kullanılabilir. Günlük sıra için güncel planı izle.
