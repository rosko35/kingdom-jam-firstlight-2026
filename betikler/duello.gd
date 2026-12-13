class_name Duello
extends Node

# Duello: yerel 2v2 arena dovusu (4 oyuncu sahada, tek ekran). Yalniz OYUN MANTIGI: tur akisi, sim adimi,
# kamera, olaylar. Cizim / efekt / HUD baska betiklerde; bu dugumun durumunu ve `kare_olaylari`ni okurlar.
# Ses CALINMAZ: olaylar sinyalle duyurulur (Emirhan baglar).
#
# SUNUM ICIN NOTLAR (sozlesmeye ekler / sapmalar):
# - Olaylarda `takim` / `rol` = eylemi YAPAN (ya da topun / kalkanin sahibi takim); etkilenen taraf
#   `hedef_takim` / `hedef_rol` ile verilir. "hasar", "nakavt", "duvara_carpti", "patlama_isabet",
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
#   kalkanda `basan`.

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
signal top_deflect(takim: int)
signal toplar_carpisti()
signal isinlandi(takim: int)
signal kalkan_basildi(takim: int)
signal kalkan_kirildi(takim: int)
signal hasar_aldi(takim: int, rol: int, miktar: float)
signal nakavt(takim: int, rol: int)
signal ani_olum_basladi()
signal takim_kazandi(takim: int)
signal tur_bitti(sonuc: Dictionary)                # {kazanan, rauntlar, puanlar, metin}
signal duraklatildi_degisti(durum: bool)

const IX := 0.70710678
const IY := 0.35355339
const IZ := 0.8660254
const TUSLAR := ["a", "b", "daire", "ucgen"]       # Carpi, Kare, Daire, Ucgen (Girdi adlari)

const DengeT := preload("res://betikler/duello_denge.gd")
const ArenaT := preload("res://betikler/duello_arena.gd")
const SovalyeT := preload("res://betikler/duello_sovalye.gd")
const RuhT := preload("res://betikler/duello_ruh.gd")
const MermiT := preload("res://betikler/duello_mermi.gd")
const KalkanT := preload("res://betikler/duello_kalkan.gd")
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
var kalkanlar: Array = []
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

# Konumlar, can / stamina / mana / beklemeler sifirlanir; toplar ve kalkanlar silinir.
# RefCounted donguleri (sovalye.hedef, vurulanlar, kalkan.sahip) kirilir: sizinti olmasin
func _baglari_kopar() -> void:
	for o in oyuncular:
		if o.rol == 0:
			o.hedef = null
			o.vurulanlar.clear()
	for k in kalkanlar:
		k.sahip = null
		k.basan = null

func _exit_tree() -> void:
	_baglari_kopar()
	bot = null

func _raunt_kur() -> void:
	_baglari_kopar()
	oyuncular.clear()
	sovalyeler.clear()
	ruhlar.clear()
	mermiler.clear()
	kalkanlar.clear()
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
	kayit = {"top": 0, "patlama": 0, "deflect": 0, "sektirme": 0, "nakavt": []}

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
			if oyuncular[b[0]].ayakta:
				oyuncular[b[0]].tampon[b[1]] = 0.0
	if _duraksama > 0.0:
		_duraksama = maxf(0.0, _duraksama - dt)
		_kamera(dt)
		return
	match faz:
		"geri_sayim":
			_geri_sayim_adimi(dt)
		"raunt":
			zaman += dt
			faz_t += dt
			_raunt_adimi(dt)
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

func _raunt_adimi(dt: float) -> void:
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
		if o.rol == 0:
			o.guncelle(dt, g.yon(), self)
		else:
			o.guncelle(dt, g.yon(), g.basili("b"), self)
		o.hiz = (o.p() - onceki) / dt
	_kalkan_izle()
	# Yakin dovus: once etkin savuruslar toplanir, sonra hepsi islenir (ayni karede karsilikli vurus adil).
	var aktif: Array = []
	for k in 2:
		var s = sovalyeler[(k + bas / 2) % 2]
		if s.ayakta and s.evre == "etkin":
			aktif.append([s, s.durum, s.kombo_adim])
	for a in aktif:
		if a[1] == "tekme":
			_tekme_coz(a[0])
		else:
			_kilic_coz(a[0], a[2])
	_mermi_adimi(dt)
	_kalkan_adimi(dt)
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

