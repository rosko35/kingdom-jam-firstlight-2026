class_name HayatKosusu
extends Node2D

# Hayat Kosusu (4. minigame): cadi dort oyuncuyu OLULER DIYARINA goturur, roller TERS doner (takim karari).
# Ruh kadinlarin artik ayaklari vardir ve KOSARLAR; sovalyeler RUHTUR ve tuzak kurar.
# CAPRAZ eslesme (takim karari): iki paralel, birebir ayni kopru. Kopru 1'de (serit 0) MAVI kadin kosar,
# KIRMIZI sovalye ruhu ona tuzak kurar; kopru 2'de (serit 1) KIRMIZI kadin kosar, MAVI sovalye ruhu.
# BOLUNMUS EKRAN, SABIT OLCEK (takim karari, 12 Aralik): sol yari kopru 1, sag yari kopru 2. Her yarinin
# kamerasi kendi kosucusunu SABIT olcekte izler (olcek hic degismez: harf izgarasi dunyaya civili kalir;
# eski tek ekrandaki yakinlasma / uzaklasma her karede butun harfleri yeniden ornekleyip bozuyordu).
# Tuzakci (sovalye ruhu) her an bir koprunun yarisindadir (oda): baslangicta RAKIP koprudedir ve ilk
# tuzak dugmesinin yanindadir; yarinin ic kenarindan gecerek esinin koprusune gider.
# Carpi: rakip koprude menzildeki en yakin dugmeye basar (beklemeli). Kare: rakip koprude RUH HAMLESI
# (kisa isinlanma), esinin koprusunde YARDIM (tuzagi kilitler ya da dusen esi yakalar).
# Olen kosucu son checkpoint'te yeniden belirir; ceza kaybedilen zamandir (takim karari).
# Takimin sonucu kosucusunun bitis suresidir; ilk bitiren kazanir, puan sureye gore (takim karari).
# Akis: geri sayim -> yaris -> (iki kosucu da bitirince ya da sure dolunca) sonuc. Ses YOK (sinyaller).
# Kollar: 0 = mavi sovalye (tuzakci), 1 = mavi kadin (kosucu), 2 = kirmizi sovalye, 3 = kirmizi kadin.

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz; Emirhan baglar) ---
signal geri_sayim_degisti(kalan: int)               # 3, 2, 1
signal tur_basladi
signal zipladi(takim: int)
signal atildi(takim: int)
signal atilma_kenarda(takim: int)                   # yerde atilma kayanin kenarinda durdu (bosluga tasmaz)
signal tuzak_uyari(serit: int, tur: String)         # dugmeye basildi, uyari basladi
signal tuzak_calisti(serit: int, tur: String, takim: int)   # etki basladi; takim = basan tuzakci
signal tuzak_bosa_gitti(serit: int, tur: String)    # etki bitti, kosucuya degmedi
signal tuzak_isabet(serit: int, tur: String, takim: int)    # takim = etkilenen kosucu
signal tuzak_hazir(serit: int, sira: int)           # bekleme bitti
signal kil_payi(takim: int)                         # takim = tuzaktan kil payi kacan kosucu
signal kandirma_odulu(takim: int)                  # 13 Aralik: bosa giden tuzagin yakinindaki kosucu (odulu alan) hiz alir
signal kosucu_oldu(takim: int, neden: String)       # "bosluk", "dusen_kaya", "kutuk", "ruh_alevi", "ruzgar"
signal yeniden_dogdu(takim: int)                    # checkpoint'te kontrol geri geldi
signal checkpoint(takim: int, sira: int)            # 1..4
signal yardim_kilit(takim: int)                     # takim = yardim eden sovalye
signal yardim_yakaladi(takim: int)
signal ruh_hamlesi(takim: int)                      # rakip koprude Kare: kisa isinlanma
signal ruh_yari_degisti(takim: int, oda: int)       # sovalye ruhu obur kopruye / yariya gecti
signal catal_secildi(serit: int, yon: String)       # "sol" / "sag"
signal kosucu_bitirdi(takim: int, sure: float)
signal takim_kazandi(takim: int)
signal tur_bitti(sonuc: Dictionary)
signal duraklatildi_degisti(durum: bool)

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const TUS_U_IKI_NOKTA := 0x00DC
const YARI := Vector2(960.0, 1080.0)      # bir yarinin boyu (px)
const ODAK := Vector2(480.0, 600.0)       # kamera merkezinin yari icindeki yeri
const AD := ["MAVI", "KIRMIZI"]

@export var denge: KosuDenge
@export var cihazlar: Array[int] = [0, 1, 2, 3]   # mavi sovalye, mavi kadin, kirmizi sovalye, kirmizi kadin
@export var klavyeler: Array[int] = [0, 1, 2, 3]  # tek basina test icin (Girdi.DUZEN); -1 kapali

var parkur: KosuParkur
var kosucular: Array = []          # takim -> KosuKosucu (serit = takim)
var tuzakcilar: Array = []         # takim -> KosuTuzakci
var girdiler: Array = []
var titresim := KosuTitresim.new()

var faz := "geri_sayim"            # geri_sayim, yaris, sonuc
var geri_sayim := 3.0
var zaman := 0.0                   # yaris saati (sallanan kayalar, sureler)
var anim := 0.0                    # animasyon saati
var duraklatildi := false
var kazanan := -1                  # 0 / 1, 2 = berabere
var turnuva_puani := [0, 0]
var sonuc := {}
var simule_edildi := false
var ekran_dondur := false
var efekt_olaylari: Array = []     # bu karenin tek seferlik efektleri (katman ve arayuz okur); "serit" = yari
var sahte_kollar = null            # yalnizca test
var tuzakci_kadraj := true         # tuzakci kendi yarisinin gorunen alanindan cikamaz (birim testleri kapatir)
var catal_secim := [{}, {}]        # serit -> {grup: yon}
var bildirim: Array = []           # arayuz: kisa yazilar {metin, t, renk, yari}
var duraksama := 0.0               # isabet ani kisa duraksama (kalan sn; oyun saati durur, cizim surer)

