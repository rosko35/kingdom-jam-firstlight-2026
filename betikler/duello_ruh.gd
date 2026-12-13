class_name DuelloRuh
extends RefCounted

# Duello ruhu (menzilli buyucu): alev topu (Kare), isinlanma (Carpi), kalkan (Daire).
# Suzulur ama kolonlardan ve duvarlardan gecemez. Durum makinesi burada; top / kalkan / hasar duello.gd'de.

const DengeT := preload("res://betikler/duello_denge.gd")
const ArenaT := preload("res://betikler/duello_arena.gd")
const SovalyeT := preload("res://betikler/duello_sovalye.gd")

# --- ortak alanlar (sunum sozlesmesi; DuelloSovalye ile ayni) ---
var takim := 0
var rol := 1                  # 1 ruh
var cihaz := 0
var sira := 0
var u := 0.0
var v := 0.0
var z := 0.0
var hiz := Vector2.ZERO
var yon := Vector2.RIGHT
var can := 75.0
var can_ust := 75.0
var ayakta := true
var durum := "bekle"
var durum_t := 0.0
var durum_sure := 0.0
var dokunulmaz := 0.0
var sendeleme := 0.0
var son_hasar_t := 999.0
var son_hasar_yon := Vector2.ZERO
var yaricap := 0.45
var tampon := {}
var itme_hiz := Vector2.ZERO
var itme_kalan := 0.0
var itme_duvar := false

# --- ruh ---
var mana := 100.0
var mana_ust := 100.0
var atis_bekleme := 0.0
var isinlanma_bekleme := 0.0
var kalkan_bekleme := 0.0
var isinlanma_nereden := Vector2.ZERO
var isinlanma_nereye := Vector2.ZERO

func _init(p_takim: int, p_sira: int, q: Vector2, d: DengeT) -> void:
	takim = p_takim
	sira = p_sira
	u = q.x
	v = q.y
	can = d.ruh_can
	can_ust = d.ruh_can
	mana = d.mana_ust
	mana_ust = d.mana_ust
	yaricap = d.ruh_yaricapi
	yon = Vector2(1.0, 0.0) if p_takim == 0 else Vector2(-1.0, 0.0)
	isinlanma_nereden = q
	isinlanma_nereye = q

func p() -> Vector2:
	return Vector2(u, v)

func yerlestir(q: Vector2) -> void:
	u = q.x
	v = q.y

func tamponda(ad: String, d: DengeT) -> bool:
	return tampon.has(ad) and tampon[ad] <= d.girdi_tamponu

func tuket(ad: String) -> void:
	tampon.erase(ad)

func havada() -> bool:
	return false

func saldiriyor() -> bool:
	return false

# Kaybolmus (isinlanma arasi): hicbir sey isabet etmez
func kayip() -> bool:
	return durum == "isinlan_cik"

# --- vurulma ---

func sendelet(sure: float) -> void:
	if not ayakta or sure <= 0.0:
		return
	if durum == "sersem" and sendeleme >= sure:
		return
	durum = "sendele"
	durum_t = 0.0
	sendeleme = maxf(sendeleme, sure)
	durum_sure = sendeleme

func sersemlet(sure: float) -> void:
	if not ayakta:
		return
	durum = "sersem"
	durum_t = 0.0
	sendeleme = maxf(sendeleme, sure)
	durum_sure = sendeleme

func it(yon_v: Vector2, mesafe: float, sure: float, duvar := false) -> void:
	if mesafe <= 0.0 or yon_v.length() < 0.001:
		return
	itme_hiz = yon_v.normalized() * (mesafe / sure)
	itme_kalan = sure
	itme_duvar = duvar

func dusur() -> void:
	ayakta = false
	can = 0.0
	durum = "yerde"
	durum_t = 0.0
	durum_sure = 0.0
	sendeleme = 0.0
	dokunulmaz = 0.0
	tampon.clear()

func _itme_adimi(dt: float, oyun) -> void:
	if itme_kalan <= 0.0:
		return
	var adim := minf(dt, itme_kalan)
	itme_kalan -= adim
	var arena: ArenaT = oyun.arena
	var s: Array = arena.kaydir(p(), itme_hiz * adim, yaricap)
	yerlestir(s[0])
	var kesilen: float = s[1]
	if kesilen > 0.02:
		var d: DengeT = oyun.denge
		var carpti := itme_duvar and kesilen >= d.duvar_carpma_esigi
		if carpti or kesilen >= d.duvar_carpma_esigi:
			itme_kalan = 0.0
		if carpti:
			itme_duvar = false
			oyun.duvara_carpma(self)
	if itme_kalan <= 0.0:
		itme_duvar = false

func _sayaclar(dt: float, d: DengeT) -> void:
	atis_bekleme = maxf(0.0, atis_bekleme - dt)
	isinlanma_bekleme = maxf(0.0, isinlanma_bekleme - dt)
	kalkan_bekleme = maxf(0.0, kalkan_bekleme - dt)
	dokunulmaz = maxf(0.0, dokunulmaz - dt)
	son_hasar_t += dt
	if ayakta:
		mana = minf(mana_ust, mana + d.mana_dolum * dt)
	for ad in tampon.keys():
		tampon[ad] += dt
		if tampon[ad] > 1.0:
			tampon.erase(ad)

