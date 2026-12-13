class_name SonSavas
extends Node2D

# Son Savas (6. ve son minigame): dag zirvesindeki eski tapinak terasinda yerel 2v2, tek ekran.
# Takim karari (12 Aralik): lav ve daralma yok; terasin kenari ucurum (dusen 25 can kaybeder, ruhu
# geri getirir), duelloyu dort dag olayi sikistirir (ruzgar, yildirim, kaya, buz).
# Akis: geri sayim -> IKSIR fazi (ruhlar ot toplar, sovalyeler tas sunaktaki rune ritimle vurup
# muhurler; kod adi "kazan" / "karistirma") -> gecis ("DUELLO!") -> DUELLO (kilic, parry, iksirler,
# arena nesneleri, ucurum, dag olaylari) -> son vurus agir cekimi -> sonuc. Cani biten kaybeder.
# Onceki minigame'lerin toplam puani disaridan verilir (onceki_puanlar); onde olan takimin
# kilici guclu (Emirhan'in akisi doldurur).

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz; Emirhan baglar) ---
signal geri_sayim_degisti(kalan: int)              # 3, 2, 1
signal faz_degisti(faz: String)                    # iksir, gecis, duello, son_vurus, sonuc
signal ot_alindi(takim: int, cesit: int)           # cesit: Ot.ADLAR sirasi
signal ot_kazana_atildi(takim: int, cesit: int)
signal iksir_hazir(takim: int, tur: String)        # "can", "hiz", "dondurma"
signal karistirma(takim: int, isabet: bool)        # sunakta muhurleme vurusu (ritim)
signal duello_basladi
signal kilic_savruldu(takim: int)
signal kilic_isabet(vuran: int, hasar: float)
signal parry(takim: int, mukemmel: bool)           # takim = savusturan
signal iksir_kullanildi(takim: int, tur: String)
signal iksir_bos(takim: int)                       # menzil disi / iksir yok: bos "puf"
signal nesne_uyari(tur: String)                    # "ruzgar_borusu", "can_sarkaci" (buz_dikeni uyarisiz)
signal nesne_tetiklendi(takim: int, tur: String)   # takim = tetikleyen
signal nesne_isabet(takim: int, tur: String)       # takim = etkilenen sovalyenin takimi
signal ucurumdan_dustu(takim: int)                 # sovalye terasin kenarindan dustu
signal geri_getirildi(takim: int)                  # ruhu onu terasa geri indirdi
signal dag_olayi_uyari(tur: String)                # "ruzgar", "yildirim", "kaya", "buz" (1 sn uyari)
signal dag_olayi(tur: String)                      # olayin etkisi basladi
signal dag_olayi_isabet(takim: int, tur: String)   # olay o takimin sovalyesini etkiledi
signal dusuk_can(takim: int)                       # can %30'un altina indi (bir kez)
signal son_vurus(kazanan: int)                     # 0 / 1, 2 = berabere; agir cekim baslar
signal takim_kazandi(takim: int)
signal tur_bitti(sonuc: Dictionary)                # {kazanan, metin, can}
signal duraklatildi_degisti(durum: bool)
# 12 Aralik hizli tempo taslagi
signal atilma(takim: int)                          # sovalye R2 ile atildi
signal agir_yukleniyor(takim: int)                 # Carpi basili: yukleme basladi
signal agir_vurus(takim: int, isabet: bool)        # agir vurus cozuldu (isabet / iska / mukemmel parry)
signal parry_kirildi(takim: int)                   # takim = parry'si agir vurusla kirilan
signal bag_doldu(takim: int)                       # bag gostergesi 100 oldu
signal bag_hamlesi(takim: int, isabet: bool)       # bag hamlesi savruldu
signal ruh_yetisti(takim: int)                     # ruh Carpi'ya basip dusen sovalyeyi yakaladi (Ali karari 8)
signal kilic_sekti                                 # ayni karede iki vurus: kiliclar seker, hasar yok (Ali karari 9)
signal ani_olum_basladi                            # ayni karede iki 0 can: ikisi 1 canla kalir (Ali karari 10)

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
# Kadrajlanan ekran alani (px). Ustte takim panelleri, altta ipucu seridi var.
const TEK_ALAN := Rect2(40.0, 172.0, 1840.0, 830.0)
const BORU_KAIDE := 0.4          # ruzgar borusunun tas kaidesi (m, cizim)
const IKSIR_ADLARI := ["can", "hiz", "dondurma"]
const TUS_U_IKI_NOKTA := 0x00DC

@export var denge: SavasDenge
@export var cihazlar: Array[int] = [0, 1, 2, 3]   # sovalye1, ruh1, sovalye2, ruh2
@export var klavyeler: Array[int] = [0, 1, 2, 3]  # tek basina test icin (Girdi.DUZEN); -1 kapali
# Onceki minigame'lerin toplam puani [mavi, kirmizi]; onde olan takimin kilici guclu.
@export var onceki_puanlar: Array[int] = [0, 0]

var arena: SavasArena
var sovalyeler: Array = []
var ruhlar: Array = []
var girdiler: Array = []
var titresim := SavasTitresim.new()
var rng := RandomNumberGenerator.new()
var tohum := -1

var faz := "geri_sayim"           # geri_sayim, iksir, gecis, duello, son_vurus, sonuc
var faz_t := 0.0                  # bu fazda gecen oyun zamani
var duello_t := 0.0
var geri_sayim := 3.0
var zaman := 0.0                  # animasyon saati (oyun zamani)
var duraklatildi := false
var guc := [1.0, 1.0]             # takimin iksir gucu (karistirma kalitesinden; faz sonunda donar)
var guclu_takim := -1             # guclu kilic (-1 yok)
var kazanan := -1                 # 0 / 1, 2 = berabere
var sonuc_metni := ""
var zaman_olcegi := 1.0           # bu karede zamanin hizi (agir cekim)
var simule_edildi := false
var ekran_dondur := false
var sabit_dt := 0.0              # ekran araci --sabit-kare: > 0 ise her kare bu dt ile ilerler (deterministik)
var _sabit_kare := 0
var _yakala := Callable()         # ekran araci: dogru donerse o kare cekilir
var _kamera_sabit := false        # ekran araci (montaj): kamera elle konur
var montaj_etiket := ""           # ekran araci (montaj): arayuz bu yaziyi montaj_yer'e yazar
var montaj_yer := Vector2.ZERO
var efekt_olaylari: Array = []    # bu karenin tek seferlik efektleri (katman okur)
var sahte_kollar = null           # yalnizca test

var olcek := 80.0
var kam_px := Vector2.ZERO
var _kam_merkez := Vector2.ZERO
var _sarsinti := 0.0
var _duraksama := 0.0
var _yavas_kalan := 0.0           # mukemmel parry / bag hamlesi yavaslamasi (gercek zaman)
var _yavas_olcek := 0.3
var _yavas_sure := 0.25           # bu yavaslamanin toplam suresi (arayuz cercevesi icin)
var _yavas_tur := ""              # "mukemmel" / "bag"
var _son_vurus_kalan := 0.0
var _son_vurus_yeri := Vector2.ZERO
var _sonuc_zaman := 0.0
var _yeniden_onceki := false
var _onceki_geri_sayim := -1
var _dusuk_bildirildi := [false, false]
var kilic_sekme_sayisi := 0             # ekran araci / olcum: bu turdaki sekme sayisi
var ani_olum := false                   # Ali karari 10: ilk kilic isabeti kazanir
var _ani_olum_yazi := 0.0               # HUD "ANI OLUM!" kalan suresi (gercek zaman)
var olaylar: DagOlaylari                # dag olaylari (duello)
var kenar_yakin := [false, false]       # sovalye kenara yakin (uyari: zemin kenari parlar, kol titrer)
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []

var _malzeme: ShaderMaterial
var _katman: Node2D
var _arayuz: Control

class BosGirdi extends Girdi:
	func _init() -> void:
		super(-1, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return Vector2.ZERO
	func basili(_ad: String) -> bool:
		return false
	func yeni_basildi(_ad: String) -> bool:
		return false
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass

var _bos := BosGirdi.new()

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/savas_denge.tres")
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	_malzeme = $Zemin.material as ShaderMaterial
	_malzeme.set_shader_parameter("rampa", Dokular.rampa(SavasMalzeme.LISTE))
	_katman = $Karakterler
	_katman.oyun = self
	_katman.dolgu_kademesi = 10
	_arayuz = $Arayuz/Gosterge
	_arayuz.oyun = self
	tur_sifirla()
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, SavasMalzeme.LISTE)
	_malzeme.set_shader_parameter("atlas", atlas)
	_ekran_al()

# --- tur ---

func tur_sifirla() -> void:
	_bekleyen = [{}, {}, {}, {}]
	_ruh_bekleyen = [{}, {}]
	if tohum >= 0:
		rng.seed = tohum
	else:
		rng.randomize()
	arena = SavasArena.new(denge, rng)
	olaylar = DagOlaylari.new(denge, rng.randi())
	kenar_yakin = [false, false]
	sovalyeler.clear()
	ruhlar.clear()
	for t in 2:
		var s := SavasSovalye.new(t, arena.kazan_basi(t), denge)
		var k: Kazan = arena.kazanlar[t]
		s.yon = atan2(k.v - s.v, k.u - s.u)
		sovalyeler.append(s)
		var rp := arena.kazan_basi(t) + Vector2(-1.0, 1.0).normalized() * 1.2
		var r := SavasRuh.new(t, rp, denge)
		ruhlar.append(r)
	guclu_takim = -1
	if onceki_puanlar.size() >= 2 and onceki_puanlar[0] != onceki_puanlar[1]:
		guclu_takim = 0 if onceki_puanlar[0] > onceki_puanlar[1] else 1
	for t in 2:
		sovalyeler[t].guclu = t == guclu_takim
	faz = "geri_sayim"
	faz_t = 0.0
	duello_t = 0.0
	geri_sayim = denge.geri_sayim
	zaman = 0.0
	guc = [1.0, 1.0]
	kazanan = -1
	sonuc_metni = ""
	zaman_olcegi = 1.0
	duraklat(false)
	efekt_olaylari.clear()
	_sarsinti = 0.0
	_duraksama = 0.0
	_yavas_kalan = 0.0
	_son_vurus_kalan = 0.0
	_sonuc_zaman = 0.0
	_onceki_geri_sayim = -1
	_dusuk_bildirildi = [false, false]
	ani_olum = false
	kilic_sekme_sayisi = 0
	_ani_olum_yazi = 0.0
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	if _katman != null:
		_katman.temizle()
		kamera_otur()

func oyunda() -> bool:
	return faz == "iksir" or faz == "gecis" or faz == "duello" or faz == "son_vurus"

func _ad(t: int) -> String:
	return "MAVI" if t == 0 else "KIRMIZI"

func _faz_gec(yeni: String) -> void:
	faz = yeni
	faz_t = 0.0
	faz_degisti.emit(yeni)

# Ipucu gosterilecek mi (her fazin ilk ipucu_suresi sn'si)
func ipucu_orani() -> float:
	if faz != "iksir" and faz != "duello":
		return 0.0
	return clampf(denge.ipucu_suresi - faz_t, 0.0, 1.0)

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

func duraksat(sure: float) -> void:
	if duraklatildi:
		return
	_duraksama = maxf(_duraksama, sure)

# Duraksama (isabet donmasi) sirasinda basilan tuslar: sovalyede girdi tamponuna ve Kare+Carpi kombo
# saatine, ruhta ilk duello karesinin tetigine aktarilir.
var _bekleyen: Array = [{}, {}, {}, {}]
var _ruh_bekleyen: Array = [{}, {}]

func _bekleyenleri_aktar() -> void:
	for i in 4:
		var b: Dictionary = _bekleyen[i]
		if b.is_empty():
			continue
		_bekleyen[i] = {}
		if faz != "duello":
			continue
		if i % 2 == 0:
			var s: SavasSovalye = sovalyeler[i / 2]
			for ad in b:
				s.tampon[ad] = 0.0
				if ad == "a":
					s.kombo_a = 0.0
				elif ad == "b":
					s.kombo_b = 0.0
		else:
			_ruh_bekleyen[i / 2] = b

func _ruh_tus(t: int, g: Girdi, ad: String) -> bool:
	var bas := g.yeni_basildi(ad)
	if _ruh_bekleyen[t].has(ad):
		_ruh_bekleyen[t].erase(ad)
		bas = true
	return bas

