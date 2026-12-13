class_name DuelloSovalye
extends RefCounted

# Duello sovalyesi (yakin dovus): kombo (Kare), dash (Daire), ziplama + dalis (Carpi, havada Kare),
# tekme (Ucgen). Durum makinesi burada; isabet cozumu (kim vuruldu) duello.gd'de.
# `oyun` tipsizdir (Duello dugumu): olay / sinyal ve arena icin kullanilir.

const DengeT := preload("res://betikler/duello_denge.gd")
const ArenaT := preload("res://betikler/duello_arena.gd")
const IX := 0.70710678
const IY := 0.35355339

# --- ortak alanlar (sunum sozlesmesi; DuelloRuh ile ayni) ---
var takim := 0
var rol := 0                  # 0 sovalye
var cihaz := 0
var sira := 0                 # oyuncular dizisindeki yer
var u := 0.0
var v := 0.0
var z := 0.0
var hiz := Vector2.ZERO       # m/sn (duello.gd her kare olcer)
var yon := Vector2.RIGHT      # birim bakis yonu (u-v)
var can := 100.0
var can_ust := 100.0
var ayakta := true
var durum := "bekle"
var durum_t := 0.0
var durum_sure := 0.0
var dokunulmaz := 0.0
var sendeleme := 0.0
var son_hasar_t := 999.0
var son_hasar_yon := Vector2.ZERO
var yaricap := 0.5
var tampon := {}              # tus adi -> basildigindan beri gecen sure
var itme_hiz := Vector2.ZERO
var itme_kalan := 0.0
var itme_duvar := false       # bu itme kolona / duvara carparsa hasar + sersem (tekme)

# --- sovalye ---
var stamina := 100.0
var stamina_ust := 100.0
var stamina_bekleme := 0.0    # harcamadan sonra dolum gecikmesi (kalan)
var evre := ""                # "hazirlik" | "etkin" | "toparlanma" | ""
var evre_t := 0.0
var kombo_adim := 0
var kombo_pencere := 0.0      # sonraki vurus icin kalan sure
var dash_bekleme := 0.0
var tekme_bekleme := 0.0
var dash_sonrasi := 0.0       # dash vurusu penceresi (kalan)
var dash_yon := Vector2.RIGHT
var hedef = null              # yonelme yardiminin buldugu dusman
var vurulanlar: Array = []    # bu savurusun isledigi hedefler (her hedefe bir kez)
var isabet_oldu := false

func _init(p_takim: int, p_sira: int, q: Vector2, d: DengeT) -> void:
	takim = p_takim
	sira = p_sira
	u = q.x
	v = q.y
	can = d.sovalye_can
	can_ust = d.sovalye_can
	stamina = d.stamina_ust
	stamina_ust = d.stamina_ust
	yaricap = d.sovalye_yaricapi
	yon = Vector2(1.0, 0.0) if p_takim == 0 else Vector2(-1.0, 0.0)

func p() -> Vector2:
	return Vector2(u, v)

func yerlestir(q: Vector2) -> void:
	u = q.x
	v = q.y

# Cubuk (ekran) -> dunya yonu: ekranda yukari = (-u, +v). SavasSovalye ile ayni.
static func ekran_yonu(c: Vector2) -> Vector2:
	if c.length() < 0.001:
		return Vector2.ZERO
	var h := Vector2((c.x / IX + c.y / IY) * 0.5, (c.x / IX - c.y / IY) * 0.5)
	return h.normalized() * minf(c.length(), 1.0)

func tamponda(ad: String, d: DengeT) -> bool:
	return tampon.has(ad) and tampon[ad] <= d.girdi_tamponu

func tuket(ad: String) -> void:
	tampon.erase(ad)

func havada() -> bool:
	return z > 0.0001

func saldiriyor() -> bool:
	return evre == "etkin"

# --- vurulma ---

func _eylemi_kes() -> void:
	evre = ""
	evre_t = 0.0
	kombo_adim = 0
	kombo_pencere = 0.0
	dash_sonrasi = 0.0
	hedef = null

func sendelet(sure: float) -> void:
	if not ayakta or sure <= 0.0:
		return
	_eylemi_kes()
	if durum == "sersem" and sendeleme >= sure:
		return
	durum = "sendele"
	durum_t = 0.0
	sendeleme = maxf(sendeleme, sure)
	durum_sure = sendeleme

func sersemlet(sure: float) -> void:
	if not ayakta:
		return
	_eylemi_kes()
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
	_eylemi_kes()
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

func _dus(dt: float, d: DengeT) -> void:
	if z > 0.0:
		z = maxf(0.0, z - d.dalis_inis_hizi * 0.5 * dt)

# --- zamanlayicilar ---