func _koruyan(o):
	for k in kalkanlar:
		if not k.bitti and k.takim == o.takim and o.p().distance_to(k.p()) <= k.yaricap:
			return k
	return null

func can_yuzdesi(t: int) -> float:
	return (sovalyeler[t].can / sovalyeler[t].can_ust + ruhlar[t].can / ruhlar[t].can_ust) * 0.5

# ======================================================================
# Hasar
# ======================================================================

func _hasar(o, miktar: float, neden: String, yn: Vector2) -> void:
	if not o.ayakta or miktar <= 0.0:
		return
	o.can = maxf(0.0, o.can - miktar)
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
# Yakin dovus cozumu
# ======================================================================

func _kalkana_uzanir(sp: Vector2, yn: Vector2, k, menzil: float, aci: float) -> bool:
	var f: Vector2 = k.p() - sp
	var l := f.length()
	if l <= k.yaricap:
		return true
	return _konide(sp, yn, k.p(), menzil + k.yaricap, aci)

func _kalkan_icindekiler(k, liste: Array) -> void:
	for o in oyuncular:
		if o.takim == k.takim and o.p().distance_to(k.p()) <= k.yaricap and not liste.has(o):
			liste.append(o)

func _kilic_coz(s, adim_no: int) -> void:
	var d := denge
	var i := clampi(adim_no - 1, 0, d.kombo_hasar.size() - 1)
	var hasar: float = d.kombo_hasar[i]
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
	# kalkanlar: emer
	for k in kalkanlar:
		if k.bitti or k.takim == s.takim or s.vurulanlar.has(k):
			continue
		if _kalkana_uzanir(sp, s.yon, k, d.kombo_menzili, d.kombo_acisi):
			s.vurulanlar.append(k)
			_kalkan_icindekiler(k, s.vurulanlar)
			s.isabet_oldu = true
			_kalkan_em(k, hasar)
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or s.vurulanlar.has(o):
			continue
		if o.z > d.yakin_ust_z:
			continue
		if not _konide(sp, s.yon, o.p(), d.kombo_menzili, d.kombo_acisi):
			continue
		s.vurulanlar.append(o)
		if o.dokunulmaz > 0.0:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		s.isabet_oldu = true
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

func _tekme_coz(s) -> void:
	var d := denge
	var sp: Vector2 = s.p()
	for k in kalkanlar:
		if k.bitti or k.takim == s.takim or s.vurulanlar.has(k):
			continue
		if _kalkana_uzanir(sp, s.yon, k, d.tekme_menzili, d.tekme_acisi):
			s.vurulanlar.append(k)
			_kalkan_icindekiler(k, s.vurulanlar)      # tekme kalkani kirar, icindekine islemez
			s.isabet_oldu = true
			duraksat(d.duraksama_tekme)
			sars(d.sarsinti_tekme)
			_kalkan_kir(k)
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
	var korunan: Array = []
	var isabet := false
	for k in kalkanlar:
		if k.bitti or k.takim == s.takim:
			continue
		if k.p().distance_to(sp) <= d.dalis_yaricap + k.yaricap:
			_kalkan_icindekiler(k, korunan)
			isabet = true
			_kalkan_em(k, d.dalis_hasar)
	for o in oyuncular:
		if o.takim == s.takim or not o.ayakta or korunan.has(o) or o.dokunulmaz > 0.0:
			continue
		if o.z > d.yakin_ust_z or o.p().distance_to(sp) > d.dalis_yaricap:
			continue
		var f: Vector2 = o.p() - sp
		var yn: Vector2 = f.normalized() if f.length() > 0.05 else s.yon
		isabet = true
		duraksat(d.duraksama_bitirici)
		_vur(o, d.dalis_hasar, yn, d.dalis_itme, d.dalis_sendeleme, "dalis")
	dalis_vurusu.emit(s.takim, isabet)

