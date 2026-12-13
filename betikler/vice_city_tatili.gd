class_name ViceCityTatili
extends Node2D

# Vice City Tatili (3. minigame): puansiz MOLA / easter egg bolumu. YARIS YOK, PUAN YOK, kimse kaybetmez.
# Acik dunya suc oyunlarindaki "esine cicek al / kolye al" gorev kartina gonderme (Emre'nin tarifi, takim karari).
# Dort oyuncu ayni ekranda, ayni haritada (bolunmus ekran yok): gun batiminda sahil kenarinda ormanlik aciklik,
# iki dukkan tezgahi: CICEKCI (sahibi maymun Kanzi) ve KOLYECI (sahibi kedi Indy) - jam'i duzenleyen ekibin
# maskotlari, yer tutucu cizim (tatil_maskot.gd).
# Ruh ucar, altinlara dokunup toplar (en cok denge.ruh_tasima), kendi sovalyesine yaklasinca altin ona akar.
# Sovalye yurur; tezgahin onunde Carpi = satin al (cicek ucuz, kolye pahali), hediyeyi elinde tasir, esine (ruh)
# yakinken Carpi = hediyeyi ver. Gorevler sirayla: 1) cicek, 2) kolye. Iki takim da iki gorevi bitirince
# "GOREV TAMAM" seridi, sonra sonuc (puan yok; Carpi yeniden baslatir). Sure siniri yok (VARSAYIM).
# Rakibe engel olma, carpisma, hediye dusurme YOK (tarif). Ses calinmaz; sinyaller Emirhan icin.
# Kamera SABIT olcek ve TAM PIKSEL (olcek degisimi / yarim piksel ASCII'yi titretiyor; Hayat Kosusu olcumu).

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz; Emirhan baglar) ---
signal geri_sayim_degisti(kalan: int)           # giris: 3, 2, 1
signal tur_basladi                              # giris bitti, oyuncular hareket edebilir
signal gorev_basladi(takim: int, gorev: int)    # gorev: 1 cicek, 2 kolye
signal altin_toplandi(takim: int)               # ruh bir altin aldi
signal altin_verildi(takim: int, adet: int)     # ruhun tasidigi altin sovalyeye akti
signal satin_alindi(takim: int, urun: String)   # "cicek" / "kolye"
signal altin_yetmedi(takim: int, urun: String)
signal hediye_verildi(takim: int, urun: String)
signal gorev_tamam(takim: int, gorev: int)
signal bolum_tamam                              # iki takim da iki gorevi bitirdi
signal tur_bitti(sonuc: Dictionary)             # sonuc ekrani (puan yok)
signal duraklatildi_degisti(durum: bool)
signal maskot_tepki(dukkan: int, tepki: String) # 0 Kanzi, 1 Indy; "selam" / "satis" / "red" / "sevinc"

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const TUS_U_IKI_NOKTA := 0x00DC
const URUN_DUKKANI := {"cicek": 0, "kolye": 1}

@export var denge: TatilDenge
@export var cihazlar: Array[int] = [0, 1, 2, 3]   # mavi sovalye, mavi ruh, kirmizi sovalye, kirmizi ruh
@export var klavyeler: Array[int] = [0, 1, 2, 3]  # tek basina test icin (Girdi.DUZEN); -1 kapali

var girdiler: Array = []
var sovalyeler: Array = []
var ruhlar: Array = []
var altinlar: Array = []           # {a, b, aktif, bekle, faz}
var titresim := TatilTitresim.new()
var tohum := -1
var kullanilan_tohum := 0
var _rng := RandomNumberGenerator.new()

var faz := "giris"                 # giris, oyun, tamam, sonuc
var faz_t := 0.0
var oyun_t := 0.0                  # oyun fazinin basindan gecen sure
var zaman := 0.0                   # animasyon saati
var duraklatildi := false
var simule_edildi := false
var ekran_dondur := false
var efekt_olaylari: Array = []     # bu karenin tek seferlik olaylari (katman ve arayuz okur)
var maskot := [{"tepki": "", "kalan": 0.0}, {"tepki": "", "kalan": 0.0}]
var sonuc := {}
var sahte_kollar = null            # yalnizca test
var olcek := 64.0
var kam_px := Vector2.ZERO
var parkur = null                  # ortak katman uyumu (karakter_katmani.gd parkur bekler; burada yok)

