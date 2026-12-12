# AI Kullanim Beyani

Genel ozet (jam sonunda Google Forms'a bu bilgiyi gireriz):

- Oyun fikri, mekanikler, bolum tasarimi, sanat, ses ve muzik: takima ait.
- Kod: buyuk olcude Claude (Claude Code) ile yazildi, takim inceledi ve test etti.

## Kayit (her satir: tarih - ne yapildi - dosya - kim yaptirdi)

| Tarih/saat | Ne | Dosya | Kim |
|---|---|---|---|
| 2026-12-11 22:59 | Alev Diyari yapim plani (takimin docx belgesi) Claude ile CLAUDE.md'ye aktarildi; plana baglilik kurali ve acik noktalar listesi eklendi | CLAUDE.md | Ali |
| 2026-12-11 23:04 | origin/ali dali (Alev Diyari plani) main'e birlestirildi, cakisma yok | CLAUDE.md, AI_USAGE.md | Emre |
| 2026-12-11 23:09 | Izometrik gorunum takim karari olarak islendi, ilgili acik nokta silindi | CLAUDE.md | Ali |
| 2026-12-11 23:12 | origin/ali (izometrik karari) main'e birlestirildi; AI_USAGE.md cakismasi iki satir da korunarak cozuldu | CLAUDE.md, AI_USAGE.md | Emre |
| 2026-12-11 23:15 | Rol atamalari (A/B Emre, C Kaan, D Emir) ve kendini tanitma kurali eklendi, ilgili acik nokta silindi | CLAUDE.md | Ali |
| 2026-12-11 23:16 | Rol duzeltmesi: B rolu Ali, A rolu Emre | CLAUDE.md | Ali |
| 2026-12-11 23:17 | Rol duzeltmesi: A ve B Emre, Ali sadece kontrol | CLAUDE.md | Ali |
| 2026-12-11 23:37 | Asama 0: pencere 1920x1080 ve carpisma katmani adlari (1-6) eklendi; .gitignore'a build/ ve export/ eklendi (Claude, Haiku alt ajani ile; ayarlar penceresiz Godot ile dogrulandi) | project.godot, .gitignore | Emre |
| 2026-12-11 23:38 | Asama 0: klasorler olusturuldu (scenes, scripts, assets/art, assets/audio, ui; her birinde .gitkeep); Ingilizce klasor adi karari CLAUDE.md'ye islendi, ilgili acik nokta silindi (Claude, Haiku alt ajani ile) | CLAUDE.md, scenes/, scripts/, assets/, ui/ | Emre |
| 2026-12-11 23:40 | emre dali (Asama 0) main'e birlestirildi, cakisma yok | AI_USAGE.md | Emre |
| 2026-12-12 00:06 | Asama 1 gri kutu prototip: denge dosyasi, cihaz numarali girdi, kapsul sovalye (kosu, sicrama, atilma), kure ruh (ucus, 12 m bag, sondurme), alev duvari, serit, izometrik kamera ve ana sahne yazildi (Claude, Sonnet alt ajani ile); seritler arasi duvar cakismasi bulunup 1 m boslukla duzeltildi; olcumler enjekte girdili Godot testiyle dogrulandi, gercek kolla denenmedi | denge.tres, scripts/*.gd, scenes/*.tscn, project.godot | Emre |
| 2026-12-12 00:56 | emre dali (Asama 1 gri kutu prototip) main'e birlestirildi, cakisma yok | AI_USAGE.md | Emre |
| 2026-12-12 03:04 | ASCII sovalye gorunum denemesi: Ali'nin gonderdigi 2B ASCII sprite paketi (bekleme, yuruyus) silinebilir tek klasor olarak baglandi; mevcut dosyalar degismedi (Claude, Sonnet alt ajani ile; ekran goruntusuyle denetlendi) | ascii_deneme/ | Emre |
| 2026-12-12 03:10 | ASCII sovalye denemesi ikinci taslakla (yeni.zip) guncellendi: ilk taslagin sprite ve .tres dosyalari silindi, yeni dort sayfa kondu, kareler kodla kuruluyor (Claude, Haiku alt ajani ile; ekran goruntusuyle denetlendi) | ascii_deneme/ | Emre |
| 2026-12-12 03:44 | ASCII sovalye denemesi (ikinci taslak) begenilmedi, ascii_deneme/ klasoru silindi; oyun dosyalari degismedi | ascii_deneme/ (silindi) | Emre |
| 2026-12-12 04:12 | Asama 2 cekirdek dongu: odun isi sistemi, odunu sarma, ruh enerjisi/kurtarma/ruzgar, lav, sunaklar, bitis, tur akisi ve puan, kamera takibi, gecici metin gosterge. Ayni is Claude Sonnet ve Opus alt ajanlarina ayri kopyalarda yaptirildi; Emre'nin secimiyle Opus surumu alindi, lavin 32 m kurali Sonnet surumundeki gibi hizlanarak yetisme yapildi (lav_yetisme_hizi varsayimi). Enjekte girdili Godot testleriyle dogrulandi, bu surum gercek kolla denenmedi | scripts/*.gd, scenes/*.tscn, ui/gecici_gosterge.tscn | Emre |
| 2026-12-12 04:28 | Asama 3 engelleri: gayzer, ates topu, yanan kopru, kor yagmuru, kizgin zemin; sondurulen alevin yeniden yanmadan 0,5 sn onceki uyarisi; Odun'a genel isi kaynagi eki; seridin 1. bolumune gecici deneme dizilimi; planda sayisi olmayan engel degerleri denge.gd'ye varsayim olarak eklendi (Claude, Sonnet alt ajani ile; enjekte girdili Godot testleriyle dogrulandi, gercek kolla denenmedi) | scripts/*.gd, scenes/*.tscn | Emre |
| 2026-12-12 04:39 | Kol titresimi olaylari (9.7), kamera sarsintisi, tutusma ve lavda yanmada kisa duraksama, Options ile duraklatma ve kol kopunca duraklama; siddet/sure/esik degerleri denge.gd'ye varsayim olarak eklendi (Claude, Sonnet alt ajani ile; enjekte girdili Godot testleri ve gercek zamanli bir kosuyla dogrulandi, titresimin gercek koldaki hissi denenmedi) | scripts/titresim.gd, scripts/duraksama.gd, scripts/duraklatma.gd, scripts/kamera.gd, scripts/sovalye.gd, scripts/oyuncu_girdisi.gd, scripts/denge.gd, scripts/gecici_gosterge.gd, ui/gecici_gosterge.tscn, scenes/alev_diyari.tscn | Emre |
| 2026-12-12 04:39 | .gitignore'a .claude/worktrees/ eklendi (alt ajanlarin gecici calisma kopyalari depoya girmesin) | .gitignore | Emre |