# ======================================================================
# Kalkan
# ======================================================================

func kalkan_ekle(ruh, hedef) -> void:
	for k in kalkanlar:
		if not k.bitti and k.sahip == hedef:
			k.bitti = true
			olay_yer("kalkan_bitti", k.u, k.v, 0.0, {"takim": k.takim, "rol": hedef.rol})
	var yeni := KalkanT.new()
	yeni.takim = ruh.takim
	yeni.sahip = hedef
	yeni.basan = ruh
	yeni.u = hedef.u
	yeni.v = hedef.v
	yeni.yaricap = denge.kalkan_yaricapi
	yeni.sure = denge.kalkan_suresi
	yeni.kalan = denge.kalkan_suresi
	yeni.dayaniklilik = denge.kalkan_dayaniklilik
	kalkanlar.append(yeni)
	olay("kalkan_basildi", hedef, {"takim": ruh.takim, "rol": 1, "hedef_rol": hedef.rol, "hedef_takim": hedef.takim,
			"yaricap": yeni.yaricap})
	kalkan_basildi.emit(ruh.takim)

func _kalkan_em(k, miktar: float) -> void:
	k.dayaniklilik -= miktar
	k.son_vurus_t = 0.0
	olay_yer("kalkan_emdi", k.u, k.v, 0.0, {"takim": k.takim, "rol": k.sahip.rol, "miktar": miktar, "guc": miktar,
			"kalan": maxf(k.dayaniklilik, 0.0)})
	if k.dayaniklilik <= 0.0001:
		_kalkan_kir(k)

func _kalkan_kir(k) -> void:
	if k.bitti:
		return
	k.bitti = true
	k.dayaniklilik = 0.0
	olay_yer("kalkan_kirildi", k.u, k.v, 0.0, {"takim": k.takim, "rol": k.sahip.rol})
	kalkan_kirildi.emit(k.takim)

func _kalkan_izle() -> void:
	for k in kalkanlar:
		k.u = k.sahip.u
		k.v = k.sahip.v

func _kalkan_adimi(dt: float) -> void:
	var kalan_var := false
	for k in kalkanlar:
		if k.bitti:
			kalan_var = true
			continue
		k.u = k.sahip.u
		k.v = k.sahip.v
		k.son_vurus_t += dt
		k.kalan -= dt
		if k.kalan <= 0.0 or not k.sahip.ayakta:
			k.bitti = true
			kalan_var = true
			olay_yer("kalkan_bitti", k.u, k.v, 0.0, {"takim": k.takim, "rol": k.sahip.rol})
	if kalan_var:
		kalkanlar = kalkanlar.filter(func(k): return not k.bitti)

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
	for k in kalkanlar:
		if k.bitti or k.takim == m.takim:
			continue
		var f: Vector2 = mp - k.p()
		if f.length() <= k.yaricap + m.yaricap and m.hiz.dot(f) < 0.0:
			var nrm: Vector2 = f.normalized() if f.length() > 0.001 else -m.hiz.normalized()
			var hizi: float = minf(m.hiz.length() * d.deflect_hiz_carpani, d.top_hiz_ust)
			m.hiz = m.hiz.bounce(nrm).normalized() * hizi
			m.takim = k.takim
			m.atan = k.basan.sira
			m.sekti = true
			m.yol = 0.0
			m.carpismaz = d.sekme_carpismaz
			m.hasar_carpani = minf(m.hasar_carpani * d.deflect_hasar_carpani, d.top_hasar_carpani_ust)
			var yeni: Vector2 = k.p() + nrm * (k.yaricap + m.yaricap + 0.01)
			m.u = yeni.x
			m.v = yeni.y
			k.son_vurus_t = 0.0
			kayit["deflect"] += 1
			olay_yer("top_deflect", m.u, m.v, m.z, {"takim": k.takim, "rol": k.sahip.rol, "yon": m.hiz.normalized(),
					"kimlik": m.kimlik})
			top_deflect.emit(k.takim)
			return false
	for o in oyuncular:
		if o.takim == m.takim or not o.ayakta or o.dokunulmaz > 0.0:
			continue
		if o.z > d.top_alt_gecis_z:
			continue
		if mp.distance_to(o.p()) <= o.yaricap + m.yaricap:
			var yn: Vector2 = m.hiz.normalized()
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
	var korunan: Array = []
	for k in kalkanlar:
		if k.bitti:
			continue
		if k.p().distance_to(yer) <= d.patlama_yaricap + k.yaricap:
			_kalkan_icindekiler(k, korunan)
			_kalkan_em(k, d.patlama_kalkan_emme)
	for o in oyuncular:
		if not o.ayakta or korunan.has(o) or o.dokunulmaz > 0.0:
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
	kalkanlar.clear()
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
	_kam_merkez = ist[1]
	_kamera(0.0)