var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _onceki_geri_sayim := -1
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []
var _onceki_selam := [false, false]
var _yakala := Callable()          # ekran araci
var _gecikme := 0.0

var _malzeme: ShaderMaterial
var _katman: Node2D
var _arayuz: Control

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/tatil_denge.tres")
	if girdiler.is_empty():
		for i in 4:
			girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	_malzeme = $Zemin.material as ShaderMaterial
	_malzeme.set_shader_parameter("rampa", Dokular.rampa(TatilMalzeme.LISTE))
	_katman = $Karakterler
	var fm := ShaderMaterial.new()
	fm.shader = load("res://efektler/tatil_figur.gdshader")
	_katman.material = fm
	_katman.oyun = self
	# piksel efekt katmani (13 Aralik, Emre): Leira PixelFX sprite efektleri, yalniz sunum
	var pe := Node2D.new()
	pe.name = "Efektler"
	pe.set_script(load("res://betikler/tatil_efekt.gd"))
	add_child(pe)
	_katman.dolgu_kademesi = 10
	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	tur_sifirla()
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, TatilMalzeme.LISTE)
	_malzeme.set_shader_parameter("atlas", atlas)
	_ekran_al()

# --- tur ---

func tur_sifirla() -> void:
	kullanilan_tohum = tohum if tohum >= 0 else randi() % 100000
	_rng.seed = kullanilan_tohum
	sovalyeler.clear()
	ruhlar.clear()
	for t in 2:
		var s := TatilSovalye.new()
		s.takim = t
		s.girdi_i = t * 2
		var sy := _ayna(denge.sovalye_baslangic, t)
		s.a = sy.x
		s.b = sy.y
		s.yon = _bakis(Vector2(0.0, -1.0))
		sovalyeler.append(s)
		var r := TatilRuh.new()
		r.takim = t
		r.girdi_i = t * 2 + 1
		var ry := _ayna(denge.ruh_baslangic, t)
		r.a = ry.x
		r.b = ry.y
		r.yon = _bakis(Vector2(0.0, -1.0))
		ruhlar.append(r)
	altinlar.clear()
	for i in denge.altin_sayisi:
		var p := _altin_yeri()
		altinlar.append({"a": p.x, "b": p.y, "aktif": true, "bekle": 0.0, "faz": _rng.randf() * TAU})
	faz = "giris"
	faz_t = 0.0
	oyun_t = 0.0
	zaman = 0.0
	maskot = [{"tepki": "", "kalan": 0.0}, {"tepki": "", "kalan": 0.0}]
	_onceki_selam = [false, false]
	sonuc = {}
	duraklat(false)
	efekt_olaylari.clear()
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	_kamera()
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	if _katman != null:
		_katman.temizle()
	if _arayuz != null:
		_arayuz.temizle()

# Mavi takimin (a, b) yeri; kirmizi aynalanir (a -> -a)
static func _ayna(p: Vector2, t: int) -> Vector2:
	return Vector2(-p.x if t == 1 else p.x, p.y)

func oyunda() -> bool:
	return faz == "oyun" or faz == "tamam"

func hareket_serbest() -> bool:
	return faz == "oyun"

func ipucu_orani() -> float:
	if faz != "oyun":
		return 0.0
	return clampf(denge.ipucu_suresi + 0.5 - oyun_t, 0.0, 1.0)

func dukkan_yeri(i: int) -> Vector2:
	return denge.cicekci_yeri if i == 0 else denge.kolyeci_yeri

# Satin alma noktasi: tezgahin onunde (aciklik tarafinda)
func dukkan_onu(i: int) -> Vector2:
	return dukkan_yeri(i) + Vector2(0.0, denge.dukkan_on)

