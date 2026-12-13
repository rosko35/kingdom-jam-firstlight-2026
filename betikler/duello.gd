class_name Duello
extends Node

# Duello: yerel 2v2 arena dovusu (4 oyuncu sahada, tek ekran). Yalniz OYUN MANTIGI: tur akisi, sim adimi,
# kamera, olaylar. Cizim / efekt / HUD baska betiklerde; bu dugumun durumunu ve `kare_olaylari`ni okurlar.
# Ses CALINMAZ: olaylar sinyalle duyurulur (Emirhan baglar).
#
# SUNUM ICIN NOTLAR (sozlesmeye ekler / sapmalar):
# - Olaylarda `takim` / `rol` = eylemi YAPAN (ya da topun sahibi takim); etkilenen taraf
#   `hedef_takim` / `hedef_rol` ile verilir. "hasar", "nakavt", "duvara_carpti", "patlama_isabet",
#   "es_uzak" (13 Aralik): ruh Ucgen ile esini iyilestirmek istedi ama es dusmus / menzil disinda.
#   "stamina_yok", "mana_yok" olaylarinda takim / rol = olayin basina geldigi oyuncu.
# - Her olayda su anahtarlar HER ZAMAN vardir: tur, u, v, z, takim (-1 olabilir), rol (-1 olabilir),
#   yon (Vector2), guc (float, varsayilan 1). Ekler: adim, hedef_rol, hedef_takim, miktar, kalan,
#   neden, yaricap, kazanan, no, duvar (top duvara carptiysa "top_kolon" + duvar = true), kimlik.
# - "geri_sayim" olayinda `kalan` int (3, 2, 1). "raunt_basladi" olayinda `no`.
# - Raunt arasinda (`raunt_arasi_sifirlama` aninda) ve tur_sifirla'da oyuncu NESNELERI yeniden yaratilir;
#   `oyuncular` / `sovalyeler` / `ruhlar` dizilerini her kare yeniden oku, nesne referansi saklama.
# - Ruhun `z` degeri 0'dir (suzulme yuksekligi cizimin isi). Top `z` = denge.top_yuksekligi.
# - Yeni class_name'ler (.godot onbellegi editor acilmadan guncellenmez) yerine betikler birbirini
#   preload ile tanir; sunum betikleri de `oyun` degiskenini tipsiz (ya da Node) tutmali.
# - Ek acik alanlar: `mac_kazanan` (-1 / 0 / 1), `sonuc` (tur_bitti sozlugu), `faz_t`, `kayit`,
#   `raunt_kayitlari`, `duraksiyor()`, oyuncuda `yaricap`, `evre_t`, `kombo_pencere`, `dash_sonrasi`,
#   `stamina_bekleme`, `itme_kalan`; ruhta `isinlanma_nereye`; mermide `hasar_carpani`, `atan`;

# --- Ses ve arayuz icin olay sinyalleri (ses calmaz) ---
signal geri_sayim_degisti(kalan: int)
signal raunt_basladi(no: int)
signal raunt_bitti(no: int, kazanan: int)          # kazanan 0 / 1, 2 = berabere (tekrar oynanir)
signal kombo_savruldu(takim: int, adim: int)
signal kombo_isabet(takim: int, adim: int)
signal dash(takim: int)
signal zipladi(takim: int)
signal dalis_vurusu(takim: int, isabet: bool)
signal tekme(takim: int, isabet: bool)
signal duvara_carpti(takim: int, rol: int)
signal top_atildi(takim: int)
signal top_isabet(takim: int, hedef_rol: int)
signal top_sektirildi(takim: int)
signal toplar_carpisti()
signal isinlandi(takim: int)
signal hasar_aldi(takim: int, rol: int, miktar: float)
signal nakavt(takim: int, rol: int)
signal ani_olum_basladi()
signal takim_kazandi(takim: int)
signal tur_bitti(sonuc: Dictionary)                # {kazanan, rauntlar, puanlar, metin}
signal duraklatildi_degisti(durum: bool)
# 13 Aralik: sovalyenin yeni hamleleri
signal blok(takim: int)                            # R1 basildi (blok penceresi acildi)
signal parry(takim: int, mukemmel: bool)           # blok bir saldiriyi / topu karsiladi
signal hucum(takim: int, isabet: bool)             # dash sonrasi kilitlenen atilis vurusu bitti
signal kombo_dal(takim: int, tur: String)          # "kaldir" (Ucgen) / "dalis" (Carpi)
signal agir_yukleniyor(takim: int)                 # Kare basili: agir vurus yuklenmeye basladi
signal agir_vurus(takim: int, isabet: bool)         # agir vurus savruldu (etkin evre bitti)
signal kilic_dalgasi(takim: int)                   # L1: dalga kilictan cikti
signal dalga_isabet(takim: int, hedef_rol: int)
# 13 Aralik (2. tur): ruhun kalkani kalkti (top_deflect / kalkan_* sinyalleri yok), yerine heal; bond ulti
signal heal_basladi(takim: int, hedef_rol: int)
signal heal_kesildi(takim: int, hedef_rol: int)
signal heal_bitti(takim: int, hedef_rol: int)
signal ulti_doldu(takim: int)
signal ulti_basladi(takim: int)
signal ulti_top_verildi(takim: int)
signal ulti_dalga(takim: int)
signal ulti_isabet(takim: int, hedef_rol: int)
signal ulti_bitti(takim: int)

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const TUSLAR := ["a", "b", "daire", "ucgen", "r1", "l1", "l2"]   # Carpi, Kare, Daire, Ucgen, R1 (blok), L1 (kilic dalgasi), L2 (bond ulti)

const DengeT := preload("res://betikler/duello_denge.gd")
const ArenaT := preload("res://betikler/duello_arena.gd")
const SovalyeT := preload("res://betikler/duello_sovalye.gd")
const RuhT := preload("res://betikler/duello_ruh.gd")
const MermiT := preload("res://betikler/duello_mermi.gd")
const BotT := preload("res://betikler/duello_bot.gd")
const TitresimT := preload("res://betikler/duello_titresim.gd")

@export var denge: DengeT
@export var cihazlar: Array[int] = [0, 1, 2, 3]    # mavi sovalye, mavi ruh, kirmizi sovalye, kirmizi ruh
@export var klavyeler: Array[int] = [0, 1, 2, 3]   # tek basina test icin (Girdi.DUZEN); -1 kapali

var arena: ArenaT
var oyuncular: Array = []          # [mavi sovalye, mavi ruh, kirmizi sovalye, kirmizi ruh]
var sovalyeler: Array = []         # [takim 0, takim 1]
var ruhlar: Array = []
var mermiler: Array = []
var healler: Array = []            # zamanla iyilestirme (sozluk): takim, hedef (sira), t, sure, hiz, verilen
var ulti_bar: Array[float] = [0.0, 0.0]   # takim basina ortak bond ulti bari (0..ulti_bar_ust); raunt arasinda SIFIRLANMAZ
var ultiler: Array = []            # suren ultiler (sozluk): takim, mod ("tam" / "ruh" / "sovalye"), t, asama, top (Vector3)
var ulti_toplar: Array = []        # gudumlu ulti toplari (sozluk): takim, u, v, z, hiz, hedef (sira), yas, yol, hasar, buyuk, kimlik
var dalgalar: Array = []           # kilic dalgalari (sozluk): takim, sahip, u, v, yon, yol, menzil, vurulanlar, kimlik
var girdiler: Array = []
var kare_olaylari: Array[Dictionary] = []
var bot = null                     # DuelloBot (varsa her kare dusunur)
var titresim := TitresimT.new()
var tohum := 1                     # yalniz bot icin (sim rastgelelik kullanmaz)

var faz := "geri_sayim"            # geri_sayim | raunt | raunt_arasi | son_vurus | sonuc
var faz_t := 0.0
var geri_sayim_kalan := 3.0
var raunt_no := 1
var raunt_skor: Array[int] = [0, 0]
var raunt_t := 0.0
var raunt_kalan := 60.0
var ani_olum := false
var duraklatildi := false
var zaman := 0.0                   # oyun saati (duraksama / duraklatmada durur, agir cekimde yavaslar)
var gercek_t := 0.0
var mac_kazanan := -1
var sonuc := {}
var kayit := {}                    # bu rauntun sayaclari (olcum)
var raunt_kayitlari: Array = []    # biten rauntlar (olcum)
var sahte_kollar = null            # yalniz test
var ekran_dondur := false          # ekran araci

var olcek := 62.0
var kam := Vector2.ZERO
var sarsinti := Vector2.ZERO

var _kam_merkez := Vector2.ZERO
var _sars := 0.0
var _duraksama := 0.0
var _son_vurus_kalan := 0.0
var _ulti_dalga_no := 0
var _olcek_f := 62.0
var kamera_sinemada := false       # sunum: sinematikte (ve geri acilirken) canli olcek / kam kullanilir
var _sonuc_t := 0.0
var _onceki_sayim := -1
var _sifirlandi := false
var _sonraki_no := 1
var _kare := 0
var _mermi_no := 0
var _esc_onceki := false
var _izlenen_kollar: Array = []
var _kopuk_kollar: Array = []
var _yakala := Callable()

func _ready() -> void:
	if denge == null:
		denge = load("res://betikler/duello_denge.tres")
	for i in 4:
		girdiler.append(Girdi.new(cihazlar[i], klavyeler[i] if i < klavyeler.size() else -1))
	var argv := OS.get_cmdline_user_args()
	if argv.has("--tohum"):
		tohum = int(_arg_f(argv, "--tohum", 1.0))
	tur_sifirla()
	# ekran / test araci: --kol-tipi ps,xbox,xbox,ps (yuva sirasiyla; KolAyari'nda elle secim gibi yazilir)
	var kt := _arg_s(argv, "--kol-tipi")
	if kt != "":
		var kp := kt.split(",")
		for i in mini(kp.size(), 4):
			if kp[i] == "ps" or kp[i] == "xbox":
				KolAyari._elle[KolAyari.cihaz(girdiler[i].yuva)] = kp[i]
	if argv.has("--bot") or argv.has("--botlar"):
		var hangileri: Array = [0, 1, 2, 3]
		var liste := _arg_s(argv, "--botlar")
		if liste != "":
			hangileri = []
			for parca in liste.split(","):
				hangileri.append(int(parca))
		BotT.new(tohum, _arg_f(argv, "--zorluk", 0.7)).bagla(self, hangileri)
	var dugumler: Array = []
	for ad in ["Zemin", "Karakterler", "Efektler", "Arayuz"]:
		var n := get_node_or_null(ad)
		if n != null:
			dugumler.append(n)
			dugumler.append_array(n.get_children())
	for n in dugumler:
		if n.has_method("kur"):
			n.kur(self)
	_ekran_al()