func _sayaclar(dt: float, d: DengeT) -> void:
	dash_bekleme = maxf(0.0, dash_bekleme - dt)
	tekme_bekleme = maxf(0.0, tekme_bekleme - dt)
	dash_sonrasi = maxf(0.0, dash_sonrasi - dt)
	dokunulmaz = maxf(0.0, dokunulmaz - dt)
	son_hasar_t += dt
	if kombo_pencere > 0.0:
		kombo_pencere -= dt
		if kombo_pencere <= 0.0:
			kombo_pencere = 0.0
			if evre == "":
				kombo_adim = 0
	if stamina_bekleme > 0.0:
		stamina_bekleme = maxf(0.0, stamina_bekleme - dt)
	elif ayakta:
		stamina = minf(stamina_ust, stamina + d.stamina_dolum * dt)
	for ad in tampon.keys():
		tampon[ad] += dt
		if tampon[ad] > 1.0:
			tampon.erase(ad)

func _harca(m: float, d: DengeT) -> void:
	stamina = maxf(0.0, stamina - m)
	stamina_bekleme = d.stamina_gecikme

func _serbest() -> void:
	durum = "bekle"
	durum_t = 0.0
	durum_sure = 0.0
	evre = ""
	evre_t = 0.0

func _yuru(dt: float, istek: Vector2, hizi: float, arena: ArenaT) -> void:
	if istek.length() < 0.05:
		return
	yerlestir(arena.coz(p() + istek * hizi * dt, yaricap))

# --- ana adim ---