static func dukkan_urunu(i: int) -> String:
	return "cicek" if i == 0 else "kolye"

# --- duraklatma, kollar (diger oyunlarla ayni mantik) ---

func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(d: bool) -> void:
	if duraklatildi == d:
		return
	duraklatildi = d
	duraklatildi_degisti.emit(d)

func _kollari_izle() -> void:
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	var bagli := bagli_kollar()
	for g in girdiler:
		if bagli.has(g.cihaz) and not _izlenen_kollar.has(g.cihaz):
			_izlenen_kollar.append(g.cihaz)

func _kol_kontrol() -> void:
	if not oyunda() or _izlenen_kollar.is_empty():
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
	dt = minf(dt, 1.0 / 20.0)
	efekt_olaylari.clear()
	for g in girdiler:
		g.guncelle()
	if oyunda():
		for g in girdiler:
			if g.yeni_basildi("options"):
				duraklat(not duraklatildi)
				break
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if faz == "sonuc" and _sonuc_zaman > denge.yeniden_bekleme:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()
	simule_edildi = not duraklatildi and not ekran_dondur
	if simule_edildi:
		zaman += dt
		faz_t += dt
		match faz:
			"giris":
				_giris_adimi()
			"oyun":
				oyun_t += dt
				_oyun_adimi(dt)
			"tamam":
				_canlandir(dt)
				if faz_t >= denge.tamam_suresi:
					_bitir()
			"sonuc":
				_sonuc_zaman += dt
				_canlandir(dt)
		_maskot_guncelle(dt)
	titresim.guncelle(self)
	_kamera()
	_cizim_guncelle()

func _giris_adimi() -> void:
	var kalan := denge.giris_suresi - faz_t
	var n := int(ceil(kalan))
	if n != _onceki_geri_sayim and n > 0:
		geri_sayim_degisti.emit(n)
	_onceki_geri_sayim = n
	if kalan <= 0.0:
		_kollari_izle()
		faz = "oyun"
		faz_t = 0.0
		oyun_t = 0.0
		tur_basladi.emit()
		for t in 2:
			gorev_basladi.emit(t, 1)
			efekt_olaylari.append({"tur": "gorev_basladi", "takim": t, "gorev": 1})

func _oyun_adimi(dt: float) -> void:
	for t in 2:
		_sovalye_adimi(sovalyeler[t], dt)
		_ruh_adimi(ruhlar[t], dt)
	_altin_adimi(dt)
	for t in 2:
		_aktarma(t)
		_sovalye_eylem(sovalyeler[t])
	_canlandir(dt)
	if sovalyeler[0].bitti() and sovalyeler[1].bitti() and faz == "oyun":
		faz = "tamam"
		faz_t = 0.0
		bolum_tamam.emit()
		efekt_olaylari.append({"tur": "bolum_tamam"})
		for i in 2:
			maskot[i] = {"tepki": "sevinc", "kalan": 999.0}
			maskot_tepki.emit(i, "sevinc")
		for i in 4:
			titresim.tek(self, i, denge.titresim_tamam, "tamam")

# Pozlarin suresi (her fazda)
func _canlandir(dt: float) -> void:
	for t in 2:
		var s: TatilSovalye = sovalyeler[t]
		s.ver_kalan = maxf(0.0, s.ver_kalan - dt)
		var r: TatilRuh = ruhlar[t]
		r.sevinc_kalan = maxf(0.0, r.sevinc_kalan - dt)

func _bitir() -> void:
	faz = "sonuc"
	faz_t = 0.0
	_sonuc_zaman = 0.0
	sonuc = {"puan": false, "metin": "MOLA BITTI", "sureler": [sovalyeler[0].bitis_t, sovalyeler[1].bitis_t]}
	tur_bitti.emit(sonuc)

# --- hareket ---

# (a, b) yonunden (u, v) duzleminde bakis acisi
static func _bakis(d: Vector2) -> float:
	var w := uv(d.x, d.y)
	return atan2(w.y, w.x)