var olcek := 72.0                  # SABIT (denge.kamera_olcegi)
var kam: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]        # yari -> dunya pikselinde sol ust kose (tam piksel)
var _kam_merkez: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]  # yari -> izdusum biriminde kamera merkezi
var _sarsinti: Array[float] = [0.0, 0.0]
var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _esc_onceki := false
var _onceki_geri_sayim := -1
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []
var _yakala := Callable()          # ekran araci
var _gecikme := 0.0

var _malzemeler: Array = []
var _katmanlar: Array = []
var _arayuz: Control
var _kaya_img: Array = []
var _kaya_doku: Array = []
const KAYA_EN_COK := 48
const KAYA_TEXEL := 4

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/kosu_denge.tres")
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	var rampa := Dokular.rampa(KosuMalzeme.LISTE)
	for t in 2:
		var m := get_node("Zemin%d" % t).material as ShaderMaterial
		m.set_shader_parameter("rampa", rampa)
		var img := Image.create_empty(KAYA_TEXEL, KAYA_EN_COK, false, Image.FORMAT_RGBAF)
		var doku := ImageTexture.create_from_image(img)
		m.set_shader_parameter("kayalar", doku)
		m.set_shader_parameter("serit", t)
		_malzemeler.append(m)
		_kaya_img.append(img)
		_kaya_doku.append(doku)
		var kt: Node2D = get_node("Yari%d/Karakterler" % t)
		kt.oyun = self
		kt.yari = t
		_katmanlar.append(kt)
		# piksel sprite efekt katmani (yalniz sunum; kosu_efekt.gd). Sahne dugumu yoksa atlanir.
		var ef := get_node_or_null("Yari%d/Efektler" % t)
		if ef != null:
			ef.kur(self, t)
	_katmanlar[1].kaynak = _katmanlar[0]
	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	tur_sifirla()
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, KosuMalzeme.LISTE)
	for m: ShaderMaterial in _malzemeler:
		m.set_shader_parameter("atlas", atlas)
	_ekran_al()

# --- tur ---

func tur_sifirla() -> void:
	parkur = KosuParkur.new(denge)
	olcek = denge.kamera_olcegi
	kosucular = []
	tuzakcilar = []
	var ilk := parkur.ilk_tuzak()
	for t in 2:
		var k := KosuKosucu.new(t)
		var y := parkur.cp_yeri(t, 0)
		k.yerlestir(y.x, y.y)
		k.kaya = parkur.cpler[0]
		kosucular.append(k)
		# takim karari: sovalye ruhu RAKIP koprunun ILK tuzak dugmesinin yaninda baslar
		var tc := KosuTuzakci.new(t)
		var r := 1 - t
		var dy := parkur.dugme_yeri(r, ilk) if ilk >= 0 else Vector3(parkur.serit_u(r), 4.0, 0.0)
		tc.yerlestir(dy.x - denge.baslangic_dugme_payi, dy.y, denge, r)
		tuzakcilar.append(tc)
	faz = "geri_sayim"
	geri_sayim = denge.geri_sayim
	zaman = 0.0
	anim = 0.0
	kazanan = -1
	turnuva_puani = [0, 0]
	sonuc = {}
	catal_secim = [{}, {}]
	bildirim.clear()
	duraklat(false)
	efekt_olaylari.clear()
	duraksama = 0.0
	_sarsinti = [0.0, 0.0]
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	_kamera(0.0)
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	for kt in _katmanlar:
		kt.temizle()

func oyunda() -> bool:
	return faz == "yaris"

func kosucu_girdi(t: int) -> Girdi:
	return girdiler[t * 2 + 1]

func tuzakci_girdi(t: int) -> Girdi:
	return girdiler[t * 2]

func kalan_sure() -> float:
	return maxf(0.0, denge.sure_siniri - zaman)

func ipucu_orani() -> float:
	if faz == "geri_sayim":
		return 1.0
	if faz != "yaris":
		return 0.0
	return clampf(denge.ipucu_suresi + 0.5 - zaman, 0.0, 1.0)

# --- duraklatma, kollar (diger oyunlarla ayni mantik) ---

func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(dd: bool) -> void:
	if duraklatildi == dd:
		return
	duraklatildi = dd
	duraklatildi_degisti.emit(dd)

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
	# Esc: klavyeyle tek basina test icin duraklatma (kolda Options)
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE)
	var esc_yeni := esc and not _esc_onceki
	_esc_onceki = esc
	if oyunda():
		var dd := esc_yeni
		for g in girdiler:
			if g.yeni_basildi("options"):
				dd = true
		if dd:
			duraklat(not duraklatildi)
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if faz == "sonuc" and _sonuc_zaman > 0.8:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()
	simule_edildi = not duraklatildi and not ekran_dondur
	# isabet ani kisa duraksama: oyun saati iki yari icin birlikte durur (adil), cizim ve sarsinti surer
	if simule_edildi and duraksama > 0.0:
		duraksama = maxf(0.0, duraksama - dt)
		simule_edildi = false
		anim += dt * 0.15
	if simule_edildi:
		adim(dt)
	titresim.guncelle(dt, self)
	if not ekran_dondur:
		_kamera(dt)
		if faz == "yaris":
			# kamera kaydiktan sonra da: tuzakci hicbir karede yarisinin gorunen alani disinda kalmaz
			for tc: KosuTuzakci in tuzakcilar:
				_tuzakci_sinirla(tc, false)
	_cizim_guncelle()