func guncelle(dt: float, cubuk: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	var arena: ArenaT = oyun.arena
	_sayaclar(dt, d)
	durum_t += dt
	_itme_adimi(dt, oyun)
	if not ayakta:
		_dus(dt, d)
		return
	if sendeleme > 0.0:
		sendeleme -= dt
		_dus(dt, d)
		if sendeleme <= 0.0:
			sendeleme = 0.0
			_serbest()
		return
	var istek := ekran_yonu(cubuk)
	match durum:
		"bekle", "kos":
			if z > 0.0:
				_dus(dt, d)
			if _eylem_dene(istek, oyun):
				return
			_yuru(dt, istek, d.sovalye_hizi, arena)
			if istek.length() > 0.1:
				yon = istek.normalized()
				durum = "kos"
			else:
				durum = "bekle"
		"kombo1", "kombo2", "kombo3", "dash_vurus":
			_kombo_adimi(dt, istek, oyun)
		"tekme":
			_tekme_adimi(dt, istek, oyun)
		"dash":
			var onceki := durum_t - dt
			var adim := minf(durum_t, durum_sure) - onceki
			if adim > 0.0:
				yerlestir(arena.coz(p() + dash_yon * (d.dash_mesafe / d.dash_suresi) * adim, yaricap))
			if durum_t >= durum_sure:
				dash_sonrasi = d.dash_vurus_penceresi
				_serbest()
				oyun.olay("dash_bitti", self, {"yon": yon})
				_eylem_dene(istek, oyun)
		"zipla":
			var x := durum_t / durum_sure
			_yuru(dt, istek, d.sovalye_hizi * d.hava_kontrol, arena)
			if istek.length() > 0.1:
				yon = istek.normalized()
			if x >= 1.0:
				z = 0.0
				oyun.olay("inis", self, {})
				durum = "inis"
				durum_t = 0.0
				durum_sure = d.inis_suresi
			else:
				z = 4.0 * d.ziplama_tepe * x * (1.0 - x)
				if tamponda("b", d):
					tuket("b")
					if stamina < d.dalis_stamina:
						oyun.olay("stamina_yok", self, {})
					else:
						_harca(d.dalis_stamina, d)
						durum = "dalis"
						durum_t = 0.0
						durum_sure = z / d.dalis_inis_hizi
		"dalis":
			z -= d.dalis_inis_hizi * dt
			yerlestir(arena.coz(p() + yon * d.dalis_ileri_hizi * dt, yaricap))
			if z <= 0.0:
				z = 0.0
				durum = "inis"
				durum_t = 0.0
				durum_sure = d.dalis_toparlanma
				oyun.dalis_indi(self)
		"inis":
			if durum_t >= durum_sure:
				_serbest()
				_eylem_dene(istek, oyun)
		_:
			pass

func _eylem_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if tamponda("daire", d) and _dash_dene(istek, oyun):
		return true
	if tamponda("ucgen", d) and _tekme_dene(istek, oyun):
		return true
	if tamponda("b", d) and _kombo_dene(istek, oyun):
		return true
	if tamponda("a", d) and _zipla_dene(oyun):
		return true
	return false

func _yetmedi(ad: String, oyun) -> bool:
	tuket(ad)
	oyun.olay("stamina_yok", self, {})
	return false

func _dash_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if dash_bekleme > 0.0 or havada():
		return false
	if stamina < d.dash_stamina:
		return _yetmedi("daire", oyun)
	tuket("daire")
	_harca(d.dash_stamina, d)
	_eylemi_kes()
	dash_bekleme = d.dash_bekleme
	dash_yon = istek.normalized() if istek.length() > 0.1 else yon
	yon = dash_yon
	durum = "dash"
	durum_t = 0.0
	durum_sure = d.dash_suresi
	dokunulmaz = maxf(dokunulmaz, d.dash_dokunulmaz)
	oyun.olay("dash", self, {"yon": yon})
	oyun.dash.emit(takim)
	return true

func _saldiriya_don(istek: Vector2, oyun, menzil: float, aci: float) -> void:
	if istek.length() > 0.1:
		yon = istek.normalized()
	hedef = oyun.yakin_dusman(self, menzil, aci)
	if hedef != null:
		var f: Vector2 = hedef.p() - p()
		if f.length() > 0.01:
			yon = f.normalized()
	vurulanlar.clear()
	isabet_oldu = false

func _kombo_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if havada():
		return false
	var adim := 1
	var hazirliksiz := false
	if dash_sonrasi > 0.0:
		adim = 2
		hazirliksiz = true
	elif kombo_pencere > 0.0 and kombo_adim >= 1 and kombo_adim <= 2:
		adim = kombo_adim + 1
	if stamina < d.kombo_stamina[adim - 1]:
		return _yetmedi("b", oyun)
	tuket("b")
	_harca(d.kombo_stamina[adim - 1], d)
	kombo_adim = adim
	kombo_pencere = 0.0
	dash_sonrasi = 0.0
	durum = "dash_vurus" if hazirliksiz else "kombo%d" % adim
	durum_t = 0.0
	durum_sure = d.kombo_etkin[adim - 1] + d.kombo_toparlanma[adim - 1] + (0.0 if hazirliksiz else d.kombo_hazirlik[adim - 1])
	evre = "hazirlik"
	evre_t = 0.0
	_saldiriya_don(istek, oyun, d.yonelme_menzili, d.yonelme_acisi)
	if hazirliksiz:
		_kombo_etkin(oyun)
	return true

func _kombo_etkin(oyun) -> void:
	evre = "etkin"
	oyun.olay("kombo_savur", self, {"adim": kombo_adim, "yon": yon})
	oyun.kombo_savruldu.emit(takim, kombo_adim)

func _kombo_adimi(dt: float, istek: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	var arena: ArenaT = oyun.arena
	var i := kombo_adim - 1
	evre_t += dt
	if evre == "hazirlik":
		_yuru(dt, istek, d.sovalye_hizi * d.savururken_hiz, arena)
		if evre_t >= d.kombo_hazirlik[i]:
			evre_t -= d.kombo_hazirlik[i]
			_kombo_etkin(oyun)
	elif evre == "etkin":
		var ileri: float = d.kombo_adim_mesafe / d.kombo_etkin[i] * dt
		if hedef != null and hedef.ayakta:
			var mes: float = p().distance_to(hedef.p())
			ileri = clampf(mes - d.kombo_adim_durma, 0.0, ileri)
		yerlestir(arena.coz(p() + yon * ileri, yaricap))
		if evre_t >= d.kombo_etkin[i]:
			evre_t -= d.kombo_etkin[i]
			evre = "toparlanma"
	else:
		_yuru(dt, istek, d.sovalye_hizi * d.savururken_hiz, arena)
		if tamponda("daire", d) and _dash_dene(istek, oyun):
			return
		if evre_t >= d.kombo_toparlanma[i]:
			var adim := kombo_adim
			_serbest()
			if adim < d.kombo_hasar.size():
				kombo_adim = adim
				kombo_pencere = d.kombo_penceresi
			else:
				kombo_adim = 0
			_eylem_dene(istek, oyun)

func _tekme_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if tekme_bekleme > 0.0 or havada():
		return false
	if stamina < d.tekme_stamina:
		return _yetmedi("ucgen", oyun)
	tuket("ucgen")
	_harca(d.tekme_stamina, d)
	_eylemi_kes()
	tekme_bekleme = d.tekme_bekleme
	durum = "tekme"
	durum_t = 0.0
	durum_sure = d.tekme_hazirlik + d.tekme_etkin + d.tekme_toparlanma
	evre = "hazirlik"
	evre_t = 0.0
	_saldiriya_don(istek, oyun, d.yonelme_menzili, d.yonelme_acisi)
	return true

func _tekme_adimi(dt: float, istek: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	evre_t += dt
	if evre == "hazirlik":
		if evre_t >= d.tekme_hazirlik:
			evre_t -= d.tekme_hazirlik
			evre = "etkin"
			oyun.olay("tekme_savur", self, {"yon": yon})
	elif evre == "etkin":
		if evre_t >= d.tekme_etkin:
			evre_t -= d.tekme_etkin
			evre = "toparlanma"
			oyun.tekme.emit(takim, isabet_oldu)
	else:
		if tamponda("daire", d) and _dash_dene(istek, oyun):
			return
		if evre_t >= d.tekme_toparlanma:
			_serbest()
			_eylem_dene(istek, oyun)

func _zipla_dene(oyun) -> bool:
	var d: DengeT = oyun.denge
	if havada():
		return false
	if stamina < d.ziplama_stamina:
		return _yetmedi("a", oyun)
	tuket("a")
	_harca(d.ziplama_stamina, d)
	_eylemi_kes()
	durum = "zipla"
	durum_t = 0.0
	durum_sure = d.ziplama_suresi
	oyun.olay("zipla", self, {})
	oyun.zipladi.emit(takim)
	return true