func duraksiyor() -> bool:
	return _duraksama > 0.0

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
	if sabit_dt > 0.0:
		dt = sabit_dt
	efekt_olaylari.clear()
	var donuk := _duraksama > 0.0 and not duraklatildi
	if donuk:
		_duraksama = maxf(0.0, _duraksama - dt)
		# Denetim #01: duraksama sirasindaki yeni basislar kaybolmaz; bitince aktarilir
		for i in 4:
			girdiler[i].guncelle()
			for ad in ["a", "b", "r2"]:
				if girdiler[i].yeni_basildi(ad):
					_bekleyen[i][ad] = true
	else:
		for g in girdiler:
			g.guncelle()
		_bekleyenleri_aktar()
		if oyunda():
			for g in girdiler:
				if g.yeni_basildi("options"):
					duraklat(not duraklatildi)
					break
	var u_tusu := Input.is_key_pressed(TUS_U_IKI_NOKTA) or Input.is_physical_key_pressed(KEY_BRACKETLEFT)
	var yeniden := u_tusu and not _yeniden_onceki
	_yeniden_onceki = u_tusu
	if faz == "sonuc" and _sonuc_zaman > 0.8 and not donuk:
		for g in girdiler:
			if g.yeni_basildi("a"):
				yeniden = true
	if yeniden:
		tur_sifirla()
		return
	_kol_kontrol()

	simule_edildi = not duraklatildi and not donuk and not ekran_dondur
	zaman_olcegi = 1.0
	if simule_edildi:
		if _yavas_kalan > 0.0:
			zaman_olcegi = _yavas_olcek
			_yavas_kalan = maxf(0.0, _yavas_kalan - dt)
		if faz == "son_vurus":
			zaman_olcegi = denge.son_vurus_olcek
		_ani_olum_yazi = maxf(0.0, _ani_olum_yazi - dt)
		var odt := dt * zaman_olcegi
		zaman += odt
		match faz:
			"geri_sayim":
				_geri_sayim_adimi(dt)
			"iksir":
				_iksir_adimi(odt)
			"gecis":
				_gecis_adimi(odt)
			"duello":
				_duello_adimi(odt)
			"son_vurus":
				_sonrasi_adim(odt)
				_son_vurus_kalan -= dt          # gercek zaman: agir cekim asla takili kalmaz
				if _son_vurus_kalan <= 0.0:
					_bitir()
			"sonuc":
				_sonuc_zaman += dt
				_sonrasi_adim(odt)
	titresim.guncelle(dt, self)
	if not _kamera_sabit:
		_kamera(dt)
	_cizim_guncelle()
	if sabit_dt > 0.0:
		# Katman gercek kare suresiyle degil, ayni sabit dt ile elle ilerletilir.
		_katman._process(dt)
		if not ekran_dondur:
			_sabit_kare += 1

func _geri_sayim_adimi(dt: float) -> void:
	geri_sayim -= dt
	var n := int(ceil(geri_sayim))
	if n != _onceki_geri_sayim and n > 0:
		geri_sayim_degisti.emit(n)
	_onceki_geri_sayim = n
	for t in 2:
		sovalyeler[t].iksir_guncelle(dt, arena.kazanlar[t])
		sovalyeler[t].durum = "bekleme"
		ruhlar[t].guncelle(dt, girdiler[t * 2 + 1], denge, false)
	arena.otlari_guncelle(dt)
	if geri_sayim <= 0.0:
		_kollari_izle()
		_faz_gec("iksir")

# --- iksir fazi ---

func _iksir_adimi(dt: float) -> void:
	faz_t += dt
	for t in 2:
		var r: SavasRuh = ruhlar[t]
		var g: Girdi = girdiler[t * 2 + 1]
		r.guncelle(dt, g, denge, true)
		if g.yeni_basildi("a"):
			_ruh_ot_eylemi(t)
		# sovalye: karistirma
		var s: SavasSovalye = sovalyeler[t]
		var k: Kazan = arena.kazanlar[t]
		s.iksir_guncelle(dt, k)
		k.ritim_say(faz_t, denge)
		if girdiler[t * 2].yeni_basildi("a"):
			s.karistirma_faz = 1.0
			var sonuc := k.karistir(faz_t, denge)
			if sonuc != 0:
				karistirma.emit(t, sonuc > 0)
				efekt_olaylari.append({"tur": "karistirma", "takim": t, "u": k.u, "v": k.v, "isabet": sonuc > 0})
				if sonuc > 0:
					titresim.tek(self, t * 2, denge.titresim_karistirma, "karistirma")
	_kazanlari_guncelle(dt)
	arena.otlari_guncelle(dt)
	for t in 2:
		guc[t] = arena.kazanlar[t].guc(denge)
	if faz_t >= denge.iksir_fazi_suresi:
		for t in 2:
			arena.kazanlar[t].ritim_say(faz_t, denge)
			guc[t] = arena.kazanlar[t].guc(denge)
		_faz_gec("gecis")

func _ruh_ot_eylemi(t: int) -> void:
	var r: SavasRuh = ruhlar[t]
	var k: Kazan = arena.kazanlar[t]
	if not r.tasinan.is_empty() and r.p().distance_to(Vector2(k.u, k.v)) <= denge.kazana_atma_menzili:
		r.eylem_pozu()
		for c in r.tasinan:
			k.ot_at(c)
			ot_kazana_atildi.emit(t, c)
			efekt_olaylari.append({"tur": "ot_atildi", "u": k.u, "v": k.v, "cesit": c})
		r.tasinan.clear()
		return
	if r.tasinan.size() >= denge.ot_tasima_siniri:
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		return
	var o := arena.en_yakin_ot(r.p(), denge.ot_alma_menzili)
	if o == null:
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		return
	r.eylem_pozu()
	o.al(denge)
	r.tasinan.append(o.cesit)
	ot_alindi.emit(t, o.cesit)
	efekt_olaylari.append({"tur": "ot_alindi", "u": o.u, "v": o.v, "cesit": o.cesit})

func _kazanlari_guncelle(dt: float) -> void:
	for t in 2:
		var k: Kazan = arena.kazanlar[t]
		var baslayan := []
		for i in k.guncelle(dt, denge, baslayan):
			iksir_hazir.emit(t, IKSIR_ADLARI[i])
			efekt_olaylari.append({"tur": "iksir_hazir", "u": k.u, "v": k.v, "iksir": i})
		for i in baslayan:
			efekt_olaylari.append({"tur": "kaynama", "u": k.u, "v": k.v, "iksir": i})

# --- gecis ---

func _gecis_adimi(dt: float) -> void:
	faz_t += dt
	var oran := clampf(faz_t / maxf(denge.gecis_suresi, 0.001), 0.0, 1.0)
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		var hedef := arena.duello_yeri(t)
		var kalan_sure := maxf(denge.gecis_suresi - faz_t, 0.05)
		s.yuru(dt, hedef, maxf(denge.sovalye_hizi, s.p().distance_to(hedef) / kalan_sure))
		ruhlar[t].guncelle(dt, girdiler[t * 2 + 1], denge, true)
	_kazanlari_guncelle(dt)
	if oran >= 1.0:
		_duello_baslat()

func _duello_baslat() -> void:
	for t in 2:
		var k: Kazan = arena.kazanlar[t]
		var r: SavasRuh = ruhlar[t]
		var s: SavasSovalye = sovalyeler[t]
		# gecis bitince hala kaynayan iksir hazir sayilir (VARSAYIM)
		for i in 3:
			if k.kaynayan[i] > 0.0:
				k.kaynayan[i] = 0.0
				k.hazir[i] = true
				iksir_hazir.emit(t, IKSIR_ADLARI[i])
		r.iksirler.clear()
		r.kullanilan.clear()
		r.secili = 0
		for i in 3:
			if k.hazir[i]:
				r.iksirler.append(i)
		r.tasinan.clear()
		var p := arena.duello_yeri(t)
		s.u = p.x
		s.v = p.y
		s.yon = atan2(-p.y, -p.x)
		s.durum = "bekleme"
	duello_t = 0.0
	_faz_gec("duello")
	duello_basladi.emit()

# --- duello ---

func _duello_adimi(dt: float) -> void:
	faz_t += dt
	duello_t += dt
	# 1) dag olaylari: zamanlama, uyari ve etki baslangiclari
	_dag_olaylari_adimi(dt)
	# 2) ruhlar: ucus, iksir, nesne. Bag hamlesinin hazirliginda ruh sovalyesine akar (girdi yok).
	#    Sovalyesi ucurumdan duserken ruh onu geri getirir (girdi yok, VARSAYIM).
	for t in 2:
		var r: SavasRuh = ruhlar[t]
		var g: Girdi = girdiler[t * 2 + 1]
		var s0: SavasSovalye = sovalyeler[t]
		if s0.kurtarma_acik(denge):
			# Ali karari 8: dusus suresince ruh serbest; Carpi YALNIZCA kurtarma (nesne tetiklenmez).
			r.guncelle(dt, g, denge, true)
			if _ruh_tus(t, g, "r2"):
				r.secimi_degistir()
			if _ruh_tus(t, g, "b"):
				_iksir_kullan(t)
			if _ruh_tus(t, g, "a"):
				_ruh_kurtar(t)
			continue
		if s0.dusuyor() and not s0.olu:
			_ruh_tus(t, g, "a")      # karar verilmis dususte Carpi tuketilir (inisten sonra nesne tetiklemesin)
			r.guncelle(dt, _bos, denge, false)
			var ruh_hedef := s0.p() + Vector2(-0.35, 0.35)
			var hiz := 10.0 if s0.dusus_t < s0.dusus_a else 40.0
			var q0 := r.p().lerp(ruh_hedef, minf(1.0, dt * hiz))
			r.u = q0.x
			r.v = q0.y
			if s0.dusus_t >= s0.dusus_a:
				r.z = s0.z + 1.0 * denge.figur_olcegi
			r.eylem_pozu()
			continue
		if s0.saldiri_tur == "bag" and s0.saldiri == "hazirlik":
			r.guncelle(dt, _bos, denge, false)
			var hedef := s0.p() - s0.ileri() * 0.35
			var q := r.p().lerp(hedef, minf(1.0, dt * 18.0))
			r.u = q.x
			r.v = q.y
			r.eylem_pozu()
			continue
		r.guncelle(dt, g, denge, true)
		if _ruh_tus(t, g, "r2"):
			r.secimi_degistir()
		if _ruh_tus(t, g, "b"):
			_iksir_kullan(t)
		if _ruh_tus(t, g, "a"):
			_nesne_tetikle(t)
	_ruh_bekleyen = [{}, {}]      # aktarilamayan (ruh dusuyor vb.) eski basislar bayatlamasin
	# 3) nesneler
	for n in arena.nesneler:
		n.guncelle(dt, denge)
		var ad: String = ArenaNesnesi.TUR_ADLARI[n.tur]
		if n.uyari_basladi:
			nesne_uyari.emit(ad)
		if n.etkin_basladi:
			efekt_olaylari.append({"tur": "nesne_etkin", "nesne": n, "u": n.u, "v": n.v})
	# 4) sovalyeler (dag olaylarinin surekli etkileri: ruzgar suruklemesi, buzda kayma)
	var esinti := olaylar.ruzgar()
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		s.dikende = false
		for n in arena.nesneler:
			if n.tur == ArenaNesnesi.Tur.DIKEN and n.takim != t and n.kapsar(s.p(), denge):
				s.dikende = true
		s.ruzgar = esinti if not s.dusuyor() else Vector2.ZERO
		s.buzda = olaylar.buzda(s.p()) and not s.dusuyor()
		s.duello_guncelle(dt, girdiler[t * 2], denge, arena, sovalyeler[1 - t], ruhlar[t])
		_sovalye_olaylari(t)
	_sovalyeleri_ayir()
	# 5) kilic isabetleri
	var kilic_sonuclari := _kilic_takasi([_kilic_sonucu(0), _kilic_sonucu(1)])
	for t in 2:
		_kilic_uygula(t, kilic_sonuclari[t])
	# 6) nesne etkileri, diken, dag olaylari (kaya, buz)
	for n in arena.nesneler:
		_nesne_etkisi(n, dt)
	_dag_olayi_etkileri()
	# 7) ucurum: terasin disindaki sovalye duser
	for t in 2:
		_ucurum_kontrol(t)
	for t in 2:
		var s2: SavasSovalye = sovalyeler[t]
		kenar_yakin[t] = false
		if s2.olu:
			continue
		if s2.dikende and not s2.dokunulmaz():
			s2.hasar_al(denge.diken_hasari * dt)
		kenar_yakin[t] = not s2.dusuyor() and arena.kenara_uzaklik(s2.p()) < denge.kenar_uyari_mesafesi
		if not _dusuk_bildirildi[t] and s2.can < denge.can * denge.dusuk_can_esigi:
			_dusuk_bildirildi[t] = true
			dusuk_can.emit(t)
		_bag_kontrol(t)
	# 7b) kurtarma penceresi kapandi: ruh basmadi / uzaktaydi, kalan dusme hasari uygulanir
	for t in 2:
		_kurtarma_penceresi_kontrol(t)
	# 8) bitis
	var olen := []
	for t in 2:
		if sovalyeler[t].can <= 0.0 and not sovalyeler[t].olu:
			olen.append(t)
	if not olen.is_empty():
		_son_vurus_baslat(olen)

