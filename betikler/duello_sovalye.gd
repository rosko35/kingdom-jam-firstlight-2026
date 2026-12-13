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
# --- blok / parry (R1), hucum, kombo dallari, kilic dalgasi (L1) ---
var blok_t := 0.0             # blok basladigindan beri gecen sure (mukemmel parry penceresi icin)
var blok_bekleme := 0.0
var blok_basarili := false    # bu blokta bir sey karsilandi (toparlanma iptal edilebilir)
var son_parry_t := 999.0      # sunum: son basarili blok / parry'den beri
var son_parry_mukemmel := false
var hucum_kalan := 0.0        # hucum kaymasinin kalan suresi
var kaldirma_t := 0.0         # havaya kaldirildi: gecen sure
var kaldirma_sure := 0.0      # > 0 ise havada / savunmasiz (z egrisi buradan)
var dalga_bekleme := 0.0
var b_basili := false         # Kare basili mi (duello.gd her kare yazar)
var b_tut_t := 0.0            # Kare kac sn'dir basili
var agir_kilit := false       # bu basista yukleme zaten denendi (tus birakilinca acilir)
var agir_yuk := 0.0           # yuklemede gecen sure
var agir_guc := 1.0           # vurusun hasar carpani (erken birakma < 1)
var _agir_adim := 0           # yukleme erken iptal edilirse geri verilecek kombo adimi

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

# Blok penceresi acik mi (R1): kilic, tekme, dalis, dalga hasar vermez; alev topu geri seker
func blokta(d: DengeT) -> bool:
	return ayakta and durum == "blok" and blok_t <= d.blok_penceresi

func kaldirildi() -> bool:
	return kaldirma_sure > 0.0

# Havaya kaldiran tekme isabet etti: sure boyunca havada ve savunmasiz (vurus alabilir)
func kaldir(sure: float) -> void:
	if not ayakta or sure <= 0.0:
		return
	sersemlet(sure)
	kaldirma_t = 0.0
	kaldirma_sure = sure

# --- vurulma ---

