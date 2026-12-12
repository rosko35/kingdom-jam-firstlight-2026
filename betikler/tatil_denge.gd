class_name TatilDenge
extends Resource

# Vice City Tatili (3. minigame, puansiz MOLA bolumu) - tum sayisal degerler. Hicbiri koda gomulmez.
# "tarif" = Emre'nin tarifi (takim karari). "VARSAYIM" = tarifte olmayan ya da "varsayim" denen deger.
# Konumlar ekran eksenli metre (a, b): a ekranda saga (+), b derinlik (kameraya dogru, ekranda asagi +).
# Dunya (u, v) = ((a + b) / kok2, (a - b) / kok2); ekranda x = a * olcek, y = b * olcek / 2 - z * 0,866 * olcek.

# Ortak karakter katmani (karakter_katmani.gd) bu alanlara bakar; burada odun yok, yalniz uyum icin.
@export var duman_esigi := 60.0
@export var figur_olcegi := 1.25               # VARSAYIM: sovalye ~125 px boyunda (64 px/m)
@export var figur_hucre_olcegi := 1.125        # VARSAYIM: figur hucresi 3,6 x 6 px (plandaki karakter hucresi)
@export_range(0, 2) var karakter_belirginlik := 2
@export var ruh_olcegi := 1.2                  # VARSAYIM: ruh figuru (Olum Dansi ruhu) buyutme
@export var ruh_yuksekligi := 1.05             # VARSAYIM: ruhun suzuldugu yukseklik (m)

@export_group("Akis")
@export var giris_suresi := 3.0                # tarif: 3 sn giris (cadinin talimati yerine kisa yazi)
@export var ipucu_suresi := 5.0                # VARSAYIM (diger oyunlar gibi): ilk 5 sn tus ipuclari
@export var tamam_suresi := 4.0                # VARSAYIM: "GOREV TAMAM" seridi ve sevinc, sonra sonuc ekrani
@export var yeniden_bekleme := 0.8             # VARSAYIM: sonuc ekraninda Carpi bu kadar sonra yeniden baslatir

@export_group("Harita (VARSAYIM; cizim ve sinirlar)")
@export var kamera_olcek := 64.0               # VARSAYIM: SABIT olcek (px/m); butun harita tek kadrajda
@export var kamera_kayma := Vector2(960.0, 520.0)   # VARSAYIM: (a, b) = (0, 0) noktasinin ekran yeri (tam piksel)
@export var sovalye_alani := Rect2(-11.5, -3.6, 23.0, 15.4)    # VARSAYIM: sovalyenin yuruyebildigi (a, b) alan
@export var ruh_alani := Rect2(-13.0, -7.0, 26.0, 20.0)        # VARSAYIM: ruhun ucabildigi alan
@export var ufuk_b := -10.7                    # VARSAYIM: denizin ufku (b), otesi gok
@export var kiyi_b := -7.25                    # VARSAYIM: deniz / kum siniri
@export var aciklik_b := -3.5                  # VARSAYIM: kum / cimenli aciklik siniri
@export var orman_b := 12.9                    # VARSAYIM: on taraftaki orman siniri
# Dukkanlar (a, b): tezgah (u, v) eksenli kutu, yari en dukkan_yari m. On nokta tezgahin onunde (b + dukkan_on).
@export var cicekci_yeri := Vector2(-5.5, -5.6)     # VARSAYIM: Kanzi'nin cicekcisi (solda)
@export var kolyeci_yeri := Vector2(5.5, -5.6)      # VARSAYIM: Indy'nin kolyecisi (sagda)
@export var dukkan_yari := 1.0                 # VARSAYIM: tezgah (u, v) yari eni
@export var tezgah_boyu := 1.0                 # VARSAYIM: tezgah yuksekligi (m)
@export var tente_boyu := 3.1                  # VARSAYIM: tente alt yuksekligi (m)