func _process(dt: float) -> void:
	if ekran_dondur:
		return
	adim(minf(dt, 1.0 / 20.0))

# ======================================================================
# Tur
# ======================================================================

func tur_sifirla() -> void:
	arena = ArenaT.new(denge)
	raunt_no = 1
	raunt_skor = [0, 0]
	mac_kazanan = -1
	sonuc = {}
	raunt_kayitlari = []
	ulti_bar = [0.0, 0.0]
	faz = "geri_sayim"
	faz_t = 0.0
	geri_sayim_kalan = denge.geri_sayim
	zaman = 0.0
	_onceki_sayim = -1
	_duraksama = 0.0
	_sars = 0.0
	sarsinti = Vector2.ZERO
	_son_vurus_kalan = 0.0
	_sonuc_t = 0.0
	_kare = 0
	_izlenen_kollar.clear()
	_kopuk_kollar.clear()
	kare_olaylari.clear()
	duraklat(false)
	if girdiler.size() == 4:
		titresim.hepsini_durdur(self)
	_raunt_kur()
	kamera_otur()

# RefCounted donguleri (sovalye.hedef, vurulanlar) kirilir: sizinti olmasin
func _baglari_kopar() -> void:
	for o in oyuncular:
		if o.rol == 0:
			o.hedef = null
			o.vurulanlar.clear()

func _exit_tree() -> void:
	_baglari_kopar()
	bot = null

func _raunt_kur() -> void:
	_baglari_kopar()
	oyuncular.clear()
	sovalyeler.clear()
	ruhlar.clear()
	mermiler.clear()
	dalgalar.clear()
	healler.clear()
	ultiler.clear()
	ulti_toplar.clear()
	for t in 2:
		var isaret := 1.0 if t == 0 else -1.0     # kirmizi: nokta simetrik ayna
		var s := SovalyeT.new(t, t * 2, denge.sovalye_baslangic * isaret, denge)
		s.cihaz = cihazlar[t * 2]
		var r := RuhT.new(t, t * 2 + 1, denge.ruh_baslangic * isaret, denge)
		r.cihaz = cihazlar[t * 2 + 1]
		sovalyeler.append(s)
		ruhlar.append(r)
		oyuncular.append(s)
		oyuncular.append(r)
	raunt_t = 0.0
	raunt_kalan = denge.raunt_suresi
	ani_olum = false
	kayit = {"top": 0, "patlama": 0, "sektirme": 0, "nakavt": [], "blok": 0, "parry": 0, "mukemmel": 0,
			"hucum": 0, "kaldir": 0, "dal_dalis": 0, "dalga": 0, "agir": 0, "agir_isabet": 0, "blok_kirildi": 0, "heal": 0, "heal_kesildi": 0, "heal_can": 0.0,
			"ulti": 0, "ulti_t": -1.0, "ulti_isabet": 0}

func _raunt_baslat() -> void:
	faz = "raunt"
	faz_t = 0.0
	raunt_t = 0.0
	raunt_kalan = denge.raunt_suresi
	ani_olum = false
	for o in oyuncular:
		o.tampon.clear()
	if _izlenen_kollar.is_empty():
		_kollari_izle()
	olay_yer("raunt_basladi", 0.0, 0.0, 0.0, {"no": raunt_no})
	raunt_basladi.emit(raunt_no)

# Test / ekran araci: geri sayimi atla
func rauntu_baslat() -> void:
	geri_sayim_kalan = 0.0
	_raunt_baslat()

# Test / ekran araci: oyuncuyu yerlestir (bak: bakilacak nokta)
func yerlestir(i: int, q: Vector2, bak: Vector2 = Vector2.INF) -> void:
	var o = oyuncular[i]
	o.yerlestir(q)
	if bak != Vector2.INF and bak.distance_to(q) > 0.001:
		o.yon = (bak - q).normalized()

func oyunda() -> bool:
	return faz == "raunt" or faz == "raunt_arasi" or faz == "son_vurus"

func duraksiyor() -> bool:
	return _duraksama > 0.0

# --- duraklatma, kollar ---

func bagli_kollar() -> Array:
	if sahte_kollar != null:
		return sahte_kollar
	return Input.get_connected_joypads()

func duraklat(dd: bool) -> void:
	if duraklatildi == dd:
		return
	duraklatildi = dd
	duraklatildi_degisti.emit(dd)

func duraksat(sure: float) -> void:
	_duraksama = maxf(_duraksama, sure)

func sars(px: float) -> void:
	_sars = maxf(_sars, px)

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

# ======================================================================
# Ana adim (dt gercek zaman; test elle cagirabilir)
# ======================================================================

func adim(dt: float) -> void:
	_adim_ic(dt)
	titresim.guncelle(dt, self)

func _adim_ic(dt: float) -> void:
	kare_olaylari.clear()
	gercek_t += dt
	if bot != null and not duraklatildi:
		bot.dusun(self, dt)
	var options := false
	for g in girdiler:
		g.guncelle()
		if g.yeni_basildi("options"):
			options = true
	var esc := Input.is_physical_key_pressed(KEY_ESCAPE)
	if esc and not _esc_onceki:
		options = true
	_esc_onceki = esc
	if options and faz != "sonuc":
		duraklat(not duraklatildi)
	_kol_kontrol()
	# tuslar (duraksama sirasinda da tampona girer; kaybolmaz)
	var basilan: Array = []
	for i in 4:
		for ad in TUSLAR:
			if girdiler[i].yeni_basildi(ad):
				basilan.append([i, ad])
	if duraklatildi:
		return
	if faz == "sonuc":
		_sonuc_t += dt
		if _sonuc_t > denge.yeniden_bekleme:
			for b in basilan:
				if b[1] == "a":
					tur_sifirla()
					return
	if faz == "raunt":
		for b in basilan:
			if b[1] == "l2":
				ulti_dene(b[0])
			elif oyuncular[b[0]].ayakta and not sinematik():
				oyuncular[b[0]].tampon[b[1]] = 0.0
	if _duraksama > 0.0:
		_duraksama = maxf(0.0, _duraksama - dt)
		_kamera(dt)
		return
	match faz:
		"geri_sayim":
			_geri_sayim_adimi(dt)
		"raunt":
			var rdt := dt
			if sinematik():                      # bond ulti sinematigi: dunya cok yavas, ulti gercek zamanla akar
				rdt = dt * denge.ulti_sinema_olcek
			zaman += rdt
			faz_t += rdt
			_raunt_adimi(rdt, dt)
		"raunt_arasi":
			zaman += dt
			faz_t += dt
			_serbest_adim(dt)
			if not _sifirlandi and faz_t >= denge.raunt_arasi_sifirlama:
				_sifirlandi = true
				raunt_no = _sonraki_no
				_raunt_kur()
			if faz_t >= denge.raunt_arasi:
				if not _sifirlandi:
					raunt_no = _sonraki_no
					_raunt_kur()
				_raunt_baslat()
		"son_vurus":
			var odt := dt * denge.son_vurus_olcek
			zaman += odt
			faz_t += dt
			_serbest_adim(odt)
			_son_vurus_kalan -= dt             # gercek zaman: agir cekim asla takili kalmaz
			if _son_vurus_kalan <= 0.0:
				_bitir()
		"sonuc":
			zaman += dt
			faz_t += dt
			_serbest_adim(dt)
	_kamera(dt)

func _geri_sayim_adimi(dt: float) -> void:
	faz_t += dt
	geri_sayim_kalan -= dt
	var n := int(ceil(geri_sayim_kalan))
	if n != _onceki_sayim and n > 0:
		olay_yer("geri_sayim", 0.0, 0.0, 0.0, {"kalan": n})
		geri_sayim_degisti.emit(n)
	_onceki_sayim = n
	if geri_sayim_kalan <= 0.0:
		geri_sayim_kalan = 0.0
		_raunt_baslat()

# Raunt disi: girdisiz ilerler (itmeler biter, pozlar surer)
func _serbest_adim(dt: float) -> void:
	for o in oyuncular:
		o.tampon.clear()
		var onceki: Vector2 = o.p()
		if o.rol == 0:
			o.guncelle(dt, Vector2.ZERO, self)
		else:
			o.guncelle(dt, Vector2.ZERO, false, self)
		o.hiz = (o.p() - onceki) / dt if dt > 0.0 else Vector2.ZERO

# ger: gercek kare suresi (sinematikte dt yavaslatilmistir; ulti asamalari ger ile akar)
func _raunt_adimi(dt: float, ger := -1.0) -> void:
	var sinema := sinematik()            # sinematik boyunca DORT oyuncu da girdi alamaz (adil)
	if ger < 0.0 or not sinema:
		ger = dt
	raunt_t += dt
	if not ani_olum:
		raunt_kalan = maxf(0.0, denge.raunt_suresi - raunt_t)
	# Sira dengesi: bir kare mavi, bir kare kirmizi once islenir (yapisal taraf avantaji olmasin).
	var bas := (_kare % 2) * 2
	_kare += 1
	for k in 4:
		var i := (k + bas) % 4
		var o = oyuncular[i]
		var onceki: Vector2 = o.p()
		var g: Girdi = girdiler[i]
		var gy: Vector2 = Vector2.ZERO if sinema else g.yon()
		if sinema:
			o.tampon.clear()
		if o.rol == 0:
			o.b_basili = g.basili("b") and not sinema
			o.guncelle(dt, gy, self)
		else:
			o.guncelle(dt, gy, g.basili("b") and not sinema, self)
		o.hiz = (o.p() - onceki) / dt
	# Yakin dovus: once etkin savuruslar toplanir, sonra hepsi islenir (ayni karede karsilikli vurus adil).
	var aktif: Array = []
	for k in 2:
		var s = sovalyeler[(k + bas / 2) % 2]
		if s.ayakta and s.evre == "etkin":
			aktif.append([s, s.durum, s.kombo_adim])
	for a in aktif:
		if a[1] == "tekme":
			_tekme_coz(a[0])
		elif a[1] == "kaldir":
			_kaldir_coz(a[0])
		elif a[1] == "agir":
			_agir_coz(a[0])
		else:
			_kilic_coz(a[0], a[2])
	_dalga_adimi(dt)
	_mermi_adimi(dt)
	_ulti_adimi(dt, ger)
	_heal_adimi(dt)
	_bitis_kontrol()