# Sovalyenin bu karedeki olaylari: sinyal, efekt, titresim.
func _sovalye_olaylari(t: int) -> void:
	var s: SavasSovalye = sovalyeler[t]
	for o in s.olaylar:
		match o:
			"savurdu":
				kilic_savruldu.emit(t)
				efekt_olaylari.append({"tur": "savurus", "takim": t, "saldiri_tur": s.saldiri_tur, "u": s.u, "v": s.v})
			"parry":
				efekt_olaylari.append({"tur": "parry_durus", "u": s.u, "v": s.v})
			"atilma":
				atilma.emit(t)
				efekt_olaylari.append({"tur": "atilma", "takim": t, "u": s.u, "v": s.v, "yon": s.atilma_yon})
				titresim.tek(self, t * 2, denge.titresim_atilma, "atilma")
			"yuk":
				agir_yukleniyor.emit(t)
			"yuk_hazir":
				efekt_olaylari.append({"tur": "yuk_hazir", "takim": t, "u": s.u, "v": s.v})
				titresim.tek(self, t * 2, denge.titresim_yuk_hazir, "yuk_hazir")
			"iska_agir":
				agir_vurus.emit(t, false)
			"iska_bag":
				bag_hamlesi.emit(t, false)
			"bag_basladi":
				_yavas_kalan = denge.bag_yavas_sure
				_yavas_sure = denge.bag_yavas_sure
				_yavas_olcek = denge.bag_yavas_olcek
				_yavas_tur = "bag"
				var r: SavasRuh = ruhlar[t]
				efekt_olaylari.append({"tur": "bag_basladi", "takim": t, "u": s.u, "v": s.v, "ru": r.u, "rv": r.v, "rz": r.z})
				titresim.tek(self, t * 2 + 1, denge.titresim_bag_doldu, "bag")
			"bag_uzak":
				efekt_olaylari.append({"tur": "bag_uzak", "takim": t, "u": s.u, "v": s.v})
			"indi":
				geri_getirildi.emit(t)
				efekt_olaylari.append({"tur": "inis", "takim": t, "u": s.u, "v": s.v})
				titresim.tek(self, t * 2, denge.titresim_yuk_hazir, "inis")

# --- ucurum ---

# Terasin disina cikan (yuruyerek, itilerek, atilarak) sovalye duser: dusme hasari, sonra ruhu onu
# merkeze yakin bir yere geri getirir. Dusus cani bitirirse geri gelmez (bitis kontrolu yakalar).
func _ucurum_kontrol(t: int) -> void:
	var s: SavasSovalye = sovalyeler[t]
	if s.olu or s.dusuyor() or not arena.ucurumda(s.p()):
		return
	# Ali karari 8: dusus aninda her zaman yakin_dusme_hasari (taban). Kalan (dusme_hasari - taban) pencere
	# kapaninca uygulanir; ruh pencerede Carpi'ya yakindan basarsa uygulanmaz ve geri getirme kisalir.
	var hasar := denge.yakin_dusme_hasari
	var olay := _olay_dususu(s)
	# Karar 5 + 11 (Ali): dag olayi / ruzgar / buz kaynakli dusus son cani almaz
	if olay:
		hasar = minf(hasar, maxf(0.0, s.can - denge.olay_en_az_can))
	s.hasar_al(hasar)
	var olumcul := s.can <= 0.0
	s.dus(arena.geri_getirme_yeri(t), denge, olumcul)
	s.dusus_olay = olay
	kenar_yakin[t] = false
	ucurumdan_dustu.emit(t)
	efekt_olaylari.append({"tur": "dusme", "takim": t, "u": s.u, "v": s.v})
	_sarsinti = maxf(_sarsinti, denge.sarsinti_dusme)
	titresim.tek(self, t * 2, denge.titresim_dusme, "dusme")
	titresim.tek(self, t * 2 + 1, denge.titresim_kurtarma_cagri if not olumcul else denge.titresim_dusme, "kurtarma_cagri" if not olumcul else "dusme")   # ruha: Carpi'ya bas
	if not olumcul:
		efekt_olaylari.append({"tur": "kurtarma_cagri", "takim": t, "u": s.u, "v": s.v})

# Dusus dag olayindan mi geldi (Karar 5 + 11, Ali)? (a) son itme "olay" kaynakli ve pencere icinde ise evet;
# (b) ruzgar ya da buz SURESINCE kenardan dusus kaynagi ne olursa olsun (yurume, atilma, kilic / nesne / bag
# itmesi) oldurmez. VARSAYIM (Ali'ye bildirildi): karar 11 "ruzgar ya da buz suresince" kilic itmesini de kapsar.
func _olay_dususu(s: SavasSovalye) -> bool:
	var pencerede: bool = s.son_itme_t > -90.0 and s.saat - s.son_itme_t < denge.olay_itme_penceresi
	if pencerede and s.son_itme_kaynak == "olay":
		return true
	return s.ruzgar != Vector2.ZERO or s.buzda

# Ruh kurtarma tusu (Ali karari 8): menzilde (ruh <= yakin_ruh_menzili dusus_bas'a) ise yakalar, degilse bos puf.
func _ruh_kurtar(t: int) -> void:
	var r: SavasRuh = ruhlar[t]
	var s: SavasSovalye = sovalyeler[t]
	if r.p().distance_to(s.dusus_bas) <= denge.yakin_ruh_menzili:
		s.kurtar(denge)
		r.eylem_pozu()
		ruh_yetisti.emit(t)
		efekt_olaylari.append({"tur": "dusus_karar", "takim": t, "u": s.u, "v": s.v, "yakin": true,
				"hasar": denge.yakin_dusme_hasari})
		titresim.tek(self, t * 2, denge.titresim_kurtarma, "kurtarma")
		titresim.tek(self, t * 2 + 1, denge.titresim_kurtarma, "kurtarma")
		_sarsinti = maxf(_sarsinti, denge.sarsinti_kurtarma)
	else:
		# VARSAYIM: menzil disi Carpi pencereyi kapatmaz, tekrar denenebilir
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		efekt_olaylari.append({"tur": "kurtarma_uzak", "takim": t, "u": r.u, "v": r.v})

# Pencere kapanisi: karar verilmemis dususe kalan dusme hasari (ani olumde taban 1 can korur).
func _kurtarma_penceresi_kontrol(t: int) -> void:
	var s: SavasSovalye = sovalyeler[t]
	if s.olu or not s.dusuyor() or s.kurtarma_karari != "" or s.dusus_olumcul:
		return
	if s.dusus_t <= denge.kurtarma_penceresi:
		return
	var ek := maxf(0.0, denge.dusme_hasari - denge.yakin_dusme_hasari)
	if s.dusus_olay:
		ek = minf(ek, maxf(0.0, s.can - denge.olay_en_az_can))
	var gercek := s.hasar_al(ek)
	s.pencere_kapat(denge, s.can <= 0.0)
	efekt_olaylari.append({"tur": "dusus_karar", "takim": t, "u": s.u, "v": s.v, "yakin": false, "hasar": gercek})

# Pencere acikken ruh kurtarma durumu (olcum ve HUD okur)
func kurtarma_durumu(t: int) -> Dictionary:
	var s: SavasSovalye = sovalyeler[t]
	var acik := s.kurtarma_acik(denge)
	return {"acik": acik,
			"kalan": maxf(0.0, denge.kurtarma_penceresi - s.dusus_t) if acik else 0.0,
			"menzilde": acik and ruhlar[t].p().distance_to(s.dusus_bas) <= denge.yakin_ruh_menzili}

# Olay hasari: sovalyeyi en az olay_en_az_can canda birakir (son darbeyi oyuncular vurur).
func _olay_hasari(s: SavasSovalye, m: float) -> float:
	return s.hasar_al(minf(m, maxf(0.0, s.can - denge.olay_en_az_can)))

# --- dag olaylari ---

func _sovalye_yerleri() -> Array:
	var y := []
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		y.append(s.dusus_hedef if s.dusuyor() else s.p())
	return y

func _dag_olaylari_adimi(dt: float) -> void:
	olaylar.guncelle(dt, duello_t, _sovalye_yerleri(), arena)
	for e in olaylar.bu_kare:
		var o: DagOlaylari.Olay = e["olay"]
		match e["ne"]:
			"uyari":
				dag_olayi_uyari.emit(o.tur)
				efekt_olaylari.append({"tur": "olay_uyari", "olay": o, "u": o.p.x, "v": o.p.y})
				for t in 2:
					titresim.tek(self, t * 2, denge.titresim_olay_uyari, "olay_uyari")
			"etkin":
				dag_olayi.emit(o.tur)
				efekt_olaylari.append({"tur": "olay_etkin", "olay": o, "u": o.p.x, "v": o.p.y})
				match o.tur:
					"yildirim":
						_sarsinti = maxf(_sarsinti, denge.sarsinti_yildirim)
						for t in 2:
							var s: SavasSovalye = sovalyeler[t]
							if s.olu or s.dokunulmaz() or s.p().distance_to(o.p) > denge.yildirim_yaricapi:
								continue
							o.vurulanlar.append(t)
							_olay_hasari(s, denge.yildirim_hasari)
							s.sersemlet(denge.yildirim_sersem)
							dag_olayi_isabet.emit(t, "yildirim")
							efekt_olaylari.append({"tur": "olay_isabet", "olay": o, "u": s.u, "v": s.v})
							titresim.tek(self, t * 2, denge.titresim_olay, "yildirim")
					"ruzgar":
						for t in 2:
							var s: SavasSovalye = sovalyeler[t]
							if s.olu or s.dokunulmaz():
								continue
							o.vurulanlar.append(t)
							dag_olayi_isabet.emit(t, "ruzgar")

# Surekli olay etkileri: kayanin carpmasi, buz bolgesine girme (isabet bir kez)
func _dag_olayi_etkileri() -> void:
	for o in olaylar.olaylar:
		if o.durum != "etkin":
			continue
		match o.tur:
			"kaya":
				var kp: Vector2 = o.kaya_yeri(denge)
				for t in 2:
					var s: SavasSovalye = sovalyeler[t]
					if s.olu or s.dokunulmaz() or o.vurulanlar.has(t):
						continue
					if s.p().distance_to(kp) > denge.kaya_yaricapi + denge.sovalye_yaricapi:
						continue
					o.vurulanlar.append(t)
					_olay_hasari(s, denge.kaya_hasari)
					# itme: kayanin gidis yonu + yoldan disari (kenarda tehlikeli)
					var yan := Vector2(-o.yon.y, o.yon.x)
					var taraf := signf(yan.dot(s.p() - kp))
					if taraf == 0.0:
						taraf = 1.0
					s.it(o.yon + yan * taraf * 0.6, denge.kaya_itme, denge.agir_itme_suresi, "olay")
					dag_olayi_isabet.emit(t, "kaya")
					efekt_olaylari.append({"tur": "olay_isabet", "olay": o, "u": s.u, "v": s.v})
					_sarsinti = maxf(_sarsinti, denge.sarsinti_kaya)
					titresim.tek(self, t * 2, denge.titresim_olay, "kaya")
			"buz":
				for t in 2:
					var s: SavasSovalye = sovalyeler[t]
					if s.olu or o.vurulanlar.has(t) or not s.buzda:
						continue
					if s.p().distance_to(o.p) <= denge.buz_yaricapi:
						o.vurulanlar.append(t)
						dag_olayi_isabet.emit(t, "buz")

# Bag gostergesi doldu mu (bir kez bildirilir; hamleyle sifirlanir)
func _bag_kontrol(t: int) -> void:
	var s: SavasSovalye = sovalyeler[t]
	if s.bag_dolu(denge) and not s.bag_hazir_bildirildi:
		s.bag_hazir_bildirildi = true
		bag_doldu.emit(t)
		efekt_olaylari.append({"tur": "bag_doldu", "takim": t, "u": s.u, "v": s.v})
		titresim.tek(self, t * 2, denge.titresim_bag_doldu, "bag_doldu")
		titresim.tek(self, t * 2 + 1, denge.titresim_bag_doldu, "bag_doldu")

