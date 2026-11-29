# MAYHEM — ROADMAP

## Çalışma kuralı
Her aşama: tasarım → uygulama → görsel/işlevsel test → kullanıcı onayı → commit. Onaylı gameplay korunur. DESIGN normatif kaynaktır. Bu belge ilerleme ve açık işler içindir.

## Güncel öncelik: görsel geliştirme
- [ ] 1. Sekiz bağımsız Pip yönü (N NE E SE S SW W NW); aynalama yok, aksesuar tarafları, ölçek, palet, perspektif, ayak referansı, rig parçaları ve yan yana kullanıcı kontrolü.
- [ ] 2. Rig ve secondary motion: kafa bounce kaldır, saç/atkı/aksesuar hareketi, katman ve geçiş kontrolü.
- [ ] 3. Idle: nefes, göz kırpma, ikincil hareketler.
- [ ] 4. Cartoon Run: özellikle ön/arka ayak hareketi, kayma ve yön geçişleri.
- [ ] 5. Dört hamleli melee combo: sağ, sol, sağ-yukarı, güçlü bitirici örnek koreografi; hazırlık/temas/takip ve geçişler.
- [ ] 6. Tabanca/tüfek tutuş, recoil, ateş ve hareket.
- [ ] 7. Özgün ağaç, kaya, bitki, zemin ve yapı assetleri; mevcut çayır geçici.
- [ ] 8. Gölge, parçacık, saldırı izi ve darbe efektleri.
- [ ] 9. UI ve ekipman slotları.

Sıradaki yalnızca aşama 1. Her aşamada ekran görüntüsü/GIF, test kapsamı, kullanıcı onayı ve commit kaydı tutulur.

## Mevcut durum
- P0 yerel tek oyunculu dikey kesit, kampanya, ana menü, mobil HUD/tutorial ve Playground mevcut. Pip rig ve Cartoon Run uygulanmış; sekiz bağımsız çizim henüz onaylanmadı.
- Gerçek online co-op, tam boss/çağ içerikleri ve leaderboard yok. Android fiziksel cihaz, DPI/çentik, FPS ve APK kabulü açık. Headless test cihaz kabulü değildir.
- UI tema orijinal PNG teslimi açık.
- Test komutu: `python3 tools/verify.py --godot /path/to/Godot_v4.7.2-stable_linux.x86_64`.

## Önceki P0 açık kapsamı (19 Kasım kaydı; güncel kodla yeniden doğrulanacak)
## Açık P0 kapsamı
- Uzak tesise kritik saldırıda yönsel alarm uygulanmadı (PRD-010).
- İnşa sürükle/bırak ve hızlı tekrar var; uzun basmaya özel davranış yok.
- Minimap dünyadaki oyuncu/merkez/düşmanı çizer; ana dalganın giriş yönünü önceden göstermez.
- Boss sabit bölüm kimliğine, yüksek can/hasara sahiptir. Yardımcı faz seçimi snapshot'ta tutulur
  fakat farklı saldırı davranışlarına henüz bağlanmamıştır.
- Loot şu an düşük olasılıklı can/hız/cevherdir; çağlara göre silah ve gelişmiş ürün havuzları yok.
- Dört karakter basit profil ve sabit farklı melee/skill kullanır. Her profilin her eylemi
  bağımsız test edilmedi. Diğer üç skill için ayrı davranış testleri eklenmeli.
- Modifikasyon tek ortak ranged hasar seviyesidir; ayrı namlu/şarjör/optik modülleri yok.
- Manuel merkez onarımı var; otomatik tamir sistemi yok.
- Üretim takım toplamına yazılır; kişi başı üretim katkısı/çok oyunculu istatistik atfı yok.
- İnşa/üretim/klinik açık tesis çizimleri ve HUD için GPU veya Android görsel kabulü yapılmadı.
- Tek küçük, elle düzenlenmiş orman haritası, iki merkez ve iki kaynak varyasyonu var.
  60–90 saniyelik ürün haritası, üç biyom ve tüm çağların içerikleri tamamlanmadı.
- Konveyör tek kaynak/alıcı arasında görünür paket taşır. Bağla en erken kurulan uygun üreticiden
  alıcıya bağlar; hat yönü/öncelik seçme UI'si henüz yok. Otomatik hat seçimi beklenmedikse
  önce yalnız ilgili üretici/alıcıyı kur. İnşaatlar halen manuel teslim ister.