# ======================================================================
# Olaylar
# ======================================================================

func olay_yer(tur: String, u: float, v: float, z: float, ek: Dictionary) -> void:
	var e := {"tur": tur, "u": u, "v": v, "z": z, "takim": -1, "rol": -1, "yon": Vector2.ZERO, "guc": 1.0}
	e.merge(ek, true)
	kare_olaylari.append(e)

# Oyuncunun bulundugu yerde olay (takim / rol / yon ondan alinir; ek ustune yazar)
func olay(tur: String, o, ek: Dictionary) -> void:
	var e := {"tur": tur, "u": o.u, "v": o.v, "z": o.z, "takim": o.takim, "rol": o.rol, "yon": o.yon, "guc": 1.0}
	e.merge(ek, true)
	kare_olaylari.append(e)

# ======================================================================
# Yardimcilar (sovalye / ruh cagirir)
# ======================================================================

static func _konide(merkez: Vector2, yon: Vector2, nokta: Vector2, menzil: float, aci_derece: float) -> bool:
	var f := nokta - merkez
	var l := f.length()
	if l > menzil:
		return false
	if l < 0.3:
		return true
	return absf(yon.angle_to(f)) <= deg_to_rad(aci_derece)

# Bakis yonunun aci_derece icinde, menzildeki en yakin dusman (yoksa null)
func yakin_dusman(o, menzil: float, aci_derece: float):
	var en = null
	var en_mes := menzil
	var op: Vector2 = o.p()
	for h in oyuncular:
		if h.takim == o.takim or not h.ayakta or (h.rol == 1 and h.kayip()):
			continue
		var mes: float = op.distance_to(h.p())
		if mes <= en_mes and _konide(op, o.yon, h.p(), menzil, aci_derece):
			en = h
			en_mes = mes
	return en

# Alev topunun nisan yardimi: yn'in aci_derece icindeki, gorusu acik en yakin dusman
func nisan_hedefi(o, yn: Vector2, menzil: float, aci_derece: float):
	var en = null
	var en_mes := menzil
	var op: Vector2 = o.p()
	for h in oyuncular:
		if h.takim == o.takim or not h.ayakta or (h.rol == 1 and h.kayip()):
			continue
		var f: Vector2 = h.p() - op
		var mes := f.length()
		if mes < 0.3 or mes > en_mes or absf(yn.angle_to(f)) > deg_to_rad(aci_derece):
			continue
		if not arena.gorus(op, h.p(), denge.top_yaricapi):
			continue
		en = h
		en_mes = mes
	return en


func can_yuzdesi(t: int) -> float:
	return (sovalyeler[t].can / sovalyeler[t].can_ust + ruhlar[t].can / ruhlar[t].can_ust) * 0.5

# ======================================================================
# Hasar
# ======================================================================

func _hasar(o, miktar: float, neden: String, yn: Vector2) -> void:
	if not o.ayakta or miktar <= 0.0:
		return
	o.can = maxf(0.0, o.can - miktar)
	_heal_kes(o)
	# bond ulti bari: veren takim (yakin eslerde hizli) ve yiyen takim (az)
	if neden != "patlama":
		var vt: int = 1 - o.takim
		var yakin: bool = sovalyeler[vt].ayakta and ruhlar[vt].ayakta \
				and sovalyeler[vt].p().distance_to(ruhlar[vt].p()) <= denge.ulti_yakin_mesafe
		ulti_ekle(vt, miktar * denge.ulti_hasar_orani * (denge.ulti_yakin_carpani if yakin else 1.0))
	ulti_ekle(o.takim, miktar * denge.ulti_yenen_orani)
	o.son_hasar_t = 0.0
	o.son_hasar_yon = yn
	olay("hasar", o, {"miktar": miktar, "kalan": o.can, "yon": yn, "neden": neden, "guc": miktar})
	hasar_aldi.emit(o.takim, o.rol, miktar)
	if o.can <= 0.0:
		o.dusur()
		kayit["nakavt"].append({"takim": o.takim, "rol": o.rol, "neden": neden, "t": raunt_t})
		olay("nakavt", o, {"yon": yn, "neden": neden})
		nakavt.emit(o.takim, o.rol)
		duraksat(denge.duraksama_nakavt)
		sars(denge.sarsinti_nakavt)

func _vur(o, miktar: float, yn: Vector2, itme_m: float, sendeleme_s: float, neden: String, duvar := false) -> void:
	o.it(yn, itme_m, denge.itme_suresi, duvar)
	o.sendelet(minf(sendeleme_s, denge.azami_sendeleme))
	_hasar(o, miktar, neden, yn)

# Itilen oyuncu kolona / duvara carpti (tekme itmesi): ek hasar + sersem
func duvara_carpma(o) -> void:
	if not o.ayakta:
		return
	o.sersemlet(denge.duvar_sersem)
	olay("duvara_carpti", o, {"yon": o.itme_hiz.normalized()})
	duvara_carpti.emit(o.takim, o.rol)
	sars(denge.sarsinti_duvar)
	_hasar(o, denge.duvar_hasari, "duvar", o.itme_hiz.normalized())

# ======================================================================
# Heal (ruh: Daire = kendine, Ucgen = esine). Zamanla dolar; hedef hasar yerse KESILIR.
# ======================================================================

func heal_ekle(ruh, hedef) -> void:
	for h in healler:
		if h["hedef"] == hedef.sira:
			h["bitti"] = true
	healler = healler.filter(func(x): return not x.get("bitti", false))
	healler.append({"takim": ruh.takim, "hedef": hedef.sira, "t": 0.0, "sure": denge.heal_suresi,
			"hiz": denge.heal_toplam / maxf(denge.heal_suresi, 0.01), "verilen": 0.0})
	kayit["heal"] += 1
	olay("heal_basladi", hedef, {"takim": ruh.takim, "rol": 1, "hedef_rol": hedef.rol, "hedef_takim": hedef.takim,
			"miktar": denge.heal_toplam})
	heal_basladi.emit(ruh.takim, hedef.rol)

func heal_var(o) -> bool:
	for h in healler:
		if h["hedef"] == o.sira:
			return true
	return false

func _heal_kes(o) -> void:
	for h in healler:
		if h["hedef"] == o.sira and not h.get("bitti", false):
			h["bitti"] = true
			kayit["heal_kesildi"] += 1
			olay("heal_kesildi", o, {"takim": h["takim"], "rol": 1, "hedef_rol": o.rol, "hedef_takim": o.takim,
					"miktar": h["verilen"]})
			heal_kesildi.emit(h["takim"], o.rol)
	healler = healler.filter(func(x): return not x.get("bitti", false))

func _heal_adimi(dt: float) -> void:
	if healler.is_empty():
		return
	for h in healler:
		var o = oyuncular[h["hedef"]]
		if not o.ayakta:
			h["bitti"] = true
			continue
		var adim: float = minf(dt, h["sure"] - h["t"])
		h["t"] += adim
		var once: float = o.can
		o.can = minf(o.can_ust, o.can + h["hiz"] * adim)
		h["verilen"] += o.can - once
		kayit["heal_can"] += o.can - once
		if h["t"] >= h["sure"] - 0.0001:
			h["bitti"] = true
			olay("heal_bitti", o, {"takim": h["takim"], "rol": 1, "hedef_rol": o.rol, "hedef_takim": o.takim,
					"miktar": h["verilen"]})
			heal_bitti.emit(h["takim"], o.rol)
	healler = healler.filter(func(x): return not x.get("bitti", false))

# ======================================================================
# Bond ulti (L2): takimin ortak bari dolunca iki esin sinematik ortak hamlesi
# ======================================================================

# Sinematik: bir ulti savurmadan onceki asamalardayken (birikim / verme / aura)
func sinematik() -> bool:
	for ul in ultiler:
		if ul["asama"] != "toparlanma":
			return true
	return false

func sinema_takim() -> int:
	for ul in ultiler:
		if ul["asama"] != "toparlanma":
			return ul["takim"]
	return -1

func ulti_hazir(t: int) -> bool:
	return ulti_bar[t] >= denge.ulti_bar_ust - 0.0001

func ulti_suruyor(t: int) -> bool:
	for ul in ultiler:
		if ul["takim"] == t:
			return true
	return false

func ulti_ekle(t: int, miktar: float) -> void:
	if miktar <= 0.0 or ulti_hazir(t) or ulti_suruyor(t) or faz != "raunt":
		return
	ulti_bar[t] = minf(denge.ulti_bar_ust, ulti_bar[t] + miktar)
	if ulti_hazir(t):
		var s = sovalyeler[t] if sovalyeler[t].ayakta else ruhlar[t]
		olay("ulti_doldu", s, {"takim": t, "rol": -1})
		ulti_doldu.emit(t)

