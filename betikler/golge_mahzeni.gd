class_name GolgeMahzeni
extends Node2D

# Golge Mahzeni (2. minigame): zifiri karanlik mahzen, yerel 2v2.
# Ekran dikey ikiye bolunur: sol yari = mavi takimin odasi, sag yari = kirmizi takimin odasi.
# Her yari YALNIZCA kendi odasini cizer. Ruh takimin tek isik kaynagidir; muhurler yalnizca
# isikta gorunur ve kirilir. Golem isiga kosar. Kendi 3 muhrunu ilk kiran takim kazanir.
# Tur akisi: geri sayim -> oyun -> sonuc.

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz; Emirhan baglar) ---
signal geri_sayim_degisti(kalan: int)          # 3, 2, 1
signal tur_basladi
signal isik_degisti(takim: int, yaricap: float)  # 0,1 m adimlarla
signal golem_fark_etti(oda: int)
signal golem_devriyeye_dondu(oda: int)
signal golem_yakaladi(takim: int)
signal muhur_gorundu(takim: int, sira: int)    # gizli muhur bir isik alanina girdi
signal muhur_vuruldu(takim: int, sira: int)
signal muhur_kirildi(takim: int, sira: int)
signal muhur_kapandi(takim: int, sira: int)    # golem yakalayinca son kirilan geri kapandi
signal muhur_isindi(takim: int, sira: int)     # 13 Aralik odak isigi: kendi ruhu dar isikla ustunde, muhur isindi
signal muhur_sogudu(takim: int, sira: int)     # isinmis muhur sogudu (ruh uzaklasti / isik buyudu / kirildi)
signal kilic_savruldu(takim: int)
signal kalkan_vurdu(takim: int, isabet: bool)
signal kivilcim_birakildi(takim: int)
signal kivilcim_bos(takim: int)                # kendi odasinda / beklemede: bos "puf"
signal ruh_oda_degistirdi(takim: int, oda: int)
signal takim_kazandi(takim: int)
signal tur_bitti(puanlar: Array)
signal duraklatildi_degisti(durum: bool)

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const YARI_EN := 960.0
const TUS_U_IKI_NOKTA := 0x00DC

@export var denge: MahzenDenge
# sovalye1, ruh1, sovalye2, ruh2 -> kol cihaz numaralari
@export var cihazlar: Array[int] = [0, 1, 2, 3]
# tek basina test icin klavye duzenleri (Girdi.DUZEN); -1 = kapali
@export var klavyeler: Array[int] = [0, 1, 2, 3]

var mahzen: Mahzen
var sovalyeler: Array = []
var ruhlar: Array = []
var golemler: Array = []
var kivilcimlar: Array = []       # {takim, oda, u, v, kalan}
var girdiler: Array = []
var titresim := MahzenTitresim.new()
var oda_isiklari: Array = [[], []]   # oda -> [{u, v, r, kivilcim, renk, takim}]

var zaman := 0.0                  # animasyon saati (her simule karede ilerler)
var oyun_zamani := 0.0            # tur basladiktan sonra gecen sure
var geri_sayim := 3.0
var durum := "geri_sayim"         # geri_sayim, oyun, sonuc
var duraklatildi := false
var puan := [0, 0]
var kazanan := -1                 # 0 / 1; 2 = berabere; -1 = yok
var sonuc_metni := ""
var simule_edildi := false
var ekran_dondur := false         # ekran araci
var tam_aydinlik := false         # YALNIZCA hata ayiklama araci (oyunda yok)
var efekt_olaylari: Array = []    # bu karenin tek seferlik efektleri (katman okur)
var rng := RandomNumberGenerator.new()
var tohum := -1                   # >= 0: muhur yerleri sabit tohumla (test)
var sahte_kollar = null           # yalnizca test: null degilse bagli kol listesi budur
var sabit_dt := 0.0               # ekran araci: > 0 ise her kare bu dt ile ilerler (deterministik)
var _sabit_kare := 0              # ekran araci: simule edilen kare sayisi
var _planli: Array = []           # ekran araci: [simdi + sure, Callable] (simulasyon saatiyle)

# yari basina kamera (yari t = oda t)
var yari_olcek := [72.0, 72.0]
var yari_kam_px := [Vector2.ZERO, Vector2.ZERO]
var _yari_merkez := [Vector2.ZERO, Vector2.ZERO]
var _sarsinti := [0.0, 0.0]
var _duraksama := 0.0
var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _onceki_geri_sayim := -1
var _onceki_isik := [-1, -1]
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []

var _zeminler: Array = []         # ColorRect (yari basina)
var _ustler: Array = []           # ust katman ColorRect (yari basina)
var _malzemeler: Array = []       # [zemin, ust] malzemeleri, yari basina
var _katmanlar: Array = []
var _arayuz: Control

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/mahzen_denge.tres")
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	tur_sifirla()
	for t in 2:
		var z: ColorRect = get_node("Zemin%d" % t)
		var ust: ColorRect = get_node("Ust%d" % t)
		_zeminler.append(z)
		_ustler.append(ust)
		var mz := z.material as ShaderMaterial
		var mu := ust.material as ShaderMaterial
		_malzemeler.append([mz, mu])
		for m in [mz, mu]:
			_malzeme_kur(m, t)
		mu.set_shader_parameter("ust_katman", true)
		var k: Node2D = get_node("Yari%d/Karakterler" % t)
		k.oyun = self
		k.yari = t
		k.dolgu_kademesi = 10        # koyu ic dolgu seritlenir: daha az cizim cagrisi
		k.position = Vector2(-YARI_EN * t, 0.0)
		if t == 1:
			k.kaynak = _katmanlar[0]      # parcaciklar bir kez hesaplanir
		_katmanlar.append(k)
	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	kamera_otur()
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, MahzenMalzeme.LISTE)
	for ms in _malzemeler:
		for m in ms:
			m.set_shader_parameter("atlas", atlas)
	_ekran_al()