func _sovalye_adimi(s: TatilSovalye, dt: float) -> void:
	var g: Girdi = girdiler[s.girdi_i]
	var y: Vector2 = g.yon()
	s.hiz = y * denge.sovalye_hizi
	if y.length() > 0.05:
		s.yon = _bakis(y)
		s.adim_faz += dt * denge.sovalye_hizi * y.length() * 2.4
	var p := Vector2(s.a, s.b) + s.hiz * dt
	p = _engel_coz(p)
	var al: Rect2 = denge.sovalye_alani
	p = p.clamp(al.position, al.end)
	s.a = p.x
	s.b = p.y

# Dukkan tezgahlari ve palmiye govdeleri: daireden disari itilir (oyuncular arasi carpisma YOK, tarif)
func _engel_coz(p: Vector2) -> Vector2:
	var r: float = denge.sovalye_yaricap
	for i in 2:
		var c := dukkan_yeri(i)
		var d := p - c
		var sinir: float = denge.dukkan_carpisma
		if d.length() < sinir:
			p = c + (d.normalized() if d.length() > 0.001 else Vector2(0.0, 1.0)) * sinir
	for pm: Vector4 in denge.palmiyeler:
		var c2 := Vector2(pm.x, pm.y)
		var d2 := p - c2
		var sinir2: float = denge.palmiye_carpisma + r
		if d2.length() < sinir2:
			p = c2 + (d2.normalized() if d2.length() > 0.001 else Vector2(0.0, 1.0)) * sinir2
	return p

func _ruh_adimi(r: TatilRuh, dt: float) -> void:
	var g: Girdi = girdiler[r.girdi_i]
	var y: Vector2 = g.yon()
	r.hiz = y * denge.ruh_hizi
	if y.length() > 0.05:
		r.yon = _bakis(y)
	var p := Vector2(r.a, r.b) + r.hiz * dt
	var al: Rect2 = denge.ruh_alani
	p = p.clamp(al.position, al.end)
	r.a = p.x
	r.b = p.y

# --- altin ---

func _altin_yeri() -> Vector2:
	var al: Rect2 = denge.altin_alani
	var en_iyi := Vector2(al.get_center())
	for deneme in 60:
		var p := Vector2(al.position.x + _rng.randf() * al.size.x, al.position.y + _rng.randf() * al.size.y)
		var uygun := true
		for i in 2:
			if p.distance_to(dukkan_onu(i)) < denge.altin_dukkan_payi or p.distance_to(dukkan_yeri(i)) < denge.altin_dukkan_payi:
				uygun = false
		for pm: Vector4 in denge.palmiyeler:
			if p.distance_to(Vector2(pm.x, pm.y)) < 1.0:
				uygun = false
		for k in altinlar:
			if k["aktif"] and p.distance_to(Vector2(k["a"], k["b"])) < denge.altin_arasi:
				uygun = false
		if uygun:
			return p
		en_iyi = p
	return en_iyi

func _altin_adimi(dt: float) -> void:
	for k in altinlar:
		if not k["aktif"]:
			k["bekle"] -= dt
			if k["bekle"] <= 0.0:
				var p := _altin_yeri()
				k["a"] = p.x
				k["b"] = p.y
				k["aktif"] = true
				efekt_olaylari.append({"tur": "altin_cikti", "a": p.x, "b": p.y})
			continue
		for t in 2:
			var r: TatilRuh = ruhlar[t]
			if sovalyeler[t].bitti() or r.tasinan >= denge.ruh_tasima:
				continue
			if Vector2(r.a, r.b).distance_to(Vector2(k["a"], k["b"])) <= denge.altin_alma:
				k["aktif"] = false
				k["bekle"] = denge.altin_yeniden
				r.tasinan += 1
				altin_toplandi.emit(t)
				titresim.tek(self, r.girdi_i, denge.titresim_altin, "altin")
				efekt_olaylari.append({"tur": "altin_alindi", "takim": t, "a": k["a"], "b": k["b"]})
				break