# i: L2'ye basan oyuncu (takimdan herhangi biri, ayakta olmali)
func ulti_dene(i: int) -> bool:
	var o = oyuncular[i]
	var t: int = o.takim
	if faz != "raunt" or not o.ayakta or not ulti_hazir(t) or ulti_suruyor(t):
		return false
	var s = sovalyeler[t]
	var r = ruhlar[t]
	var mod := "tam"
	if not s.ayakta:
		mod = "ruh"
	elif not r.ayakta:
		mod = "sovalye"
	ulti_bar[t] = 0.0
	var ul := {"takim": t, "mod": mod, "t": 0.0, "asama": "birikim" if mod != "sovalye" else "aura", "top": Vector3.ZERO,
			"asama_t": 0.0}
	ultiler.append(ul)
	if mod != "sovalye":
		r.ulti_kilitle("ulti_birik")
	if mod != "ruh":
		s.ulti_kilitle("ulti_bekle" if mod == "tam" else "ulti_aura")
		if mod == "tam" and r.p().distance_to(s.p()) > 0.1:
			r.yon = (s.p() - r.p()).normalized()
			s.yon = (r.p() - s.p()).normalized()
	duraksat(denge.duraksama_ulti_basla)       # darbe hissi: kisa tam donma, sonra sinematik
	kayit["ulti"] += 1
	if kayit["ulti_t"] < 0.0:
		kayit["ulti_t"] = raunt_t
	sars(denge.sarsinti_ulti)
	olay("ulti_basladi", o, {"takim": t, "rol": o.rol, "neden": mod})
	ulti_basladi.emit(t)
	return true

func _ulti_hedef(t: int, nereden: Vector2):
	var en = null
	var en_m := 9999.0
	for h in oyuncular:
		if h.takim == t or not h.ayakta:
			continue
		var m: float = nereden.distance_to(h.p())
		if m < en_m:
			en = h
			en_m = m
	return en

func _ulti_top_at(t: int, q: Vector2, yn: Vector2, hasar: float, buyuk: bool, hedef) -> void:
	_mermi_no += 1
	ulti_toplar.append({"takim": t, "u": q.x, "v": q.y, "z": denge.top_yuksekligi, "hiz": yn * denge.ulti_top_hizi,
			"hedef": hedef.sira if hedef != null else -1, "yas": 0.0, "yol": 0.0, "hasar": hasar, "buyuk": buyuk,
			"kimlik": _mermi_no, "dalga": _ulti_dalga_no})

func _ulti_yaylim(t: int, s, adet: int) -> void:
	var d := denge
	var hedef = _ulti_hedef(t, s.p())
	if hedef != null:
		s.yon = (hedef.p() - s.p()).normalized()
	_ulti_dalga_no += 1
	for k in adet:
		var a := 0.0
		if adet > 1:
			a = deg_to_rad(d.ulti_yelpaze) * (float(k) / float(adet - 1) * 2.0 - 1.0)
		var yn: Vector2 = s.yon.rotated(a)
		_ulti_top_at(t, s.p() + yn * d.ulti_cikis, yn, d.ulti_top_hasar, false, hedef)
	olay("ulti_dalga", s, {"takim": t, "rol": 0, "yon": s.yon, "miktar": adet})
	ulti_dalga.emit(t)
	sars(d.sarsinti_ulti)
	duraksat(d.duraksama_ulti)

func _ulti_asama(ul: Dictionary, ad: String) -> void:
	ul["asama"] = ad
	ul["asama_t"] = 0.0

func _ulti_adimi(dt: float, ger: float) -> void:
	var d := denge
	for ul in ultiler:
		var t: int = ul["takim"]
		var s = sovalyeler[t]
		var r = ruhlar[t]
		ul["t"] += ger
		ul["asama_t"] += ger
		var at: float = ul["asama_t"]
		match ul["asama"]:
			"birikim":
				ul["top"] = Vector3(r.u + r.yon.x * 0.5, r.v + r.yon.y * 0.5, 1.6)
				if at >= d.ulti_birikim:
					if ul["mod"] == "ruh":
						var hd = _ulti_hedef(t, r.p())
						if hd != null:
							r.yon = (hd.p() - r.p()).normalized()
						_ulti_dalga_no += 1
						_ulti_top_at(t, r.p() + r.yon * d.ulti_cikis, r.yon, d.ulti_tek_hasar, true, hd)
						olay("ulti_dalga", r, {"takim": t, "rol": 1, "yon": r.yon, "miktar": 1})
						ulti_dalga.emit(t)
						sars(d.sarsinti_ulti)
						r.ulti_kilitle("ulti_ver")
						_ulti_asama(ul, "toparlanma")
					else:
						r.ulti_kilitle("ulti_ver")
						_ulti_asama(ul, "verme")
			"verme":
				var k := clampf(at / maxf(d.ulti_verme, 0.01), 0.0, 1.0)
				var a3 := Vector3(r.u + r.yon.x * 0.5, r.v + r.yon.y * 0.5, 1.6)
				var b3 := Vector3(s.u, s.v, 1.2)
				ul["top"] = a3.lerp(b3, k) + Vector3(0.0, 0.0, sin(k * PI) * 0.8)
				if k >= 1.0:
					olay("ulti_top_verildi", s, {"takim": t, "rol": 0})
					ulti_top_verildi.emit(t)
					s.ulti_kilitle("ulti_aura")
					var ah = _ulti_hedef(t, s.p())          # aurada hedefe doner (savurmada ani donus olmasin)
					if ah != null and ah.p().distance_to(s.p()) > 0.1:
						s.yon = (ah.p() - s.p()).normalized()
					_ulti_asama(ul, "aura")
			"aura":
				if at >= d.ulti_aura_suresi:
					s.ulti_kilitle("ulti_savur")
					_ulti_yaylim(t, s, d.ulti_top_sayisi if ul["mod"] == "tam" else d.ulti_zayif_top_sayisi)
					_ulti_asama(ul, "toparlanma")
			"toparlanma":
				if at >= d.ulti_toparlanma:
					ul["bitti"] = true
		if ul.get("bitti", false):
			_ulti_coz(t)
			olay_yer("ulti_bitti", s.u if s.ayakta else r.u, s.v if s.ayakta else r.v, 0.0, {"takim": t})
			ulti_bitti.emit(t)
	ultiler = ultiler.filter(func(x): return not x.get("bitti", false))
	# gudumlu toplar
	for m in ulti_toplar:
		m["yas"] += dt
		var hz: Vector2 = m["hiz"]
		var hd2 = oyuncular[m["hedef"]] if m["hedef"] >= 0 else null
		if hd2 == null or not hd2.ayakta:
			hd2 = _ulti_hedef(m["takim"], Vector2(m["u"], m["v"]))
			m["hedef"] = hd2.sira if hd2 != null else -1
		if hd2 != null and m["yas"] >= d.ulti_gudum_gecikme and not (hd2.rol == 1 and hd2.kayip()):
			var f: Vector2 = hd2.p() - Vector2(m["u"], m["v"])
			if f.length() > 0.05:
				var fark := hz.angle_to(f)
				hz = hz.rotated(clampf(fark, -d.ulti_donus * dt, d.ulti_donus * dt))
				m["hiz"] = hz
		var yol: float = hz.length() * dt
		var adimlar := maxi(1, int(ceil(yol / d.top_alt_adim)))
		for _k in adimlar:
			m["u"] += hz.x * dt / adimlar
			m["v"] += hz.y * dt / adimlar
			m["yol"] += yol / adimlar
			if _ulti_top_carp(m) or m["yol"] >= d.ulti_top_menzili:
				m["bitti"] = true
				break
	ulti_toplar = ulti_toplar.filter(func(x): return not x.get("bitti", false))

func _ulti_coz(t: int) -> void:
	for o in [sovalyeler[t], ruhlar[t]]:
		if o.ulti_kilit:
			o.ulti_coz()

func _ulti_top_carp(m: Dictionary) -> bool:
	var d := denge
	var mp := Vector2(m["u"], m["v"])
	var yr: float = d.top_yaricapi * (d.ulti_buyuk_yaricap if m["buyuk"] else 1.0)
	var carpti: bool = arena.duvarda(mp, yr)
	if not carpti:
		for kl in arena.kolonlar:
			if mp.distance_to(Vector2(kl.x, kl.y)) < kl.z + yr:
				carpti = true
				break
	if carpti:
		olay_yer("ulti_top_sondu", m["u"], m["v"], m["z"], {"takim": m["takim"], "kimlik": m["kimlik"],
				"yon": (m["hiz"] as Vector2).normalized()})
		return true
	for o in oyuncular:
		if o.takim == m["takim"] or not o.ayakta or o.dokunulmaz > 0.0:
			continue
		if o.z > d.top_alt_gecis_z or mp.distance_to(o.p()) > o.yaricap + yr:
			continue
		var yn: Vector2 = (m["hiz"] as Vector2).normalized()
		var miktar: float = m["hasar"]
		var son := true                                          # bu dalganin son topu mu (buyuk patlama efekti)
		for x in ulti_toplar:
			if x["kimlik"] != m["kimlik"] and x["dalga"] == m["dalga"] and not x.get("bitti", false):
				son = false
		var bloklandi: bool = _blokla(o, null, "ulti", yn)       # blok sektirmez, hasari azaltir
		if bloklandi:
			miktar *= d.ulti_blok_carpani
		kayit["ulti_isabet"] += 1
		olay_yer("ulti_isabet", m["u"], m["v"], m["z"], {"takim": m["takim"], "rol": 0, "hedef_rol": o.rol,
				"hedef_takim": o.takim, "yon": yn, "guc": miktar, "kimlik": m["kimlik"], "blok": bloklandi, "son": son})
		ulti_isabet.emit(m["takim"], o.rol)
		duraksat(d.duraksama_ulti_isabet)
		sars(d.sarsinti_ulti_isabet)
		if bloklandi:
			_hasar(o, miktar, "ulti", yn)
		else:
			_vur(o, miktar, yn, d.ulti_itme, d.ulti_sendeleme, "ulti")
		return true
	return false

# ======================================================================
# Blok / parry (R1)
# ======================================================================