func _eylemi_kes() -> void:
	evre = ""
	evre_t = 0.0
	kombo_adim = 0
	kombo_pencere = 0.0
	dash_sonrasi = 0.0
	hucum_kalan = 0.0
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
	kaldirma_sure = 0.0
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
	blok_bekleme = maxf(0.0, blok_bekleme - dt)
	dalga_bekleme = maxf(0.0, dalga_bekleme - dt)
	son_parry_t += dt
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
	if b_basili:
		b_tut_t += dt
	else:
		b_tut_t = 0.0
		agir_kilit = false
	if ulti_kilit and ayakta:
		dokunulmaz = maxf(dokunulmaz, 0.05)
		tampon.clear()
		evre_t += dt
		return
	_itme_adimi(dt, oyun)
	if not ayakta:
		_dus(dt, d)
		return
	if kaldirma_sure > 0.0:
		kaldirma_t += dt
		var kx := kaldirma_t / kaldirma_sure
		if kx >= 1.0:
			kaldirma_sure = 0.0
			z = 0.0
			oyun.olay("inis", self, {})
		else:
			z = 4.0 * d.kaldirma_tepe * kx * (1.0 - kx)
	if sendeleme > 0.0:
		sendeleme -= dt
		if kaldirma_sure <= 0.0:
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
			if _agir_yuk_dene(oyun):
				return
			_yuru(dt, istek, d.sovalye_hizi, arena)
			if istek.length() > 0.1:
				yon = istek.normalized()
				durum = "kos"
			else:
				durum = "bekle"
		"kombo1", "kombo2", "kombo3", "dash_vurus":
			_kombo_adimi(dt, istek, oyun)
		"tekme", "kaldir":
			_tekme_adimi(dt, istek, oyun)
		"agir_yuk":
			agir_yuk += dt
			_yuru(dt, istek, d.sovalye_hizi * d.agir_yuruyus, arena)
			if istek.length() > 0.1:
				yon = istek.normalized()
			if tamponda("daire", d) and _dash_dene(istek, oyun):
				return
			if tamponda("a", d) and _zipla_dene(oyun):
				return
			if tamponda("r1", d) and _blok_dene(oyun):
				return
			if not b_basili and agir_yuk < d.agir_asgari_yuk:
				_serbest()                    # cok kisa tutus: yuk iptal, kombo zinciri kaldigi yerden
				kombo_adim = _agir_adim
				kombo_pencere = d.kombo_penceresi if _agir_adim > 0 else 0.0
			elif not b_basili or agir_yuk >= d.agir_yuk_suresi:
				_agir_vur(istek, oyun)
		"agir":
			evre_t += dt
			if evre == "hazirlik":
				if evre_t >= d.agir_hazirlik:
					evre_t -= d.agir_hazirlik
					evre = "etkin"
					oyun.olay("agir_savur", self, {"yon": yon, "guc": agir_guc})
			elif evre == "etkin":
				var ai: float = d.agir_adim_mesafe / d.agir_etkin * dt
				if hedef != null and hedef.ayakta:
					ai = clampf(p().distance_to(hedef.p()) - d.kombo_adim_durma, 0.0, ai)
				yerlestir(arena.coz(p() + yon * ai, yaricap))
				if evre_t >= d.agir_etkin:
					evre_t -= d.agir_etkin
					evre = "toparlanma"
					oyun.agir_vurus.emit(takim, isabet_oldu)
			elif evre_t >= d.agir_toparlanma:
				_serbest()
				_eylem_dene(istek, oyun)
		"blok":
			blok_t += dt
			_yuru(dt, istek, d.sovalye_hizi * d.blok_yuruyus, arena)
			var acik := blok_t <= d.blok_penceresi
			if (blok_basarili or not acik) and _eylem_dene(istek, oyun):
				return
			if durum_t >= durum_sure or (blok_basarili and not acik):
				_serbest()
		"hucum":
			_hucum_adimi(dt, istek, oyun)
		"dal_zipla":
			var yx := clampf(durum_t / durum_sure, 0.0, 1.0)
			z = d.dal_tepe * (1.0 - (1.0 - yx) * (1.0 - yx))
			var ileri_h: float = d.dal_ileri_hizi
			if hedef != null and hedef.ayakta:
				var hf: Vector2 = hedef.p() - p()
				if hf.length() > 0.2:
					yon = hf.normalized()
				ileri_h = minf(ileri_h, maxf(hf.length() - 0.6, 0.0) / maxf(d.dal_yukselis, 0.01) * 0.6)
			yerlestir(arena.coz(p() + yon * ileri_h * dt, yaricap))
			if durum_t >= durum_sure:
				durum = "dalis"
				durum_t = 0.0
				durum_sure = z / d.dalis_inis_hizi
		"dalga":
			evre_t += dt
			if evre == "hazirlik":
				_yuru(dt, istek, d.sovalye_hizi * d.savururken_hiz, arena)
				if evre_t >= d.dalga_hazirlik:
					evre_t -= d.dalga_hazirlik
					evre = "toparlanma"
					oyun.dalga_at(self)
			elif evre_t >= d.dalga_toparlanma:
				_serbest()
				_eylem_dene(istek, oyun)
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

var istek_son := Vector2.ZERO

func _eylem_dene(istek: Vector2, oyun) -> bool:
	istek_son = istek
	var d: DengeT = oyun.denge
	if tamponda("r1", d) and _blok_dene(oyun):
		return true
	if tamponda("daire", d) and _dash_dene(istek, oyun):
		return true
	if tamponda("l1", d) and _dalga_dene(istek, oyun):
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


# --- bond ulti: animasyon boyunca kilitli ve dokunulmaz (duello.gd yonetir) ---
var ulti_kilit := false

func ulti_kilitle(yeni_durum: String) -> void:
	ulti_kilit = true
	durum = yeni_durum
	durum_t = 0.0
	durum_sure = 0.0
	sendeleme = 0.0
	itme_kalan = 0.0
	tampon.clear()
	_eylemi_kes()
	z = 0.0
	kaldirma_sure = 0.0
	evre_t = 0.0

func ulti_coz() -> void:
	ulti_kilit = false
	if ayakta and durum.begins_with("ulti"):
		durum = "bekle"
		durum_t = 0.0

# --- blok / parry (R1) ---
func _blok_dene(oyun) -> bool:
	var d: DengeT = oyun.denge
	if blok_bekleme > 0.0 or havada():
		return false
	if stamina < d.blok_stamina:
		return _yetmedi("r1", oyun)
	tuket("r1")
	_harca(d.blok_stamina, d)
	_eylemi_kes()
	blok_bekleme = d.blok_bekleme
	blok_t = 0.0
	blok_basarili = false
	durum = "blok"
	durum_t = 0.0
	durum_sure = d.blok_penceresi + d.blok_toparlanma
	oyun.kayit["blok"] += 1
	oyun.olay("blok", self, {"yon": yon})
	oyun.blok.emit(takim)
	return true