# Oyun saatinin bir adimi (testler de dogrudan cagirir)
func adim(dt: float) -> void:
	anim += dt
	match faz:
		"geri_sayim":
			_geri_sayim_adimi(dt)
		"yaris":
			_yaris_adimi(dt)
		"sonuc":
			_sonuc_zaman += dt
			for t in 2:
				kosucular[t].adim += dt * 1.5
				tuzakcilar[t].guncelle(dt, tuzakci_girdi(t), denge, false)
	for b in bildirim:
		b["t"] += dt
	bildirim = bildirim.filter(func(b): return b["t"] < b["omur"])

func _geri_sayim_adimi(dt: float) -> void:
	geri_sayim -= dt
	var n := int(ceil(geri_sayim))
	if n != _onceki_geri_sayim and n > 0:
		geri_sayim_degisti.emit(n)
	_onceki_geri_sayim = n
	for t in 2:
		kosucular[t].guncelle(dt, kosucu_girdi(t), parkur, denge, zaman, false)
		tuzakcilar[t].guncelle(dt, tuzakci_girdi(t), denge, false)
	if geri_sayim <= 0.0:
		_kollari_izle()
		faz = "yaris"
		zaman = 0.0
		tur_basladi.emit()

func _yaris_adimi(dt: float) -> void:
	zaman += dt
	# 1) tuzakcilar: ucus, basma, hamle / yardim
	for t in 2:
		var tc: KosuTuzakci = tuzakcilar[t]
		var g := tuzakci_girdi(t)
		tc.guncelle(dt, g, denge, true)
		_tuzakci_sinirla(tc, true)
		if g.yeni_basildi("a"):
			_tuzak_bas(t)
		if g.yeni_basildi("b"):
			if tc.rakip_kopruda():
				_hamle(t)
			else:
				_yardim(t)
	# 2) tuzaklar
	for s in 2:
		for tz: KosuTuzak in parkur.tuzaklar[s]:
			for e in tz.guncelle(dt, denge):
				match e:
					"etkin":
						_tuzak_etkin(s, tz)
					"bitti":
						if not tz.isabet:
							_bosa_gitti(s, tz)
					"hazir":
						tuzak_hazir.emit(s, tz.sira)
	# 3) kosucular
	for t in 2:
		var k: KosuKosucu = kosucular[t]
		for e in k.guncelle(dt, kosucu_girdi(t), parkur, denge, zaman, true):
			match e:
				"zipla":
					zipladi.emit(t)
					titresim.tek(self, t * 2 + 1, denge.titresim_zipla, "zipla")
					_efekt("zipla", t, k.u, k.v, k.z)
				"atil":
					atildi.emit(t)
					_efekt("atilma", t, k.u, k.v, k.z)
				"kenar":
					atilma_kenarda.emit(t)
					titresim.tek(self, t * 2 + 1, denge.titresim_kenar, "kenar")
					_efekt("kenar", t, k.u, k.v, k.z)
				"dusus":
					_efekt("dusus", t, k.u, k.v, k.z)
				"olum":
					_olum_bildir(t)
				"dogdu":
					yeniden_dogdu.emit(t)
					_efekt("dogma", t, k.u, k.v, k.z)
				"indi":
					_efekt("inis", t, k.u, k.v, k.z)
		if k.canli() and not k.bitirdi:
			_checkpoint_kontrol(t)
			_catal_kontrol(t)
			if k.yerde and k.v >= parkur.bitis_v:
				k.bitirdi = true
				k.bitis_suresi = zaman
				kosucu_bitirdi.emit(t, zaman)
				_efekt("bitis", t, k.u, k.v, k.z)
				_bildir("%s KADIN BITIRDI  %.1f sn" % [AD[t], zaman], Figur.TAKIM_RENGI[t], 3.0, t)
	# 4) etkin tuzaklarin kosuculara etkisi
	for s in 2:
		for tz: KosuTuzak in parkur.tuzaklar[s]:
			if tz.durum == "etkin":
				_tuzak_etki(s, tz)
	# 5) bitis
	if (kosucular[0].bitirdi and kosucular[1].bitirdi) or zaman >= denge.sure_siniri:
		_bitir()

# Efekt olayi; serit = hangi yarida / kopruda cizilir (verilmezse takim)
func _efekt(tur: String, takim: int, u: float, v: float, z: float, ek := {}) -> void:
	var e := {"tur": tur, "takim": takim, "u": u, "v": v, "z": z, "serit": takim}
	e.merge(ek, true)
	efekt_olaylari.append(e)

func _bildir(metin: String, renk: Color, omur := 2.0, yari := -1) -> void:
	bildirim.append({"metin": metin, "t": 0.0, "omur": omur, "renk": renk, "yari": yari})

func _olum_bildir(t: int) -> void:
	var k: KosuKosucu = kosucular[t]
	kosucu_oldu.emit(t, k.olum_nedeni)
	titresim.tek(self, t * 2 + 1, denge.titresim_olum, "olum")
	_efekt("olum", t, k.hayalet["u"], k.hayalet["v"], k.hayalet["z"], {"neden": k.olum_nedeni})
	sars(t, denge.sarsinti_olum)

# --- checkpoint, catal ---

func _checkpoint_kontrol(t: int) -> void:
	var k: KosuKosucu = kosucular[t]
	if not k.yerde:
		return
	var j := parkur.cpler.find(k.kaya)
	if j > k.cp:
		var kk: Dictionary = parkur.kayalar[k.kaya]
		if k.v >= (float(kk["v0"]) + float(kk["v1"])) * 0.5 - 1.0:
			k.cp = j
			checkpoint.emit(t, j)
			titresim.tek(self, t * 2 + 1, denge.titresim_checkpoint, "checkpoint")
			var y := parkur.cp_yeri(t, j)
			_efekt("checkpoint", t, y.x, y.y, 0.0)