# Ruh sovalyesine yakinsa tasidigi altin ona akar
func _aktarma(t: int) -> void:
	var r: TatilRuh = ruhlar[t]
	var s: TatilSovalye = sovalyeler[t]
	if r.tasinan <= 0:
		return
	if Vector2(r.a, r.b).distance_to(Vector2(s.a, s.b)) > denge.aktarma_menzili:
		return
	var n := r.tasinan
	r.tasinan = 0
	s.altin += n
	altin_verildi.emit(t, n)
	titresim.tek(self, s.girdi_i, denge.titresim_aktarma, "aktarma")
	titresim.tek(self, r.girdi_i, denge.titresim_aktarma, "aktarma")
	efekt_olaylari.append({"tur": "aktarma", "takim": t, "adet": n})

# --- satin alma ve hediye (sovalye, Carpi) ---

# Sovalyenin onunde durdugu dukkan (-1 yok)
func onundeki_dukkan(s: TatilSovalye) -> int:
	for i in 2:
		if Vector2(s.a, s.b).distance_to(dukkan_onu(i)) <= denge.satin_alma_menzili:
			return i
	return -1

func esine_yakin(t: int) -> bool:
	var s: TatilSovalye = sovalyeler[t]
	var r: TatilRuh = ruhlar[t]
	return Vector2(s.a, s.b).distance_to(Vector2(r.a, r.b)) <= denge.verme_menzili

func _sovalye_eylem(s: TatilSovalye) -> void:
	var g: Girdi = girdiler[s.girdi_i]
	if not g.yeni_basildi("a") or s.bitti():
		return
	var t := s.takim
	if s.hediye != "":
		if esine_yakin(t):
			_hediye_ver(s)
		else:
			_yazi(t, "ESINE YAKLAS", "ipucu")
		return
	var d := onundeki_dukkan(s)
	if d < 0:
		return
	var urun := dukkan_urunu(d)
	if urun != s.urun():
		_yazi(t, "ONCE CICEK" if s.gorev == 1 else "CICEK TAMAM, SIRA KOLYEDE", "ipucu")
		return
	var fiyat := denge.fiyat(urun)
	if s.altin < fiyat:
		altin_yetmedi.emit(t, urun)
		titresim.tek(self, s.girdi_i, denge.titresim_yetmedi, "yetmedi")
		_maskot_ayarla(d, "red", denge.maskot_red_suresi)
		_yazi(t, "ALTIN YETMEDI  %d/%d" % [s.altin, fiyat], "red")
		efekt_olaylari.append({"tur": "yetmedi", "takim": t, "dukkan": d})
		return
	s.altin -= fiyat
	s.hediye = urun
	satin_alindi.emit(t, urun)
	titresim.tek(self, s.girdi_i, denge.titresim_satis, "satis")
	_maskot_ayarla(d, "satis", denge.maskot_satis_suresi)
	_yazi(t, "CICEK ALINDI!" if urun == "cicek" else "KOLYE ALINDI!", "satis")
	efekt_olaylari.append({"tur": "satis", "takim": t, "dukkan": d, "urun": urun})

func _hediye_ver(s: TatilSovalye) -> void:
	var t := s.takim
	var urun := s.hediye
	var r: TatilRuh = ruhlar[t]
	s.hediye = ""
	s.ver_kalan = 0.6
	r.sevinc_kalan = denge.sevinc_suresi
	hediye_verildi.emit(t, urun)
	titresim.tek(self, s.girdi_i, denge.titresim_hediye, "hediye")
	titresim.tek(self, r.girdi_i, denge.titresim_hediye, "hediye")
	efekt_olaylari.append({"tur": "hediye", "takim": t, "urun": urun})
	var biten := s.gorev
	s.gorev += 1
	gorev_tamam.emit(t, biten)
	efekt_olaylari.append({"tur": "gorev_tamam", "takim": t, "gorev": biten})
	if s.gorev <= 2:
		gorev_basladi.emit(t, s.gorev)
		efekt_olaylari.append({"tur": "gorev_basladi", "takim": t, "gorev": s.gorev})
	else:
		s.bitis_t = oyun_t
		r.sevinc_kalan = maxf(r.sevinc_kalan, 999.0)

