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
| 2026-12-12 07:30 | Alev Diyari ilk oynanabilir surum: ASCII izometrik goruntuleyici (golgelendirici + harf atlasi), iki serit ve parkur dizimi, alti engel, lav, sunaklar, 4 kol girdisi, sovalye/ruh kontrolleri, odun isi ve tutusma sistemi, tur akisi ve gostergeler, oynanis dumani testi | betikler/*, efektler/zemin.gdshader, sahneler/alev_diyari.tscn, project.godot | Ali |
| 2026-12-12 07:30 | Takim kararlari CLAUDE.md'ye islendi: gorsel yon ASCII, sovalye kilic/kalkan tasimaz odun sirtta, klasor adlari Turkce, esnetme modu viewport | CLAUDE.md | Ali |
| 2026-12-12 08:10 | Gorsel kalite: alevler yatik kutu yerine gercek dikey sutun olarak ciziliyor (alev duvari, gayzer, ates topu, kor, sunak, yanan odun, lavin on dalgasi); lav yuzeyi koyu kabuk + parlak dikis; sonen alev tuten hendege donuyor; ASCII duman/buhar/kivilcim parcaciklari; ruhun nisan aldigi engel takim renginde cerceveleniyor; odun yanarken basta "ODUN YANIYOR" sayaci | efektler/zemin.gdshader, betikler/karakter_katmani.gd, betikler/ruh.gd, betikler/engel.gd, betikler/parkur.gd, betikler/alev_diyari.gd, betikler/dokular.gd | Ali |
| 2026-12-12 08:40 | Yakindaki gayzer puskurmesi ve kopru cokusu kamerayi sarsip kolu titretiyor; sovalye ve ruh figurleri ayrintilandirildi (migfer+siper+tuy, omuzluk, kemer, eldiven, cizme, uc seritli pelerin, runlu odun ve kayislar; ruha sac, eller, uc kuyruk seridi), uzuvlar derinlige gore siralaniyor ve yonlu kenar isigi aliyor, karakter hucresi 3,2x5,4'e inceltildi; pelerin plandaki gibi takim renginde | betikler/figur.gd, betikler/karakter_katmani.gd, betikler/engel.gd, betikler/alev_diyari.gd | Ali |
| 2026-12-12 09:10 | Tekrar oyna: sonuc ekraninda Carpi, her an U-iki-nokta tusu turu bastan baslatiyor (test kolayligi, planda yok) | betikler/alev_diyari.gd, betikler/arayuz.gd, betikler/karakter_katmani.gd | Ali |
| 2026-12-12 09:45 | Denge: oyun cok kolaydi. Odun isinmasi 60->85, kizgin zemin 15->26, soguma 15->9; alev duvarlari 1,4 m yerine 3 m derin ve seridin ortasini kapatacak sekilde slalom dizildi; bolum aralarindaki olu uzunluklar dolduruldu (42->46 engel); kopruler en cok 5 m (tam hizda gecilebilsin). Olcum: dumduz kosan sovalye once bitiriyordu, simdi 4 kez tutusup 190 m'de yaniyor | betikler/denge.gd, betikler/parkur.gd, betikler/alev_diyari.gd, betikler/otomatik_test.gd, CLAUDE.md | Ali |
| 2026-12-12 10:15 | Denge: ruh enerji dolumu 12->7, sondurme 25->30 (ruh artik her engeli sonduremiyor), lavin ondekine uzakligi 32->24 m. Iki takimli yaris olcumu eklendi: kacinan takim bitiriyor, dumduz giden 190 m'de yaniyor | betikler/denge.gd, CLAUDE.md | Ali |
| 2026-12-12 11:00 | Rekabet: plan 12'deki "karsi seride mudahale" kodlandi (ruh sondurdugu alevin korunu tasir, R2 ile rakip seride 6 sn yasayan alev birakir; kendi seridine birakamaz, kor 10 sn sonra soner). Zorluk: odunu kurtarma beklemesi 4->6 sn, lav bitis hizi 4,6->5,1 m/sn. Puan 3/1/0/2 -> 5/2/0/1. Engel'e omur ve tek-serit destegi, 10 yeni test | betikler/engel.gd, betikler/parkur.gd, betikler/ruh.gd, betikler/denge.gd, betikler/alev_diyari.gd, betikler/figur.gd, betikler/arayuz.gd, betikler/otomatik_test.gd, betikler/yaris_olcumu.gd, CLAUDE.md, README.md | Ali |
| 2026-12-12 11:40 | Zemin, karakter katmani ve arayuz artik kodda degil sahne dosyasinda duruyor (editorde bos gorunmesin diye); betik dugumleri yaratmak yerine baglaniyor, cocuk betiklere oyun==null korumasi eklendi | sahneler/alev_diyari.tscn, betikler/alev_diyari.gd, betikler/karakter_katmani.gd, betikler/arayuz.gd | Ali |