func _catal_kontrol(t: int) -> void:
	var k: KosuKosucu = kosucular[t]
	if not k.yerde or k.kaya < 0:
		return
	var kol: String = parkur.kayalar[k.kaya]["catal"]
	if kol == "":
		return
	for c in parkur.catallar:
		if c["sol"] == k.kaya or c["sag"] == k.kaya:
			var g: int = c["grup"]
			if catal_secim[t].get(g, "") != kol:
				catal_secim[t][g] = kol
				catal_secildi.emit(t, kol)
			return

# --- tuzakci: basma, hamle, yardim ---

func _yatay(a: Vector3, b: Vector2) -> float:
	return Vector2(a.x, a.y).distance_to(b)

# Tuzakcinin basabilecegi (menzildeki, bulundugu RAKIP kopruden) en yakin dugme: [serit, indeks] ya da [].
# Kendi esinin koprusunde basacak dugme yoktur (takim karari: esine tuzak kuramaz).
func menzildeki_dugme(t: int) -> Array:
	var tc: KosuTuzakci = tuzakcilar[t]
	var s := tc.oda
	if s == t:
		return []
	var en := []
	var en_m := denge.basma_menzili
	for i in parkur.tuzaklar[s].size():
		var m := _yatay(parkur.dugme_yeri(s, i), tc.p())
		if m <= en_m:
			en_m = m
			en = [s, i]
	return en

func _tuzak_bas(t: int) -> void:
	var tc: KosuTuzakci = tuzakcilar[t]
	var hedef := menzildeki_dugme(t)
	tc.poz("bas", 0.35)
	if hedef.is_empty():
		titresim.tek(self, t * 2, denge.titresim_bosa, "bosa")
		_efekt("bas_bos", t, tc.u, tc.v, tc.z, {"serit": tc.oda})
		return
	var s: int = hedef[0]
	var i: int = hedef[1]
	if not parkur.bas(s, i, t):
		titresim.tek(self, t * 2, denge.titresim_bosa, "bosa")
		_efekt("bas_bos", t, tc.u, tc.v, tc.z, {"serit": s})
		return
	var tz: KosuTuzak = parkur.tuzaklar[s][i]
	tuzak_uyari.emit(s, tz.ad())
	titresim.tek(self, t * 2, denge.titresim_basma, "basma")
	var dy := parkur.dugme_yeri(s, i)
	_efekt("bas", t, dy.x, dy.y, dy.z, {"serit": s, "sira": i})

# Ruh hamlesi (takim karari, rakip koprude Kare): cubuk yonune kisa isinlanma
func _hamle(t: int) -> void:
	var tc: KosuTuzakci = tuzakcilar[t]
	var u0 := tc.u
	var v0 := tc.v
	if not tc.hamle(tuzakci_girdi(t), denge):
		titresim.tek(self, t * 2, denge.titresim_bosa, "bosa")
		return
	ruh_hamlesi.emit(t)
	titresim.tek(self, t * 2, denge.titresim_hamle, "hamle")
	_efekt("hamle", t, u0, v0, tc.z, {"serit": tc.oda, "yon": tc.hamle_yonu})

func _yardim(t: int) -> void:
	var tc: KosuTuzakci = tuzakcilar[t]
	if tc.yardim_bekleme > 0.0:
		titresim.tek(self, t * 2, denge.titresim_bosa, "bosa")
		return
	var k: KosuKosucu = kosucular[t]
	# 1) dusen esi yakala
	if k.durum == "dusus" and Vector2(k.u, k.v).distance_to(tc.p()) <= denge.yakalama_menzili:
		var yer := guvenli_yer(t)
		k.yakala(Vector3(yer["u"], yer["v"], 0.0), yer["kaya"], denge)
		tc.yardim_bekleme = denge.yardim_beklemesi
		tc.poz("yardim", 0.5)
		tc.yardim_hedef = Vector3(k.u, k.v, k.z)
		yardim_yakaladi.emit(t)
		titresim.tek(self, t * 2, denge.titresim_yardim, "yardim")
		titresim.tek(self, t * 2 + 1, denge.titresim_yardim, "yakalandi")
		_efekt("yakalama", t, k.u, k.v, k.z)
		return
	# 2) esin koprusunde yakindaki tuzagi kilitle
	var en := -1
	var en_m := denge.kilit_menzili
	for i in parkur.tuzaklar[t].size():
		var tz: KosuTuzak = parkur.tuzaklar[t][i]
		var m := minf(_yatay(parkur.dugme_yeri(t, i), tc.p()), _kayaya_uzaklik(t, tz.kaya, tc.p()))
		if m <= en_m:
			en_m = m
			en = i
	if en < 0:
		titresim.tek(self, t * 2, denge.titresim_bosa, "bosa")
		_efekt("yardim_bos", t, tc.u, tc.v, tc.z)
		return
	var tz2: KosuTuzak = parkur.tuzaklar[t][en]
	tz2.kilit_kalan = denge.kilit_suresi
	tc.yardim_bekleme = denge.yardim_beklemesi
	tc.poz("yardim", 0.5)
	var c := parkur.kaya_merkez(t, tz2.kaya, zaman)
	tc.yardim_hedef = Vector3(c.x, c.y, 0.3)
	yardim_kilit.emit(t)
	titresim.tek(self, t * 2, denge.titresim_yardim, "yardim")
	_efekt("kilit", t, c.x, c.y, 0.3, {"sira": en})