func _yazi(t: int, metin: String, kip: String) -> void:
	efekt_olaylari.append({"tur": "yazi", "takim": t, "metin": metin, "kip": kip})

# --- maskotlar ---

func _maskot_ayarla(i: int, tepki: String, sure: float) -> void:
	if maskot[i]["tepki"] == "sevinc":
		return
	maskot[i] = {"tepki": tepki, "kalan": sure}
	maskot_tepki.emit(i, tepki)

func _maskot_guncelle(dt: float) -> void:
	for i in 2:
		var m: Dictionary = maskot[i]
		if m["tepki"] != "" and m["tepki"] != "sevinc":
			m["kalan"] -= dt
			if m["kalan"] <= 0.0:
				m["tepki"] = ""
		var yakin := false
		if faz == "oyun":
			for s: TatilSovalye in sovalyeler:
				if Vector2(s.a, s.b).distance_to(dukkan_onu(i)) <= denge.maskot_selam_menzili:
					yakin = true
		if yakin and not _onceki_selam[i] and m["tepki"] == "":
			maskot_tepki.emit(i, "selam")
		_onceki_selam[i] = yakin

# Maskotun o anki hali: "bekle" / "selam" / "satis" / "red" / "sevinc"
func maskot_durumu(i: int) -> String:
	var m: Dictionary = maskot[i]
	if m["tepki"] != "":
		return m["tepki"]
	if _onceki_selam[i]:
		return "selam"
	return "bekle"

# --- izdusum ve kamera (SABIT, tam piksel) ---

static func uv(a: float, b: float) -> Vector2:
	return Vector2((a + b) * IX, (a - b) * IX)

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek - kam_px

func ekran_ab(a: float, b: float, z: float) -> Vector2:
	var w := uv(a, b)
	return ekran(w.x, w.y, z)

func _kamera() -> void:
	olcek = denge.kamera_olcek
	kam_px = (-denge.kamera_kayma).round()

# --- golgelendirici verisi ---

func _cizim_guncelle() -> void:
	if _malzeme == null:
		return
	var m := _malzeme
	m.set_shader_parameter("kam_px", kam_px)
	m.set_shader_parameter("olcek", olcek)
	m.set_shader_parameter("zaman", zaman)
	m.set_shader_parameter("sinirlar", Vector4(denge.ufuk_b, denge.kiyi_b, denge.aciklik_b, denge.orman_b))
	var dk := PackedVector4Array()
	for i in 2:
		var p := dukkan_yeri(i)
		var w := uv(p.x, p.y)
		dk.append(Vector4(w.x, w.y, denge.dukkan_yari, denge.tezgah_boyu))
	m.set_shader_parameter("dukkanlar", dk)
	m.set_shader_parameter("tente_boyu", denge.tente_boyu)
	var pm := PackedVector4Array()
	for v4: Vector4 in denge.palmiyeler:
		var w := uv(v4.x, v4.y)
		pm.append(Vector4(w.x, w.y, v4.z, v4.w))
	var pm_n := mini(pm.size(), 8)
	pm.resize(8)
	m.set_shader_parameter("palmiyeler", pm)
	m.set_shader_parameter("palmiye_sayisi", pm_n)
	var cl := PackedVector4Array()
	for v4: Vector4 in denge.calilar:
		var w := uv(v4.x, v4.y)
		cl.append(Vector4(w.x, w.y, v4.z, v4.w))
	var cl_n := mini(cl.size(), 8)
	cl.resize(8)
	m.set_shader_parameter("calilar", cl)
	m.set_shader_parameter("cali_sayisi", cl_n)
	# renk derecelendirme ve isiklar
	m.set_shader_parameter("renk_tonlama", denge.renk_tonlama)
	m.set_shader_parameter("ortam_isigi", denge.ortam_isigi)
	m.set_shader_parameter("doygunluk_siniri", denge.doygunluk_siniri)
	m.set_shader_parameter("zemin_isigi", denge.zemin_isigi)
	var il := PackedVector4Array()
	var ir := PackedVector4Array()
	for i in 2:
		var p := dukkan_yeri(i)
		var w := uv(p.x, p.y + 1.3)   # tabelanin isigi tezgahin onune havuz dusurur
		il.append(Vector4(w.x, w.y, denge.tabela_isigi.z, denge.tabela_isigi.x))
		var tr: Color = denge.tabela_renkleri[i]
		ir.append(Vector4(tr.r, tr.g, tr.b, denge.tabela_isigi.y * (0.92 + 0.08 * sin(zaman * 3.0 + i))))
	for l: Vector4 in denge.lambalar:
		var w := uv(l.x, l.y)
		il.append(Vector4(w.x, w.y, 0.35, l.z))
		var lr := denge.lamba_rengi
		ir.append(Vector4(lr.r, lr.g, lr.b, l.w))
	var ar := denge.altin_isigi
	for k in altinlar:
		if k["aktif"] and il.size() < 12:
			var w := uv(k["a"], k["b"])
			il.append(Vector4(w.x, w.y, 0.4, ar.x))
			ir.append(Vector4(1.0, 0.75, 0.35, ar.y))
	var il_n := mini(il.size(), 12)
	il.resize(12)
	ir.resize(12)
	m.set_shader_parameter("isiklar", il)
	m.set_shader_parameter("isik_renkleri", ir)
	m.set_shader_parameter("isik_sayisi", il_n)
	if _katman != null and _katman.material is ShaderMaterial:
		(_katman.material as ShaderMaterial).set_shader_parameter("guc", denge.figur_tonlama)