func _malzeme_kur(m: ShaderMaterial, t: int) -> void:
	m.set_shader_parameter("rampa", Dokular.rampa(MahzenMalzeme.LISTE))
	var r := mahzen.oda_rect(t)
	m.set_shader_parameter("oda", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	m.set_shader_parameter("duvar_kalin", denge.duvar_kalinligi)
	m.set_shader_parameter("arka_boy", denge.arka_duvar_boyu)
	m.set_shader_parameter("on_boy", denge.on_duvar_boyu)
	# ortak duvar: mavi odada u1 tarafi (ekranda sag alt), kirmizi odada u0 tarafi (sol ust)
	m.set_shader_parameter("perde_taraf", 1 if t == 0 else 0)
	m.set_shader_parameter("perde_boy", denge.perde_on_boyu)
	m.set_shader_parameter("sutun_boy", denge.sutun_boyu)
	var sut := PackedVector4Array()
	for k in mahzen.sutun_kutulari(t):
		sut.append(Vector4(k.position.x, k.position.y, k.end.x, k.end.y))
	m.set_shader_parameter("sutun_sayisi", mini(sut.size(), 8))
	while sut.size() < 8:
		sut.append(Vector4.ZERO)
	sut.resize(8)
	m.set_shader_parameter("sutunlar", sut)
	m.set_shader_parameter("bant", denge.isik_bant_sayisi)
	m.set_shader_parameter("perde_isik", denge.perde_parlakligi)
	m.set_shader_parameter("muhur_r", denge.muhur_yaricapi)

# --- tur ---

func tur_sifirla() -> void:
	mahzen = Mahzen.new(denge)
	if tohum >= 0:
		rng.seed = tohum
	else:
		rng.randomize()
	mahzen.muhurleri_yerlestir(rng)
	sovalyeler.clear()
	ruhlar.clear()
	golemler.clear()
	kivilcimlar.clear()
	for t in 2:
		sovalyeler.append(MahzenSovalye.new(t, mahzen.dunya(t, denge.sovalye_baslangic)))
		ruhlar.append(MahzenRuh.new(t, mahzen.dunya(t, denge.ruh_baslangic), denge))
		golemler.append(Golem.new(t, mahzen.dunya(t, denge.golem_baslangic)))
	oda_isiklari = [[], []]
	zaman = 0.0
	oyun_zamani = 0.0
	geri_sayim = denge.geri_sayim
	durum = "geri_sayim"
	duraklat(false)
	puan = [0, 0]
	kazanan = -1
	sonuc_metni = ""
	efekt_olaylari.clear()
	_sarsinti = [0.0, 0.0]
	_duraksama = 0.0
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_onceki_isik = [-1, -1]
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	for k in _katmanlar:
		k.temizle()
	_isiklari_hesapla()
	_muhur_isiklari(false, 0.0)
	if _katmanlar.size() > 0:
		kamera_otur()

func kalan_sure() -> float:
	if durum == "geri_sayim":
		return denge.tur_suresi
	return maxf(0.0, denge.tur_suresi - oyun_zamani)

func _ad(t: int) -> String:
	return "MAVI" if t == 0 else "KIRMIZI"

# --- duraklatma, kollar ---

func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(dd: bool) -> void:
	if duraklatildi == dd:
		return
	duraklatildi = dd
	if dd:
		_duraksama = 0.0
	duraklatildi_degisti.emit(dd)

func duraksat() -> void:
	if duraklatildi:
		return
	_duraksama = maxf(_duraksama, denge.duraksama_suresi)

func duraksiyor() -> bool:
	return _duraksama > 0.0

func _kollari_izle() -> void:
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	var bagli := bagli_kollar()
	for g in girdiler:
		if bagli.has(g.cihaz) and not _izlenen_kollar.has(g.cihaz):
			_izlenen_kollar.append(g.cihaz)

# Tur basinda bagli olan bir kol koparsa (bir kez) duraklat; geri takilinca yeniden izlenir.
func _kol_kontrol() -> void:
	if durum != "oyun" or _izlenen_kollar.is_empty():
		return
	var bagli := bagli_kollar()
	for c in _izlenen_kollar:
		if not bagli.has(c):
			if not _kopuk_kollar.has(c):
				_kopuk_kollar.append(c)
				duraklat(true)
		else:
			_kopuk_kollar.erase(c)

# --- ana dongu ---

func _process(dt: float) -> void:
	dt = sabit_dt if sabit_dt > 0.0 else minf(dt, 1.0 / 20.0)
	efekt_olaylari.clear()
	var donuk := _duraksama > 0.0 and not duraklatildi
	if donuk:
		_duraksama = maxf(0.0, _duraksama - dt)
	else:
		for g in girdiler:
			g.guncelle()
		if durum == "oyun":
			for g in girdiler:
				if g.yeni_basildi("options"):
					duraklat(not duraklatildi)
					break
	# Tekrar oyna (test kolayligi): sonuc ekraninda dort oyuncudan birinin Carpi'si, her an U/[.
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if durum == "sonuc" and _sonuc_zaman > denge.sonuc_tekrar_beklemesi and not donuk:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()

	simule_edildi = not duraklatildi and not donuk and not ekran_dondur
	if simule_edildi:
		zaman += dt
		if not _planli.is_empty():
			_planlilari_calistir()
		match durum:
			"geri_sayim":
				geri_sayim -= dt
				var n := int(ceil(geri_sayim))
				if n != _onceki_geri_sayim and n > 0:
					geri_sayim_degisti.emit(n)
				_onceki_geri_sayim = n
				_bekleyen_adim(dt)
				if geri_sayim <= 0.0:
					durum = "oyun"
					oyun_zamani = 0.0
					_kollari_izle()
					tur_basladi.emit()
			"oyun":
				oyun_zamani += dt
				_oyun_adimi(dt)
			"sonuc":
				_sonuc_zaman += dt
				_bekleyen_adim(dt)
	titresim.guncelle(dt, self)
	_kamera(dt)
	_cizim_guncelle()
	if sabit_dt > 0.0:
		# Katmanlar gercek kare suresiyle degil, ayni sabit dt ile elle ilerletilir.
		for k in _katmanlar:
			k._process(dt)
		if not ekran_dondur:
			_sabit_kare += 1

# Oyun disinda (geri sayim, sonuc): yalnizca animasyonlar.
func _bekleyen_adim(dt: float) -> void:
	for t in 2:
		sovalyeler[t].guncelle(dt, girdiler[t * 2], mahzen, denge, golemler[t], false)
		ruhlar[t].guncelle(dt, girdiler[t * 2 + 1], mahzen, denge, false)
		golemler[t].guncelle(dt, mahzen, denge, oda_isiklari[t], false)
	_isiklari_hesapla()
	_muhur_isiklari(false, 0.0)

func _oyun_adimi(dt: float) -> void:
	# 1) ruhlar: ucus, isik, kivilcim
	for t in 2:
		var r: MahzenRuh = ruhlar[t]
		r.guncelle(dt, girdiler[t * 2 + 1], mahzen, denge, true)
		if r.oda_degisti:
			ruh_oda_degistirdi.emit(t, r.oda)
		if r.kivilcim_birakti:
			kivilcimlar.append({"takim": t, "oda": r.oda, "u": r.u, "v": r.v, "kalan": denge.kivilcim_omru})
			kivilcim_birakildi.emit(t)
			efekt_olaylari.append({"tur": "kivilcim", "oda": r.oda, "u": r.u, "v": r.v})
			titresim.tek(self, t * 2 + 1, denge.titresim_kivilcim, "kivilcim")
		if r.kivilcim_bos:
			kivilcim_bos.emit(t)
			efekt_olaylari.append({"tur": "kivilcim_bos", "oda": r.oda, "u": r.u, "v": r.v, "z": r.z})
		var yr := roundi(r.yaricap * 10.0)
		if yr != _onceki_isik[t]:
			_onceki_isik[t] = yr
			isik_degisti.emit(t, yr / 10.0)
	# 2) sahte kivilcimlar
	var kalan := []
	for k in kivilcimlar:
		k["kalan"] -= dt
		if k["kalan"] > 0.0:
			kalan.append(k)
	kivilcimlar = kalan
	# 3) isik ve muhurlerin gorunurlugu
	_isiklari_hesapla()
	_muhur_isiklari(true, dt)
	_odak_isigi(dt)
	# 4) sovalyeler: kosu, kilic, kalkan
	for t in 2:
		var s: MahzenSovalye = sovalyeler[t]
		s.guncelle(dt, girdiler[t * 2], mahzen, denge, golemler[t], true)
		if s.savurdu:
			kilic_savruldu.emit(t)
		if s.vurulan != null:
			muhur_vuruldu.emit(t, s.vurulan.sira)
			efekt_olaylari.append({"tur": "muhur_vurus", "oda": t, "u": s.vurulan.u, "v": s.vurulan.v})
			if s.kirilan == null:
				titresim.tek(self, t * 2, denge.titresim_muhur_vurus, "muhur_vurus")
		if s.kirilan != null:
			if s.kirilan.isinmis:
				muhur_sogudu.emit(t, s.kirilan.sira)
			s.kirilan.isinma = 0.0
			s.kirilan.isinmis = false
			muhur_kirildi.emit(t, s.kirilan.sira)
			efekt_olaylari.append({"tur": "muhur_kirildi", "oda": t, "u": s.kirilan.u, "v": s.kirilan.v})
			titresim.tek(self, t * 2, denge.titresim_muhur_kirildi, "muhur_kirildi")
		if s.kalkan_kullandi:
			kalkan_vurdu.emit(t, s.kalkan_isabet)
			efekt_olaylari.append({"tur": "kalkan", "oda": t, "u": s.u, "v": s.v, "yon": s.yon, "isabet": s.kalkan_isabet})
			# K10: golem gorunuyorsa titresim yeni bilgi vermez; karanlikta isabet de iska da titresimsiz (fark sizmasin).
			if isik_seviyesi(t, golemler[t].u, golemler[t].v) > 0.0:
				titresim.tek(self, t * 2, denge.titresim_kalkan_isabet if s.kalkan_isabet else denge.titresim_kalkan_iska, "kalkan")
	# 5) golemler: algi, yol, yakalama
	for t in 2:
		var g: Golem = golemler[t]
		var s_hedef := Vector2(INF, INF)
		if sovalyeler[t].yakalanabilir():
			s_hedef = Vector2(sovalyeler[t].u, sovalyeler[t].v)
		g.guncelle(dt, mahzen, denge, oda_isiklari[t], true, s_hedef)
		if g.fark_etti:
			golem_fark_etti.emit(t)
			efekt_olaylari.append({"tur": "golem_fark_etti", "oda": t, "u": g.u, "v": g.v})
			# K8: sovalye kolu her zaman hizli motorla bir vurus alir (kovalama basladi); ruh kolu yalnizca ruh kendi odasindayken.
			titresim.tek(self, t * 2, denge.titresim_golem_fark_etti, "golem_fark_etti")
			if ruhlar[t].oda == t:
				titresim.tek(self, t * 2 + 1, denge.titresim_golem_fark_etti, "golem_fark_etti")
		if g.devriyeye_dondu:
			golem_devriyeye_dondu.emit(t)
			efekt_olaylari.append({"tur": "golem_devriyeye_dondu", "oda": t, "u": g.u, "v": g.v})
		var s2: MahzenSovalye = sovalyeler[t]
		if g.kukreme_kalan <= 0.0 and s2.yakalanabilir() \
				and Vector2(g.u - s2.u, g.v - s2.v).length() < denge.golem_yaricapi + denge.sovalye_yaricapi:
			_yakala(t)
	# 6) kazanma ve sure
	var kiranlar := []
	for t in 2:
		if mahzen.kirik_sayisi(t) >= denge.muhur_sayisi:
			kiranlar.append(t)
	if kiranlar.size() == 1:
		_bitir(kiranlar[0], "%s takim 3 muhru once kirdi" % _ad(kiranlar[0]))
	elif kiranlar.size() == 2:
		_bitir(2, "Iki takim ayni anda bitirdi: berabere", true)
	elif oyun_zamani >= denge.tur_suresi:
		var a := mahzen.kirik_sayisi(0)
		var b := mahzen.kirik_sayisi(1)
		if a == b:
			_bitir(2, "Sure doldu: berabere (%d - %d)" % [a, b])
		else:
			var k := 0 if a > b else 1
			_bitir(k, "Sure doldu: %s takim daha cok muhur kirdi (%d - %d)" % [_ad(k), a, b])

func _yakala(t: int) -> void:
	var s: MahzenSovalye = sovalyeler[t]
	s.sersemlet(denge)
	golemler[t].kukret(denge)
	golem_yakaladi.emit(t)
	efekt_olaylari.append({"tur": "yakalanma", "oda": t, "u": s.u, "v": s.v})
	var liste: Array = mahzen.kirma_sirasi[t]
	if not liste.is_empty():
		var m: Muhur = liste.pop_back()
		m.kapat(denge.muhur_parlama_kapanma)
		muhur_kapandi.emit(t, m.sira)
		efekt_olaylari.append({"tur": "muhur_kapandi", "oda": t, "u": m.u, "v": m.v, "sira": m.sira,
				"gecikme": denge.titresim_muhur_kapandi_gecikme})
		# Yakalanma titresimi (0,5 sn) bittikten sonra sovalye kolunda yavas motorla ayri bir "kapandi" vurusu.
		titresim.tek_gecikmeli(t * 2, denge.titresim_muhur_kapandi, "muhur_kapandi", denge.titresim_muhur_kapandi_gecikme)
	_sarsinti[t] = maxf(_sarsinti[t], denge.sarsinti_yakalanma)
	titresim.tek(self, t * 2, denge.titresim_yakalanma, "yakalanma")
	titresim.tek(self, t * 2 + 1, denge.titresim_yakalanma_ruh, "yakalanma_ruh")
	duraksat()

func _bitir(k: int, metin: String, ayni_kare := false) -> void:
	durum = "sonuc"
	kazanan = k
	sonuc_metni = metin
	if k == 2:
		var pb: int = denge.puan_ayni_kare if ayni_kare else denge.puan_berabere
		puan = [pb, pb]
	else:
		puan[k] = denge.puan_kazanan
		puan[1 - k] = denge.puan_kaybeden
		takim_kazandi.emit(k)
	tur_bitti.emit(puan.duplicate())

# --- isik ---

func _isiklari_hesapla() -> void:
	oda_isiklari = [[], []]
	for r in ruhlar:
		oda_isiklari[r.oda].append({"u": r.u, "v": r.v, "r": r.yaricap, "kivilcim": false,
				"renk": denge.isik_rengi[r.takim], "takim": r.takim})
	for k in kivilcimlar:
		var son := clampf(k["kalan"] / denge.kivilcim_sonum_suresi, 0.0, 1.0)
		oda_isiklari[k["oda"]].append({"u": k["u"], "v": k["v"],
				"r": denge.kivilcim_yaricapi * (denge.kivilcim_sonum_oran + (1.0 - denge.kivilcim_sonum_oran) * son),
				"kivilcim": true, "renk": denge.kivilcim_rengi, "takim": k["takim"]})

# 0..1: odadaki isiklarin en guclusu (0 = karanlik)
func isik_seviyesi(oda: int, u: float, v: float) -> float:
	return Mahzen.isik_seviyesi(oda_isiklari[oda], u, v)

func _muhur_isiklari(sinyal: bool, dt: float) -> void:
	for t in 2:
		for m in mahzen.muhurler[t]:
			m.parlama = maxf(0.0, m.parlama - dt)
			var lit := isik_seviyesi(t, m.u, m.v) > 0.0
			if lit and not m.aydinlik and not m.kirik and sinyal:
				muhur_gorundu.emit(t, m.sira)
				efekt_olaylari.append({"tur": "muhur_gorundu", "oda": t, "u": m.u, "v": m.v, "sira": m.sira})
				m.parlama = maxf(m.parlama, denge.muhur_gorundu_parlama)
			m.aydinlik = lit

# ODAK ISIGI (13 Aralik, Emre karari; sayilar varsayim): ruh DAR isikla (R2 basili degil, yaricap en
# kucuge cok yakin) KENDI odasinda kendi kirilmamis, gorunen muhrune odak_mesafesi icinde durursa muhur
# odak_isinma_suresi'nde isinir; kosul bozulunca odak_soguma_suresi'nde soguyup normale doner.
# Rakip odadaki ruh hicbir muhru isitmaz. Golem kurallari degismez (dar isik zaten fark esiginin altinda).
func odakta(t: int) -> bool:
	var r: MahzenRuh = ruhlar[t]
	return r.oda == t and not girdiler[t * 2 + 1].basili("r2") \
			and r.yaricap <= denge.isik_en_kucuk + denge.odak_isik_payi

func _odak_isigi(dt: float) -> void:
	for t in 2:
		var r: MahzenRuh = ruhlar[t]
		var dar := odakta(t)
		for m: Muhur in mahzen.muhurler[t]:
			if m.kirik:
				continue
			var yakin := dar and m.aydinlik and Vector2(m.u - r.u, m.v - r.v).length() <= denge.odak_mesafesi
			if yakin:
				m.isinma = minf(1.0, m.isinma + dt / maxf(denge.odak_isinma_suresi, 0.01))
				if m.isinma >= 1.0 and not m.isinmis:
					m.isinmis = true
					muhur_isindi.emit(t, m.sira)
					efekt_olaylari.append({"tur": "muhur_isindi", "oda": t, "u": m.u, "v": m.v, "sira": m.sira})
					titresim.tek(self, t * 2 + 1, denge.titresim_muhur_isindi, "muhur_isindi")
			elif m.isinma > 0.0:
				m.isinma = maxf(0.0, m.isinma - dt / maxf(denge.odak_soguma_suresi, 0.01))
				if m.isinma <= 0.0 and m.isinmis:
					m.isinmis = false
					muhur_sogudu.emit(t, m.sira)

# Bu yarida (odada) cizilecek figurler, arkadan one sirali.
# Sovalye ve golem hep kendi odasinda; ruh bulundugu odanin yarisinda; kivilcim birakildigi odada.
func odadaki_figurler(oda: int) -> Array:
	var l := []
	var s: MahzenSovalye = sovalyeler[oda]
	l.append({"tur": "sovalye", "nesne": s, "d": s.u - s.v})
	var g: Golem = golemler[oda]
	l.append({"tur": "golem", "nesne": g, "d": g.u - g.v})
	for r in ruhlar:
		if r.oda == oda:
			l.append({"tur": "ruh", "nesne": r, "d": r.u - r.v})
	for k in kivilcimlar:
		if k["oda"] == oda:
			l.append({"tur": "kivilcim", "nesne": k, "d": k["u"] - k["v"]})
	l.sort_custom(func(a, b): return a["d"] < b["d"])
	return l

# --- kamera (yari basina) ---

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

# Kadraj: sovalye; kendi ruhu kendi odasindaysa ruhu; golem yakinsa golem.
func kadraj_kutusu(t: int) -> Rect2:
	var s: MahzenSovalye = sovalyeler[t]
	var fo := denge.figur_olcegi
	var noktalar := [izdusum(s.u, s.v, 0.0), izdusum(s.u, s.v, denge.kadraj_sovalye_boyu * fo)]
	var r: MahzenRuh = ruhlar[t]
	if r.oda == t:
		noktalar.append(izdusum(r.u, r.v, 0.0))
		noktalar.append(izdusum(r.u, r.v, r.z + denge.kadraj_ruh_payi * fo))
	var g: Golem = golemler[t]
	# Golem kadraja yalnizca GORUNURSE girer: isikta ya da kovalarken (kovalama zaten isiga kosar).
	# Karanlikta devriye gezen golem kadrajin merkezini kaydirip konumunu sizdirmasin.
	if Vector2(g.u - s.u, g.v - s.v).length() < denge.kamera_golem_gorus \
			and (isik_seviyesi(t, g.u, g.v) > 0.0 or g.durum == "kovalama" or tam_aydinlik):
		noktalar.append(izdusum(g.u, g.v, 0.0))
		noktalar.append(izdusum(g.u, g.v, denge.kadraj_golem_boyu * fo))
	var kutu := Rect2(noktalar[0], Vector2.ZERO)
	for p in noktalar:
		kutu = kutu.expand(p)
	return kutu.grow(denge.kadraj_payi)

# Odanin (duvarlar dahil) izdusum kutusu
func oda_kutusu(t: int) -> Rect2:
	var r := mahzen.oda_rect(t)
	var dk := denge.duvar_kalinligi
	var a := r.grow(dk)
	var kutu := Rect2(izdusum(a.position.x, a.position.y, 0.0), Vector2.ZERO)
	for p in [Vector2(a.end.x, a.position.y), Vector2(a.position.x, a.end.y), a.end]:
		kutu = kutu.expand(izdusum(p.x, p.y, 0.0))
	# arka duvarlarin ustu
	kutu = kutu.expand(izdusum(a.position.x, a.end.y, denge.arka_duvar_boyu))
	return kutu

func _merkezi_sinirla(t: int, m: Vector2, ol: float) -> Vector2:
	var b := oda_kutusu(t)
	var gor := denge.yari_alan.size / ol
	var q := m
	if b.size.x <= gor.x:
		q.x = b.get_center().x
	else:
		q.x = clampf(q.x, b.position.x + gor.x * 0.5, b.end.x - gor.x * 0.5)
	if b.size.y <= gor.y:
		q.y = b.get_center().y
	else:
		q.y = clampf(q.y, b.position.y + gor.y * 0.5, b.end.y - gor.y * 0.5)
	return q

func _istenen_olcek(kutu: Rect2) -> float:
	return clampf(minf(denge.yari_alan.size.x / maxf(kutu.size.x, 0.001),
			denge.yari_alan.size.y / maxf(kutu.size.y, 0.001)), denge.kamera_uzak, denge.kamera_yakin)

func kamera_otur() -> void:
	for t in 2:
		var kutu := kadraj_kutusu(t)
		yari_olcek[t] = _istenen_olcek(kutu)
		_yari_merkez[t] = kutu.get_center()
	_kamera(0.0)

func _kamera(dt: float) -> void:
	for t in 2:
		_sarsinti[t] = maxf(0.0, _sarsinti[t] - dt * denge.sarsinti_sonumu)
		var kutu := kadraj_kutusu(t)
		yari_olcek[t] = lerpf(yari_olcek[t], _istenen_olcek(kutu), 1.0 - exp(-dt * denge.kamera_olcek_hizi))
		_yari_merkez[t] = _yari_merkez[t].lerp(kutu.get_center(), 1.0 - exp(-dt * denge.kamera_yumusatma))
		var merkez: Vector2 = _merkezi_sinirla(t, _yari_merkez[t], yari_olcek[t])
		var ekran_merkez := Vector2(YARI_EN * t, 0.0) + denge.yari_alan.get_center()
		var sars: Vector2 = Vector2(sin(zaman * denge.sarsinti_frekansi.x + t), cos(zaman * denge.sarsinti_frekansi.y + t)) * _sarsinti[t]
		yari_kam_px[t] = (merkez * yari_olcek[t] - ekran_merkez + sars).round()

# Dunya noktasinin kuresel ekran pikseli (yari t'nin kamerasiyla)
func ekran(t: int, u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * yari_olcek[t] - yari_kam_px[t]

# --- golgelendirici verisi ---

func _cizim_guncelle() -> void:
	for t in 2:
		var isk := PackedVector4Array()
		var renk := PackedVector4Array()
		for i in oda_isiklari[t]:
			if isk.size() >= 4:
				break
			isk.append(Vector4(i["u"], i["v"], i["r"], 1.0))
			var c: Color = i["renk"]
			renk.append(Vector4(c.r, c.g, c.b, 1.0))
		var isik_n := isk.size()
		isk.resize(4)
		renk.resize(4)
		var mh := PackedVector4Array()
		var parl := PackedFloat32Array()
		for m in mahzen.muhurler[t]:
			mh.append(Vector4(m.u, m.v, 1.0 if m.kirik else 0.0, minf(1.0, float(m.vurus) / float(m.kirilma_esigi(denge)))))
			parl.append(m.parlama)
		var muhur_n := mini(mh.size(), 3)
		mh.resize(3)
		parl.resize(3)
		# ust katman icin figurlerin ekran kutulari ve derinlikleri
		var fig := PackedVector4Array()
		var der := PackedFloat32Array()
		var fo := denge.figur_olcegi
		for f in odadaki_figurler(t):
			var n = f["nesne"]
			var fu: float = n["u"] if f["tur"] == "kivilcim" else n.u
			var fv: float = n["v"] if f["tur"] == "kivilcim" else n.v
			var boy := denge.ust_kutu_varsayilan.x
			var en := denge.ust_kutu_varsayilan.y
			match f["tur"]:
				"golem":
					boy = denge.ust_kutu_golem.x
					en = denge.ust_kutu_golem.y
				"ruh":
					boy = denge.ust_kutu_ruh.x
					en = denge.ust_kutu_ruh.y
				"kivilcim":
					boy = denge.ust_kutu_kivilcim.x
					en = denge.ust_kutu_kivilcim.y
			var alt := ekran(t, fu, fv, 0.0)
			var ust := ekran(t, fu, fv, boy * fo)
			var gx: float = en * fo * yari_olcek[t]
			fig.append(Vector4(alt.x - gx, ust.y - denge.ust_kutu_ust_payi, alt.x + gx, alt.y + 0.35 * fo * yari_olcek[t]))
			der.append(fu - fv)
			if fig.size() >= 8:
				break
		var fig_n := fig.size()
		fig.resize(8)
		der.resize(8)
		for m in _malzemeler[t]:
			m.set_shader_parameter("kam_px", yari_kam_px[t])
			m.set_shader_parameter("olcek", yari_olcek[t])
			m.set_shader_parameter("zaman", zaman)
			m.set_shader_parameter("isiklar", isk)
			m.set_shader_parameter("isik_renk", renk)
			m.set_shader_parameter("isik_sayisi", isik_n)
			m.set_shader_parameter("muhurler", mh)
			m.set_shader_parameter("muhur_parlama", parl)
			m.set_shader_parameter("muhur_sayisi", muhur_n)
			m.set_shader_parameter("tam_aydinlik", 0.7 if tam_aydinlik else 0.0)
			m.set_shader_parameter("figurler", fig)
			m.set_shader_parameter("figur_derinlik", der)
			m.set_shader_parameter("figur_sayisi", fig_n)

func _exit_tree() -> void:
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/golge_mahzeni.tscn -- --ekran yol.png [secenekler]
#   --sahne AD    : baslangic | buyuk_isik | vurus | rakip | yakalanma | sonuc | en_kotu (FPS)
#   --sure N      : sahne kurulduktan sonra bu kadar sn oynat, sonra kaydet (varsayilan 1)
#   --aydinlik    : tum oda aydinlik (YALNIZCA ortam cizimini gostermek icin)
#   --kirp yol.png --kirp-hedef sovalye|golem [--kirp-takim 0|1] : 2x buyutulmus yakin kirpim
#   --fps-olc     : dikey esitleme kapali, --sure boyunca ortalama FPS
#   --tohum N     : muhur yerleri bu tohumla
#   --sabit-kare N: deterministik: her kare dt = 1/60, N kare sonra kaydeder (--sure yok sayilir);
#                   zaman 0'dan, parcacik RNG'si sabit; ayni komut ayni PNG'yi verir
# ======================================================================

class EkranGirdisi extends Girdi:
	var cubuk := Vector2.ZERO
	var basili_tuslar := {}
	var basilacak := {}
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return cubuk
	func basili(ad: String) -> bool:
		return basili_tuslar.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = basilacak.get(ad, false)
		basilacak[ad] = false
		return v
	func titret(_z: float, _g: float, _s: float) -> void:
		pass

func _arg_f(argv: PackedStringArray, ad: String, varsayilan: float) -> float:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return float(argv[i + 1])
	return varsayilan

func _arg_s(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return argv[i + 1]
	return ""

func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var kol_tip_arg := _arg_s(argv, "--kol-tipi")          # ekran araci: --kol-tipi ps,xbox,xbox,ps (yuva sirasiyla)
	if kol_tip_arg != "":
		var kp := kol_tip_arg.split(",")
		for i in mini(kp.size(), 4):
			if kp[i] == "ps" or kp[i] == "xbox":
				KolAyari._elle[KolAyari.cihaz(i)] = kp[i]
	var cikti := _arg_s(argv, "--ekran")
	if cikti == "":
		return
	if argv.has("--fps-olc"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var sabit := argv.has("--sabit-kare")
	if argv.has("--tohum"):
		tohum = int(_arg_f(argv, "--tohum", 1.0))
	elif sabit:
		tohum = 1
	if argv.has("--tohum") or sabit:
		tur_sifirla()
	if sabit:
		# Deterministik mod: sabit dt, zaman 0'dan, parcacik RNG'leri sabit tohumdan.
		sabit_dt = 1.0 / 60.0
		_sabit_kare = 0
		for i in _katmanlar.size():
			_katmanlar[i].set_process(false)
			_katmanlar[i]._rng.seed = tohum + i
	tam_aydinlik = argv.has("--aydinlik")
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "baslangic"
	for i in 4:
		girdiler[i] = EkranGirdisi.new(i, -1)
	_sahne_kur(sahne)
	kamera_otur()
	var sure := _arg_f(argv, "--sure", 1.0)
	var hedef_kare := int(_arg_f(argv, "--sabit-kare", 0.0))
	var kare := 0
	var baslangic := Time.get_ticks_usec()
	var en_uzun := 0
	var onceki := baslangic
	while (_sabit_kare < hedef_kare) if sabit else ((Time.get_ticks_usec() - baslangic) / 1000000.0 < sure):
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		en_uzun = maxi(en_uzun, simdi - onceki)
		onceki = simdi
		kare += 1
	var gecen := (Time.get_ticks_usec() - baslangic) / 1000000.0
	ekran_dondur = true
	await RenderingServer.frame_post_draw
	if argv.has("--fps-olc"):
		print("FPS olcumu: ortalama %.1f  (%d kare / %.2f sn)  en uzun kare %.1f ms  olcek %.1f / %.1f  karakter cizimi %.2f + %.2f ms" % [
				kare / gecen, kare, gecen, en_uzun / 1000.0, yari_olcek[0], yari_olcek[1],
				_katmanlar[0].cizim_ms, _katmanlar[1].cizim_ms])
	print("sahne %s  olcek %.1f / %.1f  durum %s  golem0 %s %.1f m/sn  golem1 %s  kirik %d/%d" % [
			sahne, yari_olcek[0], yari_olcek[1], durum, golemler[0].durum, golemler[0].etkin_hiz,
			golemler[1].durum, mahzen.kirik_sayisi(0), mahzen.kirik_sayisi(1)])
	get_viewport().get_texture().get_image().save_png(cikti)
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		var kt := int(_arg_f(argv, "--kirp-takim", 0.0))
		var hedef := _arg_s(argv, "--kirp-hedef")
		var p: Vector2
		if hedef == "golem":
			p = ekran(kt, golemler[kt].u, golemler[kt].v, 1.6)
		else:
			p = ekran(kt, sovalyeler[kt].u, sovalyeler[kt].v, 1.3)
		var img := get_viewport().get_texture().get_image()
		var en := 360
		var boy := 360
		var x := clampi(int(p.x) - en / 2, int(YARI_EN * kt), int(YARI_EN * kt + YARI_EN) - en)
		var y := clampi(int(p.y) - boy / 2, 0, 1080 - boy)
		var parca := img.get_region(Rect2i(x, y, en, boy))
		parca.resize(en * 2, boy * 2, Image.INTERPOLATE_NEAREST)
		parca.save_png(kirp)
	get_tree().quit()

# Sahne kurulumlari: oyun baslamis sayilir, konumlar elle, tuslar betikten.
func _sahne_kur(sahne: String) -> void:
	durum = "oyun"
	geri_sayim = 0.0
	_onceki_geri_sayim = 0
	oyun_zamani = 0.0
	zaman = 0.0
	var m0: Muhur = mahzen.muhurler[0][0]
	match sahne:
		"baslangic":
			oyun_zamani = 0.5        # tus ipuclari gorunsun
		"buyuk_isik":
			# mavi ruh R2 basili: isik buyuyor, muhur gorunur, golem isiga kosuyor
			_konum(0, _bos_yer(0, Vector2(m0.u, m0.v), 1.15), Vector2(m0.u - 1.6, m0.v + 1.9))
			# golem uzak bir koseden kosarak gelir
			var uzak := mahzen.dunya(0, Vector2(2.0, 2.0))
			for k in [Vector2(14.0, 14.0), Vector2(2.0, 14.0), Vector2(14.0, 2.0)]:
				var kd := mahzen.dunya(0, k)
				if kd.distance_to(Vector2(m0.u, m0.v)) > uzak.distance_to(Vector2(m0.u, m0.v)):
					uzak = kd
			golemler[0].u = uzak.x
			golemler[0].v = uzak.y
			ruhlar[0].yaricap = 5.5
			girdiler[1].basili_tuslar["r2"] = true
			oyun_zamani = 30.0
		"en_kotu":
			# performans icin en agir oyun ani: iki odada da en buyuk isik, golemler isikta kosuyor
			for t in 2:
				_konum(t, mahzen.dunya(t, Vector2(8.0, 3.0)), mahzen.dunya(t, Vector2(9.0, 4.0)))
				ruhlar[t].yaricap = 7.0
				girdiler[t * 2 + 1].basili_tuslar["r2"] = true
			oyun_zamani = 30.0
		"vurus":
			_konum(0, _bos_yer(0, Vector2(m0.u, m0.v), 1.1), Vector2(m0.u + 1.2, m0.v + 1.2))
			girdiler[1].basili_tuslar["r2"] = true
			_konum(1, mahzen.dunya(1, Vector2(7.0, 3.0)), mahzen.dunya(1, Vector2(6.0, 4.5)))
			ruhlar[0].yaricap = 3.2
			ruhlar[1].yaricap = 2.2
			sovalyeler[0].yon = atan2(m0.v - sovalyeler[0].v, m0.u - sovalyeler[0].u)
			m0.vurus = 1
			oyun_zamani = 40.0
			_planla(0.55, func() -> void:
				girdiler[0].basilacak["a"] = true)
		"rakip":
			# mavi ruh kirmizi odada: kivilcim birakir; mavi oda karanlik (yalniz sovalye halkasi)
			var g1: Golem = golemler[1]
			ruhlar[0].u = mahzen.oda_u0[1] + 2.0
			ruhlar[0].v = 9.5
			ruhlar[0].oda = 1
			ruhlar[0].yaricap = 2.0
			sovalyeler[0].u = mahzen.oda_u0[0] + 9.0
			sovalyeler[0].v = 7.5
			_konum(1, mahzen.dunya(1, Vector2(12.5, 3.0)), mahzen.dunya(1, Vector2(11.5, 2.2)))
			ruhlar[1].yaricap = 2.2
			g1.u = mahzen.oda_u0[1] + 7.5
			g1.v = 12.0
			oyun_zamani = 50.0
			_planla(0.2, func() -> void:
				girdiler[1].basilacak["a"] = true
				# birakip uzaklasir: kivilcim ruhun arkasinda kalmasin
				_planla(0.1, func() -> void:
					girdiler[1].cubuk = Vector2(0.4, 0.9)))
		"yakalanma":
			var m1: Muhur = mahzen.muhurler[0][1]
			m1.kirik = true
			m1.vurus = denge.muhur_vurus_sayisi
			mahzen.kirma_sirasi[0].append(m1)
			var s := sovalyeler[0] as MahzenSovalye
			_konum(0, Vector2(m1.u + 0.5, m1.v + 1.2), Vector2(m1.u - 0.6, m1.v + 2.4))
			ruhlar[0].yaricap = 4.0
			var g0: Golem = golemler[0]
			var yon := Vector2(-0.7, -0.7)
			g0.u = s.u - yon.x * 1.0
			g0.v = s.v - yon.y * 1.0
			if mahzen.sutunda(0, Vector2(g0.u, g0.v), denge.golem_yaricapi):
				g0.u = s.u + 1.0
				g0.v = s.v
			oyun_zamani = 70.0
		"sonuc":
			for m in mahzen.muhurler[0]:
				m.kirik = true
				m.vurus = denge.muhur_vurus_sayisi
			mahzen.muhurler[1][0].kirik = true
			oyun_zamani = 64.0
			_konum(0, mahzen.dunya(0, Vector2(8.0, 3.0)), mahzen.dunya(0, Vector2(7.0, 4.0)))

# Ekran araci zamanlayicisi: simulasyon saatiyle (zaman) calisir, gercek saatle degil.
func _planla(sure: float, f: Callable) -> void:
	_planli.append([zaman + sure, f])

func _planlilari_calistir() -> void:
	var kalan: Array = []
	var hazir: Array = []
	for p in _planli:
		if zaman >= p[0]:
			hazir.append(p[1])
		else:
			kalan.append(p)
	_planli = kalan
	for f in hazir:
		f.call()

func _konum(t: int, s: Vector2, r: Vector2) -> void:
	sovalyeler[t].u = s.x
	sovalyeler[t].v = s.y
	ruhlar[t].u = r.x
	ruhlar[t].v = r.y
	ruhlar[t].oda = mahzen.oda_bul(r.x)

# Muhrun "arkasinda" (ekranda ustunde) sutuna girmeyen bir yer: muhur sovalyenin onunde gorunsun.
func _bos_yer(t: int, m: Vector2, uzak: float) -> Vector2:
	for a in [Vector2(-0.7, 0.7), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.7, 0.7), Vector2(-0.7, -0.7)]:
		var p: Vector2 = m + a.normalized() * uzak
		if not mahzen.sutunda(t, p, denge.sovalye_yaricapi) and mahzen.oda_rect(t).grow(-denge.sovalye_yaricapi).has_point(p):
			return p
	return m