# o bir sovalye ve blok penceresi aciksa saldiriyi karsilar (true = hasar yok). saldiran: sovalye ya da null.
func _blokla(o, saldiran, neden: String, yn: Vector2) -> bool:
	if o.rol != 0 or not o.blokta(denge):
		return false
	var d := denge
	var muk: bool = o.blok_t <= d.parry_penceresi
	o.blok_tuttu(muk, d)
	if yn.length() > 0.01:
		o.yon = -yn.normalized()
	kayit["parry"] += 1
	if muk:
		kayit["mukemmel"] += 1
	olay("parry", o, {"mukemmel": muk, "neden": neden, "yon": -yn, "guc": 2.0 if muk else 1.0})
	parry.emit(o.takim, muk)
	duraksat(d.duraksama_parry if muk else d.duraksama_blok)
	sars(d.sarsinti_parry if muk else d.sarsinti_blok)
	if muk:
		if saldiran != null and saldiran.ayakta:
			saldiran.it(yn * -1.0, d.parry_itme, d.itme_suresi)
			saldiran.sendelet(d.parry_sendeleme)
	else:
		o.it(yn, d.blok_geri_itme, d.itme_suresi)
	return true

# Kilic dalgasi (L1): sovalye.dalga hazirligi bitince cagirir
func dalga_at(s) -> void:
	_mermi_no += 1
	var dl := {"takim": s.takim, "sahip": s.sira, "u": s.u + s.yon.x * denge.dalga_cikis, "v": s.v + s.yon.y * denge.dalga_cikis,
			"yon": s.yon, "yol": 0.0, "menzil": denge.dalga_menzili, "vurulanlar": [], "kimlik": _mermi_no, "isabet": false}
	dalgalar.append(dl)
	kayit["dalga"] += 1
	olay("dalga_savur", s, {"yon": s.yon, "yaricap": denge.dalga_menzili, "kimlik": dl["kimlik"]})
	kilic_dalgasi.emit(s.takim)
	sars(denge.sarsinti_dalga)

func _dalga_adimi(dt: float) -> void:
	if dalgalar.is_empty():
		return
	var d := denge
	for dl in dalgalar:
		var yol: float = minf(d.dalga_hizi * dt, dl["menzil"] - dl["yol"])
		var adimlar := maxi(1, int(ceil(yol / 0.25)))
		var bitti := false
		for _k in adimlar:
			dl["u"] += dl["yon"].x * yol / adimlar
			dl["v"] += dl["yon"].y * yol / adimlar
			dl["yol"] += yol / adimlar
			if _dalga_carp(dl):
				bitti = true
				break
		if bitti or dl["yol"] >= dl["menzil"] - 0.0001:
			dl["bitti"] = true
			olay_yer("dalga_bitti", dl["u"], dl["v"], 0.6, {"takim": dl["takim"], "rol": 0, "yon": dl["yon"],
					"kimlik": dl["kimlik"], "duvar": bitti})
	dalgalar = dalgalar.filter(func(x): return not x.get("bitti", false))

# Donus: dalga kolona / duvara carpip bitti mi
func _dalga_carp(dl: Dictionary) -> bool:
	var d := denge
	var q := Vector2(dl["u"], dl["v"])
	var yn: Vector2 = dl["yon"]
	if not arena.gecerli(q, 0.25):
		return true
	var vl: Array = dl["vurulanlar"]
	var s = oyuncular[dl["sahip"]]
	# alev toplarini keser
	for m in mermiler:
		if m.bitti or m.takim == dl["takim"]:
			continue
		if m.p().distance_to(q) <= d.dalga_yari_en + m.yaricap:
			m.bitti = true
			olay_yer("top_kesildi", m.u, m.v, m.z, {"takim": dl["takim"], "rol": 0, "yon": yn, "kimlik": m.kimlik})
	for o in oyuncular:
		if o.takim == dl["takim"] or not o.ayakta or vl.has(o):
			continue
		if o.p().distance_to(q) > d.dalga_yari_en + o.yaricap:
			continue
		if o.z > d.yakin_ust_z and not (o.rol == 0 and o.kaldirildi()):
			continue
		vl.append(o)
		if o.dokunulmaz > 0.0:
			continue
		if _blokla(o, null, "dalga", yn):
			continue
		dl["isabet"] = true
		olay("dalga_isabet", o, {"takim": dl["takim"], "rol": 0, "hedef_rol": o.rol, "hedef_takim": o.takim,
				"yon": yn, "guc": d.dalga_hasar})
		dalga_isabet.emit(dl["takim"], o.rol)
		duraksat(d.duraksama_bitirici)
		sars(d.sarsinti_bitirici)
		_vur(o, d.dalga_hasar, yn, d.dalga_itme, d.dalga_sendeleme, "dalga")
	return false

# Havaya kaldiran tekme (kombo dali, Ucgen)
func _kaldir_coz(s) -> void:
	var d := denge
	var sp: Vector2 = s.p()
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or s.vurulanlar.has(o):
			continue
		if o.z > d.yakin_ust_z and not (o.rol == 0 and o.kaldirildi()):
			continue
		if not _konide(sp, s.yon, o.p(), d.kaldir_menzili, d.tekme_acisi):
			continue
		s.vurulanlar.append(o)
		if o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		if _blokla(o, s, "kaldir", yn):
			continue
		s.isabet_oldu = true
		kayit["kaldir"] += 1
		olay("kaldir_isabet", o, {"takim": s.takim, "rol": 0, "hedef_rol": o.rol, "hedef_takim": o.takim,
				"yon": yn, "guc": d.kaldir_hasar})
		duraksat(d.duraksama_tekme)
		sars(d.sarsinti_tekme)
		o.it(yn, d.kaldir_itme, d.itme_suresi)
		if o.rol == 0:
			o.kaldir(d.kaldirma_suresi)
		else:
			o.sersemlet(d.kaldirma_suresi)
		_hasar(o, d.kaldir_hasar, "kaldir", yn)

# ======================================================================
# Yakin dovus cozumu
# ======================================================================



func _kilic_coz(s, adim_no: int) -> void:
	var d := denge
	var i := clampi(adim_no - 1, 0, d.kombo_hasar.size() - 1)
	var hasar: float = d.kombo_hasar[i]
	var hucumda: bool = s.durum == "hucum"
	if hucumda:
		hasar = d.hucum_hasar
	var sp: Vector2 = s.p()
	# alev toplari: sektir
	for m in mermiler:
		if m.bitti or m.takim == s.takim or s.vurulanlar.has(m):
			continue
		if _konide(sp, s.yon, m.p(), d.kombo_menzili + m.yaricap, d.kombo_acisi):
			s.vurulanlar.append(m)
			m.takim = s.takim
			m.atan = s.sira
			m.hiz = s.yon * minf(m.hiz.length() * d.sektirme_hiz_carpani, d.top_hiz_ust)
			m.sekti = true
			m.yol = 0.0
			m.carpismaz = d.sekme_carpismaz
			kayit["sektirme"] += 1
			olay_yer("top_sektirildi", m.u, m.v, m.z, {"takim": s.takim, "rol": 0, "yon": s.yon, "kimlik": m.kimlik})
			top_sektirildi.emit(s.takim)
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or s.vurulanlar.has(o):
			continue
		if o.z > d.yakin_ust_z and not (o.rol == 0 and o.kaldirildi()):
			continue
		if not _konide(sp, s.yon, o.p(), d.kombo_menzili, d.kombo_acisi):
			continue
		s.vurulanlar.append(o)
		if o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		if _blokla(o, s, "kilic", yn):
			continue
		s.isabet_oldu = true
		if hucumda:
			kayit["hucum"] += 1
			olay("hucum_isabet", o, {"takim": s.takim, "rol": 0, "hedef_rol": o.rol, "hedef_takim": o.takim,
					"yon": yn, "guc": hasar})
			duraksat(d.duraksama_bitirici)
			sars(d.sarsinti_bitirici)
			_vur(o, hasar, yn, d.hucum_itme, maxf(d.hucum_sendeleme, d.ruh_yakin_sendeleme), "hucum")
			continue
		olay("kombo_isabet", o, {"takim": s.takim, "rol": 0, "adim": adim_no, "hedef_rol": o.rol,
				"hedef_takim": o.takim, "yon": yn, "guc": hasar})
		kombo_isabet.emit(s.takim, adim_no)
		var bitirici := i == d.kombo_hasar.size() - 1
		duraksat(d.duraksama_bitirici if bitirici else d.duraksama_hafif)
		sars(d.sarsinti_bitirici if bitirici else d.sarsinti_hafif)
		var sn: float = d.kombo_sendeleme[i]
		if o.rol == 1:
			sn = maxf(sn, d.ruh_yakin_sendeleme)
		_vur(o, hasar, yn, d.kombo_itme[i], sn, "bitirici" if bitirici else "kombo")

# Agir vurus (Kare basili): normal blogu kirar (yari hasar + sendeleme), mukemmel parry durdurur
func _agir_coz(s) -> void:
	var d := denge
	var sp: Vector2 = s.p()
	var hasar: float = d.agir_hasar * s.agir_guc
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or s.vurulanlar.has(o):
			continue
		if o.z > d.yakin_ust_z and not (o.rol == 0 and o.kaldirildi()):
			continue
		if not _konide(sp, s.yon, o.p(), d.agir_menzili, d.agir_acisi):
			continue
		s.vurulanlar.append(o)
		if o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		var kirildi := false
		if o.rol == 0 and o.blokta(d):
			if o.blok_t <= d.parry_penceresi:
				_blokla(o, s, "agir", yn)
				continue
			kirildi = true
			kayit["blok_kirildi"] += 1
			olay("blok_kirildi", o, {"yon": yn})
		s.isabet_oldu = true
		kayit["agir_isabet"] += 1
		var verilen: float = hasar * (d.agir_blok_carpani if kirildi else 1.0)
		olay("agir_isabet", o, {"takim": s.takim, "rol": 0, "hedef_rol": o.rol, "hedef_takim": o.takim,
				"yon": yn, "guc": verilen, "kirildi": kirildi})
		duraksat(d.duraksama_agir)
		sars(d.sarsinti_agir)
		_vur(o, verilen, yn, d.agir_itme, d.agir_sendeleme, "agir")