# --- renk: dogal renk + renk derecelendirme + neon isik (takim karari, Emre 13 Aralik; sayilar VARSAYIM) ---
@export_range(0.0, 1.0) var renk_tonlama := 0.45      # split-toning gucu (0 = ham dogal renk)
@export_range(0.0, 1.0) var figur_tonlama := 0.12    # figur katmaninin kendi (zayif) derecelendirmesi; takim renkleri canli kalsin (Emre 13 Aralik)
@export var figur_isigi := 2.1                # figur parlakligi (karakter_katmani _isik; eskiden 1,32: figurler kara gorunuyordu)
@export var ruh_ton := 0.8                    # ruh harf ve dolgusunun takim renginin acik tonuna kayma orani (gri degil)
@export var ruh_dolgu := 0.85                 # ruhun ic dolgusu takim renginin acik tonunun bu kati (acik, hafif parlak)
@export_range(0.0, 1.0) var figur_dolgu := 0.72  # figur ic dolgusunun renk carpani (karakter_katmani; ortak varsayilan 0,3 kara gosteriyordu)
@export var zemin_isigi := 1.3                # oynanis alani (aciklik, orman zemini, calilar) ek aydinlatma; kumsal kadar acik
@export var altin_capi := 30.0                # altin paranin ekrandaki capi (px)
@export var ortam_isigi := 0.78               # alacakaranlik ortam isigi
@export var doygunluk_siniri := 0.6           # buyuk yuzeylerde derecelendirme sonrasi doygunluk ust siniri
@export var tabela_isigi := Vector3(4.2, 1.1, 1.6)  # yaricap (m), guc, isigin yerden yuksekligi (m; zemine havuz dussun)
@export var tabela_renkleri: Array[Color] = [Color("#C9349B"), Color("#F87572")]   # cicekci macenta, kolyeci pembe-turuncu
# palmiye dibi lambalari: (a, b, yaricap, guc)
@export var lambalar: Array[Vector4] = [Vector4(-12.9, -0.6, 3.0, 0.55), Vector4(12.9, 0.4, 3.0, 0.55),
	Vector4(-13.1, 6.2, 3.0, 0.5), Vector4(13.0, 6.8, 3.0, 0.5)]
@export var lamba_rengi := Color("#F36A78")
@export var altin_isigi := Vector2(1.3, 0.55)   # altinin cevresine dusen sicak isik: yaricap (m), guc (okunurluk)
@export var dukkan_on := 2.05                  # VARSAYIM: satin alma noktasi tezgah merkezinin bu kadar onunde (b)
@export var dukkan_carpisma := 1.75            # VARSAYIM: sovalye tezgahin merkezine bundan yakin olamaz (m)
# Palmiyeler (a, b, govde boyu, egim yonu): kenarlarda ve kumda. Cizim; sovalye govdeye carpar (0,35 m).
@export var palmiyeler: Array[Vector4] = [
	Vector4(-12.6, -6.3, 3.3, -1.0), Vector4(-9.4, -6.8, 2.9, 1.0), Vector4(9.6, -6.7, 3.0, -1.0),
	Vector4(12.7, -6.2, 3.4, 1.0), Vector4(-13.9, -0.8, 3.2, -1.0), Vector4(13.9, 0.2, 3.1, 1.0),
	Vector4(-14.1, 6.2, 3.3, 1.0), Vector4(14.0, 6.8, 3.2, -1.0)]
@export var palmiye_carpisma := 0.35           # VARSAYIM
# Calilar (a, b, yaricap, boy): ondeki orman siniri. Cizim.
@export var calilar: Array[Vector4] = [
	Vector4(-12.4, 13.4, 1.1, 0.9), Vector4(-9.0, 14.2, 1.3, 1.0), Vector4(-5.2, 13.8, 1.0, 0.8),
	Vector4(-1.6, 14.6, 1.2, 0.9), Vector4(2.2, 13.9, 1.1, 1.0), Vector4(5.8, 14.5, 1.3, 0.9),
	Vector4(9.4, 13.7, 1.0, 0.8), Vector4(12.8, 14.3, 1.2, 1.0)]