# Ruh yakin mi (bag hamlesi kosulu; arayuz "RUH UZAKTA" icin de okur)
func ruh_yakin(t: int) -> bool:
	return ruhlar[t].p().distance_to(sovalyeler[t].p()) <= denge.bag_ruh_menzili

func _sovalyeleri_ayir() -> void:
	var a: SavasSovalye = sovalyeler[0]
	var b: SavasSovalye = sovalyeler[1]
	# atilan sovalye rakibin icinden gecebilir (arkasina dolanir); atilma bitince ayrilirlar.
	# Dusen / geri getirilen sovalye carpismaz.
	if a.atiliyor() or b.atiliyor() or a.dusuyor() or b.dusuyor():
		return
	var f := b.p() - a.p()
	var en := denge.sovalye_yaricapi * 2.0
	if f.length() < en:
		if f.length() < 0.001:
			f = Vector2(1.0, 1.0)
		var it := f.normalized() * (en - f.length()) * 0.5
		var pa := arena.engelleri_coz(a.p() - it, denge.sovalye_yaricapi)
		var pb := arena.engelleri_coz(b.p() + it, denge.sovalye_yaricapi)
		a.u = pa.x
		a.v = pa.y
		b.u = pb.x
		b.v = pb.y

# Vuranin kilici etkin evredeyse ve rakip menzil + on yay icindeyse isabet ya da parry.
# Hafif: parry durdurur. Agir: normal parry'yi kirar (yari hasar + sendeleme), mukemmel durdurur.
# Bag: cevresindeki her seyi vurur, parry durdurmaz; yalnizca atilmanin dokunulmazligi kacirir.
# Denetim #01 (takas): iki asamali. Once iki takimin sonucu AYNI kare durumundan hesaplanir
# (_kilic_sonucu, yan etkisiz), sonra ikisi uygulanir (_kilic_uygula). Eskiden birinci takimin
# isabeti ikinciyi sendeletip savurusunu iptal ediyordu (mavi lehine ~%6 yanlilik).
func _kilic_sonucu(t: int) -> Dictionary:
	var s: SavasSovalye = sovalyeler[t]
	var r: SavasSovalye = sovalyeler[1 - t]
	if s.saldiri != "etkin" or s.saldiri_cozuldu or s.olu or r.olu:
		return {}
	if r.dokunulmaz():
		return {}      # atilma: bu kare iskalar (etkin evre surdukce sonra yine denenir)
	var tur := s.saldiri_tur
	var f := r.p() - s.p()
	var menzil := denge.kilic_menzili
	var yay := denge.kilic_yayi
	if tur == "agir":
		menzil = denge.agir_menzil
		yay = denge.agir_yayi
	elif tur == "bag":
		menzil = denge.bag_yaricap
		yay = 181.0
	if f.length() > menzil:
		return {}
	if f.length() > 0.001 and absf(rad_to_deg(s.ileri().angle_to(f))) > yay:
		return {}
	var sonuc := {"tur": tur, "f": f, "orta": (s.p() + r.p()) * 0.5, "bonus": s.bonus_kalan > 0.0}
	var taban := denge.kilic_hasari
	if s.guclu:
		taban *= denge.guclu_kilic_carpani
	var bonus_k := 1.0 + denge.mukemmel_bonus if s.bonus_kalan > 0.0 else 1.0
	if r.parry_penceresinde(denge) and tur != "bag":
		if r.parry_t <= denge.mukemmel_pencere:
			sonuc["tip"] = "mukemmel"
			return sonuc
		if tur == "hafif":
			sonuc["tip"] = "parry"
			return sonuc
		# agir vurus normal parry'yi kirar
		sonuc["tip"] = "kirildi"
		sonuc["hasar"] = taban * denge.agir_hasar_carpani * denge.parry_kirma_hasar_orani * bonus_k
		return sonuc
	var hasar := taban
	var sendele := denge.sendeleme
	var itme_m := denge.itme
	var itme_s := denge.itme_suresi
	match tur:
		"agir":
			hasar *= denge.agir_hasar_carpani
			sendele = denge.agir_sendeleme
			itme_m = denge.agir_itme
			itme_s = denge.agir_itme_suresi
		"bag":
			hasar *= denge.bag_hasar_carpani
			sendele = denge.bag_sendeleme
			itme_m = denge.bag_itme
			itme_s = denge.agir_itme_suresi
	sonuc["tip"] = "isabet"
	sonuc["hasar"] = hasar * bonus_k
	sonuc["sendele"] = sendele
	sonuc["itme_m"] = itme_m
	sonuc["itme_s"] = itme_s
	sonuc["yuk_bozuldu"] = r.saldiri == "yuk"
	return sonuc

# Ani olumde kilic isabeti hedefi bitirir (miktar ne olursa); yoksa hesaplanan hasar.
func _kilic_hasari(r: SavasSovalye, hasar: float) -> float:
	return maxf(hasar, r.can) if ani_olum else hasar

# Ali karari 9: ayni karede iki kilic vurusu (gercek hasar verecek: isabet ya da parry kirma) birbirine denk
# gelirse kiliclar seker, hasar yok. Bag hamlesi parry'lenemez oldugundan bag + hafif / agir: bag uygulanir,
# karsi tarafin vurusu bos sayilir (VARSAYIM; bedeli bag gostergesinin tamami). bag + bag: sekme.
func _kilic_takasi(sonuclar: Array) -> Array:
	var a: Dictionary = sonuclar[0]
	var b: Dictionary = sonuclar[1]
	if a.is_empty() or b.is_empty():
		return sonuclar
	if not (a["tip"] in ["isabet", "kirildi"]) or not (b["tip"] in ["isabet", "kirildi"]):
		return sonuclar
	var ba: bool = a["tur"] == "bag"
	var bb: bool = b["tur"] == "bag"
	if ba != bb:
		return [a, {}] if ba else [{}, b]
	_kiliclar_sekti(a, b)
	return [{}, {}]

func _kiliclar_sekti(a: Dictionary, b: Dictionary) -> void:
	var f: Vector2 = a["f"]       # 0'dan 1'e
	var orta: Vector2 = a["orta"]
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		s.saldiri_cozuldu = true
		s.sendelet(denge.sekme_sendeleme)
		s.it(f * (-1.0 if t == 0 else 1.0), denge.sekme_itme, denge.sekme_itme_suresi, "kilic")
		titresim.tek(self, t * 2, denge.titresim_sekme, "sekme")
	duraksat(denge.duraksama_sekme)
	_sarsinti = maxf(_sarsinti, denge.sarsinti_sekme)
	kilic_sekme_sayisi += 1
	kilic_sekti.emit()
	efekt_olaylari.append({"tur": "kilic_sekti", "u": orta.x, "v": orta.y, "yon": f})

func _kilic_uygula(t: int, sonuc: Dictionary) -> void:
	if sonuc.is_empty():
		return
	var s: SavasSovalye = sovalyeler[t]
	var r: SavasSovalye = sovalyeler[1 - t]
	var tur: String = sonuc["tur"]
	var f: Vector2 = sonuc["f"]
	var orta: Vector2 = sonuc["orta"]
	s.saldiri_cozuldu = true
	match sonuc["tip"]:
		"mukemmel":
			s.sersemlet(denge.mukemmel_sersem)
			r.bonus_kalan = denge.mukemmel_bonus_suresi
			r.bag_ekle(denge.bag_mukemmel, denge)
			_yavas_kalan = denge.mukemmel_yavas_sure
			_yavas_sure = denge.mukemmel_yavas_sure
			_yavas_olcek = denge.mukemmel_yavas_olcek
			_yavas_tur = "mukemmel"
			_sarsinti = maxf(_sarsinti, denge.sarsinti_mukemmel)
			titresim.tek(self, (1 - t) * 2, denge.titresim_mukemmel, "mukemmel_parry")
			titresim.tek(self, t * 2, denge.titresim_parry, "parry")
			r.parry_t = -1.0
			parry.emit(1 - t, true)
			if tur == "agir":
				agir_vurus.emit(t, false)
			efekt_olaylari.append({"tur": "mukemmel_parry", "u": orta.x, "v": orta.y})
		"parry":
			s.sendelet(denge.parry_sendeletme)
			r.bag_ekle(denge.bag_parry, denge)
			titresim.tek(self, (1 - t) * 2, denge.titresim_parry, "parry")
			titresim.tek(self, t * 2, denge.titresim_parry, "parry")
			r.parry_t = -1.0
			parry.emit(1 - t, false)
			efekt_olaylari.append({"tur": "parry", "u": orta.x, "v": orta.y})
		"kirildi":
			if sonuc["bonus"]:
				s.bonus_kalan = 0.0
			var g0 := r.hasar_al(_kilic_hasari(r, sonuc["hasar"]), true)
			r.sendelet(denge.parry_kirma_sendeleme)
			r.it(f, denge.agir_itme * 0.6, denge.agir_itme_suresi, "kilic")
			s.saldiri_isabet = true
			s.bag_ekle(denge.bag_agir, denge)
			parry_kirildi.emit(1 - t)
			agir_vurus.emit(t, true)
			kilic_isabet.emit(t, g0)
			efekt_olaylari.append({"tur": "parry_kirildi", "u": orta.x, "v": orta.y, "yon": f, "takim": 1 - t})
			_sarsinti = maxf(_sarsinti, denge.sarsinti_agir)
			duraksat(denge.duraksama_agir)
			titresim.tek(self, (1 - t) * 2, denge.titresim_parry_kirildi, "parry_kirildi")
			titresim.tek(self, t * 2, denge.titresim_agir_veren, "agir_veren")
		_:
			_kilic_isabet_uygula(t, sonuc)

func _kilic_isabet_uygula(t: int, sonuc: Dictionary) -> void:
	var s: SavasSovalye = sovalyeler[t]
	var r: SavasSovalye = sovalyeler[1 - t]
	var tur: String = sonuc["tur"]
	var f: Vector2 = sonuc["f"]
	if sonuc["bonus"]:
		s.bonus_kalan = 0.0
	var gercek := r.hasar_al(_kilic_hasari(r, sonuc["hasar"]), true)
	if sonuc["yuk_bozuldu"]:
		# yuklenirken vurulan: yuk bozulur (sendeleme saldiriyi iptal eder)
		efekt_olaylari.append({"tur": "yuk_bozuldu", "takim": 1 - t, "u": r.u, "v": r.v})
	r.sendelet(sonuc["sendele"])
	r.it(f, sonuc["itme_m"], sonuc["itme_s"], "bag" if tur == "bag" else "kilic")
	s.saldiri_isabet = true
	kilic_isabet.emit(t, gercek)
	efekt_olaylari.append({"tur": "isabet", "u": r.u, "v": r.v, "guclu": s.guclu, "yon": f, "agir": tur != "hafif",
			"bag": tur == "bag", "takim": t})
	match tur:
		"hafif":
			s.bag_ekle(denge.bag_hafif, denge)
			_sarsinti = maxf(_sarsinti, denge.sarsinti_isabet)
			duraksat(denge.duraksama_isabet)
			titresim.tek(self, (1 - t) * 2, denge.titresim_isabet_alan, "isabet_alan")
			titresim.tek(self, t * 2, denge.titresim_isabet_veren, "isabet_veren")
		"agir":
			s.bag_ekle(denge.bag_agir, denge)
			agir_vurus.emit(t, true)
			_sarsinti = maxf(_sarsinti, denge.sarsinti_agir)
			duraksat(denge.duraksama_agir)
			titresim.tek(self, (1 - t) * 2, denge.titresim_agir_alan, "agir_alan")
			titresim.tek(self, t * 2, denge.titresim_agir_veren, "agir_veren")
		"bag":
			bag_hamlesi.emit(t, true)
			_sarsinti = maxf(_sarsinti, denge.sarsinti_bag)
			duraksat(denge.duraksama_bag)
			titresim.tek(self, (1 - t) * 2, denge.titresim_bag, "bag_alan")
			titresim.tek(self, t * 2, denge.titresim_agir_veren, "bag_veren")