func _tekme_coz(s) -> void:
	var d := denge
	var sp: Vector2 = s.p()
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or s.vurulanlar.has(o):
			continue
		if o.z > d.yakin_ust_z:
			continue
		if not _konide(sp, s.yon, o.p(), d.tekme_menzili, d.tekme_acisi):
			continue
		s.vurulanlar.append(o)
		if o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		if _blokla(o, s, "tekme", yn):
			continue
		s.isabet_oldu = true
		olay("tekme_isabet", o, {"takim": s.takim, "rol": 0, "hedef_rol": o.rol, "hedef_takim": o.takim,
				"yon": yn, "guc": d.tekme_hasar})
		duraksat(d.duraksama_tekme)
		sars(d.sarsinti_tekme)
		_vur(o, d.tekme_hasar, yn, d.tekme_itme, d.tekme_sendeleme, "tekme", true)

# Dalis vurusu yere indi: alan hasari
func dalis_indi(s) -> void:
	var d := denge
	var sp: Vector2 = s.p()
	olay("dalis_inis", s, {"yaricap": d.dalis_yaricap})
	sars(d.sarsinti_dalis)
	var isabet := false
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or o.dokunulmaz > 0.0:
			continue
		if (o.z > d.yakin_ust_z and not (o.rol == 0 and o.kaldirildi())) or o.p().distance_to(sp) > d.dalis_yaricap:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		if _blokla(o, s, "dalis", yn):
			continue
		isabet = true
		duraksat(d.duraksama_bitirici)
		_vur(o, d.dalis_hasar, yn, d.dalis_itme, d.dalis_sendeleme, "dalis")
	dalis_vurusu.emit(s.takim, isabet)

# ======================================================================
# Kalkan
# ======================================================================






# ======================================================================
# Alev toplari
# ======================================================================

func top_at(ruh, yn: Vector2):
	return mermi_ekle(ruh.takim, ruh.p() + yn * denge.top_cikis, yn * denge.top_hizi, ruh.sira)

# Test de kullanir: verilen yerde ve hizda top yaratir
func mermi_ekle(takim: int, q: Vector2, hiz_v: Vector2, atan := -1):
	var m := MermiT.new()
	_mermi_no += 1
	m.kimlik = _mermi_no
	m.takim = takim
	m.u = q.x
	m.v = q.y
	m.z = denge.top_yuksekligi
	m.hiz = hiz_v
	m.yaricap = denge.top_yaricapi
	m.atan = atan
	mermiler.append(m)
	kayit["top"] += 1
	olay_yer("top_atildi", m.u, m.v, m.z, {"takim": takim, "rol": 1, "yon": hiz_v.normalized(), "kimlik": m.kimlik})
	top_atildi.emit(takim)
	return m

func _mermi_adimi(dt: float) -> void:
	var d := denge
	var n := mermiler.size()
	# 1) farkli takimlarin toplari: havada carpisma (supurmeli test)
	for i in n:
		var a = mermiler[i]
		if a.bitti:
			continue
		for j in range(i + 1, n):
			var b = mermiler[j]
			if b.bitti or a.takim == b.takim or a.carpismaz > 0.0 or b.carpismaz > 0.0:
				continue
			var rp: Vector2 = a.p() - b.p()
			var rv: Vector2 = a.hiz - b.hiz
			var t := 0.0
			if rv.length_squared() > 0.0001:
				t = clampf(-rp.dot(rv) / rv.length_squared(), 0.0, dt)
			if (rp + rv * t).length() <= a.yaricap + b.yaricap:
				var yer: Vector2 = (a.p() + a.hiz * t + b.p() + b.hiz * t) * 0.5
				a.bitti = true
				b.bitti = true
				_patlat(yer, (a.z + b.z) * 0.5)
				break
	# 2) hareket ve carpisma (alt adimlarla)
	for m in mermiler:
		if m.bitti:
			continue
		m.yas += dt
		m.carpismaz = maxf(0.0, m.carpismaz - dt)
		var yol: float = m.hiz.length() * dt
		var adimlar := maxi(1, int(ceil(yol / d.top_alt_adim)))
		var adt := dt / adimlar
		for _k in adimlar:
			m.u += m.hiz.x * adt
			m.v += m.hiz.y * adt
			m.yol += m.hiz.length() * adt
			if _mermi_carp(m):
				m.bitti = true
				break
			if m.yol >= d.top_menzili:
				m.bitti = true
				olay_yer("top_sondu", m.u, m.v, m.z, {"takim": m.takim, "kimlik": m.kimlik})
				break
	mermiler = mermiler.filter(func(m): return not m.bitti)

# Donus: top bitti mi
func _mermi_carp(m) -> bool:
	var d := denge
	var mp: Vector2 = m.p()
	if arena.duvarda(mp, m.yaricap):
		olay_yer("top_kolon", m.u, m.v, m.z, {"takim": m.takim, "duvar": true, "kimlik": m.kimlik,
				"yon": m.hiz.normalized()})
		return true
	for kl in arena.kolonlar:
		if mp.distance_to(Vector2(kl.x, kl.y)) < kl.z + m.yaricap:
			olay_yer("top_kolon", m.u, m.v, m.z, {"takim": m.takim, "duvar": false, "kimlik": m.kimlik,
					"yon": m.hiz.normalized()})
			return true
	for o in oyuncular:
		if o.takim == m.takim or not o.ayakta or o.dokunulmaz > 0.0:
			continue
		if o.z > d.top_alt_gecis_z:
			continue
		if mp.distance_to(o.p()) <= o.yaricap + m.yaricap:
			var yn: Vector2 = m.hiz.normalized()
			if o.rol == 0 and o.blokta(d):
				# blok: top geri seker (sahiplik gecer); mukemmel parry'de hizlanir ve atana doner
				var muk: bool = o.blok_t <= d.parry_penceresi
				var geri: Vector2 = -yn
				if muk and m.atan >= 0 and m.atan < oyuncular.size() and oyuncular[m.atan].ayakta \
						and oyuncular[m.atan].takim != o.takim:
					var hf: Vector2 = oyuncular[m.atan].p() - o.p()
					if hf.length() > 0.5:
						geri = hf.normalized()
				_blokla(o, null, "top", yn)
				m.takim = o.takim
				m.atan = o.sira
				m.hiz = geri * minf(m.hiz.length() * (d.parry_top_hiz_carpani if muk else d.blok_top_hiz_carpani), d.top_hiz_ust)
				m.sekti = true
				m.yol = 0.0
				m.carpismaz = d.sekme_carpismaz
				if muk:
					m.hasar_carpani = minf(m.hasar_carpani * d.parry_top_hasar_carpani, d.top_hasar_carpani_ust)
				var cikis: Vector2 = o.p() + geri * (o.yaricap + m.yaricap + 0.05)
				m.u = cikis.x
				m.v = cikis.y
				kayit["sektirme"] += 1
				olay_yer("top_sektirildi", m.u, m.v, m.z, {"takim": o.takim, "rol": 0, "yon": geri, "kimlik": m.kimlik,
						"blok": true})
				top_sektirildi.emit(o.takim)
				return false
			var miktar: float = d.top_hasari * m.hasar_carpani
			olay_yer("top_isabet", m.u, m.v, m.z, {"takim": m.takim, "rol": 1, "hedef_rol": o.rol,
					"hedef_takim": o.takim, "yon": yn, "guc": miktar, "kimlik": m.kimlik})
			top_isabet.emit(m.takim, o.rol)
			duraksat(d.duraksama_top)
			sars(d.sarsinti_top)
			_vur(o, miktar, yn, d.top_itme, d.top_sendeleme, "top_sekmis" if m.sekti else "top")
			return true
	return false

# Iki takimin topu carpisti: buyuk patlama, HERKESI etkiler
func _patlat(yer: Vector2, z: float) -> void:
	var d := denge
	kayit["patlama"] += 1
	olay_yer("toplar_carpisti", yer.x, yer.y, z, {"yaricap": d.patlama_yaricap, "guc": d.patlama_hasar_merkez})
	toplar_carpisti.emit()
	duraksat(d.duraksama_patlama)
	sars(d.sarsinti_patlama)
	for o in oyuncular:
		if not o.ayakta or o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - yer
		var mes := f.length()
		if mes > d.patlama_yaricap:
			continue
		var miktar := lerpf(d.patlama_hasar_merkez, d.patlama_hasar_kenar, mes / d.patlama_yaricap)
		var yn: Vector2 = f.normalized() if mes > 0.05 else -o.yon
		olay("patlama_isabet", o, {"yon": yn, "miktar": miktar, "guc": miktar})
		_vur(o, miktar, yn, d.patlama_itme, d.patlama_sendeleme, "patlama")

# ======================================================================
# Raunt bitisi
# ======================================================================

func _bitis_kontrol() -> void:
	var dustu := [false, false]
	for t in 2:
		dustu[t] = not sovalyeler[t].ayakta and not ruhlar[t].ayakta
	if dustu[0] and dustu[1]:
		_raunt_bitir(2, "berabere")
	elif dustu[0]:
		_raunt_bitir(1, "ani_olum" if ani_olum else "nakavt")
	elif dustu[1]:
		_raunt_bitir(0, "ani_olum" if ani_olum else "nakavt")
	elif not ani_olum and raunt_t >= denge.raunt_suresi:
		var y0 := can_yuzdesi(0)
		var y1 := can_yuzdesi(1)
		if absf(y0 - y1) < denge.can_esitlik_payi:
			_ani_olum_baslat()
		else:
			_raunt_bitir(0 if y0 > y1 else 1, "sure")

func _ani_olum_baslat() -> void:
	ani_olum = true
	raunt_kalan = 0.0
	for o in oyuncular:
		if o.ayakta:
			o.can = denge.ani_olum_cani
	olay_yer("ani_olum", 0.0, 0.0, 0.0, {})
	ani_olum_basladi.emit()