func _exit_tree() -> void:
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/vice_city_tatili.tscn -- --ekran yol.png [--sahne AD] [--tohum N] [--sure N]
#   --sahne: giris | kart | oyun | dukkan | yetmedi | hediye | ikinci_kart | tamam | sonuc | maskot_montaj
#   --kirp yol.png : sahnenin odak noktasi cevresinin 2x yakin kirpimi (--odak x,y ile elle)
#   --renk X : renk derecelendirme gucu (renk_tonlama; 0 = ham dogal renk)
# Dort oyuncuyu TatilBot oynar.
# ======================================================================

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

func botlari_kur(tohum_b := 1) -> void:
	for i in 4:
		girdiler[i] = TatilBot.new(self, i, tohum_b)

# Oyunu cizimsiz hizla ilerlet: kosul dogru olana ya da sure dolana kadar.
func ileri_sar(sure: float, kosul := Callable()) -> void:
	for i in int(sure * 60.0):
		_process(1.0 / 60.0)
		if kosul.is_valid() and kosul.call():
			return

func _son_olay(tur: String, takim := -1) -> bool:
	for e in efekt_olaylari:
		if e["tur"] == tur and (takim < 0 or e.get("takim", -1) == takim):
			return true
	return false

var _odak := Vector2(960.0, 540.0)

func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var cikti := _arg_s(argv, "--ekran")
	if cikti == "":
		return
	tohum = int(_arg_f(argv, "--tohum", 3.0))
	denge = denge.duplicate()
	denge.renk_tonlama = _arg_f(argv, "--renk", denge.renk_tonlama)
	tur_sifirla()
	botlari_kur()
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "oyun"
	if sahne == "maskot_montaj":
		await _maskot_montaj(cikti)
		get_tree().quit()
		return
	_sahne_kur(sahne)
	var sure := _arg_f(argv, "--sure", 0.5)
	if _yakala.is_valid():
		sure = maxf(sure, 8.0)
	var baslangic := Time.get_ticks_usec()
	var yakala_t := -1.0
	while (Time.get_ticks_usec() - baslangic) / 1000000.0 < sure:
		if _yakala.is_valid():
			if yakala_t < 0.0 and _yakala.call():
				yakala_t = zaman
			if yakala_t >= 0.0 and zaman - yakala_t >= _gecikme:
				break
		await get_tree().process_frame
	ekran_dondur = true
	await RenderingServer.frame_post_draw
	print("sahne %s  faz %s  oyun_t %.2f  gorev %d / %d  altin %d / %d  maskot %s / %s" % [sahne, faz, oyun_t,
			sovalyeler[0].gorev, sovalyeler[1].gorev, sovalyeler[0].altin, sovalyeler[1].altin,
			maskot_durumu(0), maskot_durumu(1)])
	var img := get_viewport().get_texture().get_image()
	img.save_png(cikti)
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		var od := _arg_s(argv, "--odak")
		if od.contains(","):
			_odak = Vector2(float(od.get_slice(",", 0)), float(od.get_slice(",", 1)))
		var en := 480
		var boy := 360
		var x := clampi(int(_odak.x) - en / 2, 0, 1920 - en)
		var y := clampi(int(_odak.y) - boy / 2, 0, 1080 - boy)
		var parca := img.get_region(Rect2i(x, y, en, boy))
		parca.resize(en * 2, boy * 2, Image.INTERPOLATE_NEAREST)
		parca.save_png(kirp)
	get_tree().quit()

