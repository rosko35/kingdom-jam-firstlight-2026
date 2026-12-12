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
| 2026-12-12 00:12 | Claude ile CLAUDE.md, README.md, GDD.md okunup proje kurallari ozetlendi (dosya degisikligi yok) | CLAUDE.md, README.md, GDD.md | Emirhan |
| 2026-12-12 00:12 | Claude ile git durumu kontrol edildi; yerel main origin/main'e ileri saralarak guncellendi (5 commit, force yok) | - (git) | Emirhan |
| 2026-12-12 00:12 | Claude ile emirhan-ozellik dali main'e ileri sarildi (dal zaten vardi, kendi commiti yoktu) | - (git) | Emirhan |
| 2026-12-12 00:12 | Claude ile eski emirhan-test dali yerelde silindi (origin'deki dal duruyor) | - (git) | Emirhan |
| 2026-12-12 00:12 | Claude ile git kullanici ayarlari goruntulendi, degistirilmedi | - (git) | Emirhan |
| 2026-12-12 00:12 | Claude ile bu kayit satirlari eklendi | AI_USAGE.md | Emirhan |
| 2026-12-12 00:15 | Claude ile origin/emirhan-test dali Emirhan'in onayiyla uzaktan silindi | - (git) | Emirhan |
| 2026-12-12 00:19 | Claude ile emirhan-ozellik guncel main'e getirildi; AI_USAGE.md stash cakismasi Emirhan'in onayiyla iki taraf da korunarak cozuldu | AI_USAGE.md | Emirhan |
| 2026-12-12 00:37 | Asama 0 (D): ses veri yollari Muzik, Efekt, Ortam (Master'a bagli) Claude ile olusturuldu, Godot 4.7.2 headless ile yuklendigi dogrulandi | default_bus_layout.tres | Emirhan |
| 2026-12-12 00:45 | Claude ile guncel main (Emre Asama 0) emirhan-ozellik'e birlestirildi; AI_USAGE.md cakismasi Emirhan'in onayiyla iki taraf da korunarak cozuldu | AI_USAGE.md | Emirhan |
| 2026-12-12 00:47 | D: ses_calar.gd (SesCalar) Claude ile yazildi: cesitlerden rastgele secim, perde +-%10, seride gore sol/sag kaydirma; kaydirma icin EfektSol/EfektSag bus'lari (AudioEffectPanner, pan -0.3/+0.3) eklendi; Godot 4.7.2 headless testlerle dogrulandi | scripts/ses_calar.gd, default_bus_layout.tres | Emirhan |
| 2026-12-12 02:09 | Claude ile guncel main (Emre Asama 1) emirhan-ozellik'e birlestirildi; AI_USAGE.md cakismasi Emirhan'in onayiyla iki taraf da korunarak cozuldu | AI_USAGE.md | Emirhan |
| 2026-12-12 02:09 | D: Emirhan'in sectigi 4 yer tutucu ses (adim x2 Kenney, sondurme ve tutusma Pixabay) assets/audio/'ya kopyalanip yeniden adlandirildi, CREDITS.md dolduruldu; sesler SesCalar uzerinden Godot 4.7.2 headless ile calistirilarak dogrulandi (sesler dinlenmedi) | assets/audio/*, CREDITS.md | Emirhan |
| 2026-12-12 04:02 | D: Asama 2 icin Emirhan'in sectigi 8 Pixabay sesi (odun_yanma_sayaci, odun_kurtarildi, odun_yandi, geri_sayim, basla, lav_gurleme, sunak_yandi, bitise_varis) assets/audio/'ya kopyalandi; basla (8 sn -> 2 sn) ve odun_yandi (17 sn -> 3 sn) Claude ile ffmpeg kullanilarak kisaltildi ve sonuna sonme (fade-out) eklendi; CREDITS.md guncellendi; sesler SesCalar uzerinden Godot 4.7.2 headless ile calistirilarak dogrulandi (sesler dinlenmedi) | assets/audio/*, CREDITS.md | Emirhan |
| 2026-12-12 04:04 | D: sure kurallarina uymak icin tutusma_1 (2,4->1,5 sn), odun_kurtarildi (2,3->1,5 sn), sunak_yandi (2,1->1,5 sn) ve odun_yandi (3->2 sn) Claude ile ffmpeg kullanilarak kisaltildi, sonlarina sonme eklendi; sesler dinlenmedi, Godot 4.7.2 headless ile yukleme ve calma dogrulandi | assets/audio/tutusma_1.mp3, odun_kurtarildi.mp3, sunak_yandi.mp3, odun_yandi.mp3 | Emirhan |
| 2026-12-12 04:08 | D: dongu sesleri lav_gurleme ve odun_yanma_sayaci Claude ile ffmpeg kullanilarak mp3'ten ogg'ye cevrildi ve loop=true yapildi (plan dongulerin .ogg olmasini istiyor); scripts/ses_bankasi.gd (SesBankasi) yazildi: sesleri adiyla caldirir, SesCalar'i kullanir, dongu ve tur akisi seslerinde perde sabit; Godot 4.7.2 headless testlerle dogrulandi (dongunun 8 sn sonra hala calmasi dahil, sesler dinlenmedi) | assets/audio/lav_gurleme.ogg, odun_yanma_sayaci.ogg, scripts/ses_bankasi.gd, CREDITS.md | Emirhan |
| 2026-12-12 04:18 | D: tum ses isleri denetlendi (git, kurallar, kayitlar, Godot'ta yukleme); ses duzeyleri olculdu (en gur ile en kisik ses arasi yaklasik 30 dB) ve dosyalara dokunmadan ses_bankasi.gd'ye ses basina dB ayari (SES_DB) eklendi; Godot 4.7.2 headless ile test edildi (sesler dinlenmedi, degerler ilk deneme) | scripts/ses_bankasi.gd | Emirhan |
| 2026-12-12 10:17 | D: Tur 1 sesleri (engeller ve lav, 12 Pixabay dosyasi) Emirhan'in indirdigi dosyalardan Claude ile ffmpeg/Python kullanilarak kesildi, adlandirildi, 4 tanesi dongu yapildi (alev_duvari, ates_topu, kizgin_zemin, lav_alarmi; capraz gecis veya duz dongu), kirpilmayi onlemek icin tepe -1,5 dB'ye indirildi, ses basina dB ayarlari SesBankasi'ne eklendi (alev_sondu mevcut sondurme sesini kullanir); CREDITS.md guncellendi; Godot 4.7.2 headless ile 24 sesin yuklenip calmasi ve donguler dogrulandi (sesler dinlenmedi) | assets/audio/*, scripts/ses_bankasi.gd, CREDITS.md | Emirhan |
| 2026-12-12 11:26 | D: Tur 2 sesleri (sovalye, odun, ruh, tur akisi; 16 Pixabay dosyasi) Emirhan'in indirdigi dosyalardan Claude ile ffmpeg/Python kullanilarak kesildi ve adlandirildi; walking-on-wood kaydi 3 tek adima bolundu (adim_tahta_1-3), aci_1/aci_2 ayni seviyeye getirildi, odun_tutme ve ruh_suzulme dongu yapildi, tepeler -1,5 dB'ye indirilerek kirpilma onlendi; 15 yeni ad ve dB ayarlari SesBankasi'ne eklendi; CREDITS.md guncellendi; Godot 4.7.2 headless ile 39 sesin yuklenip calmasi dogrulandi (sesler dinlenmedi) | assets/audio/*, scripts/ses_bankasi.gd, CREDITS.md | Emirhan |
| 2026-12-12 11:39 | D: Tur 3'ten muzik_ana ve zafer_ezgisi: Emirhan'in verdigi 177 sn'lik muzik, vurus zarfi ve benzerlik analiziyle bulunan noktalardan 65 sn'lik dongu olarak Claude ile kesildi (1,5 sn dogrusal gecis, tepe -1,5 dB); zafer sesi 0,5 sn sonme eklenip ogg yapildi; ikisi SesBankasi'nde Muzik bus'ina, sabit perdeyle baglandi (SES_BUS eklendi); CREDITS.md guncellendi; Godot 4.7.2 headless ile dogrulandi (muzik dinlenmedi) | assets/audio/muzik_ana.ogg, zafer_ezgisi.ogg, scripts/ses_bankasi.gd, CREDITS.md | Emirhan |