func _raunt_bitir(kazanan: int, neden: String) -> void:
	kayit["sure"] = raunt_t
	kayit["kazanan"] = kazanan
	kayit["bitis"] = neden
	kayit["no"] = raunt_no
	kayit["ani_olum"] = ani_olum
	raunt_kayitlari.append(kayit)
	mermiler.clear()
	dalgalar.clear()
	healler.clear()
	ultiler.clear()
	ulti_toplar.clear()
	for t2 in 2:
		_ulti_coz(t2)
	olay_yer("raunt_bitti", 0.0, 0.0, 0.0, {"kazanan": kazanan, "no": raunt_no, "neden": neden})
	raunt_bitti.emit(raunt_no, kazanan)
	if kazanan < 2:
		raunt_skor[kazanan] += 1
		for o in oyuncular:
			if o.takim == kazanan and o.ayakta:
				o.sendeleme = 0.0
				o.z = 0.0
				if o.rol == 0:
					o._eylemi_kes()
				o.durum = "zafer"
				o.durum_t = 0.0
				o.durum_sure = 0.0
	faz_t = 0.0
	if kazanan < 2 and raunt_skor[kazanan] >= denge.kazanma_raunt:
		mac_kazanan = kazanan
		if neden == "sure":
			_bitir()
		else:
			faz = "son_vurus"
			_son_vurus_kalan = denge.son_vurus_suresi
	else:
		faz = "raunt_arasi"
		_sifirlandi = false
		_sonraki_no = raunt_no + (0 if kazanan == 2 else 1)

func _bitir() -> void:
	faz = "sonuc"
	faz_t = 0.0
	_sonuc_t = 0.0
	var puanlar := [denge.puan_kaybeden, denge.puan_kaybeden]
	puanlar[mac_kazanan] = denge.puan_kazanan
	sonuc = {"kazanan": mac_kazanan, "rauntlar": raunt_skor.duplicate(), "puanlar": puanlar,
			"metin": ("MAVI" if mac_kazanan == 0 else "KIRMIZI") + " TAKIM KAZANDI"}
	olay_yer("mac_bitti", 0.0, 0.0, 0.0, {"kazanan": mac_kazanan, "takim": mac_kazanan})
	takim_kazandi.emit(mac_kazanan)
	tur_bitti.emit(sonuc)

# ======================================================================
# Kamera (tek ekran; ayaktaki herkesi kadrajlar, tam piksel)
# ======================================================================

func izdusum(u: float, v: float, z: float) -> Vector2:
	return Vector2((u + v) * IX, (u - v) * IY - z * IZ)