- Kablo Bağla en yakın iki elektrik yapısını seçer. Elle uç seçimi yok; aradaki düz hat
  araziden geçemiyorsa bağlantı kurulmaz. Yakıt tüketen izabe başlangıç örneğidir;
  jeneratör bu kesitte yalnız HP'ye bağlı sabit güç verir.
- Kaynakları kaçırmamak için yenilenebilir odun/taş/cevher mevcut. Nadir kaynak avantaj örneğidir;
  tam ileri çağ denge ve uzun oturum performans testi yok.

## P1/P2 — ertelenenler
Gerçek authoritative dedicated server, kimlik doğrulama, 1–4 istemci senkronizasyonu,
sunucunun boşken snapshot alıp kapanması ve tekil resume kilidi, ağda rejoin/karakter rezervasyonu,
takım kurtarma/canlanma, yenilgi oylaması, doğrulanmış rekor kategorisi, online leaderboard
ve cihaz içi session geçmişi uygulanmadı. Roster/klinik testleri sadece offline veri modelidir.

Atomik yerel kayıt + hash var; schema migration, son geçerli snapshot backup/rollback,
sunucu süreci kilidi ve bozuk disk/elektrik kesintisi testi yok.
Kayıt dosyaları kullanıcıya ait yerel verilerdir; güvenilir çok oyunculu sunucu kaydı değildir.

Boru, taşıyıcı araç, robot, splitter önceliği ve kapsamlı çağ içerikleri P1/P2'dir.
Düşman/kaynak miktarını oyuncu sayısına göre azaltan sistem eklenmedi.

## Kullanıcının Android manuel kontrol listesi — hepsi NOT RUN

README'deki ilk 10 dakika akışını iki yatay ekran oranında tekrarla: örneğin 16:9 ve 20:9.

| Adım | Beklenen | Bu ortamın sonucu |
|---|---|---|
| Godot Android 4.7.2 import + F5 | Karakter/konum menüsü; hata yok | NOT RUN |
| İki parmak, 60 sn hareket + nişan | Bağımsız iki analog; bırakılan taraf sıfırlanır | NOT RUN |
| Analoglar + dodge/skill, üç parmak | Ateş/hareket takılmaz; yanlış inşa oluşmaz | NOT RUN |
| İnşa sürükle/bırak ve hızlı yerleştirme | Önizleme yeşil/kırmızı; HUD/analog alanına kurulmaz | NOT RUN |
| Uzun basma | Mevcut sürümde ayrı davranış yok | NOT IMPLEMENTED |
| 16:9 ve 20:9, çentik/DPI | Okunabilir HUD, taşma yok, dokunma hedefleri yeterli | NOT RUN |
| Kaydet → editörü kapat → F5 → sürdür | Aynı konum/stok/RNG, tekrar ürün kazanımı yok | NOT RUN |
| Kaydet → sürdür → öl → tekrar F5 | Önceki suspend ile ölümden kaçış yok; checkpoint kullanılabilir | NOT RUN |
| Üretim zinciri + ilk dalga | Fiziksel stok azalır/artar; oyuncu ve kule birlikte savunabilir | NOT RUN |
| DEBUG 11/61 ile konveyör/kablo | Fiziksel paket ve anlık enerji kesintisi | NOT RUN |
| DEBUG 5/10 | Elite/boss uyarısı ve spawn; tamamlanınca checkpoint | NOT RUN |
| 10 dk oynama ve artan entity yükü | FPS/frametime, cihaz/çözünürlük/sıcaklık kaydedilir | NOT RUN |
| Uygulamayı arka plana al/geri dön | Takılı joystick yok, ara verme kaydı geçerli | NOT RUN |
| APK export/kurulum | 4.7.2 export templates, JDK, Android SDK ile APK | NOT RUN |

Performans hedef cihazı henüz belirtilmediğinden FPS eşiği kabul edilmiş gibi sunulmaz.
Godot editörünün kendi FPS/monitor panelinde ölçülen cihaz modeli, ekran boyutu,
maksimum düşman/yapı/paket sayısı ve p95 kare süresi sonraki rapora eklenmeli.


## Tarihsel kayıtlar
Eski test sonuçları, izlenebilirlik, UX ve menü raporları Git geçmişinde 39a3ca8e768b97b6f525e8a717c451bf22fc95f5 commitinde bulunur. Bu düzenleme yeni test sonucu üretmez.