func _serbest() -> void:
	durum = "bekle"
	durum_t = 0.0
	durum_sure = 0.0

# --- ana adim ---

func guncelle(dt: float, cubuk: Vector2, ates_basili: bool, oyun) -> void:
	var d: DengeT = oyun.denge
	var arena: ArenaT = oyun.arena
	_sayaclar(dt, d)
	durum_t += dt
	_itme_adimi(dt, oyun)
	if not ayakta:
		return
	if sendeleme > 0.0:
		sendeleme -= dt
		if sendeleme <= 0.0:
			sendeleme = 0.0
			_serbest()
		return
	var istek := SovalyeT.ekran_yonu(cubuk)
	if durum == "isinlan_cik":
		if durum_t >= durum_sure:
			yerlestir(isinlanma_nereye)
			durum = "isinlan_gel"
			durum_t = 0.0
			durum_sure = d.isinlanma_gelis
			dokunulmaz = maxf(dokunulmaz, d.isinlanma_dokunulmaz)
			oyun.olay("isinlan_gel", self, {"yon": yon})
		return
	var hk := 1.0
	if durum == "atis" or durum == "kalkan_bas" or durum == "isinlan_gel":
		if durum_t >= durum_sure:
			_serbest()
		elif durum != "isinlan_gel":
			hk = d.atis_hiz_carpani
	if istek.length() > 0.05:
		yerlestir(arena.coz(p() + istek * d.ruh_hizi * hk * dt, yaricap))
	if durum == "bekle" or durum == "uc":
		if istek.length() > 0.1:
			yon = istek.normalized()
			durum = "uc"
		else:
			durum = "bekle"
	# --- eylemler ---
	if tamponda("a", d) and _isinlan(istek, oyun):
		return
	if tamponda("daire", d):
		_kalkan(istek, oyun)
	var yeni := tamponda("b", d)
	if (yeni or ates_basili) and atis_bekleme <= 0.0:
		if mana < d.top_mana:
			if yeni:
				tuket("b")
				oyun.olay("mana_yok", self, {})
		else:
			tuket("b")
			_ates(istek, oyun)

func _mana_yok(ad: String, oyun) -> bool:
	tuket(ad)
	oyun.olay("mana_yok", self, {})
	return false

func _isinlan(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if isinlanma_bekleme > 0.0:
		return false
	if mana < d.isinlanma_mana:
		return _mana_yok("a", oyun)
	tuket("a")
	mana -= d.isinlanma_mana
	isinlanma_bekleme = d.isinlanma_bekleme
	var yn := istek.normalized() if istek.length() > 0.1 else yon
	yon = yn
	var arena: ArenaT = oyun.arena
	isinlanma_nereden = p()
	isinlanma_nereye = arena.gecerli_nokta(p() + yn * d.isinlanma_mesafe, yaricap)
	durum = "isinlan_cik"
	durum_t = 0.0
	durum_sure = d.isinlanma_kaybolma
	dokunulmaz = maxf(dokunulmaz, d.isinlanma_kaybolma)
	itme_kalan = 0.0
	oyun.olay("isinlan_cik", self, {"yon": yn})
	oyun.isinlandi.emit(takim)
	return true

func _kalkan(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if kalkan_bekleme > 0.0:
		return false
	if mana < d.kalkan_mana:
		return _mana_yok("daire", oyun)
	tuket("daire")
	mana -= d.kalkan_mana
	kalkan_bekleme = d.kalkan_bekleme
	# Hedef: cubuk varsa cubuk yonu, yoksa bakis yonu kendi sovalyesini gosteriyorsa sovalye; degilse kendisi.
	var hedef = self
	var s = oyun.sovalyeler[takim]
	if s.ayakta:
		var f: Vector2 = s.p() - p()
		var bakis := istek.normalized() if istek.length() > 0.1 else yon
		if f.length() <= d.kalkan_sovalye_menzili and f.length() > 0.01 \
				and absf(bakis.angle_to(f)) <= deg_to_rad(d.kalkan_sovalye_acisi):
			hedef = s
	durum = "kalkan_bas"
	durum_t = 0.0
	durum_sure = d.kalkan_pozu
	oyun.kalkan_ekle(self, hedef)
	return true

func _ates(istek: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	mana -= d.top_mana
	atis_bekleme = d.atis_araligi
	var yn := istek.normalized() if istek.length() > 0.1 else yon
	var h = oyun.nisan_hedefi(self, yn, d.top_menzili, d.nisan_acisi)
	if h != null:
		var f: Vector2 = h.p() - p()
		yn = yn.rotated(yn.angle_to(f) * d.nisan_gucu).normalized()
	yon = yn
	durum = "atis"
	durum_t = 0.0
	durum_sure = d.atis_pozu
	oyun.top_at(self, yn)