# duello.gd cagirir: bu blok bir saldiriyi karsiladi
func blok_tuttu(mukemmel: bool, d: DengeT) -> void:
	blok_basarili = true
	son_parry_t = 0.0
	son_parry_mukemmel = mukemmel
	if mukemmel:
		stamina = minf(stamina_ust, stamina + d.parry_stamina_iade)
		stamina_bekleme = 0.0
		blok_bekleme = 0.0

# --- agir vurus: Kare basili tutulur (kisa basis kombo olarak hemen cikar; esik gecince yukleme) ---
func _agir_yuk_dene(oyun) -> bool:
	var d: DengeT = oyun.denge
	if not b_basili or agir_kilit or b_tut_t < d.agir_tutma_esigi or havada():
		return false
	agir_kilit = true
	if stamina < d.agir_stamina:
		oyun.olay("stamina_yok", self, {})
		return false
	var adim := kombo_adim if (kombo_adim < d.kombo_hasar.size() and (kombo_pencere > 0.0 or evre == "toparlanma")) else 0
	tuket("b")
	_eylemi_kes()
	_agir_adim = adim
	agir_yuk = 0.0
	durum = "agir_yuk"
	durum_t = 0.0
	durum_sure = d.agir_yuk_suresi
	oyun.olay("agir_yuk", self, {"yon": yon})
	oyun.agir_yukleniyor.emit(takim)
	return true