func _kayaya_uzaklik(s: int, i: int, p: Vector2) -> float:
	var r := parkur.kaya_kutu(s, i, zaman)
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return q.distance_to(p)

# Yakalanan kosucunun birakilacagi yer: son basilan kaya ayaktaysa ve ustunde etkin tuzak yoksa orasi,
# yoksa gerideki ilk guvenli kaya, o da yoksa son checkpoint.
func guvenli_yer(t: int) -> Dictionary:
	var k: KosuKosucu = kosucular[t]
	var adaylar := [k.son_kaya]
	var sirali := []
	for i in parkur.kayalar.size():
		if float(parkur.kayalar[i]["v1"]) <= k.v + 0.5:
			sirali.append(i)
	sirali.sort_custom(func(a, b): return parkur.kayalar[a]["v1"] > parkur.kayalar[b]["v1"])
	adaylar.append_array(sirali)
	for i in adaylar:
		if i < 0:
			continue
		if parkur.kaya_ust(t, i) < -0.01:
			continue
		var tz := parkur.tuzagi(t, i)
		if tz != null and (tz.durum == "uyari" or tz.durum == "etkin"):
			continue
		var r := parkur.kaya_kutu(t, i, zaman).grow(-0.45)
		var q := Vector2(clampf(k.u, r.position.x, maxf(r.position.x, r.end.x)),
				clampf(k.v, r.position.y, maxf(r.position.y, r.end.y)))
		return {"u": q.x, "v": q.y, "kaya": i}
	var y := parkur.cp_yeri(t, k.cp)
	return {"u": y.x, "v": y.y, "kaya": parkur.cpler[k.cp]}

# Tuzakci koprusunun bolgesinden ve yarisinin gorunen alanindan cikamaz. Ic kenara (ekranin ortasi)
# dogru ucarken kenara varirsa obur kopruye / yariya gecer (takim karari). Kamera kaydigi icin kenara
# itilmesi gecis saymaz: gecis yalnizca o yone ucarken olur (gecis_olabilir).
func _tuzakci_sinirla(tc: KosuTuzakci, gecis_olabilir: bool) -> void:
	var su := parkur.serit_u(tc.oda)
	var dis := denge.serit_yari + denge.ucus_payi
	tc.u = clampf(tc.u, su - dis, su + dis)
	tc.v = clampf(tc.v, -denge.dag_derinligi * 0.5, parkur.bitis_v + 8.0)
	if not tuzakci_kadraj:
		return
	var e := yerel(tc.oda, tc.u, tc.v, tc.z)
	var pay := denge.ekran_payi
	var alan := Rect2(pay, denge.ust_pay + pay, YARI.x - pay * 2.0, YARI.y - denge.ust_pay - pay * 2.0)
	var ekran_hiz := (tc.hiz.x + tc.hiz.y) * IX
	if gecis_olabilir:
		if tc.oda == 0 and e.x > alan.end.x and ekran_hiz > 0.5:
			_yari_degistir(tc, 1, e.y)
			return
		if tc.oda == 1 and e.x < alan.position.x and ekran_hiz < -0.5:
			_yari_degistir(tc, 0, e.y)
			return
	var ek := Vector2(clampf(e.x, alan.position.x, alan.end.x), clampf(e.y, alan.position.y, alan.end.y))
	if ek != e:
		var w := dunya(tc.oda, ek, tc.z)
		tc.u = w.x
		tc.v = w.y

func _yari_degistir(tc: KosuTuzakci, yeni: int, ekran_y: float) -> void:
	var pay := denge.ekran_payi
	var eski := tc.oda
	tc.oda = yeni
	var lx := pay + 6.0 if yeni == 1 else YARI.x - pay - 6.0
	var ly := clampf(ekran_y, denge.ust_pay + pay, YARI.y - pay)
	var w := dunya(yeni, Vector2(lx, ly), tc.z)
	tc.u = w.x
	tc.v = w.y
	tc.iz.clear()
	tc.yari_gecis_t = 0.0
	tc.hamle_kalan = 0.0
	ruh_yari_degisti.emit(tc.takim, yeni)
	titresim.tek(self, tc.takim * 2, denge.titresim_yari, "yari")
	_efekt("yari_cikis", tc.takim, 0.0, 0.0, 0.0, {"serit": eski, "ekran_y": ly})
	_efekt("yari_giris", tc.takim, tc.u, tc.v, tc.z, {"serit": yeni, "ekran_y": ly})

# --- tuzaklarin etkisi ---

func _tuzak_etkin(s: int, tz: KosuTuzak) -> void:
	tuzak_calisti.emit(s, tz.ad(), tz.basan)
	var c := parkur.kaya_merkez(s, tz.kaya, zaman)
	_efekt("tuzak_etkin", s, c.x, c.y, 0.0, {"tuzak": tz.tur, "sira": tz.sira})
	if tz.tur == KosuTuzak.Tur.DUSEN:
		sars(s, denge.sarsinti_kaya)
	# KIL PAYI: kosucu bu kayadan az once ayrildiysa (yalniz gorsel ve sinyal; oyun saati bozulmaz)
	var k: KosuKosucu = kosucular[s]
	if k.canli() and not k.bitirdi and k.cikilan_kaya == tz.kaya and k.kaya != tz.kaya \
			and zaman - k.kaya_cikis_t <= denge.kil_payi_suresi:
		_kil_payi(s)

func _kil_payi(s: int) -> void:
	var k: KosuKosucu = kosucular[s]
	kil_payi.emit(s)
	titresim.tek(self, s * 2 + 1, denge.titresim_kil_payi, "kil_payi")
	_efekt("kil_payi", s, k.u, k.v, k.z)

