# Kingdom Jam 2026 - Proje Kurallari

4 kisilik takim, 48 saatlik game jam. Teslim: Pazar 18.30. Kurallar icin README.md'ye bak.

## Teknik
- Motor: Godot 4.7.2 stable. Herkes ayni surumu kullanir.
- Dil: sadece GDScript (C# web export'ta calismaz). Hedef: WebGL export, itch.io.
- Proje kokunde `project.godot`. Klasorler: `scenes/`, `scripts/`, `assets/art/`, `assets/audio/`, `ui/`.
- Dosya isimleri snake_case, sahneler kucuk tutulur (oyuncu, dusman, UI ayri sahne).
- Ayni .tscn dosyasini ayni anda iki kisi duzenlemez. Herkes kendi branch'inde calisir, `main` her zaman acilan bir oyun olmali.
- Her ozellikten sonra oyunu calistirip dene. Pazar 12.00'den sonra yeni ozellik eklenmez, sadece hata duzeltme ve polish.

## Is bolumu
- Oyun fikri, mekanikler, gorsel yon, ses ve muzik takima aittir. Claude kodlama, hata ayiklama ve teknik polish (shader, partikul, ekran sallanmasi, denge) icin yardim eder.
- Fikir belirsizse tahmin etme, takima sor.

## Commit
- Kisa ve aciklayici commit mesajlari. Commit mesajlarina `Co-Authored-By` satiri ekleme (takim karari).

## AI kullanim kaydi
- Her AI destekli degisiklikten sonra `AI_USAGE.md` dosyasina tek satir ekle: ne, hangi dosya, kim yaptirdi.
- Bu dosya dogru tutulur. AI kullanimini asla eksik veya yanlis yazma, jam kurallari beyan disi kullanimi diskalifiye sayar.
- Harici asset (gorsel, ses, font, kutuphane) `CREDITS.md` dosyasina kaynak ve lisansiyla yazilir.