func _agir_vur(istek: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	if stamina < d.agir_stamina:
		_serbest()
		oyun.olay("stamina_yok", self, {})
		return
	_harca(d.agir_stamina, d)
	agir_guc = lerpf(d.agir_erken_carpani, 1.0, clampf(agir_yuk / maxf(d.agir_yuk_suresi, 0.01), 0.0, 1.0))
	durum = "agir"
	durum_t = 0.0
	durum_sure = d.agir_hazirlik + d.agir_etkin + d.agir_toparlanma
	evre = "hazirlik"
	evre_t = 0.0
	_saldiriya_don(istek, oyun, d.agir_menzili + 0.6, d.yonelme_acisi)
	oyun.kayit["agir"] += 1

# --- kilic dalgasi (L1) ---
func _dalga_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if dalga_bekleme > 0.0 or havada():
		return false
	if stamina < d.dalga_stamina:
		return _yetmedi("l1", oyun)
	tuket("l1")
	_harca(d.dalga_stamina, d)
	_eylemi_kes()
	dalga_bekleme = d.dalga_bekleme
	durum = "dalga"
	durum_t = 0.0
	durum_sure = d.dalga_hazirlik + d.dalga_toparlanma
	evre = "hazirlik"
	evre_t = 0.0
	_saldiriya_don(istek, oyun, d.dalga_menzili + 1.0, d.yonelme_acisi)
	oyun.olay("dalga_hazir", self, {"yon": yon})
	return true

# --- hucum: dash bitiminde Kare, menzildeki dusmana kilitlenen kayarak vurus ---
func _hucum_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if d.hucum_menzili <= 0.0:
		return false
	var eski := yon
	if istek.length() > 0.1:
		yon = istek.normalized()
	var h = oyun.yakin_dusman(self, d.hucum_menzili, d.hucum_acisi)
	if h == null or p().distance_to(h.p()) < d.hucum_asgari or stamina < d.hucum_stamina:
		yon = eski
		return false
	tuket("b")
	_harca(d.hucum_stamina, d)
	hedef = h
	yon = (h.p() - p()).normalized()
	vurulanlar.clear()
	isabet_oldu = false
	kombo_adim = 2
	kombo_pencere = 0.0
	dash_sonrasi = 0.0
	durum = "hucum"
	durum_t = 0.0
	durum_sure = d.hucum_azami_sure + d.hucum_etkin + d.hucum_toparlanma
	evre = "kayma"
	evre_t = 0.0
	hucum_kalan = d.hucum_azami_sure
	oyun.olay("hucum", self, {"yon": yon, "hedef_rol": h.rol, "hedef_takim": h.takim})
	return true

func _hucum_adimi(dt: float, istek: Vector2, oyun) -> void:
	var d: DengeT = oyun.denge
	var arena: ArenaT = oyun.arena
	evre_t += dt
	if evre == "kayma":
		hucum_kalan -= dt
		var vardi := false
		var ileri: float = d.hucum_hizi * dt
		if hedef != null and hedef.ayakta:
			var f: Vector2 = hedef.p() - p()
			if f.length() > 0.05:
				yon = f.normalized()
			var bosluk: float = f.length() - d.hucum_durma
			if bosluk <= ileri:
				ileri = maxf(bosluk, 0.0)
				vardi = true
		var onceki := p()
		yerlestir(arena.coz(p() + yon * ileri, yaricap))
		var takildi: bool = ileri > 0.01 and p().distance_to(onceki) < ileri * 0.4      # kolon / duvar
		if vardi or takildi or hucum_kalan <= 0.0:
			evre = "etkin"
			evre_t = 0.0
			oyun.olay("kombo_savur", self, {"adim": 2, "yon": yon, "hucum": true})
			oyun.kombo_savruldu.emit(takim, 2)
	elif evre == "etkin":
		if evre_t >= d.hucum_etkin:
			evre_t -= d.hucum_etkin
			evre = "toparlanma"
			oyun.hucum.emit(takim, isabet_oldu)
	else:
		_yuru(dt, istek, d.sovalye_hizi * d.savururken_hiz, arena)
		if tamponda("daire", d) and _dash_dene(istek, oyun):
			return
		if evre_t >= d.hucum_toparlanma:
			_serbest()
			kombo_adim = 2
			kombo_pencere = d.kombo_penceresi
			_eylem_dene(istek, oyun)

# --- kombo dallari: 2. vurustan sonra pencerede Ucgen = havaya kaldiran tekme, Carpi = sicrayip dalis ---
func _dal_acik() -> bool:
	return kombo_pencere > 0.0 and kombo_adim == 2

func _kaldir_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if stamina < d.kaldir_stamina:
		return _yetmedi("ucgen", oyun)
	tuket("ucgen")
	_harca(d.kaldir_stamina, d)
	_eylemi_kes()
	durum = "kaldir"
	durum_t = 0.0
	durum_sure = d.kaldir_hazirlik + d.kaldir_etkin + d.kaldir_toparlanma
	evre = "hazirlik"
	evre_t = 0.0
	_saldiriya_don(istek, oyun, d.yonelme_menzili, d.yonelme_acisi)
	oyun.olay("kombo_dal", self, {"dal": "kaldir", "yon": yon})
	oyun.kombo_dal.emit(takim, "kaldir")
	return true

func _dal_dalis_dene(istek: Vector2, oyun) -> bool:
	var d: DengeT = oyun.denge
	if stamina < d.dal_dalis_stamina:
		return _yetmedi("a", oyun)
	tuket("a")
	_harca(d.dal_dalis_stamina, d)
	_eylemi_kes()
	durum = "dal_zipla"
	durum_t = 0.0
	durum_sure = d.dal_yukselis
	_saldiriya_don(istek, oyun, d.yonelme_menzili + 1.0, d.yonelme_acisi)
	oyun.kayit["dal_dalis"] += 1
	oyun.olay("kombo_dal", self, {"dal": "dalis", "yon": yon})
	oyun.kombo_dal.emit(takim, "dalis")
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
	if dash_sonrasi > 0.0 and _hucum_dene(istek, oyun):
		return true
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
		if durum != "dash_vurus" and _agir_yuk_dene(oyun):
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
	if havada():
		return false
	if _dal_acik():
		return _kaldir_dene(istek, oyun)
	if tekme_bekleme > 0.0:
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
	var kal := durum == "kaldir"
	var haz: float = d.kaldir_hazirlik if kal else d.tekme_hazirlik
	var etk: float = d.kaldir_etkin if kal else d.tekme_etkin
	var top: float = d.kaldir_toparlanma if kal else d.tekme_toparlanma
	evre_t += dt
	if evre == "hazirlik":
		if evre_t >= haz:
			evre_t -= haz
			evre = "etkin"
			oyun.olay("kaldir_savur" if kal else "tekme_savur", self, {"yon": yon})
	elif evre == "etkin":
		if evre_t >= etk:
			evre_t -= etk
			evre = "toparlanma"
			if not kal:
				oyun.tekme.emit(takim, isabet_oldu)
	else:
		if tamponda("daire", d) and _dash_dene(istek, oyun):
			return
		if kal and isabet_oldu and evre_t >= top * d.kaldir_iptal_orani and _eylem_dene(istek, oyun):
			return
		if evre_t >= top:
			_serbest()
			_eylem_dene(istek, oyun)

func _zipla_dene(oyun) -> bool:
	var d: DengeT = oyun.denge
	if havada():
		return false
	if _dal_acik():
		return _dal_dalis_dene(istek_son, oyun)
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