func _bosa_gitti(s: int, tz: KosuTuzak) -> void:
	tuzak_bosa_gitti.emit(s, tz.ad())
	if tz.basan >= 0:
		titresim.tek(self, tz.basan * 2, denge.titresim_bosa, "bosa")
		var tc: KosuTuzakci = tuzakcilar[tz.basan]
		tc.poz("bosa", 0.7)
		_efekt("bosa", tz.basan, tc.u, tc.v, tc.z, {"serit": tc.oda})
	# kutuk: kosucu sarkacin altindan / yanindan az farkla kurtulduysa kil payi
	if tz.tur == KosuTuzak.Tur.KUTUK:
		var k: KosuKosucu = kosucular[s]
		if k.canli() and not k.bitirdi and _kayaya_uzaklik(s, tz.kaya, Vector2(k.u, k.v)) < 1.0:
			_kil_payi(s)
	_kandirma_kontrol(s, tz)

# KANDIRMA ODULU (13 Aralik, Emre karari; sayilar VARSAYIM): tuzak bosa gittiginde koprunun kosucusu
# tuzagin kayasina kandirma_mesafesi icindeyse kisa hiz alir; o tuzagin beklemesi uzar (catalda ortak).
func _kandirma_kontrol(s: int, tz: KosuTuzak) -> void:
	var k: KosuKosucu = kosucular[s]
	if not k.canli() or k.bitirdi:
		return
	if _kayaya_uzaklik(s, tz.kaya, Vector2(k.u, k.v)) > denge.kandirma_mesafesi:
		return
	k.hiz_odulu_kalan = denge.kandirma_hiz_suresi
	tz.beklemeyi_uzat(denge.kandirma_beklemesi)
	if tz.grup >= 0:
		for o: KosuTuzak in parkur.tuzaklar[s]:
			if o != tz and o.grup == tz.grup:
				o.beklemeyi_uzat(denge.kandirma_beklemesi)
	kandirma_odulu.emit(s)
	titresim.tek(self, s * 2 + 1, denge.titresim_kandirma, "kandirma")
	_efekt("kandirma", s, k.u, k.v, k.z)

func _isabet(s: int, tz: KosuTuzak) -> void:
	if tz.isabet:
		return
	tz.isabet = true
	tuzak_isabet.emit(s, tz.ad(), s)
	duraksama = maxf(duraksama, denge.duraksama)
	if tz.basan >= 0:
		titresim.tek(self, tz.basan * 2, denge.titresim_isabet, "isabet")
	var k: KosuKosucu = kosucular[s]
	_efekt("isabet", s, k.u, k.v, k.z, {"tuzak": tz.tur})

func _tuzak_etki(s: int, tz: KosuTuzak) -> void:
	var k: KosuKosucu = kosucular[s]
	if not k.canli() or k.bitirdi:
		return
	var korumali := k.dokunulmaz_kalan > 0.0
	var r := parkur.kaya_kutu(s, tz.kaya, zaman)
	var ustte := k.u >= r.position.x and k.u <= r.end.x and k.v >= r.position.y and k.v <= r.end.y
	match tz.tur:
		KosuTuzak.Tur.DUSEN:
			# ustunde duran kosucu kayayla birlikte duser (dusus esigini gecince)
			if k.kaya == tz.kaya or (ustte and k.z < 0.3):
				k.son_tuzak = tz.tur
				k.son_tuzak_t = zaman
				_isabet(s, tz)
		KosuTuzak.Tur.KUTUK:
			if korumali or k.itildi:
				return
			var ky := parkur.kutuk_yeri(s, tz.sira, zaman)
			var lu: float = ky["u"]
			var lz: float = ky["z"]
			if absf(k.v - float(ky["v"])) <= float(ky["yari"]) and absf(k.u - lu) <= denge.kutuk_yaricapi + 0.3 \
					and k.z < lz + denge.kutuk_yaricapi and k.z + 1.5 > lz - denge.kutuk_yaricapi:
				var yon := signf(tz.yon.x) if tz.yon.x != 0.0 else 1.0
				k.it(Vector2(yon * denge.kutuk_itme, 0.0), denge.kutuk_itme_yukari, denge, tz.tur, zaman)
				_isabet(s, tz)
				sars(s, denge.sarsinti_kutuk)
				_efekt("kutuk_isabet", s, k.u, k.v, k.z + 0.9)
		KosuTuzak.Tur.ALEV:
			if korumali:
				return
			if ustte and k.z < parkur.kaya_ust(s, tz.kaya) + denge.alev_boyu:
				_isabet(s, tz)
				k.oldur(zaman, denge, "ruh_alevi")
				_olum_bildir(s)
		KosuTuzak.Tur.RUZGAR:
			if korumali or k.itildi:
				return
			if k.yerde and k.kaya == tz.kaya:
				k.it(tz.yon * denge.ruzgar_hizi, denge.ruzgar_yukari, denge, tz.tur, zaman)
				_isabet(s, tz)
				sars(s, denge.sarsinti_isabet)
				_efekt("ruzgar_isabet", s, k.u, k.v, k.z)

# --- bitis ve puan ---