func _kamera(dt: float) -> void:
	_sars = maxf(0.0, _sars - dt * denge.sarsinti_sonum)
	var ist := _istenen()
	var ol: float = ist[0]
	var m: Vector2 = ist[1]
	olcek = lerpf(olcek, ol, 1.0 - exp(-dt * denge.kamera_olcek_hizi))
	_kam_merkez = _kam_merkez.lerp(m, 1.0 - exp(-dt * denge.kamera_yumusatma))
	kam = (_kam_merkez * olcek - denge.kamera_alan.get_center()).round()
	sarsinti = (Vector2(sin(gercek_t * 97.0), cos(gercek_t * 113.0)) * _sars).round()

# ======================================================================
# Hata ayiklama: ekran goruntusu araci (oyunda kullanilmaz)
#   Godot --path . res://sahneler/duello.tscn -- --ekran yol.png [--sahne AD] [--sure N] [--tohum N]
#   --sahne: baslangic | dovus (botlar --sure kadar oynar) | kombo | bitirici | tekme | duvar | dash | zipla |
#            dalis | top | sektirme | kalkan | kalkan_sovalye | deflect | patlama | isinlanma | nakavt |
#            raunt_arasi | ani_olum | sonuc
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
	print("sahne %s  faz %s  raunt %d  skor %s  olcek %.1f  top %d  kalkan %d" % [
			sahne, faz, raunt_no, str(raunt_skor), olcek, mermiler.size(), kalkanlar.size()])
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
		"kalkan", "kalkan_sovalye", "deflect":
			yerlestir(0, Vector2(-2.0, 1.5) if sahne == "kalkan_sovalye" else Vector2(-4.0, 5.5), Vector2(1.0, 0.0))
			yerlestir(1, Vector2(-5.0, 0.0), Vector2(1.0, 0.0))
			yerlestir(3, Vector2(6.0, 0.0), Vector2(0.0, 0.0))
			if sahne == "kalkan_sovalye":
				_eg(1).cubuk = cubuk_yonu(Vector2(-2.0, 1.5) - Vector2(-5.0, 0.0))
			_eg(1).bas["daire"] = true
			if sahne == "deflect":
				_eg(3).cubuk = cubuk_yonu(Vector2(-1.0, 0.0))
				_eg(3).bas["b"] = true
				_yakala = func():
					_eg(3).cubuk = Vector2.ZERO
					return _olay_oldu("top_deflect")
			else:
				_yakala = func():
					_eg(1).cubuk = Vector2.ZERO
					return not kalkanlar.is_empty() and kalkanlar[0].kalan < denge.kalkan_suresi - 0.3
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