func _iksir_kullan(t: int) -> void:
	var r: SavasRuh = ruhlar[t]
	var tur := r.secili_iksir()
	if tur < 0:
		iksir_bos.emit(t)
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		return
	var hedef: SavasSovalye = sovalyeler[1 - t] if tur == Kazan.DONDURMA else sovalyeler[t]
	# Ani olumde (Ali karari 10) CAN iksiri yok: 1 can korunur, iksir harcanmaz
	if hedef.olu or hedef.dusuyor() or r.p().distance_to(hedef.p()) > denge.iksir_menzili \
			or (ani_olum and tur == Kazan.CAN):
		iksir_bos.emit(t)
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		return
	r.iksiri_harca()
	r.eylem_pozu()
	sovalyeler[t].bag_ekle(denge.bag_iksir, denge)
	var g: float = guc[t]
	match tur:
		Kazan.CAN:
			hedef.can = minf(hedef.can + denge.can_iksiri * g, denge.can_ust_siniri)
			if hedef.can >= denge.can * denge.dusuk_can_esigi:
				_dusuk_bildirildi[hedef.takim] = false
		Kazan.HIZ:
			hedef.hiz_kalan = denge.hiz_iksiri_suresi * g
			hedef.hiz_bonus = denge.hiz_iksiri
		Kazan.DONDURMA:
			hedef.donma_kalan = denge.dondurma_suresi * g
			hedef.donma = denge.dondurma
	iksir_kullanildi.emit(t, IKSIR_ADLARI[tur])
	efekt_olaylari.append({"tur": "iksir", "iksir": tur, "u": hedef.u, "v": hedef.v, "ru": r.u, "rv": r.v, "rz": r.z})
	titresim.tek(self, t * 2 + 1, denge.titresim_iksir, "iksir")

func _nesne_tetikle(t: int) -> void:
	var r: SavasRuh = ruhlar[t]
	var n := arena.en_yakin_nesne(r.p(), denge.nesne_menzili)
	if n == null or not n.tetiklenebilir():
		efekt_olaylari.append({"tur": "puf", "u": r.u, "v": r.v, "z": r.z})
		return
	r.eylem_pozu()
	n.tetikle(t, denge)
	nesne_tetiklendi.emit(t, ArenaNesnesi.TUR_ADLARI[n.tur])
	if n.uyari_basladi:
		nesne_uyari.emit(ArenaNesnesi.TUR_ADLARI[n.tur])
		n.uyari_basladi = false
	if n.etkin_basladi:
		efekt_olaylari.append({"tur": "nesne_etkin", "nesne": n, "u": n.u, "v": n.v})
		n.etkin_basladi = false

# Etkin nesne yalnizca tetikleyenin RAKIP sovalyesini etkiler. Diken surekli (yukarida).
# Atilmanin dokunulmazligi suresince nesne etkisi iskalar (nesne hala etkinse sonra vurabilir).
func _nesne_etkisi(n: ArenaNesnesi, _dt: float) -> void:
	if n.durum != "etkin" or n.takim < 0 or n.tur == ArenaNesnesi.Tur.DIKEN:
		return
	var hedef_t := 1 - n.takim
	var s: SavasSovalye = sovalyeler[hedef_t]
	if s.olu or s.dokunulmaz() or n.vurulanlar.has(hedef_t) or not n.kapsar(s.p(), denge):
		return
	n.vurulanlar.append(hedef_t)
	var ad: String = ArenaNesnesi.TUR_ADLARI[n.tur]
	if n.tur == ArenaNesnesi.Tur.KOVAN:
		# ruzgar borusu: hasar ve serit yonunde itme (VARSAYIM)
		s.hasar_al(denge.kovan_hasari)
		s.it(n.yon, denge.boru_itme, denge.boru_itme_suresi, "nesne")
	else:
		s.hasar_al(denge.sarkac_hasari)
		var yon: Vector2 = n.gecis_yonu()
		s.sersemlet(denge.sarkac_sersem)
		s.it(yon, denge.sarkac_itme, 0.22, "nesne")
		_sarsinti = maxf(_sarsinti, denge.sarsinti_sarkac)
	sovalyeler[n.takim].bag_ekle(denge.bag_nesne, denge)
	nesne_isabet.emit(hedef_t, ad)
	efekt_olaylari.append({"tur": "nesne_isabet", "u": s.u, "v": s.v, "nesne_tur": n.tur})
	titresim.tek(self, hedef_t * 2, denge.titresim_nesne, "nesne")

# --- bitis ---

# Ali karari 10: ayni karede iki can da 0'a inerse ani olum; ikisi 1 canla kalir, ilk kilic isabeti kazanir.
# VARSAYIM: olay / dusus / nesne / diken ani olumde oldurmez (can_tabani 1); olumcul dusus geri getirilir.
func _ani_olum_baslat() -> void:
	ani_olum = true
	_ani_olum_yazi = denge.ani_olum_yazi
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		s.olu = false
		s.can = denge.ani_olum_can
		s.can_tabani = denge.ani_olum_can
		s.saldiri_iptal()
		s.parry_t = -1.0
		s.tutma_t = -1.0
		s.sendeleme_kalan = 0.0
		s.sersem_kalan = 0.0
		s.inis_kalan = denge.ani_olum_koruma
		if s.dusuyor():
			s.dusus_olumcul = false
		_dusuk_bildirildi[t] = true
	_yavas_kalan = denge.ani_olum_yavas_sure
	_yavas_sure = denge.ani_olum_yavas_sure
	_yavas_olcek = denge.ani_olum_yavas_olcek
	_yavas_tur = "ani_olum"
	_sarsinti = maxf(_sarsinti, denge.sarsinti_ani_olum)
	ani_olum_basladi.emit()
	efekt_olaylari.append({"tur": "ani_olum"})

func _son_vurus_baslat(olen: Array) -> void:
	if olen.size() == 2 and not ani_olum:
		_ani_olum_baslat()
		return
	# acik kurtarma penceresi kalan sovalyeye ek hasar getirmez (tur bitti)
	for t in 2:
		var d: SavasSovalye = sovalyeler[t]
		if not olen.has(t) and d.dusuyor() and d.kurtarma_karari == "":
			d.kurtarma_karari = "kapandi"
	for t in olen:
		sovalyeler[t].olu = true
		sovalyeler[t].saldiri_iptal()
		sovalyeler[t].parry_t = -1.0
	if olen.size() == 2:
		kazanan = 2
		sonuc_metni = "Iki takim da ayakta kalamadi: berabere"   # yer tutucu, son metin Emirhan'in (Emirhan'a haber)
		_son_vurus_yeri = (sovalyeler[0].p() + sovalyeler[1].p()) * 0.5
	else:
		var o: int = olen[0]
		kazanan = 1 - o
		# Karar 6 + 1 (Ali): turnuvanin son oyunu; kazanan sovalye + ruh takimidir.
		# Yer tutucu, son metin Emirhan'in (Emirhan'a haber)
		sonuc_metni = "%s TAKIM: sovalye ve ruhu turnuvayi birlikte kazandi" % _ad(kazanan)
		if ani_olum:
			sonuc_metni = "%s TAKIM ani olumde turnuvayi kazandi" % _ad(kazanan)
		_son_vurus_yeri = sovalyeler[o].p()
	_son_vurus_kalan = denge.son_vurus_suresi
	_yavas_kalan = 0.0
	_sarsinti = maxf(_sarsinti, denge.sarsinti_son_vurus)
	_faz_gec("son_vurus")
	son_vurus.emit(kazanan)
	efekt_olaylari.append({"tur": "son_vurus", "u": _son_vurus_yeri.x, "v": _son_vurus_yeri.y})

func _bitir() -> void:
	_faz_gec("sonuc")
	_sonuc_zaman = 0.0
	if kazanan == 0 or kazanan == 1:
		takim_kazandi.emit(kazanan)
	# turnuva_kazanani: turnuvanin genel kazanani (bu son oyunda = kazanan; berabere 2).
	# yer_tutucu_metin: metin Emirhan'in yazacagi son metne kadar yer tutucudur (Emirhan'a haber).
	tur_bitti.emit({"kazanan": kazanan, "metin": sonuc_metni,
			"can": [sovalyeler[0].can, sovalyeler[1].can],
			"turnuva_kazanani": kazanan, "yer_tutucu_metin": true, "ani_olum": ani_olum})

# Son vurus ve sonuc: girdi yok, animasyon ve itme suruyor.
func _sonrasi_adim(dt: float) -> void:
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		s.ruzgar = Vector2.ZERO
		s.buzda = false
		s.duello_guncelle(dt, _bos, denge, arena, sovalyeler[1 - t])
		if not s.dusuyor():
			# oyun bitti: itme kimseyi ucuruma atmaz
			var q := arena.sinira_kis(s.p(), denge.sovalye_yaricapi)
			s.u = q.x
			s.v = q.y
		if s.olu:
			s.durum = "olum"
		elif faz == "sonuc":
			s.durum = "zafer"
			s.adim += dt * 1.5
		ruhlar[t].guncelle(dt, _bos, denge, false)

# --- kamera (tek ekran) ---

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek - kam_px

# Iki sovalye (bas ustu dahil) ve iki ruh; iksir fazinda kazanlarin ustundeki ritim halkasi.
func kadraj_kutusu() -> Rect2:
	var fo := denge.figur_olcegi
	var noktalar := []
	for t in 2:
		var s: SavasSovalye = sovalyeler[t]
		noktalar.append(izdusum(s.u, s.v, -0.3))
		noktalar.append(izdusum(s.u, s.v, 2.05 * fo))
		var r: SavasRuh = ruhlar[t]
		noktalar.append(izdusum(r.u, r.v, 0.0))
		noktalar.append(izdusum(r.u, r.v, denge.ruh_yuksekligi + 0.9 * fo))
		if faz == "geri_sayim" or faz == "iksir":
			var k: Kazan = arena.kazanlar[t]
			noktalar.append(izdusum(k.u - denge.ritim_halka_buyuk, k.v - denge.ritim_halka_buyuk, 0.0))
			noktalar.append(izdusum(k.u + denge.ritim_halka_buyuk, k.v + denge.ritim_halka_buyuk, 0.0))
			noktalar.append(izdusum(k.u, k.v, denge.kazan_boyu + 1.6))
	var kutu := Rect2(noktalar[0], Vector2.ZERO)
	for p in noktalar:
		kutu = kutu.expand(p)
	return kutu.grow(0.5)

func _istenen() -> Array:
	if faz == "son_vurus" or (faz == "sonuc" and _sonuc_zaman < 0.6):
		var p := _son_vurus_yeri
		return [denge.kamera_son_vurus, izdusum(p.x, p.y, 1.0)]
	var kutu := kadraj_kutusu()
	var ol := clampf(minf(TEK_ALAN.size.x / maxf(kutu.size.x, 0.001),
			TEK_ALAN.size.y / maxf(kutu.size.y, 0.001)), denge.kamera_uzak, denge.kamera_yakin)
	return [ol, kutu.get_center()]

func kamera_otur() -> void:
	var ist := _istenen()
	olcek = ist[0]
	_kam_merkez = ist[1]
	_kamera(0.0)

func _kamera(dt: float) -> void:
	_sarsinti = maxf(0.0, _sarsinti - dt * 30.0)
	var ist := _istenen()
	var hiz := denge.kamera_olcek_hizi
	var yum := denge.kamera_yumusatma
	if faz == "son_vurus":
		hiz *= 3.0
		yum *= 2.0
	olcek = lerpf(olcek, ist[0], 1.0 - exp(-dt * hiz))
	_kam_merkez = _kam_merkez.lerp(ist[1], 1.0 - exp(-dt * yum))
	var sars := Vector2(sin(zaman * 97.0), cos(zaman * 113.0)) * _sarsinti
	kam_px = (_kam_merkez * olcek - TEK_ALAN.get_center() + sars).round()

# Dunya noktasi ekranda kadraj alaninin icinde mi (test icin)
func kadrajda(u: float, v: float, z: float) -> bool:
	return Rect2(Vector2.ZERO, Vector2(1920.0, 1080.0)).has_point(ekran(u, v, z))

# --- golgelendirici verisi ---