# Kamerasiz dunya pikseli
func dunya_px(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek

# Kamera + sarsinti dahil ekran pikseli
func ekran(u: float, v: float, z: float) -> Vector2:
	return izdusum(u, v, z) * olcek - kam + sarsinti

# Arenanin izdusumdeki kutusu (m): zemin + kamera_ust_z yukseklik
func _arena_kutusu() -> Rect2:
	var g := (arena.yari.x + arena.yari.y)
	return Rect2(-g * IX, -g * IY - denge.kamera_ust_z * IZ, g * IX * 2.0, g * IY * 2.0 + denge.kamera_ust_z * IZ)

func taban_olcek() -> float:
	var k := _arena_kutusu()
	var a := denge.kamera_alan
	return floorf(minf(denge.kamera_olcek, minf(a.size.x / k.size.x, a.size.y / k.size.y)))

func _istenen() -> Array:
	var taban := taban_olcek()
	var ak := _arena_kutusu()
	var yak := denge.kamera_yakinlasma
	if yak <= 0.0 or faz == "geri_sayim":
		return [taban, ak.get_center()]
	var ilk := true
	var kutu := Rect2()
	for o in oyuncular:
		if not o.ayakta:
			continue
		for zz in [0.0, denge.kamera_ust_z]:
			var q := izdusum(o.u, o.v, zz)
			if ilk:
				kutu = Rect2(q, Vector2.ZERO)
				ilk = false
			else:
				kutu = kutu.expand(q)
	if ilk:
		return [taban, ak.get_center()]
	kutu = kutu.grow(denge.kamera_kenar_payi)
	var a := denge.kamera_alan
	var ol := clampf(minf(a.size.x / kutu.size.x, a.size.y / kutu.size.y), taban, taban * (1.0 + yak))
	# Gorus arena kutusunun disina tasmasin
	var yari_g := a.size / ol * 0.5
	var m := kutu.get_center()
	var akm := ak.get_center()
	var bos := ak.size * 0.5 - yari_g
	m.x = akm.x if bos.x <= 0.0 else clampf(m.x, akm.x - bos.x, akm.x + bos.x)
	m.y = akm.y if bos.y <= 0.0 else clampf(m.y, akm.y - bos.y, akm.y + bos.y)
	return [ol, m]

func kamera_otur() -> void:
	var ist := _istenen()
	olcek = ist[0]
	_olcek_f = ist[0]
	_kam_merkez = ist[1]
	_kamera(0.0)

func _kamera(dt: float) -> void:
	_sars = maxf(0.0, _sars - dt * denge.sarsinti_sonum)
	var ist := _istenen()
	var ol: float = ist[0]
	var m: Vector2 = ist[1]
	var oh: float = denge.kamera_olcek_hizi
	var mh: float = denge.kamera_yumusatma
	var st := sinema_takim() if faz == "raunt" else -1
	if st >= 0:
		# bond ulti sinematigi: cifte yakinlas (yalniz bu kisa an; ulti disinda kamera sabit)
		var a2 = sovalyeler[st] if sovalyeler[st].ayakta else ruhlar[st]
		var b2 = ruhlar[st] if ruhlar[st].ayakta else a2
		var orta: Vector2 = (a2.p() + b2.p()) * 0.5
		ol = denge.ulti_kamera_olcek
		m = izdusum(orta.x, orta.y, 0.9)
		oh = denge.ulti_kamera_hizi
		mh = denge.ulti_kamera_hizi
	elif _olcek_f > ol + 0.5:
		oh = denge.ulti_kamera_donus_hizi       # savurmada hizla geri acil
		mh = denge.ulti_kamera_donus_hizi
	_olcek_f = lerpf(_olcek_f, ol, 1.0 - exp(-dt * oh))
	if absf(_olcek_f - ol) < 0.4:
		_olcek_f = ol
	olcek = floorf(_olcek_f + 0.001)           # olcek her karede TAM SAYI (harf izgarasi)
	_kam_merkez = _kam_merkez.lerp(m, 1.0 - exp(-dt * mh))
	if st < 0 and _kam_merkez.distance_to(m) < 0.01:
		_kam_merkez = m
	kamera_sinemada = st >= 0 or _olcek_f != ol or _kam_merkez != m
	kam = (_kam_merkez * olcek - denge.kamera_alan.get_center()).round()
	sarsinti = (Vector2(sin(gercek_t * 97.0), cos(gercek_t * 113.0)) * _sars).round()

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/duello.tscn -- --ekran yol.png [--sahne AD] [--sure N] [--tohum N]
#   --sahne: baslangic | dovus (botlar --sure kadar oynar) | kombo | bitirici | tekme | duvar | dash | zipla |
#            dalis | top | sektirme | heal | heal_es | patlama | isinlanma | nakavt | ulti_hazir | ulti_birikim | ulti_dalga |
#            raunt_arasi | ani_olum | sonuc | blok | parry | hucum | kombo_dal | kombo_dal_dalis | dalga
#   Sahne kurulur, olay gerceklesene (ya da --sure dolana) kadar gercek zamanda oynar, sonra kare dondurulur.
#   Diger bayraklar: --bot (dort oyuncu bot), --botlar 1,2,3 (yalniz bu siralar bot), --zorluk 0..1, --tohum N
# ======================================================================

class EkranGirdisi extends Girdi:
	var cubuk := Vector2.ZERO
	var tut := {}
	var bas := {}
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return cubuk
	func basili(ad: String) -> bool:
		return tut.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var b: bool = bas.get(ad, false)
		bas[ad] = false
		return b
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

static func _arg_f(argv: PackedStringArray, ad: String, varsayilan: float) -> float:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return float(argv[i + 1])
	return varsayilan

static func _arg_s(argv: PackedStringArray, ad: String) -> String:
	var i := argv.find(ad)
	if i >= 0 and i + 1 < argv.size():
		return argv[i + 1]
	return ""

# Dunya yonu -> cubuk (ekran) yonu
static func cubuk_yonu(h: Vector2) -> Vector2:
	if h.length() < 0.001:
		return Vector2.ZERO
	return Vector2((h.x + h.y) * IX, (h.x - h.y) * IY).normalized()

func _olay_oldu(tur: String) -> bool:
	for e in kare_olaylari:
		if e["tur"] == tur:
			return true
	return false

func _ekran_al() -> void:
	var argv := OS.get_cmdline_user_args()
	var cikti := _arg_s(argv, "--ekran")
	if cikti == "":
		return
	var sahne := _arg_s(argv, "--sahne")
	if sahne == "":
		sahne = "baslangic"
	var sure := _arg_f(argv, "--sure", 1.0)
	bot = null
	for i in 4:
		girdiler[i] = EkranGirdisi.new(i)
	tur_sifirla()
	_yakala = Callable()
	_sahne_kur(sahne)
	kamera_otur()
	var baslangic := Time.get_ticks_usec()
	if _yakala.is_valid():
		sure = maxf(sure, 5.0)
	while (Time.get_ticks_usec() - baslangic) / 1000000.0 < sure:
		await get_tree().process_frame
		if _yakala.is_valid() and _yakala.call():
			break
	ekran_dondur = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("sahne %s  faz %s  raunt %d  skor %s  olcek %.1f  top %d  heal %d" % [
			sahne, faz, raunt_no, str(raunt_skor), olcek, mermiler.size(), healler.size()])
	get_viewport().get_texture().get_image().save_png(cikti)
	get_tree().quit()

func _eg(i: int) -> EkranGirdisi:
	return girdiler[i]

func _sahne_kur(sahne: String) -> void:
	if sahne == "baslangic":
		return
	rauntu_baslat()
	denge = denge.duplicate()
	match sahne:
		"dovus":
			BotT.new(tohum, 0.7).bagla(self, [0, 1, 2, 3])
		"kombo", "bitirici":
			yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.6, 0.0), Vector2(-1.0, 0.0))
			_eg(0).bas["b"] = true
			var istenen := 3 if sahne == "bitirici" else 1
			_yakala = func():
				if sovalyeler[0].evre == "toparlanma":
					_eg(0).bas["b"] = true
				for e in kare_olaylari:
					if e["tur"] == "kombo_isabet" and e["adim"] == istenen:
						return true
				return false
		"tekme", "duvar":
			var x := 8.5 if sahne == "duvar" else 0.0
			yerlestir(0, Vector2(x - 1.6, 0.0), Vector2(x, 0.0))
			yerlestir(2, Vector2(x, 0.0), Vector2(-1.0, 0.0))
			_eg(0).bas["ucgen"] = true
			var olay_adi := "duvara_carpti" if sahne == "duvar" else "tekme_isabet"
			_yakala = func(): return _olay_oldu(olay_adi)
		"dash":
			yerlestir(0, Vector2(-3.0, 0.0), Vector2(1.0, 0.0))
			_eg(0).bas["daire"] = true
			_yakala = func(): return sovalyeler[0].durum == "dash" and sovalyeler[0].durum_t > 0.07
		"zipla":
			yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(3, Vector2(6.0, 0.0), Vector2(0.0, 0.0))
			_eg(0).bas["a"] = true
			_eg(3).cubuk = cubuk_yonu(Vector2(-1.0, 0.0))
			_eg(3).bas["b"] = true
			_yakala = func(): return sovalyeler[0].z > denge.ziplama_tepe * 0.95
		"dalis":
			yerlestir(0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.5, 0.0), Vector2(-1.0, 0.0))
			_eg(0).bas["a"] = true
			_yakala = func():
				if sovalyeler[0].durum == "zipla" and sovalyeler[0].durum_t > 0.25:
					_eg(0).bas["b"] = true
				return _olay_oldu("dalis_inis")
		"top":
			yerlestir(1, Vector2(-5.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(2.0, 0.0), Vector2(-1.0, 0.0))
			_eg(1).tut["b"] = true
			_yakala = func(): return _olay_oldu("top_isabet")
		"sektirme":
			yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(3, Vector2(7.0, 0.0), Vector2(0.0, 0.0))
			_eg(3).cubuk = cubuk_yonu(Vector2(-1.0, 0.0))
			_eg(3).bas["b"] = true
			_yakala = func():
				_eg(3).cubuk = Vector2.ZERO
				for m in mermiler:
					if m.takim == 1 and m.u < 2.6:
						_eg(0).bas["b"] = true
				return _olay_oldu("top_sektirildi")
		"heal", "heal_es":
			yerlestir(0, Vector2(-2.0, 1.5), Vector2(1.0, 0.0))
			yerlestir(1, Vector2(-5.0, 0.0), Vector2(1.0, 0.0))
			sovalyeler[0].can = 60.0
			ruhlar[0].can = 40.0
			_eg(1).bas["ucgen" if sahne == "heal_es" else "daire"] = true
			_yakala = func(): return not healler.is_empty() and healler[0]["t"] > 0.9
		"ulti_hazir", "ulti_birikim", "ulti_dalga", "ulti_verme", "ulti_alma", "ulti_aura", "ulti_savurma":
			yerlestir(0, Vector2(-3.0, -1.0), Vector2(1.0, 0.0))
			yerlestir(1, Vector2(-6.0, 0.5), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(3.5, 0.5), Vector2(-1.0, 0.0))
			yerlestir(3, Vector2(6.0, -2.0), Vector2(-1.0, 0.0))
			ulti_ekle(0, 100.0)
			if sahne == "ulti_hazir":
				_yakala = func(): return raunt_t > 0.5
			else:
				_eg(1).bas["l2"] = true
				if sahne in ["ulti_verme", "ulti_alma", "ulti_aura", "ulti_savurma"]:
					var asama: String = {"ulti_verme": "verme", "ulti_alma": "aura", "ulti_aura": "aura", "ulti_savurma": "toparlanma"}[sahne]
					var esik: float = {"ulti_verme": denge.ulti_verme * 0.6, "ulti_alma": denge.ulti_aura_giris * 0.45,
							"ulti_aura": denge.ulti_aura_suresi * 0.8, "ulti_savurma": denge.ulti_toparlanma * 0.2}[sahne]
					_yakala = func(): return not ultiler.is_empty() and ultiler[0]["asama"] == asama and ultiler[0]["asama_t"] >= esik
				elif sahne == "ulti_birikim":
					_yakala = func(): return not ultiler.is_empty() and ultiler[0]["asama"] == "birikim" and ultiler[0]["asama_t"] > denge.ulti_birikim * 0.85
				else:
					var gordu := [false]
					_yakala = func():
						if _olay_oldu("ulti_dalga"):
							gordu[0] = true
						return gordu[0] and (ulti_toplar.is_empty() or ulti_toplar[0]["yas"] > 0.16)
		"patlama":
			yerlestir(0, Vector2(0.5, 2.4))
			yerlestir(2, Vector2(-0.5, -2.4))
			yerlestir(1, Vector2(-6.0, 0.0), Vector2(0.0, 0.0))
			yerlestir(3, Vector2(6.0, 0.0), Vector2(0.0, 0.0))
			_eg(1).cubuk = cubuk_yonu(Vector2(1.0, 0.0))
			_eg(3).cubuk = cubuk_yonu(Vector2(-1.0, 0.0))
			_eg(1).bas["b"] = true
			_eg(3).bas["b"] = true
			_yakala = func():
				_eg(1).cubuk = Vector2.ZERO
				_eg(3).cubuk = Vector2.ZERO
				return _olay_oldu("toplar_carpisti")
		"isinlanma":
			yerlestir(1, Vector2(-4.0, 0.0), Vector2(1.0, 0.0))
			_eg(1).bas["a"] = true
			_yakala = func(): return _olay_oldu("isinlan_gel")
		"blok", "parry":
			# kirmizi sovalye vurur, mavi bloklar (parry: mukemmel pencerede)
			yerlestir(0, Vector2(-0.8, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.8, 0.0), Vector2(-1.0, 0.0))
			if sahne == "parry":
				_eg(2).bas["b"] = true
			else:
				_eg(0).bas["r1"] = true
			var basildi := [false]
			_yakala = func():
				if not basildi[0]:
					if sahne == "parry" and sovalyeler[1].durum == "kombo1":
						_eg(0).bas["r1"] = true
						basildi[0] = true
					elif sahne == "blok" and sovalyeler[0].durum == "blok" and sovalyeler[0].blok_t > 0.1:
						_eg(2).bas["b"] = true
						basildi[0] = true
				return sovalyeler[0].son_parry_t > 0.03 and sovalyeler[0].son_parry_t < 0.5
		"hucum":
			yerlestir(0, Vector2(-7.5, 0.5), Vector2(1.0, 0.5))
			yerlestir(3, Vector2(2.0, 0.5), Vector2(-1.0, 0.5))
			_eg(0).cubuk = cubuk_yonu(Vector2(1.0, 0.0))
			_eg(0).bas["daire"] = true
			_yakala = func():
				_eg(0).cubuk = Vector2.ZERO
				if sovalyeler[0].dash_sonrasi > 0.0:
					_eg(0).bas["b"] = true
				return _olay_oldu("hucum_isabet")
		"kombo_dal", "kombo_dal_dalis":
			yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.6, 0.0), Vector2(-1.0, 0.0))
			_eg(0).bas["b"] = true
			var dal_tus := "ucgen" if sahne == "kombo_dal" else "a"
			var bekle := [-1.0]
			_yakala = func():
				var s0 = sovalyeler[0]
				if s0.durum == "kombo1" and s0.evre == "toparlanma":
					_eg(0).bas["b"] = true
				elif s0.kombo_adim == 2 and (s0.evre == "toparlanma" or s0.kombo_pencere > 0.0):
					_eg(0).bas[dal_tus] = true
				if sahne == "kombo_dal":
					if sovalyeler[1].kaldirildi() and sovalyeler[1].kaldirma_t > 0.2:
						return true
					return false
				return _olay_oldu("dalis_inis")
		"agir_yuk", "agir":
			yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(1.2, 0.0), Vector2(-1.0, 0.0))
			yerlestir(1, Vector2(-6.0, 0.5), Vector2(0.0, 0.0))
			yerlestir(3, Vector2(6.0, 3.0), Vector2(0.0, 0.0))
			_eg(0).tut["b"] = true
			if sahne == "agir_yuk":
				_yakala = func(): return sovalyeler[0].durum == "agir_yuk" and sovalyeler[0].agir_yuk > denge.agir_yuk_suresi * 0.7
			else:
				var ag := [-1.0]
				_yakala = func():
					if _olay_oldu("agir_isabet"):
						ag[0] = 0.0
					elif ag[0] >= 0.0:
						ag[0] += 1.0
					return ag[0] >= 3.0
		"dalga":
			yerlestir(0, Vector2(-3.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.8, 0.0), Vector2(-1.0, 0.0))
			yerlestir(3, Vector2(6.0, 4.0), Vector2(0.0, 0.0))
			_eg(0).bas["l1"] = true
			_yakala = func(): return _olay_oldu("dalga_isabet")
		"nakavt", "raunt_arasi", "sonuc", "ani_olum":
			yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(2, Vector2(0.6, 0.0), Vector2(-1.0, 0.0))
			if sahne == "ani_olum":
				raunt_t = denge.raunt_suresi
				_yakala = func(): return ani_olum and raunt_t > denge.raunt_suresi + 0.5
				return
			sovalyeler[1].can = 5.0
			ruhlar[1].dusur()
			if sahne == "sonuc":
				raunt_skor[0] = denge.kazanma_raunt - 1
			_eg(0).bas["b"] = true
			if sahne == "nakavt":
				_yakala = func(): return _olay_oldu("nakavt")
			elif sahne == "raunt_arasi":
				_yakala = func(): return faz == "raunt_arasi" and faz_t > denge.raunt_arasi_sifirlama + 0.3
			else:
				_yakala = func(): return faz == "sonuc" and faz_t > 0.3
		_:
			push_warning("bilinmeyen sahne: " + sahne)
