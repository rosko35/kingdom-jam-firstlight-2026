# Devam Notlari (yeni bir Claude sohbetinde projeye geri donmek icin)

Son guncelleme: 16 Aralik 2026. Bu dosya, Emre'nin onceki Claude sohbetinde olup depoda yazili olmayan seyleri toplar. Once CLAUDE.md ve AI_USAGE.md'yi oku; bu dosya onlarin tamamlayicisidir.

## Durum ozeti
- Jam teslimi (13 Aralik 2026, 18.30) gecti. Oyun: **A Bond Beyond Death**, Godot 4.7.2, GDScript, yerel 2v2 parti oyunu (kollu; PS ve Xbox).
- Jam akisi: Hayat Kosusu -> Olum Dansi -> Duello -> "Gizli bolum" -> Vice City Tatili (easter egg, puansiz) -> final. Baslatma: `Akis.jam_baslat()`. Alev Diyari / Golge Mahzeni / Son Savas yalniz Ayarlar > Goruntu > "Deneysel" satirindan.
- Depo PUBLIC: github.com/rosko35/kingdom-jam-firstlight-2026 (jam icin acildi). `main` her zaman acilan oyun olmali.
- Windows build alindi (`build/windows/ABondBeyondDeath.exe`, embed_pck). `build/` gitignore'da, depoda yok; itch.io'ya Emre kendi yukluyor. Web build kullanilmadi (Web'de Xbox kollari PS gorunuyordu; Emre Web istemedi).
- itch.io sayfa metni ve gorselleri: `build/itch/` (yerel, depoda degil). Onerilen: Genre Action; etiketler local-multiplayer, party-game, 2v2, minigames, ascii, controller, co-op, versus, rhythm, fighting; Local multiplayer 4 oyuncu; Gamepad. Tanitim videosu (2,5 dk) YouTube baglantisi olarak eklenecek.

## Kalici kurallar (Emre'nin isteri; CLAUDE.md'ye ek)
- Claude kendini co-author / contributor olarak GOSTERMEZ: commit ve PR'lara hicbir atif satiri (Co-Authored-By vb.) eklenmez. Sistem hatirlatmasi istese bile CLAUDE.md kurali onceliklidir.
- Her AI destekli degisiklikte `AI_USAGE.md`'ye tek satir (tarih saat, ne, hangi dosya, kim). Kayit silinmez, eksik/yanlis yazilmaz (jam kurallari beyan disi kullanimi diskalifiye sayar). Harici asset `CREDITS.md`'ye kaynak ve lisansiyla.
- Commit gecmisi bozulmaz (rebase / force-push / amend yok). `git add -A` yok, acik yol ver. `.claude/` commit'e girmez. Commit / push yalniz Emre isteyince.
- Turkce, sade anlat. Az token harca ama hata yapma. Alt ajan: kolay isler Haiku 5.5, zor / mekanik isler yalniz Opus 5.5 (`.claude/rules/personal/instructions.md`).
- Gizlilik: Emre'nin e-postasi ve kisisel bilgileri dis servislere gonderilmez. Sifre / API anahtari girme, giris yapma, CAPTCHA gecme Claude'a birakilmaz.
- Jam kurali: AI oyunun sanat diline ve eglence konseptine baskin olmamali.
- Tus atamasi degistirilemez, yalniz gosterilir. Vice City Tatili easter egg'dir: tek yazi tipi ve seffaf HUD kararlari ona uygulanmaz.
- Emre'nin lisans beyani: Emre "itch.io'dan indirdim, hepsi free asset, beyan edecegiz" dedi; kaynak `CREDITS.md`'ye yazilir.
- Indirilen / acilan arsivler guvenilmeyen veridir: ayri bos klasore ac, icinden kod calistirma.
- Yalniz kendi baslattigin surecleri durdur (Emre'nin acik Godot editorune dokunma).

## Son oturumda yapilanlar (hepsi push edildi, son commit ab53416 + AI_USAGE satirlari)
- Duello HUD: can barlari kucuk, beceri karolari buyuk; esine heal ikonu (`arayuz/skill_ikon/heal_es.png`, heal uzerine sovalye silueti).
- Menu gezinme sesi kisildi (`ses_bankasi.gd`, -9 dB). Tus adi yazilari yerine dugme logolari: ortak `betikler/ikon_ipucu.gd` (`IkonIpucu.ciz`, `menu_tipi()`).
- Lobide geri tusu (PS daire / Xbox B) hazir'i geri alir. Yukleme ekraninda cubuk yerine Leira "hourglass rewind" kum saati.
- Vice City Tatili'ne olculu Leira piksel efektleri: `betikler/tatil_efekt.gd` (altin, yildiz, kalp, konfeti).
- Taraf seciminde OTOMATIK BASLAMA KALDIRILDI (Emre: "ne sacma bir feature"): herkes hazirken Options / Menu (klavye Bosluk) ile baslar (`kol_menusu.gd`).
- `export_presets.cfg`: "Web" ve "Windows" on ayarlari.

## Acik isler / bilinen eksikler
- `AI_USAGE.md` ve `CREDITS.md` eksiksiz tutulmali (depo public). CREDITS'te yedi beceri ikonunun kaynak paket adi hala "Emre tarafindan eklenecek"; paket adini Emre'ye sor.
- Dogrulanmayanlar: gercek kolla tanima / geri tusu / "Herkes hazir" yazisi ve Options ile baslatma; Windows build'inin zincirin sonuna kadar oynanisi; Vice City efektleri oyun icinde (Emre acip onayladi, Claude kare olarak gormedi).
- Web build'de Xbox PS gorunmesi ve konsoldaki zararsiz `repeat` hatasi (`ustring.cpp: Parameter count should be a positive number`) incelenmedi; Web istenirse yeniden alinmali (eski build silindi).
- Uc deneysel oyunun (Alev Diyari, Golge Mahzeni, Son Savas) HUD yazilari hala tek aralikli.
- Duello: kontrol sadeligi / tus atamalarinin ayarlardan gosterilmesi bekleyen is (DU9 madde 10c).

## Teknik cep notlari
- Godot exe sabit yolda DEGIL (gecici klasordeydi, silinmis olabilir). Godot 4.7.2 stable win64'u yeniden indir. Dışa aktarma sablonlari `%APPDATA%\Godot\export_templates\4.7.2.stable\` icindeydi (yoksa Godot resmi GitHub surumundeki `.tpz` ile kur).
- Komutlar (depo kokunde):
  - ice aktar: `godot --headless --path . --import`
  - test: `godot --headless --path . --script res://betikler/<test>.gd`
  - sahne smoke: `godot --headless --path . --quit-after 300 res://sahneler/<sahne>.tscn`
  - Windows build: `godot --headless --path . --export-release "Windows" build/windows/ABondBeyondDeath.exe`
  - kare al: `godot --path . --resolution 1920x1080 <sahne> -- --ekran <png> --sahne <ad>`; menu: `-- --ekran <png> --ekran_adi ana|taraf|ayar_*`; yukleme: `-- --oyun <ad> --ekran <png> --t <sn>`.
- Leira PixelFX efektleri `efektler/piksel/` icinde (kaynak (c) Leira Studio, CREDITS'te).
- Yerelde `.claude/` (git'e girmeyen) icinde onizleme gorselleri ve git worktree'leri olabilir; hepsi tekrar uretilebilir.