func _sahne_kur(sahne: String) -> void:
	match sahne:
		"giris":
			ileri_sar(1.2)
		"kart":
			ileri_sar(denge.giris_suresi + 1.2)
		"oyun":
			ileri_sar(denge.giris_suresi + 7.0)
		"dukkan":
			# mavi sovalye Kanzi'den cicek alir (maskot basparmak); odak tezgah
			_odak = ekran_ab(dukkan_yeri(0).x, dukkan_yeri(0).y + 1.0, 1.0)
			ileri_sar(60.0, func() -> bool: return sovalyeler[0].altin >= denge.cicek_fiyati - 1)
			_yakala = func() -> bool: return _son_olay("satis", 0)
			_gecikme = 0.25
		"yetmedi":
			# kirmizi sovalye altinsiz Indy'nin tezgahina gider: maskot somurtur
			var s: TatilSovalye = sovalyeler[1]
			s.gorev = 2
			_odak = ekran_ab(dukkan_yeri(1).x, dukkan_yeri(1).y + 1.0, 1.0)
			ileri_sar(denge.giris_suresi + 0.1)
			var on := dukkan_onu(1)
			s.a = on.x
			s.b = on.y
			s.altin = 2
			(girdiler[2] as TatilBot).zorla_bas = true
			_yakala = func() -> bool: return _son_olay("yetmedi", 1)
			_gecikme = 0.3
		"hediye":
			_odak = Vector2(960.0, 600.0)
			ileri_sar(90.0, func() -> bool: return sovalyeler[0].hediye != "" and esine_yakin(0))
			_yakala = func() -> bool: return _son_olay("hediye", 0)
			_gecikme = 0.35
			_odak = ekran_ab(sovalyeler[0].a, sovalyeler[0].b, 1.0)
		"ikinci_kart":
			ileri_sar(90.0, func() -> bool: return _son_olay("gorev_tamam", 0))
			ileri_sar(1.8)
		"tamam":
			ileri_sar(240.0, func() -> bool: return faz == "tamam")
			ileri_sar(0.9)
		"sonuc":
			ileri_sar(260.0, func() -> bool: return faz == "sonuc")
			ileri_sar(1.0)

# Maskot pozlarinin montaji: iki maskotun butun halleri tek resimde (ekran araci)
func _maskot_montaj(cikti: String) -> void:
	ekran_dondur = true
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dokular: Array = _katman.maskot_dokulari
	if dokular.is_empty():
		push_error("maskot dokulari hazir degil")
		return
	var hal: Array = TatilMaskot.HALLER
	var en: int = (dokular[0][0] as Texture2D).get_width()
	var boy: int = (dokular[0][0] as Texture2D).get_height()
	var img := Image.create_empty(en * hal.size(), boy * 2, false, Image.FORMAT_RGBA8)
	img.fill(TatilMalzeme.KOYU_MOR)
	for m in 2:
		for k in hal.size():
			var d: Image = (dokular[m][k] as Texture2D).get_image()
			img.blend_rect(d, Rect2i(0, 0, en, boy), Vector2i(k * en, m * boy))
	img.save_png(cikti)
