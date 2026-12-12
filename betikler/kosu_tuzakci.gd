class_name KosuTuzakci
extends RefCounted

# Hayat Kosusu tuzakcisi: sovalye ruhu (takim karari: roller ters doner; ucan HAYALET sovalye: ici bos,
# yari saydam zirh, parlayan gozler, belden asagisi duman). Sol cubukla serbest ucar (denge.ucus_hizi, aninda
# hizlanir), engellerden etkilenmez.
# Bolunmus ekran (takim karari): tuzakci her an bir koprunun (oda) yarisindadir. Baslangicta RAKIP
# koprudedir; yarinin ic kenarindan (ekranin ortasi) gecerek esinin koprusune (obur yariya) gecer.
# Carpi: RAKIP koprudeyken menzildeki (denge.basma_menzili) en yakin dugmenin tuzagini calistirir.
# Kare: rakip koprude RUH HAMLESI (cubuk yonune ~6 m kisa isinlanma, ~1,2 sn bekleme); esinin
#   koprusunde YARDIM (kilit ya da dusen esi yakalama; ortak uzun bekleme).
# Basma ve yardim kurallari oyunda (hayat_kosusu.gd), cunku iki seridi ve parkuru bilmek gerekir.

var takim := 0
var oda := 1                   # bulundugu kopru / ekran yarisi (0 sol, 1 sag)
var u := 0.0
var v := 0.0
var z := 2.2
var yon := PI * 0.5
var faz := 0.0                 # suzulme / duman dalgasi
var hiz := Vector2.ZERO
var durum := "bekle"           # bekle, ucus, bas, yardim, bosa, hamle
var poz_kalan := 0.0           # bas / yardim / bosa pozunun kalan suresi
var yardim_bekleme := 0.0
var yardim_hedef := Vector3.ZERO   # yardim isiginin gittigi yer (cizim)
var hamle_kalan := 0.0
var hamle_bekleme := 0.0
var hamle_yonu := Vector2.ZERO
var iz: Array = []             # son konumlar (hizli ucusta silik goruntuler) {u, v, z, t}
var yari_gecis_t := 99.0       # son yari degistirmeden bu yana (cizim)
var _saat := 0.0

func _init(p_takim: int) -> void:
	takim = p_takim
	oda = 1 - p_takim

func yerlestir(p_u: float, p_v: float, d: KosuDenge, p_oda := -1) -> void:
	u = p_u
	v = p_v
	z = d.ruh_yuksekligi
	if p_oda >= 0:
		oda = p_oda
	hiz = Vector2.ZERO
	durum = "bekle"
	poz_kalan = 0.0
	yardim_bekleme = 0.0
	hamle_kalan = 0.0
	hamle_bekleme = 0.0
	iz.clear()

func p() -> Vector2:
	return Vector2(u, v)

func rakip_kopruda() -> bool:
	return oda != takim

func guncelle(dt: float, g: Girdi, d: KosuDenge, aktif: bool) -> void:
	faz += dt
	_saat += dt
	yari_gecis_t += dt
	yardim_bekleme = maxf(0.0, yardim_bekleme - dt)
	hamle_bekleme = maxf(0.0, hamle_bekleme - dt)
	poz_kalan = maxf(0.0, poz_kalan - dt)
	z = d.ruh_yuksekligi + sin(faz * 2.1) * 0.08
	if not aktif:
		hiz = Vector2.ZERO
		hamle_kalan = 0.0
		if poz_kalan <= 0.0:
			durum = "bekle"
		_iz_ekle()
		return
	var adim := dt
	if hamle_kalan > 0.0:
		adim = minf(dt, hamle_kalan)      # hamle tam hamle_mesafesi kadar tutar (kare hizindan bagimsiz)
		hamle_kalan -= dt
		hiz = hamle_yonu * d.hamle_hizi()
	else:
		var h := KosuKosucu.dunya_yonu(g.yon())
		hiz = h * d.ucus_hizi
	u += hiz.x * adim
	v += hiz.y * adim
	if hiz.length() > 0.3:
		yon = lerp_angle(yon, atan2(hiz.y, hiz.x), minf(1.0, dt * 10.0))
	if hamle_kalan > 0.0:
		durum = "hamle"
	elif poz_kalan <= 0.0:
		durum = "ucus" if hiz.length() > 0.3 else "bekle"
	_iz_ekle()

# Ruh hamlesi: cubuk yonune (cubuk yoksa baktigi yone) kisa isinlanma. Donus: basladi mi.
func hamle(g: Girdi, d: KosuDenge) -> bool:
	if hamle_bekleme > 0.0 or hamle_kalan > 0.0:
		return false
	var h := KosuKosucu.dunya_yonu(g.yon())
	hamle_yonu = h.normalized() if h.length() > 0.2 else Vector2(cos(yon), sin(yon))
	hamle_kalan = d.hamle_suresi
	hamle_bekleme = d.hamle_beklemesi
	durum = "hamle"
	return true

func poz(ad: String, sure: float) -> void:
	durum = ad
	poz_kalan = sure

func _iz_ekle() -> void:
	iz.append({"u": u, "v": v, "z": z, "t": _saat, "yon": yon})
	while iz.size() > 0 and _saat - float(iz[0]["t"]) > 0.25:
		iz.pop_front()
