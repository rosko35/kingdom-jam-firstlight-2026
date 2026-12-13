class_name KosuTuzak
extends RefCounted

# Hayat Kosusu tuzagi (takim karari: dort tur). Her tuzak bir kayaya bagli, kendi DUGMESI var.
# Durumlar: hazir -> (rakip tuzakci dugmeye basar) uyari -> etkin -> bekleme -> hazir.
# Bekleme etki bitince baslar (VARSAYIM); bekleme suresince tuzak calismaz (kosucunun gecis penceresi).
# Catal yolda iki kolun tuzaklari ayni gruptadir: biri basilinca ikisi de bekler (ortak bekleme).
# Kilit (esin sovalyesinin yardimi): kilitliyken basilamaz; baslamis uyari / etki surer (VARSAYIM).

enum Tur { DUSEN, KUTUK, ALEV, RUZGAR }
const AD := ["dusen_kaya", "kutuk", "ruh_alevi", "ruzgar"]

var tur := Tur.DUSEN
var serit := 0                 # hangi kopru (= kosan takim)
var sira := 0                  # seritteki sirasi
var kaya := 0                  # parkur kaya indeksi
var dugme := Vector3.ZERO      # dugmenin serit merkezine gore yeri (u_rel, v, z)
var grup := -1                 # catal grubu (-1 yok)
var kol := ""                  # catal kolu: "sol" / "sag"
var yon := Vector2.ZERO        # ruzgar: firlatma yonu (u, v); kutuk: x = savrulma yonu (+1 / -1)

var durum := "hazir"
var t := 0.0                   # bu durumda gecen sure
var bekleme_kalan := 0.0
var bekleme_toplam := 0.0      # bu beklemenin tam suresi (cizim orani; 0 = tuzak_beklemesi)
var kilit_kalan := 0.0
var isabet := false            # bu calismada kosucuyu etkiledi mi
var basan := -1                # basan tuzakcinin takimi
var etkin_basladi := false     # bu karede etkin oldu (ruzgar tek atim, kaya dusmesi sarsintisi)

func _init(p_tur: int, p_kaya: int, p_dugme: Vector3) -> void:
	tur = p_tur
	kaya = p_kaya
	dugme = p_dugme

func ad() -> String:
	return AD[tur]

func kopya() -> KosuTuzak:
	var k := KosuTuzak.new(tur, kaya, dugme)
	k.grup = grup
	k.kol = kol
	k.yon = yon
	return k

func sifirla() -> void:
	durum = "hazir"
	t = 0.0
	bekleme_kalan = 0.0
	bekleme_toplam = 0.0
	kilit_kalan = 0.0
	isabet = false
	basan = -1
	etkin_basladi = false

func kilitli() -> bool:
	return kilit_kalan > 0.0

# Basilinca uyariya gecer (basilabilirlik grup kuraliyla birlikte parkurda denetlenir)
func bas(takim: int) -> void:
	durum = "uyari"
	t = 0.0
	isabet = false
	basan = takim

# Ortak bekleme: grubun obur kolu basilinca bu kol da bekler (calismadan)
func grup_beklet(sure: float) -> void:
	if durum == "hazir" or durum == "bekleme":
		durum = "bekleme"
		bekleme_kalan = maxf(bekleme_kalan, sure)
		t = 0.0

# Kandirma odulu (13 Aralik, Emre karari): bosa giden tuzagin beklemesi uzar (grubun obur kolu da).
func beklemeyi_uzat(sure: float) -> void:
	grup_beklet(sure)
	if durum == "bekleme":
		bekleme_toplam = maxf(bekleme_toplam, sure)

# Durum ilerletme. Donus: bu karenin olaylari ("etkin", "bitti", "hazir").
func guncelle(dt: float, d: KosuDenge) -> Array:
	var olaylar := []
	etkin_basladi = false
	kilit_kalan = maxf(0.0, kilit_kalan - dt)
	t += dt
	match durum:
		"uyari":
			if t >= d.uyari(tur):
				durum = "etkin"
				t -= d.uyari(tur)
				etkin_basladi = true
				olaylar.append("etkin")
		"etkin":
			if t >= d.etki(tur):
				durum = "bekleme"
				t = 0.0
				bekleme_kalan = d.tuzak_beklemesi
				bekleme_toplam = d.tuzak_beklemesi
				if tur == Tur.KUTUK:
					yon.x = -yon.x       # kutuk obur yanda durur; bir sonraki savrulus ters yone
				olaylar.append("bitti")
		"bekleme":
			bekleme_kalan -= dt
			if bekleme_kalan <= 0.0:
				bekleme_kalan = 0.0
				durum = "hazir"
				t = 0.0
				olaylar.append("hazir")
	return olaylar

# Durumun ilerleme orani 0..1 (cizim)
func oran(d: KosuDenge) -> float:
	match durum:
		"uyari":
			return clampf(t / d.uyari(tur), 0.0, 1.0)
		"etkin":
			return clampf(t / d.etki(tur), 0.0, 1.0)
		"bekleme":
			return clampf(1.0 - bekleme_kalan / maxf(bekleme_toplam if bekleme_toplam > 0.0 else d.tuzak_beklemesi, 0.01), 0.0, 1.0)
	return 0.0

# Dusen kaya: kaya ustunun inis miktari (m, >= 0)
func kaya_inisi(d: KosuDenge) -> float:
	if tur != Tur.DUSEN:
		return 0.0
	match durum:
		"uyari":
			return 0.0
		"etkin":
			if t < d.dusen_cokme:
				var k := t / d.dusen_cokme
				return d.dusen_derinlik * k * k
			var kalan := d.dusen_etki - t
			if kalan < d.dusen_yukselme:
				var k2 := clampf(kalan / d.dusen_yukselme, 0.0, 1.0)
				return d.dusen_derinlik * (1.0 - (1.0 - k2) * (1.0 - k2))
			return d.dusen_derinlik
	return 0.0

# Uyarida kaya titrer (yalniz cizim; kosucuyu etkilemez)
func titreme(zaman: float) -> float:
	if durum == "uyari" and tur == Tur.DUSEN:
		return sin(zaman * 70.0) * 0.06
	return 0.0

# Kutuk sarkacinin aci orani: -1 (bir yan) .. +1 (obur yan). Durgunken kayanin bir yaninda yukarida
# bekler (yolu kapatmaz); uyarida biraz daha geri cekilir ve titrer; etkide obur yana savrulur ve
# orada kalir (yon.x her calismada doner: geri donerken kosucunun icinden gecmez).
func kutuk_aci(d: KosuDenge, zaman := 0.0) -> float:
	var s := signf(yon.x) if yon.x != 0.0 else 1.0
	match durum:
		"uyari":
			var k := clampf(t / d.kutuk_uyari, 0.0, 1.0)
			return -s * (1.0 + 0.10 * k) + sin(zaman * 60.0) * 0.02
		"etkin":
			var k2 := clampf(t / d.kutuk_etki, 0.0, 1.0)
			return -s * cos(k2 * PI)
	return -s