func _bitir() -> void:
	faz = "sonuc"
	_sonuc_zaman = 0.0
	var k0: KosuKosucu = kosucular[0]
	var k1: KosuKosucu = kosucular[1]
	var ilerleme := []
	for k: KosuKosucu in kosucular:
		ilerleme.append(1.0 if k.bitirdi else parkur.ilerleme(k.v if k.canli() else parkur.cp_yeri(k.takim, k.cp).y))
	var olumler := [k0.olum_sayisi, k1.olum_sayisi]
	if k0.bitirdi and k1.bitirdi:
		if k0.bitis_suresi != k1.bitis_suresi:
			kazanan = 0 if k0.bitis_suresi < k1.bitis_suresi else 1
		else:
			kazanan = _olume_gore(olumler)
	elif k0.bitirdi or k1.bitirdi:
		kazanan = 0 if k0.bitirdi else 1
	else:
		if absf(ilerleme[0] - ilerleme[1]) * parkur.bitis_v > 0.05:
			kazanan = 0 if ilerleme[0] > ilerleme[1] else 1
		else:
			kazanan = _olume_gore(olumler)
	turnuva_puani = puan_hesapla(kazanan, [k0.bitirdi, k1.bitirdi], [k0.bitis_suresi, k1.bitis_suresi], ilerleme)
	var metin := "BERABERE" if kazanan == 2 else "%s TAKIM KAZANDI" % AD[kazanan]
	sonuc = {"kazanan": kazanan, "metin": metin, "puanlar": turnuva_puani.duplicate(),
		"sureler": [k0.bitis_suresi if k0.bitirdi else -1.0, k1.bitis_suresi if k1.bitirdi else -1.0],
		"olumler": olumler, "ilerleme": ilerleme, "bitirdi": [k0.bitirdi, k1.bitirdi],
		"sure_doldu": not (k0.bitirdi and k1.bitirdi)}
	for t in 2:
		var k: KosuKosucu = kosucular[t]
		if k.canli() or k.bitirdi:
			k.durum = "zafer" if (kazanan == t or kazanan == 2) else "yenilgi"
	if kazanan != 2:
		takim_kazandi.emit(kazanan)
	tur_bitti.emit(sonuc)

func _olume_gore(olumler: Array) -> int:
	if olumler[0] == olumler[1]:
		return 2
	return 0 if olumler[0] < olumler[1] else 1

# Turnuva puani. puan_kipi 0 (sureye gore, VARSAYIM sayilarla): bitiren 5 uzerinden; ilk bitiren 5,
# ikinci bitiren aradaki her 10 sn (baslamis) icin 1 kaybeder (en az 1; esit surede olumle kaybeden 4);
# bitiremeyen 1 (parkurun yarisini gectiyse) ya da 0; ikisi de bitiremezse ondeki 2. Berabere 5-5
# (ikisi de bitirdiyse) ya da ilerlemeye gore. puan_kipi 1: kazanan 5, kaybeden 2, berabere 5-5.
func puan_hesapla(kaz: int, bitti: Array, sure: Array, ilerleme: Array) -> Array:
	var d := denge
	var p := [0, 0]
	if d.puan_kipi == 1:
		if kaz == 2:
			return [d.puan_berabere, d.puan_berabere]
		p[kaz] = d.puan_basit.x
		p[1 - kaz] = d.puan_basit.y
		return p
	for t in 2:
		if not bitti[t]:
			p[t] = 1 if ilerleme[t] >= d.puan_bitiremeyen_esik else 0
	if bitti[0] and bitti[1]:
		if kaz == 2:
			return [d.puan_berabere, d.puan_berabere]
		var fark: float = absf(sure[0] - sure[1])
		var kayip := maxi(1, int(ceil(fark / d.puan_fark_adimi - 0.0001)))
		p[kaz] = d.puan_taban
		p[1 - kaz] = maxi(d.puan_en_az, d.puan_taban - kayip)
	elif bitti[0] or bitti[1]:
		p[kaz] = d.puan_taban
	elif kaz != 2:
		p[kaz] = maxi(p[kaz], d.puan_sure_doldu_kazanan)
	return p

# --- izdusum ve kamera (bolunmus ekran, sabit olcek) ---

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