func _cizim_guncelle() -> void:
	if _malzeme == null:
		return
	var m := _malzeme
	m.set_shader_parameter("kam_px", kam_px)
	m.set_shader_parameter("olcek", olcek)
	m.set_shader_parameter("zaman", zaman)
	m.set_shader_parameter("arena_r", denge.arena_yaricapi)
	m.set_shader_parameter("kenar", denge.kenar_kalinligi)
	m.set_shader_parameter("bulut_z", -denge.bulut_derinligi)
	var harm := PackedVector4Array()
	for h in denge.kenar_harmonikleri:
		harm.append(Vector4(h.x, h.y, h.z, 0.0))
	var harm_n := mini(harm.size(), 4)
	harm.resize(4)
	m.set_shader_parameter("harmonikler", harm)
	m.set_shader_parameter("harmonik_sayisi", harm_n)
	m.set_shader_parameter("kenar_ofs", arena.kenar_ofs)
	# kenar uyarisi: kenara yakin sovalyenin cevresinde zemin kenari parlar
	var s0: SavasSovalye = sovalyeler[0]
	var s1: SavasSovalye = sovalyeler[1]
	m.set_shader_parameter("sovalye_yer", Vector4(s0.u, s0.v, s1.u, s1.v))
	m.set_shader_parameter("kenar_uyari", Vector2(1.0 if kenar_yakin[0] else 0.0, 1.0 if kenar_yakin[1] else 0.0))
	# silindirler: 0 kirik sutun, 1 ruzgar borusu, 2 can diregi, 3 kaya sivrisi (ucurumdan)
	var sil := PackedVector4Array()
	var sil_tur := PackedVector4Array()   # tur, durum, takim, taban z
	for ds in denge.dekor_sutunlar:
		sil.append(ds)
		sil_tur.append(Vector4(0.0, 0.0, 0.0, 0.0))
	for n in arena.nesneler:
		if n.tur == ArenaNesnesi.Tur.KOVAN:
			var dk := 0.0
			if n.durum == "uyari":
				dk = 1.0 + n.oran(denge)
			elif n.durum == "etkin":
				dk = 3.0
			# yalnizca tas kaide; tunc boynuz karakter katmaninda (sablon)
			sil.append(Vector4(n.u, n.v, denge.kovan_yaricapi, BORU_KAIDE))
			sil_tur.append(Vector4(1.0, dk, float(n.takim), 0.0))
		elif n.tur == ArenaNesnesi.Tur.SARKAC:
			for c in n.uclar:
				sil.append(Vector4(c.x, c.y, denge.sarkac_direk_yaricapi, denge.sarkac_direk_boyu))
				sil_tur.append(Vector4(2.0, 0.0, 0.0, 0.0))
	var siv := PackedVector4Array()
	for ks in arena.kaya_sivrileri:
		if siv.size() < 8:
			siv.append(Vector4(ks.x, ks.y, maxf(0.35, ks.z / (ks.w + 1.0)), ks.w))
	var siv_n := siv.size()
	siv.resize(8)
	m.set_shader_parameter("sivriler", siv)
	m.set_shader_parameter("sivri_sayisi", siv_n)
	var sil_n := mini(sil.size(), 24)
	sil.resize(24)
	sil_tur.resize(24)
	m.set_shader_parameter("silindirler", sil)
	m.set_shader_parameter("silindir_tur", sil_tur)
	m.set_shader_parameter("silindir_sayisi", sil_n)
	# sunaklar: u, v, run parlamasi, hazir iksir orani
	var sun := PackedVector4Array()
	for k in arena.kazanlar:
		var vurus := 0.0
		if k.son_karar > 0 and k.son_karar_t < 0.35:
			vurus = 1.0 - k.son_karar_t / 0.35
		sun.append(Vector4(k.u, k.v, maxf(k.kaynama_gorsel, vurus), float(k.hazir_sayisi()) / 3.0))
	m.set_shader_parameter("sunaklar", sun)
	m.set_shader_parameter("sunak_boyut", Vector4(denge.sunak_yari_en, denge.sunak_tabla_yari_en,
			denge.kazan_boyu, denge.sunak_tabla_kalinligi))
	var zir := PackedVector4Array()
	for z in denge.uzak_zirveler:
		zir.append(z)
	var zir_n := mini(zir.size(), 8)
	zir.resize(8)
	m.set_shader_parameter("zirveler", zir)
	m.set_shader_parameter("zirve_sayisi", zir_n)
	# ruzgar borusu seritleri, can hatti, buz dikeni plakalari
	var ser := PackedVector4Array()
	var ser_d := PackedVector4Array()     # durum (0 yok, 1 uyari, 2 esinti), oran, takim, -
	var dik := PackedVector4Array()
	var dik_d := PackedVector4Array()
	var sar := Vector4.ZERO
	var sar_d := Vector4.ZERO
	for n in arena.nesneler:
		match n.tur:
			ArenaNesnesi.Tur.KOVAN:
				var r: Rect2 = n.serit_kutusu(denge)
				ser.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
				var dd := 0.0
				if n.durum == "uyari":
					dd = 1.0
				elif n.durum == "etkin":
					dd = 2.0
				ser_d.append(Vector4(dd, n.oran(denge), float(n.takim), 0.0))
			ArenaNesnesi.Tur.SARKAC:
				sar = Vector4(n.uclar[0].x, n.uclar[0].y, n.uclar[1].x, n.uclar[1].y)
				var sd := 0.0
				if n.durum == "uyari":
					sd = 1.0
				elif n.durum == "etkin":
					sd = 2.0
				sar_d = Vector4(sd, n.oran(denge), float(n.takim), n.sarkac_yer)
			ArenaNesnesi.Tur.DIKEN:
				dik.append(Vector4(n.u, n.v, denge.diken_yaricapi, 1.0 if n.durum == "etkin" else 0.0))
				dik_d.append(Vector4(float(n.takim), n.oran(denge), 0.0, 0.0))
	var ser_n := mini(ser.size(), 4)
	ser.resize(4)
	ser_d.resize(4)
	var dik_n := mini(dik.size(), 4)
	dik.resize(4)
	dik_d.resize(4)
	m.set_shader_parameter("seritler", ser)
	m.set_shader_parameter("serit_durum", ser_d)
	m.set_shader_parameter("serit_sayisi", ser_n)
	m.set_shader_parameter("sarkac", sar)
	m.set_shader_parameter("sarkac_durum", sar_d)
	m.set_shader_parameter("dikenler", dik)
	m.set_shader_parameter("diken_durum", dik_d)
	m.set_shader_parameter("diken_sayisi", dik_n)
	# dag olaylari: yildirim halkasi, kaya yolu, buz bolgeleri, yildirim parlamasi
	var yil := Vector4.ZERO
	var kay := Vector4.ZERO
	var kay_d := Vector4.ZERO
	var buz := PackedVector4Array()
	var buz_d := PackedVector4Array()     # durum (1 uyari, 2 etkin), oran, -, -
	if faz == "duello":
		for o in olaylar.olaylar:
			var dur := 1.0 if o.durum == "uyari" else 2.0
			var oran := clampf(o.t / maxf(denge.olay_uyari, 0.001), 0.0, 1.0) if o.durum == "uyari" else 1.0
			match o.tur:
				"yildirim":
					yil = Vector4(o.p.x, o.p.y, denge.yildirim_yaricapi, dur + oran * 0.99 if dur < 1.5 else 2.0 + clampf(o.t / 0.35, 0.0, 0.99))
				"kaya":
					kay = Vector4(o.bas.x, o.bas.y, o.son.x, o.son.y)
					kay_d = Vector4(dur, oran, denge.kaya_yaricapi, 0.0)
				"buz":
					if buz.size() < 2:
						buz.append(Vector4(o.p.x, o.p.y, denge.buz_yaricapi, 0.0))
						var kalan_k := 1.0
						if o.durum == "etkin":
							kalan_k = clampf((denge.buz_suresi - o.t) / 1.0, 0.0, 1.0)
						buz_d.append(Vector4(dur, oran, kalan_k, 0.0))
	var buz_n := buz.size()
	buz.resize(2)
	buz_d.resize(2)
	m.set_shader_parameter("yildirim", yil)
	m.set_shader_parameter("kaya", kay)
	m.set_shader_parameter("kaya_durum", kay_d)
	m.set_shader_parameter("buzlar", buz)
	m.set_shader_parameter("buz_durum", buz_d)
	m.set_shader_parameter("buz_sayisi", buz_n)
	m.set_shader_parameter("parlama", olaylar.parlama / maxf(denge.yildirim_parlama, 0.001))

func _exit_tree() -> void:
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/son_savas.tscn -- --ekran yol.png [--sahne AD] [--sure N]
#   --sahne: iksir_fazi | iksir_hazir | duello_baslangic | vurus | mukemmel_parry | iksir_kullanimi |
#            ruzgar_borusu | can_sarkaci | buz_dikeni | son_vurus | sonuc | en_kotu (FPS) |
#            genel | sunak | kenar | dusme | dusme_yakala | dusme_yakin | geri_getirme | ruzgar | yildirim_uyari | yildirim | kaya_uyari | kaya | buz |
#            dovus_durusu | hafif_gerilme | hafif_savurma | hafif_takip | agir_yukleme | agir_isabet |
#            parry_kirilmasi | atilma | bag_hazir | bag_hamlesi [--bag-faz F] | poz_montaj [--olcek N --yon D]
#   --kirp yol.png [--kirp-takim 0|1] : sovalyenin 2x buyutulmus yakin kirpimi
#   --fps-olc : dikey esitleme kapali, --sure boyunca ortalama FPS
#   --guclu 0|1 : o takima onceki puan ustunlugu (guclu kilic)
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
	func titresimi_durdur() -> void:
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
	tohum = int(_arg_f(argv, "--tohum", 3.0))
	var sabit := argv.has("--sabit-kare")
	if sabit:
		# Deterministik mod: sabit dt, parcacik RNG'si sabit tohumdan; --sure yok sayilir.
		sabit_dt = 1.0 / 60.0
		_katman.set_process(false)
		_katman._rng.seed = tohum
	if argv.has("--guclu"):
		var gt := int(_arg_f(argv, "--guclu", 0.0))
		onceki_puanlar.assign([5, 2] if gt == 0 else [2, 5])
	tur_sifirla()
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "iksir_fazi"
	for i in 4:
		girdiler[i] = EkranGirdisi.new(i, -1)
	if sahne == "poz_montaj":
		await _montaj(cikti)
		get_tree().quit()
		return
	_sahne_kur(sahne)
	if not _kamera_sabit:
		kamera_otur()
	if sahne == "sunak":
		_sabit_kamera(arena.kazan_yeri(0) + Vector2(0.3, 0.3), 120.0)
	var sure := _arg_f(argv, "--sure", 1.0)
	if _yakala.is_valid():
		sure = maxf(sure, 4.0)
	var hedef_kare := int(_arg_f(argv, "--sabit-kare", 0.0))
	_sabit_kare = 0
	var kare := 0
	var baslangic := Time.get_ticks_usec()
	var en_uzun := 0
	var onceki := baslangic
	while (_sabit_kare < hedef_kare) if sabit else ((Time.get_ticks_usec() - baslangic) / 1000000.0 < sure):
		if _yakala.is_valid() and not argv.has("--fps-olc") and _yakala.call():
			break
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		en_uzun = maxi(en_uzun, simdi - onceki)
		onceki = simdi
		kare += 1
	var gecen := (Time.get_ticks_usec() - baslangic) / 1000000.0
	ekran_dondur = true
	await RenderingServer.frame_post_draw
	if argv.has("--fps-olc"):
		print("FPS olcumu: ortalama %.1f  (%d kare / %.2f sn)  en uzun kare %.1f ms  olcek %.1f  karakter cizimi %.2f ms" % [
				kare / gecen, kare, gecen, en_uzun / 1000.0, olcek, _katman.cizim_ms])
	print("sahne %s  faz %s  olcek %.1f  can %.1f / %.1f  dag olayi %d  kazanan %d  sovalye arasi %.2f m" % [
			sahne, faz, olcek, sovalyeler[0].can, sovalyeler[1].can, olaylar.olaylar.size(), kazanan,
			sovalyeler[0].p().distance_to(sovalyeler[1].p())])
	var img := get_viewport().get_texture().get_image()
	img.save_png(cikti)
	# Denetim #01: kanit kareleri (son_vurus / sonuc) yanlis sahneyle alinmasin: mavi kazanmis olmali.
	var kanit_hata := ""
	if sahne == "son_vurus" and faz != "son_vurus":
		kanit_hata = "faz son_vurus degil (%s); --sure artir ya da azalt" % faz
	elif sahne == "sonuc" and faz != "sonuc":
		kanit_hata = "faz sonuc degil (%s); --sure artir" % faz
	elif (sahne == "son_vurus" or sahne == "sonuc") and kazanan != 0:
		kanit_hata = "kazanan %d (0 beklenirdi): son vurus yanlis sahneyle alindi" % kazanan
	if sahne == "dusme_yakala" and (sovalyeler[1].kurtarma_karari != "" or not sovalyeler[1].dusuyor()):
		kanit_hata = "dusme_yakala: pencere acik degil (karar '%s')" % sovalyeler[1].kurtarma_karari
	elif sahne == "dusme_yakin" and sovalyeler[1].kurtarma_karari != "ruh":
		kanit_hata = "dusme_yakin: kurtarma_karari '%s' ('ruh' beklenirdi)" % sovalyeler[1].kurtarma_karari
	elif sahne == "ani_olum" and not ani_olum:
		kanit_hata = "ani_olum baslamadi"
	elif sahne == "kilic_sekti" and kilic_sekme_sayisi == 0:
		kanit_hata = "kilic_sekti: sekme olmadi"
	if kanit_hata != "":
		printerr("HATA: ekran araci %s: %s" % [sahne, kanit_hata])
		get_tree().quit(1)
		return
	var kirp := _arg_s(argv, "--kirp")
	if kirp != "":
		var kt := int(_arg_f(argv, "--kirp-takim", 0.0))
		var s: SavasSovalye = sovalyeler[kt]
		var p := ekran(s.u, s.v, 1.3)
		var en := 360
		var x := clampi(int(p.x) - en / 2, 0, 1920 - en)
		var y := clampi(int(p.y) - en / 2, 0, 1080 - en)
		var parca := img.get_region(Rect2i(x, y, en, en))
		parca.resize(en * 2, en * 2, Image.INTERPOLATE_NEAREST)
		parca.save_png(kirp)
	get_tree().quit()