@export_group("Baslangic (VARSAYIM)")
@export var sovalye_baslangic := Vector2(-1.4, 9.0)    # mavi; kirmizi aynalanir (a -> -a)
@export var ruh_baslangic := Vector2(-3.0, 8.4)

@export_group("Hareket")
@export var sovalye_hizi := 4.6                # VARSAYIM: m/sn
@export var ruh_hizi := 6.0                    # VARSAYIM: m/sn
@export var sovalye_yaricap := 0.4             # VARSAYIM: carpisma (dukkan, palmiye); oyuncular arasi carpisma YOK (tarif)

@export_group("Altin")
@export var altin_sayisi := 6                  # VARSAYIM (Emre 13 Aralik): haritada ayni anda duran altin (iki takim ortak)
@export var altin_yeniden := 2.0               # VARSAYIM (Emre 13 Aralik): alinan altin bu kadar sonra baska yerde cikar (sn)
@export var altin_alani := Rect2(-11.0, -2.6, 22.0, 14.2)   # VARSAYIM: altinlarin ciktigi (a, b) alan
@export var altin_arasi := 2.6                 # VARSAYIM: iki altin arasi en az (m)
@export var altin_dukkan_payi := 3.0           # VARSAYIM: dukkan on noktasina en az (m)
@export var altin_alma := 0.95                 # VARSAYIM: ruh bu kadar yakina gelince alir (m, yatay)
@export var ruh_tasima := 3                    # tarif onerisi: ruh en cok 3 altin tasir
@export var aktarma_menzili := 1.9             # VARSAYIM: ruh sovalyeye bu kadar yakinken altin ona akar (m)
@export var aktarma_suresi := 0.35             # VARSAYIM: akan altinin ucus suresi (cizim)

@export_group("Dukkan ve hediye")
@export var cicek_fiyati := 3                  # TAKIM KARARI (Emre 13 Aralik)
@export var kolye_fiyati := 3                  # TAKIM KARARI (Emre 13 Aralik)
@export var satin_alma_menzili := 1.6          # VARSAYIM: sovalye on noktaya bu kadar yakinken Carpi = satin al (m)
@export var verme_menzili := 2.3               # VARSAYIM: sovalye ruhuna bu kadar yakinken Carpi = hediyeyi ver (m)
@export var maskot_selam_menzili := 4.0        # VARSAYIM: sovalye bu kadar yaklasinca maskot el sallar (m)
@export var maskot_satis_suresi := 1.6         # VARSAYIM: satista basparmak / gulen yuz (sn)
@export var maskot_red_suresi := 1.4           # VARSAYIM: altin yetmeyince saskin / somurtuk (sn)
@export var sevinc_suresi := 1.6               # VARSAYIM: hediye alan ruhun sevinc pozu (sn)
@export var yazi_suresi := 1.3                 # VARSAYIM: sovalye ustundeki kisa yazi (sn)

@export_group("Titresim (zayif, guclu, sure)")
@export var titresim_altin := Vector3(0.15, 0.0, 0.05)       # VARSAYIM: ruh altin aldi
@export var titresim_aktarma := Vector3(0.2, 0.1, 0.08)      # VARSAYIM: altin sovalyeye akti (ikisine)
@export var titresim_satis := Vector3(0.35, 0.3, 0.15)       # VARSAYIM
@export var titresim_yetmedi := Vector3(0.0, 0.5, 0.12)      # VARSAYIM
@export var titresim_hediye := Vector3(0.5, 0.4, 0.3)        # VARSAYIM: ikisine
@export var titresim_tamam := Vector3(0.6, 0.6, 0.5)         # VARSAYIM: dordune

func fiyat(urun: String) -> int:
	return cicek_fiyati if urun == "cicek" else kolye_fiyati