# Dunya pikseli (olcek sabit; kameradan bagimsiz). Katmanlar bu uzayda cizer, kendilerini -kam kaydirir.
func dunya_px(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek

# Yari icinde yerel ekran noktasi (0..960, 0..1080)
func yerel(yari: int, u: float, v: float, z: float) -> Vector2:
	return dunya_px(u, v, z) - kam[yari]

# Tam ekranda nokta (arayuz)
func ekran(yari: int, u: float, v: float, z: float) -> Vector2:
	return yerel(yari, u, v, z) + Vector2(YARI.x * yari, 0.0)

# Yerel ekran noktasi -> dunya (u, v), z yuksekliginde
func dunya(yari: int, e: Vector2, z: float) -> Vector2:
	var p := (e + kam[yari]) / olcek
	var a := p.x / IX
	var b := (p.y + z * IZ) / IY
	return Vector2((a + b) * 0.5, (a - b) * 0.5)

# Kosucunun kameranin izledigi noktasi: kosucunun onunde (kamera_ileri), yanal hareketin bir kismi
func _kamera_hedefi(t: int) -> Vector2:
	var k: KosuKosucu = kosucular[t]
	var su := parkur.serit_u(t)
	var kv := k.v
	var ku := k.u
	if k.durum == "olu" or k.durum == "dogma":
		var y := parkur.cp_yeri(t, k.cp)
		kv = y.y
		ku = y.x
	var ileri := denge.kamera_ileri if faz != "sonuc" else 1.0
	return izdusum(su + (ku - su) * denge.kamera_yan_takip, minf(kv + ileri, parkur.bitis_v + 3.0), 0.0)

func _kamera(dt: float) -> void:
	for t in 2:
		_sarsinti[t] = maxf(0.0, _sarsinti[t] - dt * denge.sarsinti_sonumu)
		var hedef := _kamera_hedefi(t)
		if dt <= 0.0:
			_kam_merkez[t] = hedef
		else:
			var yeni := (_kam_merkez[t] as Vector2).lerp(hedef, 1.0 - exp(-dt * denge.kamera_yumusatma))
			# uzak hedefe (olum / dogma) sicramaz: en hizli kayma sinirli
			_kam_merkez[t] = _kam_merkez[t] + (yeni - _kam_merkez[t]).limit_length(denge.kamera_en_hizli * dt / olcek)
			# kosucu hicbir an yarisinin guvenli alanindan cikmasin (yumusatma geride kalsa bile)
			var k: KosuKosucu = kosucular[t]
			if k.durum != "olu" and k.durum != "dusus" and k.durum != "dogma":
				var kp := izdusum(k.u, k.v, maxf(k.z, -0.5)) * olcek
				var guv := Rect2(90.0, denge.ust_pay + 110.0, YARI.x - 180.0, YARI.y - denge.ust_pay - 220.0)
				var e := kp - (_kam_merkez[t] * olcek - ODAK)
				var kay := Vector2.ZERO
				if e.x < guv.position.x:
					kay.x = e.x - guv.position.x
				elif e.x > guv.end.x:
					kay.x = e.x - guv.end.x
				if e.y < guv.position.y:
					kay.y = e.y - guv.position.y
				elif e.y > guv.end.y:
					kay.y = e.y - guv.end.y
				_kam_merkez[t] = _kam_merkez[t] + kay / olcek
		var sars_v := Vector2(sin(anim * 97.0 + t * 3.0), cos(anim * 113.0 + t * 5.0)) * _sarsinti[t]
		# kamera TAM PIKSELE yuvarlanir: kayarken harfler bulanmaz, izgara dunyaya civili kalir
		kam[t] = ((_kam_merkez[t] as Vector2) * olcek - ODAK + sars_v).round()

# Yalnizca o yariyi sarsar (o kopruye ait olay)
func sars(yari: int, px: float) -> void:
	_sarsinti[yari] = maxf(_sarsinti[yari], px)

# Bir dunya noktasi o yarida gorunuyor mu (test)
func ekranda(yari: int, u: float, v: float, z: float, pay := 0.0) -> bool:
	var e := yerel(yari, u, v, z)
	return e.x >= -pay and e.x <= YARI.x + pay and e.y >= -pay and e.y <= YARI.y + pay

# --- golgelendirici verisi ---

# Yarinin gordugu v araligi (kayalar bu araliga gore ayiklanir)
func gorunen_v(yari: int) -> Vector2:
	var en_az := INF
	var en_cok := -INF
	for e in [Vector2(0, 0), Vector2(YARI.x, 0), Vector2(0, YARI.y), YARI]:
		for z in [12.0, -4.5]:
			var w := dunya(yari, e, z)
			en_az = minf(en_az, w.y)
			en_cok = maxf(en_cok, w.y)
	return Vector2(en_az, en_cok)

const TUR_KODU := {"dag": 2.0, "kaya": 0.0, "cp": 1.0}

func _cizim_guncelle() -> void:
	if _malzemeler.is_empty():
		return
	for s in 2:
		var m: ShaderMaterial = _malzemeler[s]
		var img: Image = _kaya_img[s]
		m.set_shader_parameter("kam_px", kam[s] - Vector2(YARI.x * s, 0.0))
		m.set_shader_parameter("kam_dunya", kam[s])
		m.set_shader_parameter("olcek", olcek)
		m.set_shader_parameter("zaman", anim)
		m.set_shader_parameter("bitis_v", parkur.bitis_v)
		m.set_shader_parameter("serit_u", parkur.serit_u(s))
		var gv := gorunen_v(s)
		var n := 0
		for i in parkur.kayalar.size():
			var k: Dictionary = parkur.kayalar[i]
			if float(k["v1"]) < gv.x - 3.0 or float(k["v0"]) > gv.y + 3.0:
				continue
			if n >= KAYA_EN_COK:
				break
			var r := parkur.kaya_kutu(s, i, zaman)
			var tip: float = TUR_KODU[k["tip"]]
			if k["tip"] == "dag":
				var gen := denge.serit_yari + 6.0
				r = Rect2(parkur.serit_u(s) - gen, r.position.y, gen * 2.0, r.size.y)
			var tz := parkur.tuzagi(s, i)
			var ust := parkur.kaya_ust(s, i)
			var titre := 0.0
			var tur := -1.0
			var durum := 0.0
			var oran := 0.0
			var renk := float(1 - s)          # tuzagi kuran (rakip) takimin rengi
			if tz != null:
				titre = tz.titreme(anim)
				tur = float(tz.tur)
				durum = {"hazir": 0.0, "uyari": 1.0, "etkin": 2.0, "bekleme": 3.0}[tz.durum]
				if tz.kilitli():
					durum += 10.0
				oran = tz.oran(denge)
			var cp_yandi := 0.0
			var j := parkur.cpler.find(i)
			if j > 0 and kosucular[s].cp >= j:
				cp_yandi = 1.0
			img.set_pixel(0, n, Color(r.position.x + titre, r.position.y, r.end.x + titre, r.end.y))
			img.set_pixel(1, n, Color(ust, tip, float(s), cp_yandi))
			img.set_pixel(2, n, Color(tur, durum, oran, renk))
			var yon := tz.yon if tz != null else Vector2.ZERO
			img.set_pixel(3, n, Color(float(i), yon.x, yon.y, 1.0 if k["catal"] != "" else 0.0))
			n += 1
		(_kaya_doku[s] as ImageTexture).update(img)
		m.set_shader_parameter("kaya_sayisi", n)

func _exit_tree() -> void:
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz) - kosu_ekran.gd'de
# ======================================================================

func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	if not argv.has("--ekran"):
		return
	await KosuEkran.new(self).calis(argv)