func _sov(t: int, p: Vector2, bak: Vector2 = Vector2.INF) -> void:
	var s: SavasSovalye = sovalyeler[t]
	s.u = p.x
	s.v = p.y
	if bak != Vector2.INF:
		s.yon = atan2(bak.y - p.y, bak.x - p.x)

func _ruh(t: int, p: Vector2) -> void:
	ruhlar[t].u = p.x
	ruhlar[t].v = p.y

# Duelloya dogrudan gecis (ekran araci ve test): iksirler verilmis sayilir.
func duelloya_atla(iksirler: Array = [[0, 1, 2], [0, 1, 2]], kalite := [0.5, 0.5]) -> void:
	geri_sayim = 0.0
	_onceki_geri_sayim = 0
	for t in 2:
		var k: Kazan = arena.kazanlar[t]
		k.hazir = [false, false, false]
		for i in iksirler[t]:
			k.hazir[i] = true
		k.vurus_sayisi = 10
		k.isabet = int(round(kalite[t] * 10.0))
		guc[t] = k.guc(denge)
	_duello_baslat()
	_kollari_izle()

func _sahne_kur(sahne: String) -> void:
	var g0: EkranGirdisi = girdiler[0]
	var g2: EkranGirdisi = girdiler[2]
	match sahne:
		"iksir_fazi", "iksir_hazir":
			geri_sayim = 0.0
			_faz_gec("iksir")
			_kollari_izle()
			faz_t = 1.2 if sahne == "iksir_fazi" else 24.0
			var k0: Kazan = arena.kazanlar[0]
			var k1: Kazan = arena.kazanlar[1]
			k0.ot_at(4)
			k1.ot_at(2)
			ruhlar[0].tasinan = [0, 1]
			ruhlar[1].tasinan = [5]
			_ruh(0, Vector2(-3.4, -1.0))
			_ruh(1, Vector2(2.2, 4.0))
			if sahne == "iksir_hazir":
				k0.ot_at(0)
				k0.ot_at(1)
				k0.ot_at(2)
				k0.ot_at(3)
				k1.ot_at(0)
				k1.ot_at(1)
				k0.vurus_sayisi = 29
				k0.isabet = 24
				k1.vurus_sayisi = 29
				k1.isabet = 13
				_kazanlari_guncelle(0.0)
				_kazanlari_guncelle(denge.kaynama_suresi + 0.01)
				k1.ot_at(4)
				_kazanlari_guncelle(0.0)
				k1.kaynayan[2] = 1.0
				_ruh(0, Vector2(-5.6, -3.4))
				ruhlar[0].tasinan = [5]
				_ruh(1, Vector2(-1.0, 3.0))
				ruhlar[1].tasinan = [3, 4]
			# ritim halkasi gorunsun: vurustan hemen once
			faz_t = floor(faz_t / denge.ritim_araligi) * denge.ritim_araligi + denge.ritim_araligi * 0.55
		"duello_baslangic":
			duelloya_atla([[0, 1, 2], [0, 2]], [0.8, 0.4])
			faz_t = 0.4
		"vurus":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 8.0
			_sov(0, Vector2(-0.9, -0.9), Vector2(0.3, 0.3))
			_sov(1, Vector2(0.3, 0.3), Vector2(-0.9, -0.9))
			_ruh(0, Vector2(-3.0, 0.5))
			_ruh(1, Vector2(2.5, -1.0))
			sovalyeler[1].can = 58.0
			g0.basilacak["a"] = true
		"mukemmel_parry":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 12.0
			_sov(0, Vector2(-0.9, -0.9), Vector2(0.3, 0.3))
			_sov(1, Vector2(0.3, 0.3), Vector2(-0.9, -0.9))
			_ruh(0, Vector2(-3.0, 0.5))
			_ruh(1, Vector2(2.5, -1.0))
			g0.basilacak["a"] = true
			_mukemmel_tetikle(g2)
		"iksir_kullanimi":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 15.0
			_sov(0, Vector2(-2.2, -1.2), Vector2(1.5, 1.0))
			_sov(1, Vector2(1.5, 1.0), Vector2(-2.2, -1.2))
			_ruh(0, Vector2(0.4, 2.4))
			_ruh(1, Vector2(3.6, -1.5))
			ruhlar[0].secili = 2
			girdiler[1].basilacak["b"] = true
			sovalyeler[0].hiz_kalan = 3.0
			sovalyeler[0].hiz_bonus = denge.hiz_iksiri
		"ruzgar_borusu", "alev_kovani":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 12.0
			_sov(0, Vector2(-1.5, -3.6), Vector2(4.0, 0.2))
			_sov(1, Vector2(4.0, 0.2), Vector2(-1.5, -3.6))
			_ruh(0, Vector2(6.4, -0.7))
			_ruh(1, Vector2(1.0, 3.5))
			girdiler[1].basilacak["a"] = true
			sovalyeler[1].can = 71.0
			olaylar.sonraki_t = 9999.0
			var n0: ArenaNesnesi = arena.nesneler[0]
			_yakala = func() -> bool: return n0.durum == "etkin" and n0.t >= 0.25
		"can_sarkaci", "sarkac":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 12.0
			_sov(0, Vector2(-2.6, -1.6), Vector2(1.0, 0.4))
			_sov(1, Vector2(0.6, 0.0), Vector2(-2.6, -1.6))
			_ruh(0, Vector2(-5.0, 4.6))
			_ruh(1, Vector2(3.0, 2.0))
			girdiler[1].basilacak["a"] = true
			olaylar.sonraki_t = 9999.0
			var ns: ArenaNesnesi = arena.nesneler[4]
			_yakala = func() -> bool: return ns.durum == "etkin" and ns.t >= 0.35
		"buz_dikeni", "diken":
			duelloya_atla()
			faz_t = 8.0
			duello_t = 12.0
			_sov(0, Vector2(-3.0, -1.0), Vector2(0.3, 0.2))
			_sov(1, Vector2(0.3, 0.2), Vector2(-3.0, -1.0))
			_ruh(0, Vector2(1.2, 1.0))
			_ruh(1, Vector2(3.4, -2.6))
			girdiler[1].basilacak["a"] = true
			sovalyeler[1].can = 46.0
			olaylar.sonraki_t = 9999.0
		"sunak":
			# iksir fazi sonu: iki sunakta hazir siseler, mavide isik sutunu, kirmizida parlayan runler
			_sahne_kur("iksir_hazir")
			_ruh(0, Vector2(0.5, 1.5))
		"kenar":
			# kenara yakin sovalye: zemin kenari parlar
			_duello_yakin(8.0)
			var a := deg_to_rad(-60.0)
			var kp := Vector2(cos(a), sin(a)) * (arena.sinir(a) - 0.75)
			_sov(1, kp, Vector2.ZERO)
			_sov(0, kp * 0.55, kp)
			_ruh(1, kp * 0.7 + Vector2(-1.0, 1.0))
			_ruh(0, kp * 0.4 + Vector2(-1.5, 0.5))
			_sabit_kamera(kp * 0.8, 110.0)
		"dusme", "geri_getirme", "dusme_yakin", "dusme_yakala":
			_duello_yakin(8.0)
			var a2 := deg_to_rad(-60.0)
			var kp2 := Vector2(cos(a2), sin(a2)) * (arena.sinir(a2) - 0.3)
			_sov(1, kp2, -kp2)
			_sov(0, kp2 * 0.8 - kp2.normalized() * 0.4, kp2)
			_ruh(1, Vector2(1.0, 0.5))
			sovalyeler[1].can = 64.0
			sovalyeler[1].it(kp2, 1.2, 0.15)
			var esik2 := 0.25 if sahne == "dusme" else denge.dusme_suresi + denge.geri_getirme_suresi * 0.5
			_yakala = func() -> bool: return sovalyeler[1].dusuyor() and sovalyeler[1].dusus_t >= esik2
			if sahne == "dusme_yakala":
				# Rev2: pencere acik, ruh menzilde, Carpi HENUZ basilmadi ('[X] YAKALA!' karesi)
				_ruh(1, kp2 - kp2.normalized() * 1.5)
				_yakala = func() -> bool: return sovalyeler[1].kurtarma_acik(denge) \
						and sovalyeler[1].dusus_t >= 0.12
			if sahne == "dusme_yakin":
				# Ali karari 8: ruh dusus noktasina ~2 m; dusus_t >= 0,10'da Carpi'ya basar; kare kurtarmadan 0,15 sn sonra
				_ruh(1, kp2 - kp2.normalized() * 2.0)
				_ruh_kurtarma_basisi()
				_yakala = func() -> bool: return sovalyeler[1].kurtarma_karari == "ruh" \
						and sovalyeler[1].dusus_t >= sovalyeler[1].dusus_a + 0.15
		"ani_olum":
			_duello_yakin(8.0)
			_sov(0, Vector2(-0.6, -0.6), Vector2(0.3, 0.3))
			_sov(1, Vector2(0.2, 0.2), Vector2(-0.6, -0.6))
			sovalyeler[0].can = 0.0
			sovalyeler[1].can = 0.0
			_yakala = func() -> bool: return ani_olum and _ani_olum_yazi > 0.0 \
					and _ani_olum_yazi < denge.ani_olum_yazi - 0.25
		"kilic_sekti":
			_duello_yakin(8.0)
			_sov(0, Vector2(-0.6, -0.6), Vector2(0.3, 0.3))
			_sov(1, Vector2(0.2, 0.2), Vector2(-0.6, -0.6))
			g0.basilacak["a"] = true
			g2.basilacak["a"] = true
			_yakala = func() -> bool: return kilic_sekme_sayisi > 0 and sovalyeler[0].sendeleme_kalan > 0.1
		"ruzgar", "yildirim_uyari", "yildirim", "kaya_uyari", "kaya", "buz":
			_duello_yakin(30.0)
			_sov(0, Vector2(-1.6, -0.6), Vector2(1.2, 0.8))
			_sov(1, Vector2(1.2, 0.8), Vector2(-1.6, -0.6))
			_ruh(0, Vector2(-3.4, 2.2))
			_ruh(1, Vector2(3.0, -2.6))
			var tur := sahne.replace("_uyari", "")
			_olayi_zorla(tur)
			var uyari_mi := sahne == "yildirim_uyari"
			match tur:
				"ruzgar":
					_yakala = func() -> bool: return _olay_var("ruzgar", "etkin", 0.6)
				"yildirim":
					if uyari_mi:
						_yakala = func() -> bool: return _olay_var("yildirim", "uyari", 0.6)
					else:
						_yakala = func() -> bool: return _olay_var("yildirim", "etkin", 0.03)
				"kaya":
					if uyari_mi:
						_yakala = func() -> bool: return _olay_var("kaya", "uyari", 0.6)
					else:
						_yakala = func() -> bool: return _olay_var("kaya", "etkin", 0.5)
				"buz":
					girdiler[0].cubuk = Vector2(0.45, -0.2)
					_yakala = func() -> bool: return _olay_var("buz", "etkin", 0.8)
		"son_vurus", "sonuc":
			duelloya_atla()
			faz_t = 30.0
			duello_t = 30.0
			_sov(0, Vector2(-0.9, -0.9), Vector2(0.3, 0.3))
			# Rev2: kaybeden kazananin ~2,2 m onunde baslar (daha uzagi vurusa yetismez)
			_sov(1, Vector2(0.65, 0.65), Vector2(-0.9, -0.9))
			_ruh(0, Vector2(-3.0, 0.5))
			_ruh(1, Vector2(2.5, -1.0))
			# rakibin cani tek hafif vurusla biter (kilic_hasari - 1): ekranda hep mavi kazanir
			sovalyeler[1].can = maxf(1.0, denge.kilic_hasari - 1.0)
			g0.basilacak["a"] = true
			if sahne == "son_vurus":
				# Rev2 (yalniz arac): vurustan sonra kaybeden kazanandan ~2,7 m uzaga konur; kare birkac kare sonra
				var sayac := [0]
				_yakala = func() -> bool:
					if faz != "son_vurus":
						return false
					if sayac[0] == 0:
						var a2: Vector2 = sovalyeler[0].p()
						var d2: Vector2 = (sovalyeler[1].p() - a2).normalized()
						_sov(1, a2 + d2 * 2.7)
					sayac[0] += 1
					return sayac[0] > 4
		# --- hizli tempo taslagi (12 Aralik) ---
		"dovus_durusu":
			_duello_yakin(8.0)
		"hafif_gerilme", "hafif_savurma", "hafif_takip":
			_duello_yakin(8.0)
			sovalyeler[1].can = 74.0
			g0.basilacak["a"] = true
			var esik: float = {"hafif_gerilme": 0.24, "hafif_savurma": 0.44, "hafif_takip": 0.72}[sahne]
			_yakala = func() -> bool: return sovalyeler[0].saldiri_tur == "hafif" and sovalyeler[0].vurus_faz >= esik
		"agir_yukleme":
			_duello_yakin(8.0)
			_sov(0, Vector2(-1.3, -1.3), Vector2(0.4, 0.4))
			g0.basilacak["a"] = true
			g0.basili_tuslar["a"] = true
			_yakala = func() -> bool: return sovalyeler[0].saldiri == "yuk" and sovalyeler[0].tutma_t >= 0.55
		"agir_isabet", "parry_kirilmasi":
			_duello_yakin(8.0)
			_sov(0, Vector2(-1.0, -1.0), Vector2(0.4, 0.4))
			sovalyeler[1].can = 81.0
			g0.basilacak["a"] = true
			g0.basili_tuslar["a"] = true
			_tusu_birak(g0, "a", 0.45)
			if sahne == "parry_kirilmasi":
				_birakinca_parry(g2)
			_yakala = func() -> bool: return sovalyeler[1].sendeleme_kalan > 0.0 \
					and sovalyeler[0].agir_faz >= 0.52
		"atilma":
			_duello_yakin(8.0)
			_sov(0, Vector2(-3.4, -0.6), Vector2(0.5, 0.5))
			_sov(1, Vector2(2.2, 1.4), Vector2(-3.4, -0.6))
			g0.cubuk = Vector2(1.0, -0.15).normalized()
			g0.basilacak["r2"] = true
			_yakala = func() -> bool: return sovalyeler[0].atiliyor() and sovalyeler[0].atilma_kalan <= 0.05
		"bag_hazir":
			_duello_yakin(8.0)
			sovalyeler[0].bag = denge.bag_en_cok
			sovalyeler[1].bag = denge.bag_en_cok
			_ruh(0, Vector2(-2.2, 0.4))
			_ruh(1, Vector2(5.5, -3.0))
			sovalyeler[0].can = 63.0
		"bag_hamlesi":
			_duello_yakin(8.0)
			_sov(1, Vector2(0.9, 0.9), Vector2(-0.9, -0.9))
			sovalyeler[0].bag = denge.bag_en_cok
			_ruh(0, Vector2(-2.0, 0.2))
			g0.basilacak["a"] = true
			g0.basilacak["b"] = true
			var bf := _arg_f(OS.get_cmdline_user_args(), "--bag-faz", 0.56)
			_yakala = func() -> bool: return sovalyeler[0].saldiri_tur == "bag" and sovalyeler[0].bag_faz >= bf
		"genel":
			# tum teras, bulut denizi ve uzak zirveler (duello basi)
			_duello_yakin(8.0)
			_sabit_kamera(Vector2(-0.8, 0.8), 50.0)
		"en_kotu":
			# performans: duello, tum nesneler etkin, ruzgar + buz + kaya + yildirim, iki sovalye savasta
			_duello_yakin(30.0)
			_sov(0, Vector2(-0.8, -0.8), Vector2(0.3, 0.3))
			_sov(1, Vector2(0.3, 0.3), Vector2(-0.8, -0.8))
			sovalyeler[0].can = 90.0
			sovalyeler[1].can = 90.0
			for n in arena.nesneler:
				n.tetikle(0, denge)
				n.bekleme = 0.0
			sovalyeler[0].hiz_kalan = 20.0
			sovalyeler[1].donma_kalan = 20.0
			sovalyeler[1].donma = denge.dondurma
			_olayi_zorla("buz")
			olaylar._baslat("ruzgar", duello_t, _sovalye_yerleri(), arena)
			olaylar._baslat("kaya", duello_t, _sovalye_yerleri(), arena)
			olaylar._baslat("yildirim", duello_t, _sovalye_yerleri(), arena)
			olaylar._baslat("buz", duello_t, _sovalye_yerleri(), arena)
			olaylar.bu_kare.clear()
			g0.cubuk = Vector2(0.6, 0.5)
			g2.cubuk = Vector2(-0.5, -0.6)

