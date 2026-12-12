class_name ArenaNesnesi
extends RefCounted

# Son Savas arena nesnesi (ortak: iki ruh da tetikler). Tetikleyenin RAKIP sovalyesini etkiler.
# Takim karari (12 Aralik): dag karsiliklari; mekanik ve denge eskisiyle ayni, kod adlari kaldi.
# KOVAN : kenarda RUZGAR BORUSU (tas boynuz). Uyari, sonra terasin icine dogru sert esinti seridi
#         (bir kez hasar + serit yonunde itme).
# SARKAC: iki direk arasinda, terasi ortadan boydan boya gecen asili TAPINAK CANI. Uyari, sonra
#         can hatti bastan sona gecer (hasar, itme, sersemletme). Sonraki tetikte geri doner.
# DIKEN : yerde buz plakasi; tetiklenince BUZ DIKENLERI cikar (ustundeki rakip yavaslar, saniyede hasar).
# Durumlar: hazir -> uyari -> etkin -> hazir (bekleme ayri sayilir).

enum Tur { KOVAN, SARKAC, DIKEN }
const TUR_ADLARI := ["ruzgar_borusu", "can_sarkaci", "buz_dikeni"]

var tur := 0
var u := 0.0                      # merkez (kovan: kovanin kendisi; sarkac: hat ortasi; diken: plaka)
var v := 0.0
var yon := Vector2.ZERO           # kovan: seridin yonu (merkeze dogru); sarkac: hattin yonu (uc0 -> uc1)
var uclar: Array = []             # sarkac: iki direk (Vector2)
var durum := "hazir"              # hazir, uyari, etkin
var t := 0.0                      # bu durumda gecen sure
var bekleme := 0.0
var takim := -1                   # son tetikleyen
var vurulanlar: Array = []        # bu tetikte etkilenen sovalyeler (kovan/sarkac: bir kez)
var sarkac_yer := 0.0             # agirligin hattaki yeri: 0 = uc0, 1 = uc1
var _sarkac_bas := 0.0
var _sarkac_hedef := 1.0

# Bu karenin olaylari (son_savas.gd sinyale cevirir)
var uyari_basladi := false
var etkin_basladi := false

func _init(p_tur: int, p: Vector2) -> void:
	tur = p_tur
	u = p.x
	v = p.y

static func kovan(p: Vector2) -> ArenaNesnesi:
	var n := ArenaNesnesi.new(Tur.KOVAN, p)
	n.yon = -p.normalized()
	return n

static func sarkac(a: Vector2, b: Vector2) -> ArenaNesnesi:
	var n := ArenaNesnesi.new(Tur.SARKAC, (a + b) * 0.5)
	n.uclar = [a, b]
	n.yon = (b - a).normalized()
	return n

static func diken(p: Vector2) -> ArenaNesnesi:
	return ArenaNesnesi.new(Tur.DIKEN, p)

# Ruhun yaklasip Carpi ile tetikledigi noktalar
func tetik_noktalari() -> Array:
	if tur == Tur.SARKAC:
		return uclar
	return [Vector2(u, v)]

func tetik_uzakligi(p: Vector2) -> float:
	var en := INF
	for q in tetik_noktalari():
		en = minf(en, p.distance_to(q))
	return en

func tetiklenebilir() -> bool:
	return durum == "hazir" and bekleme <= 0.0

func tetikle(p_takim: int, d: SavasDenge) -> void:
	takim = p_takim
	bekleme = d.nesne_beklemesi
	vurulanlar.clear()
	t = 0.0
	if tur == Tur.DIKEN:
		durum = "etkin"
		etkin_basladi = true
	else:
		durum = "uyari"
		uyari_basladi = true
		if tur == Tur.SARKAC:
			_sarkac_bas = sarkac_yer
			_sarkac_hedef = 1.0 if sarkac_yer < 0.5 else 0.0

func uyari_suresi(d: SavasDenge) -> float:
	match tur:
		Tur.KOVAN:
			return d.kovan_uyari
		Tur.SARKAC:
			return d.sarkac_uyari
	return 0.0

func etkin_suresi(d: SavasDenge) -> float:
	match tur:
		Tur.KOVAN:
			return d.kovan_alev_suresi
		Tur.SARKAC:
			return d.sarkac_gecis
	return d.diken_suresi

func guncelle(dt: float, d: SavasDenge) -> void:
	uyari_basladi = false
	etkin_basladi = false
	bekleme = maxf(0.0, bekleme - dt)
	if durum == "hazir":
		return
	t += dt
	if durum == "uyari" and t >= uyari_suresi(d):
		durum = "etkin"
		t -= uyari_suresi(d)
		etkin_basladi = true
	if durum == "etkin":
		if tur == Tur.SARKAC:
			sarkac_yer = lerpf(_sarkac_bas, _sarkac_hedef, clampf(t / d.sarkac_gecis, 0.0, 1.0))
		if t >= etkin_suresi(d):
			durum = "hazir"
			t = 0.0
			if tur == Tur.SARKAC:
				sarkac_yer = _sarkac_hedef

# Kovan seridinin dunya kutusu (eksenlere hizali: kovanlar dort ana yonde)
func serit_kutusu(d: SavasDenge) -> Rect2:
	var bas := Vector2(u, v) + yon * d.kovan_yaricapi
	var son := bas + yon * d.kovan_serit_boyu
	var yan := Vector2(-yon.y, yon.x) * d.kovan_serit_eni * 0.5
	var r := Rect2(bas + yan, Vector2.ZERO).expand(bas - yan).expand(son + yan).expand(son - yan)
	return r

func agirlik() -> Vector2:
	return (uclar[0] as Vector2).lerp(uclar[1], sarkac_yer)

# p noktasi (sovalye ayagi) su an etki alaninda mi
func kapsar(p: Vector2, d: SavasDenge) -> bool:
	if durum != "etkin":
		return false
	match tur:
		Tur.KOVAN:
			return serit_kutusu(d).grow(d.sovalye_yaricapi * 0.5).has_point(p)
		Tur.SARKAC:
			return p.distance_to(agirlik()) <= d.sarkac_eni + d.sovalye_yaricapi
		Tur.DIKEN:
			return p.distance_to(Vector2(u, v)) <= d.diken_yaricapi
	return false

# Etkinin ilerleme orani (cizim icin) 0..1
func oran(d: SavasDenge) -> float:
	if durum == "uyari":
		return clampf(t / maxf(uyari_suresi(d), 0.001), 0.0, 1.0)
	if durum == "etkin":
		return clampf(t / maxf(etkin_suresi(d), 0.001), 0.0, 1.0)
	return 0.0

# Sarkac: agirligin bu gecisteki hareket yonu (itme yonu)
func gecis_yonu() -> Vector2:
	return yon if _sarkac_hedef > _sarkac_bas else -yon