# Ekran araci: kamera elle (merkez dunya u-v, olcek px/birim)
func _sabit_kamera(merkez: Vector2, ol: float) -> void:
	_kamera_sabit = true
	olcek = ol
	kam_px = (izdusum(merkez.x, merkez.y, 0.6) * olcek - TEK_ALAN.get_center()).round()

# Ekran araci: zamanlamayi atlayip istenen dag olayini simdi baslatir (yer ekran icin secilir)
func _olayi_zorla(tur: String) -> void:
	olaylar.olaylar.clear()
	olaylar.sonraki_t = duello_t + 999.0
	olaylar._baslat(tur, duello_t, _sovalye_yerleri(), arena)
	olaylar.bu_kare.clear()
	var o: DagOlaylari.Olay = olaylar.olaylar.back()
	match tur:
		"ruzgar":
			o.yon = Vector2(1.0, -0.25).normalized()
		"yildirim":
			o.takim = 1
			o.p = sovalyeler[1].p() + Vector2(0.4, -0.3)
		"kaya":
			o.yon = Vector2(-0.5, 0.9).normalized()
			var c := Vector2(0.2, 0.0)
			o.bas = c - o.yon * 12.5
			o.son = c + o.yon * 12.5
			o.p = o.bas
		"buz":
			o.p = Vector2(-1.0, -0.4)

func _olay_var(tur: String, durum: String, t_en_az: float) -> bool:
	for o in olaylar.olaylar:
		if o.tur == tur and o.durum == durum and o.t >= t_en_az:
			return true
	return false

# dusme_yakin: yakin ruh, dusus_t >= 0,10'da Carpi (kurtarma tusu)
func _ruh_kurtarma_basisi() -> void:
	while true:
		await get_tree().process_frame
		var s: SavasSovalye = sovalyeler[1]
		if s.dusuyor() and s.dusus_t >= 0.10:
			(girdiler[3] as EkranGirdisi).basilacak["a"] = true
			return

# Duello baslangici, iki sovalye merkezde karsi karsiya, ruhlar yanlarinda.
func _duello_yakin(t0: float) -> void:
	duelloya_atla()
	faz_t = t0
	duello_t = t0
	_sov(0, Vector2(-0.9, -0.9), Vector2(0.3, 0.3))
	_sov(1, Vector2(0.3, 0.3), Vector2(-0.9, -0.9))
	_ruh(0, Vector2(-4.2, 2.6))
	_ruh(1, Vector2(3.2, -3.4))

func _tusu_birak(g, ad: String, sure: float) -> void:
	await get_tree().create_timer(sure).timeout
	g.basili_tuslar[ad] = false

# parry_kirilmasi: savunan, agir vurus birakilinca Kare'ye basar (normal parry penceresi; mukemmel degil)
func _birakinca_parry(g) -> void:
	while true:
		await get_tree().process_frame
		var a: SavasSovalye = sovalyeler[0]
		if a.saldiri_tur == "agir" and a.saldiri == "hazirlik":
			# mukemmel penceresini (ilk 0,08 sn) kacirsin: once basilmis gibi
			sovalyeler[1].parry_t = denge.mukemmel_pencere + 0.01
			sovalyeler[1].parry_bekleme = denge.parry_penceresi + denge.parry_beklemesi
			return

# Tum yeni pozlarin yakin kirpim montaji: sovalye 0 ortada, her poz elle kurulur, tek kare cekilir.
const MONTAJ := [
	["dovus durusu", "dovus", {}], ["hizli kosu a", "hizli_kosu", {"adim": 0.4}], ["hizli kosu b", "hizli_kosu", {"adim": 2.0}],
	["hafif: gerilme", "hafif", {"vurus_faz": 0.30}], ["hafif: savurma", "hafif", {"vurus_faz": 0.46}],
	["hafif: takip", "hafif", {"vurus_faz": 0.75}], ["agir: yukleme", "agir_yuk", {"yuk_orani": 0.4}],
	["agir: yuk dolu", "agir_yuk", {"yuk_orani": 1.0, "kilic_isik": 1}], ["agir: tepe", "agir", {"agir_faz": 0.25, "kilic_isik": 1}],
	["agir: inis", "agir", {"agir_faz": 0.48, "kilic_isik": 1}], ["atilma", "savas_atilma", {}], ["parry", "parry", {"kalkan_faz": 0.5}],
	["isabet: onden", "sendeleme", {"isabet_yerel": Vector2(0.0, -1.0), "isabet_guc": 1.0}],
	["isabet: yandan", "sendeleme", {"isabet_yerel": Vector2(1.0, 0.0), "isabet_guc": 1.0}],
	["bag: kilic havada", "bag", {"bag_faz": 0.40, "kilic_isik": 2}], ["bag: donerek savurma", "bag", {"bag_faz": 0.56, "kilic_isik": 2}],
	["zafer", "zafer", {}], ["olum", "olum", {}],
]

func _montaj(cikti: String) -> void:
	_duello_yakin(8.0)
	_sov(1, Vector2(9.0, -9.0))
	_ruh(0, Vector2(-9.0, 9.0))
	_ruh(1, Vector2(9.0, 9.0))
	ekran_dondur = true
	_kamera_sabit = true
	olcek = _arg_f(OS.get_cmdline_user_args(), "--olcek", 100.0)
	var s: SavasSovalye = sovalyeler[0]
	s.u = 0.0
	s.v = 0.0
	s.yon = deg_to_rad(_arg_f(OS.get_cmdline_user_args(), "--yon", 30.0))
	kam_px = (izdusum(0.0, 0.0, 1.2) * olcek - Vector2(960.0, 540.0)).round()
	var hucre := Vector2i(300, 330)
	var sutun := 6
	var satir := int(ceil(MONTAJ.size() / float(sutun)))
	var tuval := Image.create(hucre.x * sutun, hucre.y * satir, false, Image.FORMAT_RGBA8)
	tuval.fill(Color(0.05, 0.05, 0.06))
	var merkez := ekran(0.0, 0.0, 1.25)
	for i in MONTAJ.size():
		var m: Array = MONTAJ[i]
		_poz_sifirla(s)
		s.durum = m[1]
		for k in m[2]:
			s.set(k, m[2][k])
		montaj_etiket = m[0]
		montaj_yer = merkez + Vector2(-hucre.x * 0.5 + 8.0, -hucre.y * 0.5 + 22.0)
		_katman.temizle()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var x := int(merkez.x) - hucre.x / 2
		var y := int(merkez.y) - hucre.y / 2
		tuval.blit_rect(img, Rect2i(x, y, hucre.x, hucre.y), Vector2i((i % sutun) * hucre.x, (i / sutun) * hucre.y))
	tuval.save_png(cikti)
	print("montaj: %d poz -> %s" % [MONTAJ.size(), cikti])

func _poz_sifirla(s: SavasSovalye) -> void:
	s.vurus_faz = 0.0
	s.agir_faz = 0.0
	s.yuk_orani = 0.0
	s.bag_faz = 0.0
	s.kilic_isik = 0
	s.kalkan_faz = 0.0
	s.isabet_yerel = Vector2.ZERO
	s.isabet_guc = 0.0
	s.adim = 0.0
	s.titre = 0.0
	s.saldiri = ""
	s.saldiri_tur = ""
	s.sersem_kalan = 0.0
	s.olu = false

# Ekran araci: savunan, saldiranin hazirliginin 0,07. oyun saniyesinde Kare'ye basar (mukemmel pencere).
func _mukemmel_tetikle(g) -> void:
	while true:
		await get_tree().process_frame
		var a: SavasSovalye = sovalyeler[0]
		if a.saldiri == "hazirlik" and a.saldiri_t >= 0.07:
			g.basilacak["b"] = true
			return
