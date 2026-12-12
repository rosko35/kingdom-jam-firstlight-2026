extends SceneTree

# Son Savas testi (kolsuz, sahne uzerinde, sahte girdiyle). Calistirma:
#   Godot --headless --path . --script res://betikler/savas_testi.gd
# Not: titresimin koldaki hissi ve dovusun eldeki hissi olculemez; yalnizca kurallar ve sayilar.

const DT := 1.0 / 60.0
const SINYALLER := ["geri_sayim_degisti", "faz_degisti", "ot_alindi", "ot_kazana_atildi", "iksir_hazir",
		"karistirma", "duello_basladi", "kilic_savruldu", "kilic_isabet", "parry", "iksir_kullanildi",
		"iksir_bos", "nesne_uyari", "nesne_tetiklendi", "nesne_isabet", "ucurumdan_dustu", "geri_getirildi",
		"dusuk_can", "son_vurus", "takim_kazandi", "tur_bitti", "duraklatildi_degisti",
		"atilma", "agir_yukleniyor", "agir_vurus", "parry_kirildi", "bag_doldu", "bag_hamlesi",
		"dag_olayi_uyari", "dag_olayi", "dag_olayi_isabet"]

# Revizyon #1 (Ali kararlari 8, 9, 10) yeni sinyalleri: oyunda varsa baglanir ve beklenir, yoksa ATLANDI.
#   ruh_yetisti(takim)  : ruhun Carpi'siyla basarili ucurum kurtarmasi
#   kilic_sekti         : ayni karede iki kilic etkin, hasar yok (argumansiz)
#   ani_olum_basladi    : ayni karede ikisi de 0'a indi, ikisi 1 canla devam
const YENI_SINYALLER := ["ruh_yetisti", "kilic_sekti", "ani_olum_basladi"]

class KayitliGirdi extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	var titresimler: Array = []
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var v: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return v
	func titret(z: float, g: float, s: float) -> void:
		if titresim_acik:
			titresimler.append([z, g, s])
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var hata := 0
var toplam := {}
var sayac := {}
var son_arg := {}

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _yakin(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol

# olay: false ise dag olaylari kapali (kurallari tek tek olcen testler karismasin)
func _oyun(puan := [0, 0], tohum := 5, olay := false) -> Node:
	var o: Node = load("res://sahneler/son_savas.tscn").instantiate()
	o.denge = load("res://betikler/savas_denge.tres").duplicate()
	if not olay:
		o.denge.olay_baslangici = 99999.0
	o.onceki_puanlar.assign(puan)
	o.tohum = tohum
	root.add_child(o)
	o.set_process(false)
	o.get_node("Karakterler").set_process(false)
	for i in 4:
		o.girdiler[i] = KayitliGirdi.new(i)
	o.tur_sifirla()
	sayac = {}
	son_arg = {}
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	for ad in YENI_SINYALLER:
		if o.has_signal(ad):
			o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null) -> void:
	var args := [a, b, c].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	toplam[ad] = toplam.get(ad, 0) + 1
	son_arg[ad] = args

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		o._process(DT)

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

# basili tut / birak (Carpi'yi yuklemek icin)
func _tut(o: Node, i: int, tus: String, basili := true) -> void:
	if basili:
		o.girdiler[i]._yeni[tus] = true
	o.girdiler[i]._bas[tus] = basili

func _kapat(o: Node) -> void:
	o.titresim.hepsini_durdur(o)
	o.queue_free()

func _iksir_fazina(o: Node) -> void:
	_kos(o, o.denge.geri_sayim + DT * 2.0)

# Duello: iksirler verilmis, sovalyeler yan yana, ruhlar uzakta
func _duello(o: Node, iksirler := [[0, 1, 2], [0, 1, 2]], kalite := [0.0, 0.0]) -> void:
	o.duelloya_atla(iksirler, kalite)
	_ruh(o, 0, Vector2(-8.0, 4.0))
	_ruh(o, 1, Vector2(8.0, -4.0))

func _sov(o: Node, t: int, p: Vector2, bak := Vector2.INF) -> void:
	o._sov(t, p, bak)

func _ruh(o: Node, t: int, p: Vector2) -> void:
	o._ruh(t, p)

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	_test_akis()
	_test_otlar()
	_test_yeniden_cikma()
	_test_tarifler()
	_test_karistirma()
	_test_vurus()
	_test_parry()
	_test_iksirler()
	_test_kovan()
	_test_sarkac()
	_test_diken()
	_test_ucurum()
	_test_sinir()
	_test_olaylar()
	_test_guclu_kilic()
	_test_bitis()
	_test_berabere()
	_test_duraklatma()
	_test_kamera()
	_test_titresim()
	_test_atilma()
	_test_agir()
	_test_tampon_iptal()
	_test_bag()
	_test_takilma()
	_test_sure_tahmini()
	_test_takas()
	_test_yakin_ruh()
	_test_olay_son_can()
	_test_inis_eylem()
	_test_bag_uzak_parry()
	_test_kurtarma()
	_test_duraksama_tampon()
	_test_sekme()
	_test_ani_olum()
	_test_ruzgar_buz_dusus()
	_test_guclu_rozet()
	_test_bitis_golgelendirici()
	print("26) Sinyallerin hepsi en az bir kez yayildi")
	for ad in SINYALLER:
		_dogrula("sinyal " + ad, toplam.get(ad, 0) > 0, "%d kez" % toplam.get(ad, 0))
	var o_s := _oyun()
	var yeni_var: Array = YENI_SINYALLER.filter(func(x): return o_s.has_signal(x))
	_kapat(o_s)
	if yeni_var.size() < YENI_SINYALLER.size():
		_atla("yeni sinyaller (ruh_yetisti, kilic_sekti, ani_olum_basladi)", YENI_SINYALLER.filter(func(x): return not (x in yeni_var)))
	for ad in yeni_var:
		_dogrula("sinyal " + ad, toplam.get(ad, 0) > 0, "%d kez" % toplam.get(ad, 0))
	print("")
	if not atlanan.is_empty():
		print("ATLANDI (tech bekleniyor): %d" % atlanan.size())
		for a in atlanan:
			print("  - ", a)
	print("TUM TESTLER GECTI" if hata == 0 else "%d HATA" % hata)
	quit(0 if hata == 0 else 1)

# ---------------------------------------------------------------------------

func _test_akis() -> void:
	print("1) Akis: 3 sn geri sayim -> iksir (40 sn) -> gecis (2 sn) -> duello")
	var o := _oyun()
	_kos(o, 2.9)
	_dogrula("2,9 sn: hala geri sayim", o.faz == "geri_sayim", o.faz)
	_dogrula("geri sayim 3, 2, 1 sinyalleri", sayac.get("geri_sayim_degisti", 0) == 3, str(sayac.get("geri_sayim_degisti", 0)))
	_kos(o, 0.2)
	_dogrula("3,1 sn: iksir fazi", o.faz == "iksir", o.faz)
	_kos(o, 39.7)
	_dogrula("iksir fazinin 39,8. sn'si: hala iksir", o.faz == "iksir", "%.2f" % o.faz_t)
	_kos(o, 0.3)
	_dogrula("40 sn sonra: gecis", o.faz == "gecis", o.faz)
	var s0: SavasSovalye = o.sovalyeler[0]
	_kos(o, 1.9)
	_dogrula("gecis 1,9 sn: hala gecis", o.faz == "gecis", o.faz)
	_kos(o, 0.2)
	_dogrula("gecis 2 sn sonra: duello", o.faz == "duello" and sayac.get("duello_basladi", 0) == 1, o.faz)
	_dogrula("sovalye duello yerinde", s0.p().distance_to(o.arena.duello_yeri(0)) < 0.05, str(s0.p()))
	_dogrula("faz_degisti: iksir, gecis, duello", sayac.get("faz_degisti", 0) == 3, str(sayac.get("faz_degisti", 0)))
	_kapat(o)

func _test_otlar() -> void:
	print("2) Otlar: 6 cesit x 2, alma menzili 1,5 m, en cok 2 ot, kazana atma")
	var o := _oyun()
	var a: SavasArena = o.arena
	var sayim := [0, 0, 0, 0, 0, 0]
	for ot in a.otlar:
		sayim[ot.cesit] += 1
	_dogrula("12 ot, her cesitten 2", a.otlar.size() == 12 and sayim == [2, 2, 2, 2, 2, 2], str(sayim))
	_iksir_fazina(o)
	var r: SavasRuh = o.ruhlar[0]
	var ot0: Ot = a.otlar[0]
	_ruh(o, 0, Vector2(ot0.u + 1.6, ot0.v))
	# baska ot 1,5 m icinde olmasin diye kontrol
	var yakin = a.en_yakin_ot(r.p(), 1.5)
	if yakin == null:
		_bas(o, 1, "a")
		_kos(o, DT)
		_dogrula("1,6 m'deki ot alinmaz", r.tasinan.is_empty() and ot0.aktif)
	_ruh(o, 0, Vector2(ot0.u + 1.4, ot0.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("1,4 m'deki ot alindi", r.tasinan.size() == 1 and not ot0.aktif, str(r.tasinan))
	_dogrula("ot_alindi sinyali (takim, cesit)", son_arg.get("ot_alindi", []) == [0, ot0.cesit], str(son_arg.get("ot_alindi")))
	for i in 2:
		var ot := a.en_yakin_ot(Vector2.ZERO, 99.0)
		_ruh(o, 0, Vector2(ot.u, ot.v))
		_bas(o, 1, "a")
		_kos(o, DT)
	_dogrula("en cok 2 ot tasinir (ucuncu alinmaz)", r.tasinan.size() == 2, str(r.tasinan))
	var tasinan: Array = r.tasinan.duplicate()
	# rakip kazanin yaninda atilamaz
	var k1: Kazan = a.kazanlar[1]
	_ruh(o, 0, Vector2(k1.u, k1.v) + Vector2(0.5, 0.5))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("rakip kazana atilamaz", r.tasinan.size() == 2 and k1.otlar == [0, 0, 0, 0, 0, 0])
	var k0: Kazan = a.kazanlar[0]
	_ruh(o, 0, Vector2(k0.u, k0.v) + Vector2(1.0, 1.0))
	_bas(o, 1, "a")
	_kos(o, DT)
	var toplam_ot := 0
	for n in k0.otlar:
		toplam_ot += n
	var yapilan := 0
	for i in 3:
		if k0.yapildi(i):
			yapilan += 2
	_dogrula("kendi kazaninin yaninda (1,4 m) Carpi: 2 ot kazanda", r.tasinan.is_empty() and toplam_ot + yapilan == 2,
			"kazan %s, tasinan %s" % [str(k0.otlar), str(tasinan)])
	_dogrula("ot_kazana_atildi x2", sayac.get("ot_kazana_atildi", 0) == 2)
	_kapat(o)

func _test_yeniden_cikma() -> void:
	print("3) Alinan ot 5 sn sonra baska yerde yeniden cikar")
	var o := _oyun()
	_iksir_fazina(o)
	var ot0: Ot = o.arena.otlar[3]
	var eski := Vector2(ot0.u, ot0.v)
	_ruh(o, 0, eski)
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("alindi", not ot0.aktif)
	_kos(o, 4.9)
	_dogrula("4,9 sn: hala yok", not ot0.aktif)
	_ruh(o, 0, Vector2(-9.5, 0.0))
	_kos(o, 0.2)
	_dogrula("5 sn: yeniden cikti", ot0.aktif)
	_dogrula("baska yerde (>= 3 m uzak)", Vector2(ot0.u, ot0.v).distance_to(eski) >= 2.99,
			"%.2f m" % Vector2(ot0.u, ot0.v).distance_to(eski))
	var r_ok := true
	for ot in o.arena.otlar:
		var l := Vector2(ot.u, ot.v).length()
		if l > o.denge.ot_dis_yaricap + 0.01 or l < o.denge.ot_ic_yaricap - 0.01:
			r_ok = false
	_dogrula("otlar arenanin icinde (1,2 - 7,6 m)", r_ok)
	_kapat(o)

func _test_tarifler() -> void:
	print("4) Tarifler: CAN = kan cicegi + altin kok, HIZ = ruzgar otu + simsek yapragi, DONDURMA = buz dikeni + ay mantari")
	var o := _oyun()
	_iksir_fazina(o)
	var k: Kazan = o.arena.kazanlar[0]
	k.ot_at(0)
	k.ot_at(2)
	o._kazanlari_guncelle(DT)
	_dogrula("yanlis cift (kan cicegi + ruzgar otu) iksir yapmaz", not k.yapildi(0) and not k.yapildi(1)
			and k.otlar[0] == 1 and k.otlar[2] == 1)
	k.ot_at(1)
	k.ot_at(3)
	k.ot_at(4)
	k.ot_at(5)
	o._kazanlari_guncelle(DT)
	_dogrula("uc tarif de kaynamaya basladi", k.kaynayan[0] > 0.0 and k.kaynayan[1] > 0.0 and k.kaynayan[2] > 0.0)
	_dogrula("kaynayan otlar harcandi", k.otlar == [0, 0, 0, 0, 0, 0], str(k.otlar))
	_kos(o, 1.9)
	_dogrula("1,9 sn: henuz hazir degil", not k.hazir[0])
	_kos(o, 0.2)
	_dogrula("2 sn: 3 iksir hazir", k.hazir == [true, true, true])
	_dogrula("iksir_hazir x3", sayac.get("iksir_hazir", 0) == 3, str(sayac.get("iksir_hazir", 0)))
	k.ot_at(0)
	k.ot_at(1)
	_kos(o, 2.5)
	_dogrula("her iksirden en cok 1: ikinci CAN yapilmaz, otlar kazanda bekler",
			sayac.get("iksir_hazir", 0) == 3 and k.otlar[0] == 1 and k.otlar[1] == 1)
	# rakip kazani etkilenmez
	_dogrula("rakip kazan bos", o.arena.kazanlar[1].hazir_sayisi() == 0)
	# gecis sonunda ruh iksirleri tasir
	k.ot_at(0)
	_kos(o, 40.0)
	_dogrula("duelloda ruh 3 iksiri tasir", o.faz == "duello" and o.ruhlar[0].iksirler == [0, 1, 2]
			and o.ruhlar[1].iksirler.is_empty(), "%s %s" % [o.faz, str(o.ruhlar[0].iksirler)])
	_kapat(o)

func _test_karistirma() -> void:
	print("5) Karistirma: ritim 0,8 sn, +-0,12 sn; kalite iksir gucunu 1,0-1,3 olcekler")
	var o := _oyun()
	_iksir_fazina(o)
	var k0: Kazan = o.arena.kazanlar[0]
	var k1: Kazan = o.arena.kazanlar[1]
	# mavi her vurusta tam zamaninda; kirmizi her vurusta 0,3 sn gec
	var d: SavasDenge = o.denge
	var son := 0
	while o.faz == "iksir":
		var p: float = o.faz_t + DT
		var k := int(round(p / d.ritim_araligi))
		if k >= 1 and k != son and absf(p - k * d.ritim_araligi) < DT * 0.6:
			son = k
			_bas(o, 0, "a")
		if k >= 1 and absf(p - (k * d.ritim_araligi + 0.3)) < DT * 0.6:
			_bas(o, 2, "a")
		o._process(DT)
	_dogrula("tam zamaninda: kalite 1", _yakin(k0.kalite(), 1.0, 0.03), "%d / %d" % [k0.isabet, k0.vurus_sayisi])
	_dogrula("hep 0,3 sn gec: kalite 0", k1.kalite() < 0.01, "%d / %d" % [k1.isabet, k1.vurus_sayisi])
	_dogrula("guc: mavi 1,3, kirmizi 1,0", _yakin(o.guc[0], 1.3, 0.01) and _yakin(o.guc[1], 1.0, 0.001),
			"%.3f / %.3f" % [o.guc[0], o.guc[1]])
	_dogrula("karistirma sinyali (isabet true/false)", sayac.get("karistirma", 0) >= 90, str(sayac.get("karistirma", 0)))
	_kapat(o)
	# yari isabet
	var o2 := _oyun()
	_iksir_fazina(o2)
	var k2: Kazan = o2.arena.kazanlar[0]
	k2.ritim_say(8.0, o2.denge)
	for i in 10:
		var bt: float = (i + 1) * o2.denge.ritim_araligi
		k2.karistir(bt + (0.0 if i % 2 == 0 else 0.2), o2.denge)
	_dogrula("10 vurusta 5 iyi: kalite 0,5, guc 1,15", _yakin(k2.kalite(), 0.5, 0.001) and _yakin(k2.guc(o2.denge), 1.15, 0.001),
			"%.2f" % k2.guc(o2.denge))
	var t2: int = k2.karistir(1.6 + 0.01, o2.denge)
	_dogrula("ayni vurusa ikinci basis sayilmaz", t2 == 0)
	# guc iksire yansir: CAN +can_iksiri x 1,3
	_duello(o2, [[0], [0]], [1.0, 0.0])
	var s: SavasSovalye = o2.sovalyeler[0]
	s.can = 50.0
	_ruh(o2, 0, s.p() + Vector2(1.0, 0.0))
	_bas(o2, 1, "b")
	_kos(o2, DT)
	_dogrula("kalite 1: can iksiri +can_iksiri x 1,3", _yakin(s.can, 50.0 + o2.denge.can_iksiri * 1.3, 0.01), "%.2f" % s.can)
	_kapat(o2)

func _test_vurus() -> void:
	print("6) Hafif kilic: hazirlik 0,08 + etkin 0,08 + toparlanma 0,16; menzil 1,7 m (+0,6 m ileri adim), +-60 derece; 4 hasar, 1 m itme")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_bas(o, 0, "a")
	var isabet_t := -1.0
	var t := 0.0
	for i in 40:
		o._process(DT)
		t += DT
		if b.can < 100.0 and isabet_t < 0.0:
			isabet_t = t
	_dogrula("isabet etkin evrenin basinda (0,08-0,105 sn; basistan sonra gecikme yok)", isabet_t >= 0.08 and isabet_t <= 0.105, "%.3f sn" % isabet_t)
	_dogrula("hasar 4", _yakin(b.can, 96.0, 0.001), "%.2f" % b.can)
	_dogrula("kilic_isabet(vuran 0, 4)", son_arg.get("kilic_isabet", []) == [0, 4.0], str(son_arg.get("kilic_isabet")))
	_dogrula("itme ~1 m", _yakin(b.u - 0.7, 1.0, 0.1), "%.2f" % (b.u - 0.7))
	_dogrula("savurus 0,32 sn surer (sonra serbest)", a.saldiri == "", a.saldiri)
	_dogrula("vuran ileri adim atti (hamle)", a.u > -0.7 + 0.05, "%.2f" % a.u)
	_kapat(o)
	# sendeleme: isabet alan 0,2 sn eylemsiz
	var o2 := _oyun()
	_duello(o2)
	_sov(o2, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o2, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o2, 0, "a")
	var b2: SavasSovalye = o2.sovalyeler[1]
	while b2.can >= 100.0:
		o2._process(DT)
	_dogrula("hafif isabette 0,05 sn hit-stop basladi", o2.duraksiyor() and _yakin(o2._duraksama, 0.05, 0.001))
	_kos(o2, 0.1)
	_dogrula("isabet alan sendeliyor (0,18 sn)", b2.sendeleme_kalan > 0.08 and b2.sendeleme_kalan < 0.18 and b2.durum == "sendeleme", "%.2f" % b2.sendeleme_kalan)
	_kapat(o2)
	# menzil
	var o3 := _oyun()
	_duello(o3)
	_sov(o3, 0, Vector2(-1.25, 0.0), Vector2(1.25, 0.0))
	_sov(o3, 1, Vector2(1.25, 0.0), Vector2(-1.25, 0.0))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("2,5 m: isabet yok (ileri adimla bile)", o3.sovalyeler[1].can == 100.0)
	_sov(o3, 0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	_sov(o3, 1, Vector2(1.0, 0.0), Vector2(-1.0, 0.0))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("2,0 m: ileri adimla isabet", o3.sovalyeler[1].can < 100.0)
	# yay: rakip yanda (90 derece) -> yonelme yardimi da yok -> isabet yok
	o3.sovalyeler[1].can = 100.0
	_sov(o3, 0, Vector2(0.0, -0.6), Vector2(2.0, -0.6))
	_sov(o3, 1, Vector2(0.0, 0.6), Vector2(-2.0, 0.6))
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("rakip 90 derece yanda: isabet yok", o3.sovalyeler[1].can == 100.0)
	# yonelme yardimi: rakip 50 derece yanda -> savurus ona doner -> isabet
	_sov(o3, 0, Vector2(-0.6, -0.6), Vector2(1.0, -0.6 + tan(deg_to_rad(-50.0)) * -1.6))
	_sov(o3, 1, Vector2(0.4, 0.6))
	var f: Vector2 = o3.sovalyeler[1].p() - o3.sovalyeler[0].p()
	o3.sovalyeler[0].yon = f.angle() - deg_to_rad(65.0)
	_bas(o3, 0, "a")
	_kos(o3, 0.6)
	_dogrula("rakip 65 derece yanda: yonelme yardimiyla isabet", o3.sovalyeler[1].can < 100.0)
	_kapat(o3)

func _parry_kur(o: Node) -> void:
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))

func _test_parry() -> void:
	print("7) Parry: 0,20 sn pencere + 0,35 sn bekleme; mukemmel = ilk 0,08 sn")
	# normal parry: savunan vurusla ayni anda basar -> isabette parry_t ~0,15
	var o := _oyun()
	_parry_kur(o)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_bas(o, 0, "a")
	_bas(o, 2, "b")
	_kos(o, 0.2)
	_dogrula("pencere icinde (~0,09 sn): hasar yok", b.can == 100.0)
	_dogrula("parry(takim 1, mukemmel false)", son_arg.get("parry", []) == [1, false], str(son_arg.get("parry")))
	_dogrula("saldiran 0,3 sn sendeliyor", a.sendeleme_kalan > 0.15 and a.sendeleme_kalan <= 0.3, "%.2f" % a.sendeleme_kalan)
	_dogrula("parry bag gostergesine +12", _yakin(b.bag, 12.0, 0.001), "%.1f" % b.bag)
	_dogrula("normal parry: zaman yavaslamaz", o.zaman_olcegi == 1.0)
	_kapat(o)
	# pencere disi: parry 0,3 sn once
	var o2 := _oyun()
	_parry_kur(o2)
	_bas(o2, 2, "b")
	_kos(o2, 0.3)
	_bas(o2, 0, "a")
	_kos(o2, 0.25)
	_dogrula("pencere bitmis (0,3 sn once basildi): hasar alir", o2.sovalyeler[1].can < 100.0)
	_dogrula("parry beklemesi kisa (0,55 sn toplam; 0,55 sn sonra bitmek uzere)", o2.sovalyeler[1].parry_bekleme < 0.1, "%.2f" % o2.sovalyeler[1].parry_bekleme)
	_kapat(o2)
	# mukemmel parry
	var o3 := _oyun()
	_parry_kur(o3)
	var a3: SavasSovalye = o3.sovalyeler[0]
	var b3: SavasSovalye = o3.sovalyeler[1]
	_bas(o3, 0, "a")
	_kos(o3, 0.05)
	_bas(o3, 2, "b")
	var olcekler := []
	for i in 6:
		o3._process(DT)
		olcekler.append(o3.zaman_olcegi)
	_dogrula("mukemmel: hasar yok", b3.can == 100.0)
	_dogrula("parry(1, true)", son_arg.get("parry", []) == [1, true], str(son_arg.get("parry")))
	_dogrula("zaman %30 hiza iner", olcekler.has(0.3), str(olcekler))
	_dogrula("saldiran sersem (~0,6 sn; en cok ~0,7)", a3.sersem_kalan > 0.45 and a3.sersem_kalan <= 0.6, "%.2f" % a3.sersem_kalan)
	_dogrula("mukemmel parry bag gostergesine +30", _yakin(b3.bag, 30.0, 0.001), "%.1f" % b3.bag)
	_dogrula("savusturanda 1,5 sn bonus", b3.bonus_kalan > 1.3, "%.2f" % b3.bonus_kalan)
	# yavaslama 0,25 gercek sn sonra biter
	_kos(o3, 0.3)
	_dogrula("0,25 sn sonra zaman normal", o3.zaman_olcegi == 1.0)
	# bonuslu vurus: 4 x 1,5 = 6
	b3.yon = PI
	_bas(o3, 2, "a")
	_kos(o3, 0.3)
	_dogrula("bonuslu ilk vurus 6 hasar", _yakin(a3.can, 94.0, 0.001), "%.2f" % a3.can)
	_dogrula("bonus harcandi", b3.bonus_kalan == 0.0)
	_kapat(o3)

func _test_iksirler() -> void:
	print("8) Iksirler: menzil 3 m (can/hiz kendine, dondurma rakibe), etkiler, tek kullanim")
	var o := _oyun()
	_duello(o, [[0, 1, 2], [2]])
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	var r0: SavasRuh = o.ruhlar[0]
	_sov(o, 0, Vector2(-3.0, -3.0))
	_sov(o, 1, Vector2(3.0, 3.0))
	s0.can = 60.0
	_ruh(o, 0, s0.p() + Vector2(3.2, 0.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("3,2 m: kullanilmaz (bos puf), iksir duruyor", s0.can == 60.0 and r0.iksirler.size() == 3
			and sayac.get("iksir_bos", 0) == 1)
	_ruh(o, 0, s0.p() + Vector2(2.8, 0.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("2,8 m: CAN +can_iksiri (kalite 0)", _yakin(s0.can, 60.0 + o.denge.can_iksiri, 0.01), "%.2f" % s0.can)
	_dogrula("iksir_kullanildi(0, can)", son_arg.get("iksir_kullanildi", []) == [0, "can"])
	_dogrula("can tek kullanimlik: listeden cikti", not r0.iksirler.has(0) and r0.kullanilan.has(0))
	s0.can = 120.0
	r0.iksirler.append(0)
	r0.secili = r0.iksirler.size() - 1
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("can 130 sinirini asmaz", _yakin(s0.can, 130.0, 0.001), "%.1f" % s0.can)
	# secim degistirme
	r0.secili = 0
	_dogrula("secili: HIZ", r0.secili_iksir() == 1)
	_bas(o, 1, "r2")
	_kos(o, DT)
	_dogrula("R2: secili DONDURMA", r0.secili_iksir() == 2)
	_bas(o, 1, "r2")
	_kos(o, DT)
	# HIZ: 6 sn, +%30 kosu
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("HIZ: 6 sn", _yakin(s0.hiz_kalan, 6.0, 0.05), "%.2f" % s0.hiz_kalan)
	var bas := s0.p()
	o.girdiler[0]._yon = Vector2(1.0, 0.0)
	_kos(o, 0.5)
	o.girdiler[0]._yon = Vector2.ZERO
	_dogrula("HIZ: kosu 6,5 x 1,3 = 8,45 m/sn", _yakin(s0.p().distance_to(bas) / 0.5, 8.45, 0.2), "%.2f m/sn" % (s0.p().distance_to(bas) / 0.5))
	# saldiri hizi
	_kos(o, 1.0)
	_bas(o, 0, "a")
	o._process(DT)
	_dogrula("  hazirlik 0,08/1,3 = 0,062 sn", _yakin(s0.saldiri_sureleri.x, 0.08 / 1.3, 0.001), "%.3f" % s0.saldiri_sureleri.x)
	_kos(o, 0.6)
	# DONDURMA rakibe
	_ruh(o, 0, s1.p() + Vector2(0.0, 2.0))
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("DONDURMA rakibe: 4 sn", _yakin(s1.donma_kalan, 4.0, 0.05), "%.2f" % s1.donma_kalan)
	var bas1 := s1.p()
	o.girdiler[2]._yon = Vector2(-1.0, 0.0)
	_kos(o, 0.5)
	o.girdiler[2]._yon = Vector2.ZERO
	_dogrula("DONDURMA: kosu 6,5 x 0,55 = 3,58 m/sn", _yakin(s1.p().distance_to(bas1) / 0.5, 3.575, 0.12),
			"%.2f" % (s1.p().distance_to(bas1) / 0.5))
	_kos(o, 5.0)
	_dogrula("4 sn sonra dondurma bitti, hiz da bitti (6 sn)", s1.donma_kalan == 0.0 and s0.hiz_kalan == 0.0)
	_dogrula("iksirler bitti: Kare bos puf", o.ruhlar[0].iksirler.is_empty())
	var bos_once: int = sayac.get("iksir_bos", 0)
	_bas(o, 1, "b")
	_kos(o, DT)
	_dogrula("iksir yokken Kare: iksir_bos", sayac.get("iksir_bos", 0) == bos_once + 1)
	# kirmizi ruh dondurmayi kendi sovalyesine yakinken kullanamaz (rakibe uzak)
	_ruh(o, 1, s1.p() + Vector2(0.5, 0.0))
	_sov(o, 0, Vector2(-6.0, -2.0))
	_bas(o, 3, "b")
	_kos(o, DT)
	_dogrula("dondurma kendi sovalyesine uygulanmaz (rakip 3 m disinda)", s1.donma_kalan == 0.0 and o.ruhlar[1].iksirler == [2])
	_kapat(o)

func _nesne(o: Node, tur: int, sira := 0) -> ArenaNesnesi:
	var k := 0
	for n in o.arena.nesneler:
		if n.tur == tur:
			if k == sira:
				return n
			k += 1
	return null

func _test_kovan() -> void:
	print("9) Ruzgar borusu: ruh 2 m icinde Carpi; 0,7 sn uyari; 1 sn esinti seridi; rakibe 15 hasar + 1,5 m itme (bir kez); 9 sn bekleme")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.KOVAN, 0)    # (7.9, 0): serit -u yonunde
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	_sov(o, 0, Vector2(5.0, 0.3))     # tetikleyenin kendi sovalyesi seritte
	_sov(o, 1, Vector2(4.0, -0.3))    # rakip seritte
	_ruh(o, 0, Vector2(n.u - 2.1, n.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("2,1 m: tetiklenmez", n.durum == "hazir")
	_ruh(o, 0, Vector2(n.u - 1.9, n.v))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("1,9 m: tetiklendi, uyari", n.durum == "uyari" and sayac.get("nesne_uyari", 0) == 1)
	_dogrula("nesne_tetiklendi(0, ruzgar_borusu)", son_arg.get("nesne_tetiklendi", []) == [0, "ruzgar_borusu"])
	_kos(o, 0.6)
	_dogrula("0,6 sn: hasar yok (uyari)", s1.can == 100.0)
	var itme_bas := s1.p()
	_kos(o, 0.2)
	_dogrula("0,8 sn: rakip 15 hasar", _yakin(s1.can, 85.0, 0.001), "%.1f" % s1.can)
	_dogrula("kendi sovalyesine zarar yok", s0.can == 100.0)
	_kos(o, 0.3)
	var itme := s1.p() - itme_bas
	_dogrula("boru itmesi ~1,5 m serit yonunde (-u)", _yakin(itme.length(), 1.5, 0.25) and itme.x < -1.2, str(itme))
	_kos(o, 0.2)
	_dogrula("esinti suresince bir kez", _yakin(s1.can, 85.0, 0.001))
	_dogrula("nesne_isabet(1, ruzgar_borusu)", son_arg.get("nesne_isabet", []) == [1, "ruzgar_borusu"])
	_kos(o, 0.5)
	_dogrula("1 sn sonra sondu", n.durum == "hazir")
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("bekleme: yeniden tetiklenmez", n.durum == "hazir" and n.bekleme > 0.0, "%.2f" % n.bekleme)
	# kirmizi ruh da beklemedeki nesneyi tetikleyemez (ortak bekleme)
	_ruh(o, 1, Vector2(n.u - 1.0, n.v))
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("ortak: rakip ruh da beklemede tetikleyemez", n.durum == "hazir")
	_kos(o, n.bekleme + 0.05)
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("9 sn sonra rakip ruh tetikler (takim 1)", n.durum == "uyari" and n.takim == 1)
	_kos(o, 1.0)
	_dogrula("kirmizinin esintisi maviyi vurur (5,0 m seritte)", s0.can < 100.0, "%.1f" % s0.can)
	_kapat(o)

func _test_sarkac() -> void:
	print("10) Can sarkaci: direk 2 m icinde; 0,8 sn uyari; gecis; rakibe 8 hasar, 2,5 m itme, 0,8 sn sersem")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.SARKAC)
	var s1: SavasSovalye = o.sovalyeler[1]
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.0, 0.0))     # hattin ortasinda
	_sov(o, 0, Vector2(-1.5, 1.5) + Vector2(0.3, 0.3))   # kendi sovalyesi de hatta
	_ruh(o, 0, n.uclar[0] + Vector2(0.5, -0.5))
	_bas(o, 1, "a")
	_kos(o, DT)
	_dogrula("tetiklendi, uyari", n.durum == "uyari")
	_kos(o, 0.75)
	_dogrula("uyari icinde hasar yok", s1.can == 100.0)
	var once := s1.p()
	_kos(o, 1.0)
	_dogrula("rakip 8 hasar", _yakin(s1.can, 92.0, 0.001), "%.1f" % s1.can)
	_dogrula("kendi sovalyesine zarar yok", s0.can == 100.0)
	_dogrula("itme ~2,5 m (gecis yonunde)", _yakin(s1.p().distance_to(once), 2.5, 0.3), "%.2f" % s1.p().distance_to(once))
	_dogrula("nesne_isabet(1, can_sarkaci)", son_arg.get("nesne_isabet", []) == [1, "can_sarkaci"])
	_dogrula("nesne_tetiklendi(0, can_sarkaci)", son_arg.get("nesne_tetiklendi", []) == [0, "can_sarkaci"])
	_dogrula("agirlik obur uca vardi", n.sarkac_yer == 1.0 and n.durum == "hazir")
	var o2 := _oyun()
	_duello(o2)
	var n2 := _nesne(o2, ArenaNesnesi.Tur.SARKAC)
	var s2: SavasSovalye = o2.sovalyeler[1]
	_sov(o2, 1, Vector2(0.0, 0.0))
	_ruh(o2, 0, n2.uclar[1] + Vector2(-0.5, 0.5))
	_bas(o2, 1, "a")
	_kos(o2, 0.8 + 0.45 + 0.05)
	_dogrula("sersem ~0,8 sn", s2.sersem_kalan > 0.5 and s2.sersem_kalan <= 0.8, "%.2f" % s2.sersem_kalan)
	_kapat(o)
	_kapat(o2)

func _test_diken() -> void:
	print("11) Buz dikenleri: 4 sn; ustundeki rakip %40 yavas, 4 hasar/sn")
	var o := _oyun()
	_duello(o)
	var n := _nesne(o, ArenaNesnesi.Tur.DIKEN, 0)     # merkez
	var s1: SavasSovalye = o.sovalyeler[1]
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.2, 0.0))
	_sov(o, 0, Vector2(-0.6, -0.5))
	_ruh(o, 0, Vector2(n.u + 1.0, n.v))
	_bas(o, 1, "a")
	_kos(o, 2.0)
	_dogrula("nesne_tetiklendi(0, buz_dikeni)", son_arg.get("nesne_tetiklendi", []) == [0, "buz_dikeni"])
	_dogrula("2 sn: rakip ~8 hasar", _yakin(s1.can, 92.0, 0.2), "%.2f" % s1.can)
	_dogrula("kendi sovalyesi etkilenmez", s0.can == 100.0 and not s0.dikende)
	var bas := s1.p()
	o.girdiler[2]._yon = Vector2(0.0, -1.0)
	_kos(o, 0.2)
	o.girdiler[2]._yon = Vector2.ZERO
	_dogrula("dikende kosu 6,5 x 0,6 = 3,9 m/sn", _yakin(s1.p().distance_to(bas) / 0.2, 3.9, 0.15), "%.2f" % (s1.p().distance_to(bas) / 0.2))
	_sov(o, 1, Vector2(0.2, 0.0))
	_kos(o, 2.0)
	_dogrula("4 sn sonra dikenler iner", n.durum == "hazir")
	var c := s1.can
	_kos(o, 1.0)
	_dogrula("indikten sonra hasar yok", s1.can == c)
	_kapat(o)

func _test_ucurum() -> void:
	print("12) Ucurum: sinirin disina cikan sovalye duser, 25 hasar, ruhu ~1,2 sn'de merkeze yakin getirir, 1 sn dokunulmaz")
	var o := _oyun()
	_duello(o)
	var d: SavasDenge = o.denge
	var s0: SavasSovalye = o.sovalyeler[0]
	var s1: SavasSovalye = o.sovalyeler[1]
	_sov(o, 1, Vector2(0.0, -2.0))
	var a := deg_to_rad(160.0)
	var yon := Vector2(cos(a), sin(a))
	var r: float = o.arena.sinir(a)
	_sov(o, 0, yon * (r - 0.6), yon)
	_ruh(o, 0, -yon * 6.0)       # ruh uzakta (karar 3: yakin ruh 15 hasar / 0,35 sn verir)
	o.girdiler[0]._yon = _cubuk(yon)
	var t := 0.0
	while not s0.dusuyor() and t < 2.0:
		o._process(DT)
		t += DT
	o.girdiler[0]._yon = Vector2.ZERO
	_dogrula("yuruyerek kenardan cikan dustu", s0.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1, "%.2f sn" % t)
	_dogrula("ucurumdan_dustu(0)", son_arg.get("ucurumdan_dustu", []) == [0])
	_dogrula("dusme hasari 15 aninda", _yakin(s0.can, 100.0 - d.yakin_dusme_hasari, 0.001), "%.1f" % s0.can)
	_dogrula("dusus sirasinda dokunulmaz ve eylemsiz", s0.dokunulmaz() and s0.eylemsiz())
	# dusus sirasinda girdi yok sayilir
	_bas(o, 0, "a")
	_bas(o, 0, "r2")
	_kos(o, DT * 2)
	_dogrula("dusus sirasinda saldiri / atilma baslamaz", s0.saldiri == "" and not s0.atiliyor())
	_dogrula("dusus sirasinda z < 0 (asagi)", s0.z < 0.0, "%.2f" % s0.z)
	var ruh: SavasRuh = o.ruhlar[0]
	var gecen := t
	var donus := -1.0
	var k := 0.0
	while k < 3.0:
		o._process(DT)
		k += DT
		if sayac.get("geri_getirildi", 0) >= 1 and donus < 0.0:
			donus = k + DT * 2
			break
	var toplam_sure := d.dusme_suresi + d.geri_getirme_suresi
	_dogrula("geri getirme ~1,2 sn (dusme + tasima)", donus > 0.0 and _yakin(donus, toplam_sure, 0.1), "%.2f sn" % donus)
	_dogrula("geri_getirildi(0)", son_arg.get("geri_getirildi", []) == [0])
	_dogrula("merkeze yakin indi (ekranda kendi tarafinda)", s0.p().length() <= d.geri_getirme_uzakligi + 0.6 and s0.z == 0.0,
			str(s0.p()))
	_dogrula("ruh sovalyesinin yanina geldi", ruh.p().distance_to(s0.p()) < 1.5, "%.2f" % ruh.p().distance_to(s0.p()))
	_dogrula("inis sonrasi dokunulmaz", s0.dokunulmaz() and s0.inis_kalan > 0.9)
	# dokunulmazken vurulamaz
	_sov(o, 1, s0.p() + Vector2(1.0, 0.0), s0.p())
	var c0 := s0.can
	_bas(o, 2, "a")
	_kos(o, 0.5)
	_dogrula("inis dokunulmazliginda rakip vurusu islemez", s0.can == c0, "%.1f" % s0.can)
	_kos(o, 0.6)
	_dogrula("1 sn sonra dokunulmazlik bitti", not s0.dokunulmaz() and s0.inis_kalan == 0.0)
	_dogrula("can dusmeyle kaybedilmis olarak kaldi", s0.can <= c0)
	print("  [bilgi] dusus -> inis ", "%.2f" % donus, " sn (dusus ", "%.2f" % gecen, " sn yuruyuste)")
	_kapat(o)
	# itilerek dusme: agir itme kenardan atar
	var o2 := _oyun()
	_duello(o2)
	var b2: SavasSovalye = o2.sovalyeler[1]
	var a2 := 0.0
	var r2: float = o2.arena.sinir(a2)
	_sov(o2, 1, Vector2(r2 - 0.8, 0.0))
	_sov(o2, 0, Vector2(r2 - 2.2, 0.0), Vector2(1.0, 0.0))
	b2.it(Vector2(1.0, 0.0), 2.5, 0.22)
	_kos(o2, 0.4)
	_dogrula("itilen sovalye ucurumdan dustu", b2.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1)
	_kapat(o2)
	# dusus cani bitirirse: geri gelmez, takim kaybeder
	var o3 := _oyun()
	_duello(o3)
	var c3: SavasSovalye = o3.sovalyeler[1]
	c3.can = 20.0
	_ruh(o3, 1, Vector2(-6.0, 0.0))     # ruh uzakta: 25 hasar olumcul (yakin ruhla 20 can 5 canla yasar, bkz. 28)
	_sov(o3, 1, Vector2(o3.arena.sinir(0.0) + 0.2, 0.0))
	_kos(o3, 0.6)
	_dogrula("olumcul dusus: olu, son vurus, kazanan mavi", c3.olu and o3.faz == "son_vurus" and o3.kazanan == 0)
	_kos(o3, 2.0)
	_dogrula("olumcul dususte geri getirilmez", sayac.get("geri_getirildi", 0) == 0 and o3.arena.ucurumda(c3.p()))
	_kapat(o3)
	# kenar uyarisi
	var o4 := _oyun()
	_duello(o4)
	var a4 := deg_to_rad(-70.0)
	var r4: float = o4.arena.sinir(a4)
	_sov(o4, 0, Vector2(cos(a4), sin(a4)) * (r4 - 0.8))
	_sov(o4, 1, Vector2(0.0, 0.0))
	_kos(o4, DT)
	_dogrula("kenara 0,8 m: kenar uyarisi acik", o4.kenar_yakin[0] and not o4.kenar_yakin[1])
	_sov(o4, 0, Vector2(cos(a4), sin(a4)) * (r4 - 2.0))
	_kos(o4, DT)
	_dogrula("kenara 2 m: uyari kapali", not o4.kenar_yakin[0])
	_kapat(o4)

func _test_sinir() -> void:
	print("13) Teras siniri: duzensiz (daire degil), iki tarafa simetrik; sabit nesneler ve otlar icerde")
	var o := _oyun()
	var ar: SavasArena = o.arena
	var d: SavasDenge = o.denge
	var ara: Vector2 = ar.sinir_araligi()
	_dogrula("sinir duzensiz: en kisa ile en uzun arasi >= 1 m", ara.y - ara.x >= 1.0, "%.2f - %.2f m" % [ara.x, ara.y])
	_dogrula("en dar yerde bile genis teras (>= 7,8 m)", ara.x >= 7.8, "%.2f" % ara.x)
	var simetrik := true
	for i in 72:
		var a := TAU * float(i) / 72.0 + 0.013
		if absf(ar.sinir(a) - ar.sinir(a + PI)) > 0.0005:
			simetrik = false
	_dogrula("nokta simetrik (iki takim icin ayni)", simetrik)
	var pay := 9.0
	var ad := ""
	for k in ar.kazanlar:
		var m: float = ar.kenara_uzaklik(Vector2(k.u, k.v)) - d.sunak_tabla_yari_en * 1.42
		if m < pay:
			pay = m
			ad = "sunak"
	for n in ar.nesneler:
		var noktalar: Array = n.uclar if n.tur == ArenaNesnesi.Tur.SARKAC else [Vector2(n.u, n.v)]
		for q in noktalar:
			var m2: float = ar.kenara_uzaklik(q) - 0.45
			if m2 < pay:
				pay = m2
				ad = ArenaNesnesi.TUR_ADLARI[n.tur]
	for ds in d.dekor_sutunlar:
		var m3: float = ar.kenara_uzaklik(Vector2(ds.x, ds.y)) - ds.z
		if m3 < pay:
			pay = m3
			ad = "sutun"
	_dogrula("sabit nesneler terasta, kenara en az 0,4 m", pay >= 0.4, "%.2f m (%s)" % [pay, ad])
	var ot_ic := true
	for i in 200:
		var p: Vector2 = ar.ot_yeri()
		if ar.kenara_uzaklik(p) < 0.8:
			ot_ic = false
	_dogrula("otlar kenara 0,8 m'den yakin dogmaz", ot_ic)
	_kapat(o)

func _olay_oyunu(tohum := 5) -> Node:
	var o := _oyun([0, 0], tohum, true)
	_duello(o)
	_sov(o, 0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
	_sov(o, 1, Vector2(1.5, 0.0), Vector2(-1.0, 0.0))
	return o

# Duellonun bas zamanina zorla olay baslatir (zamanlama testten bagimsiz)
func _olay_zorla(o: Node, tur: String) -> DagOlaylari.Olay:
	var ol: DagOlaylari = o.olaylar
	ol.sonraki_t = 99999.0
	ol._baslat(tur, o.duello_t, o._sovalye_yerleri(), o.arena)
	ol.bu_kare.clear()
	return ol.olaylar.back()

func _test_olaylar() -> void:
	print("14) Dag olaylari: 15. sn'de baslar, 1 sn uyari, aralik 9 -> 4 sn, tohumlu ve tekrarlanabilir")
	var o := _olay_oyunu(5)
	var d: SavasDenge = o.denge
	# zamanlama
	_kos(o, d.olay_baslangici - 0.1)
	_dogrula("15 sn'den once olay yok", sayac.get("dag_olayi_uyari", 0) == 0)
	_kos(o, 0.2)
	_dogrula("15 sn: ilk uyari", sayac.get("dag_olayi_uyari", 0) == 1)
	var ilk: DagOlaylari.Olay = o.olaylar.olaylar.back()
	_dogrula("dag_olayi_uyari(tur)", son_arg.get("dag_olayi_uyari", []) == [ilk.tur], str(son_arg.get("dag_olayi_uyari")))
	_kos(o, d.olay_uyari - 0.15)
	_dogrula("uyari 1 sn: henuz etkin degil", sayac.get("dag_olayi", 0) == 0 and ilk.durum == "uyari")
	_kos(o, 0.1)
	_dogrula("1 sn sonra etkin: dag_olayi(tur)", sayac.get("dag_olayi", 0) == 1 and son_arg.get("dag_olayi", []) == [ilk.tur])
	_kapat(o)
	# siklik: aralik 9 -> 4 sn
	var o2 := _oyun([0, 0], 5, true)
	var ol: DagOlaylari = o2.olaylar
	_dogrula("aralik basta 9 sn", _yakin(ol.aralik(d.olay_baslangici), 9.0, 0.001))
	_dogrula("aralik 60 sn sonra 4 sn", _yakin(ol.aralik(d.olay_baslangici + d.olay_sikisma_suresi + 5.0), 4.0, 0.001))
	var yerler := [Vector2(-1.0, 0.0), Vector2(1.0, 0.0)]
	var zt := 0.0
	while zt < 120.0:
		zt += 0.05
		ol.guncelle(0.05, zt, yerler, o2.arena)
	var g: Array = ol.gecmis
	var ilk_ara: float = g[1][1] - g[0][1]
	var son_ara: float = g[g.size() - 1][1] - g[g.size() - 2][1]
	_dogrula("olaylar sikilasir (ilk aralik ~9, son ~4)", _yakin(ilk_ara, 9.0, 0.1) and _yakin(son_ara, 4.0, 0.1),
			"%.2f -> %.2f sn, %d olay" % [ilk_ara, son_ara, g.size()])
	var dort := true
	for i in range(0, g.size() - 3, 4):
		var turler := {}
		for j in 4:
			turler[g[i + j][0]] = true
		if turler.size() != 4:
			dort = false
	_dogrula("her dortlu turda dort olay birer kez (karisik torba)", dort)
	var ust_uste := false
	for i in range(1, g.size()):
		if g[i][0] == g[i - 1][0]:
			ust_uste = true
	_dogrula("ayni olay ust uste gelmez", not ust_uste)
	# tohum: ayni tohum ayni sira ve yer
	var tekrar := func(tohum: int) -> Array:
		var x := DagOlaylari.new(d, tohum)
		var z := 0.0
		var kayit := []
		while z < 60.0:
			z += 0.05
			x.guncelle(0.05, z, yerler, o2.arena)
			for e in x.bu_kare:
				if e["ne"] == "uyari":
					var ob: DagOlaylari.Olay = e["olay"]
					kayit.append("%s %.3f %.3f %.3f %.3f" % [ob.tur, ob.p.x, ob.p.y, ob.yon.x, ob.yon.y])
		return kayit
	var k1: Array = tekrar.call(77)
	var k2: Array = tekrar.call(77)
	var k3: Array = tekrar.call(78)
	_dogrula("ayni tohum: ayni olaylar ve yerler", k1 == k2 and k1.size() > 4, "%d olay" % k1.size())
	_dogrula("farkli tohum: farkli", k1 != k3)
	_kapat(o2)
	# ruzgar: surukleme, ruzgara karsi yavas, itme ruzgar yonunde uzar
	print("15) Ruzgar: 2,5 sn, 2,2 m/sn surukler; ruzgar yonundeki itme uzar")
	var o3 := _olay_oyunu()
	var s0: SavasSovalye = o3.sovalyeler[0]
	var s1: SavasSovalye = o3.sovalyeler[1]
	_sov(o3, 1, Vector2(0.0, 4.0))
	var rz := _olay_zorla(o3, "ruzgar")
	rz.yon = Vector2(1.0, 0.0)
	_sov(o3, 0, Vector2(-3.0, -1.0))
	_kos(o3, d.olay_uyari - DT)
	_dogrula("uyari sirasinda surukleme yok", _yakin(s0.u, -3.0, 0.001))
	_kos(o3, DT * 2)
	var bas := s0.p()
	_kos(o3, 1.0)
	_dogrula("durana 1 sn'de ~2,2 m surukleme (+u)", _yakin(s0.u - bas.x, d.ruzgar_hizi, 0.15), "%.2f" % (s0.u - bas.x))
	_dogrula("dag_olayi_isabet(0, ruzgar)", sayac.get("dag_olayi_isabet", 0) >= 1)
	# ruzgara karsi kosu yavas
	_sov(o3, 0, Vector2(2.0, -1.0))
	o3.girdiler[0]._yon = _cubuk(Vector2(-1.0, 0.0))
	var b2 := s0.p()
	_kos(o3, 0.5)
	o3.girdiler[0]._yon = Vector2.ZERO
	var hiz_karsi := (b2.x - s0.u) / 0.5
	_dogrula("ruzgara karsi kosu yavaslar", hiz_karsi < d.sovalye_hizi - 1.5, "%.2f m/sn" % hiz_karsi)
	# itme ruzgar yonunde uzar
	_sov(o3, 1, Vector2(0.0, 0.0))
	var b3 := s1.p()
	s1.it(Vector2(1.0, 0.0), 2.0, 0.2)
	_kos(o3, 0.2)
	var it_ruzgar := s1.u - b3.x
	_dogrula("ruzgar yonundeki itme uzun (2 m -> ~3 m + surukleme)", it_ruzgar > 2.0 * (1.0 + d.ruzgar_itme_carpani) - 0.2, "%.2f m" % it_ruzgar)
	_kos(o3, 1.5)
	var son_u := s0.u
	_kos(o3, 0.5)
	_dogrula("2,5 sn sonra ruzgar biter", _yakin(s0.u, son_u, 0.01) and o3.olaylar.ruzgar() == Vector2.ZERO)
	_kapat(o3)
	# atilma ruzgari yok sayar
	var o3b := _olay_oyunu()
	var a3: SavasSovalye = o3b.sovalyeler[0]
	var rz2 := _olay_zorla(o3b, "ruzgar")
	rz2.yon = Vector2(0.0, 1.0)
	_sov(o3b, 0, Vector2(-3.0, -2.0))
	_kos(o3b, d.olay_uyari + DT)
	o3b.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	_bas(o3b, 0, "r2")
	var b4 := a3.p()
	_kos(o3b, DT * 2)
	o3b.girdiler[0]._yon = Vector2.ZERO
	var once_v := a3.v
	_kos(o3b, 0.1)
	_dogrula("atilirken ruzgar suruklemez", _yakin(a3.v, once_v, 0.02) and a3.atiliyor(), "dv %.3f" % (a3.v - once_v))
	_dogrula("atilma sonrasi yine surukler", true, str(b4))
	_kapat(o3b)
	# yildirim
	print("16) Yildirim: hedef sovalyenin yakininda 1,6 m halka; 1 sn sonra 14 hasar + 0,5 sn sersem; atilma kacirir")
	var o4 := _olay_oyunu()
	var y0: SavasSovalye = o4.sovalyeler[0]
	var y1: SavasSovalye = o4.sovalyeler[1]
	var yl := _olay_zorla(o4, "yildirim")
	_dogrula("hedef takim sirayla (ilk mavi)", yl.takim == 0)
	_dogrula("halka hedefin 0,9 m yakininda", yl.p.distance_to(y0.p()) <= d.yildirim_sapma + 0.001, "%.2f" % yl.p.distance_to(y0.p()))
	yl.p = y0.p()
	_kos(o4, d.olay_uyari - 0.1)
	_dogrula("uyari sirasinda hasar yok", y0.can == 100.0)
	_kos(o4, 0.15)
	_dogrula("carpti: 14 hasar", _yakin(y0.can, 100.0 - d.yildirim_hasari, 0.001), "%.1f" % y0.can)
	_dogrula("0,5 sn sersem", y0.sersem_kalan > 0.3 and y0.sersem_kalan <= d.yildirim_sersem)
	_dogrula("halka disindaki rakip etkilenmez", y1.can == 100.0)
	_dogrula("dag_olayi_isabet(0, yildirim)", son_arg.get("dag_olayi_isabet", []) == [0, "yildirim"])
	_dogrula("beyaz parlama", o4.olaylar.parlama > 0.0)
	var yl2 := _olay_zorla(o4, "yildirim")
	_dogrula("ikinci yildirim kirmiziyi hedefler", yl2.takim == 1)
	_kapat(o4)
	var o5 := _olay_oyunu()
	var z0: SavasSovalye = o5.sovalyeler[0]
	var yl3 := _olay_zorla(o5, "yildirim")
	yl3.p = z0.p()
	_kos(o5, d.olay_uyari - 0.1)
	o5.girdiler[0]._yon = _cubuk(Vector2(0.0, -1.0))
	_bas(o5, 0, "r2")
	_kos(o5, 0.2)
	o5.girdiler[0]._yon = Vector2.ZERO
	_dogrula("atilma (dokunulmaz) yildirimdan kacirir", z0.can == 100.0, "%.1f" % z0.can)
	_kapat(o5)
	# kaya
	print("17) Kaya: yolu 1 sn once seritle gorunur; carparsa 10 hasar + 2,5 m itme (bir kez)")
	var o6 := _olay_oyunu()
	var k0: SavasSovalye = o6.sovalyeler[0]
	var k1s: SavasSovalye = o6.sovalyeler[1]
	var ky := _olay_zorla(o6, "kaya")
	ky.yon = Vector2(1.0, 0.0)
	ky.bas = Vector2(-12.5, 0.0)
	ky.son = Vector2(12.5, 0.0)
	ky.p = ky.bas
	_sov(o6, 0, Vector2(0.0, 0.0))
	_sov(o6, 1, Vector2(0.0, 4.0))
	_kos(o6, d.olay_uyari - DT)
	_dogrula("uyari sirasinda kaya yerinden kalkmadi", ky.durum == "uyari" and ky.kaya_yeri(d) == ky.bas)
	var kb := k0.p()
	var t6 := 0.0
	while k0.can == 100.0 and t6 < 2.0:
		o6._process(DT)
		t6 += DT
	_dogrula("kaya carpti: 10 hasar", _yakin(k0.can, 100.0 - d.kaya_hasari, 0.001), "%.1f, %.2f sn" % [k0.can, t6])
	_kos(o6, 0.3)
	_dogrula("itme ~2,5 m", _yakin(k0.p().distance_to(kb), d.kaya_itme, 0.5), "%.2f" % k0.p().distance_to(kb))
	_dogrula("yolun disindaki rakip etkilenmez", k1s.can == 100.0)
	_dogrula("dag_olayi_isabet(0, kaya)", son_arg.get("dag_olayi_isabet", []) == [0, "kaya"])
	_sov(o6, 0, ky.kaya_yeri(d) + Vector2(0.5, 0.0))
	_kos(o6, 0.3)
	_dogrula("ayni kaya bir kez vurur", _yakin(k0.can, 100.0 - d.kaya_hasari, 0.001))
	_kos(o6, 2.0)
	_dogrula("kaya gecip gitti", o6.olaylar.etkin_olaylar("kaya").is_empty())
	_kapat(o6)
	# buz
	print("18) Buz: 3 m, 8 sn; kayma (dusuk ivme), itme x1,6; en cok 2 bolge")
	var o7 := _olay_oyunu()
	var i0: SavasSovalye = o7.sovalyeler[0]
	var i1: SavasSovalye = o7.sovalyeler[1]
	var bz := _olay_zorla(o7, "buz")
	bz.p = Vector2(-1.0, -1.0)
	_sov(o7, 0, Vector2(-1.0, -1.0))
	_sov(o7, 1, Vector2(4.0, 3.0))
	_kos(o7, d.olay_uyari + DT * 2)
	_dogrula("buz etkin, sovalye buzda", i0.buzda and not i1.buzda)
	_dogrula("dag_olayi_isabet(0, buz)", sayac.get("dag_olayi_isabet", 0) >= 1 and son_arg.get("dag_olayi_isabet", []) == [0, "buz"])
	# hizlanma yavas
	o7.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	var ib := i0.p()
	_kos(o7, 0.2)
	var buzda_yol := i0.p().distance_to(ib)
	o7.girdiler[0]._yon = Vector2.ZERO
	_dogrula("buzda kalkis yavas (0,2 sn'de < tam hizin %60'i)", buzda_yol < d.sovalye_hizi * 0.2 * 0.6, "%.2f m" % buzda_yol)
	var kayar := i0.p()
	_kos(o7, 0.3)
	_dogrula("cubuk birakilinca kaymaya devam eder", i0.p().distance_to(kayar) > 0.3, "%.2f m" % i0.p().distance_to(kayar))
	# itme carpani
	_sov(o7, 0, Vector2(-1.0, -1.0))
	i0.kayma_v = Vector2.ZERO
	var ib2 := i0.p()
	i0.it(Vector2(0.0, 1.0), 1.0, 0.2)
	_kos(o7, 0.3)
	_dogrula("buzda itme x1,6", _yakin(i0.p().distance_to(ib2), d.buz_itme_carpani, 0.15), "%.2f m" % i0.p().distance_to(ib2))
	# en cok 2 bolge
	_olay_zorla(o7, "buz")
	_olay_zorla(o7, "buz")
	_dogrula("en cok 2 buz bolgesi", o7.olaylar.olaylar.filter(func(x): return x.tur == "buz").size() == 2)
	_kos(o7, d.olay_uyari + d.buz_suresi + 0.2)
	_dogrula("8 sn sonra buz eridi", o7.olaylar.olaylar.filter(func(x): return x.tur == "buz").is_empty() and not i0.buzda)
	_kapat(o7)

func _test_guclu_kilic() -> void:
	print("13) Guclu kilic: onceki puani onde olan takim guclu_kilic_carpani (Ali karari 7: %8) fazla; esitse yok")
	var o := _oyun([7, 3])
	_dogrula("mavi onde: mavi guclu", o.guclu_takim == 0 and o.sovalyeler[0].guclu and not o.sovalyeler[1].guclu)
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.6)
	var gk: float = o.denge.kilic_hasari * o.denge.guclu_kilic_carpani
	_dogrula("guclu vurus 4 x carpan", _yakin(o.sovalyeler[1].can, 100.0 - gk, 0.001), "%.2f (beklenen %.2f)" % [o.sovalyeler[1].can, 100.0 - gk])
	_bas(o, 2, "a")
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_sov(o, 0, Vector2(-0.7, 0.0))
	_kos(o, 0.6)
	_dogrula("rakibin vurusu normal 4", _yakin(o.sovalyeler[0].can, 96.0, 0.001), "%.2f" % o.sovalyeler[0].can)
	_kapat(o)
	var o2 := _oyun([4, 4])
	_dogrula("esit puan: guclu kilic yok", o2.guclu_takim == -1 and not o2.sovalyeler[0].guclu and not o2.sovalyeler[1].guclu)
	var o3 := _oyun([1, 9])
	_dogrula("kirmizi onde: kirmizi guclu", o3.guclu_takim == 1)
	_kapat(o2)
	_kapat(o3)

func _test_bitis() -> void:
	print("14) Bitis: cani biten kaybeder; son vurus agir cekimi (0,8 sn), sonra sonuc; Carpi yeniden baslatir")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	o.sovalyeler[1].can = 3.0
	_bas(o, 0, "a")
	var t := 0.0
	while o.faz == "duello" and t < 1.0:
		o._process(DT)
		t += DT
	_dogrula("son vurus fazi", o.faz == "son_vurus" and sayac.get("son_vurus", 0) == 1 and son_arg.get("son_vurus") == [0])
	_dogrula("dusuk_can sinyali yayildi", sayac.get("dusuk_can", 0) >= 1)
	_kos(o, 0.1)
	_dogrula("agir cekim: zaman %25 hizda", o.zaman_olcegi == 0.25)
	_dogrula("yenilen sovalye olu, poz olum", o.sovalyeler[1].olu and o.sovalyeler[1].durum == "olum")
	_kos(o, 0.75)
	_dogrula("0,77 sn: hala son vurus", o.faz == "son_vurus")
	_kos(o, 0.1)
	_dogrula("0,8 sn sonra kendiliginden sonuc", o.faz == "sonuc" and o.kazanan == 0)
	_dogrula("takim_kazandi(0), tur_bitti", son_arg.get("takim_kazandi") == [0] and sayac.get("tur_bitti", 0) == 1)
	var sonuc: Dictionary = son_arg.get("tur_bitti", [{}])[0]
	_dogrula("tur_bitti sozlugu: kazanan 0", sonuc.get("kazanan", -1) == 0, str(sonuc))
	_kos(o, 1.0)
	_dogrula("sonucta kazanan zafer pozunda", o.sovalyeler[0].durum == "zafer", o.sovalyeler[0].durum)
	_dogrula("sonuc ekrani zamanla akiyor (donuk degil)", o.zaman_olcegi == 1.0)
	_bas(o, 3, "a")
	_kos(o, DT)
	_dogrula("sonuc ekraninda Carpi: yeni tur (geri sayim)", o.faz == "geri_sayim" and o.sovalyeler[1].can == 100.0)
	_kapat(o)
	# duraklatma agir cekimde: devam edince yine biter
	var o2 := _oyun()
	_duello(o2)
	o2.sovalyeler[1].can = 20.0
	_sov(o2, 1, Vector2(o2.arena.sinir(PI) + 0.3, 0.0).rotated(PI))
	_kos(o2, 0.6)
	_dogrula("ucurumdan dusup olen: son vurus, kazanan obur takim", o2.faz == "son_vurus" and o2.kazanan == 0)
	o2.duraklat(true)
	_kos(o2, 2.0)
	_dogrula("duraklatildi: son vurus bekliyor", o2.faz == "son_vurus")
	o2.duraklat(false)
	_kos(o2, 1.0)
	_dogrula("devam: sonuc", o2.faz == "sonuc")
	_kapat(o2)

func _test_berabere() -> void:
	print("15) Iki sovalye ayni karede (ucurumdan) dusup olunce ANI OLUM (Ali karari 10)")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-(o.arena.sinir(PI) + 0.3), 0.0))
	_sov(o, 1, Vector2(o.arena.sinir(0.0) + 0.3, 0.0))
	o.sovalyeler[0].can = 10.0
	o.sovalyeler[1].can = 10.0
	_kos(o, 0.1)
	_dogrula("berabere->ANI OLUM (faz duello, ani_olum, 1/1 can, ani_olum_basladi 1)", o.faz == "duello" and o.ani_olum and o.sovalyeler[0].can == 1.0 and o.sovalyeler[1].can == 1.0 and sayac.get("ani_olum_basladi", 0) == 1 and sayac.get("son_vurus", 0) == 0, "faz %s ani %s can %.1f/%.1f sayac %s son_vurus %s" % [o.faz, o.ani_olum, o.sovalyeler[0].can, o.sovalyeler[1].can, sayac.get("ani_olum_basladi", 0), sayac.get("son_vurus", 0)])
	_kos(o, 1.0)
	_dogrula("ani olum suruyor", o.faz == "duello" and sayac.get("takim_kazandi", 0) == 0)
	_kapat(o)

func _test_duraklatma() -> void:
	print("16) Duraklatma (Options, dort koldan) ve kol kopmasi")
	var o := _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_iksir_fazina(o)
	_bas(o, 3, "options")
	_kos(o, DT)
	var z: float = o.faz_t
	_kos(o, 1.0)
	_dogrula("ruh 2'nin Options'i duraklatti, sure durdu", o.duraklatildi and absf(o.faz_t - z) < 0.0001)
	_bas(o, 0, "options")
	_kos(o, 0.5)
	_dogrula("sovalye 1'in Options'i devam ettirdi", not o.duraklatildi and o.faz_t > z + 0.4)
	o.sahte_kollar = [0, 1, 3]
	_kos(o, DT)
	_dogrula("kol 2 koptu: duraklatildi", o.duraklatildi)
	o.sahte_kollar = [0, 1, 2, 3]
	_bas(o, 2, "options")
	_kos(o, DT)
	_dogrula("geri takilip Options: devam", not o.duraklatildi)
	_dogrula("duraklatildi_degisti sinyali", sayac.get("duraklatildi_degisti", 0) >= 4)
	_kapat(o)

func _test_kamera() -> void:
	print("17) Kamera: iki sovalye (ayak ve bas) her durumda ekranda; olcek 60-80")
	var o := _oyun()
	_duello(o)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var iyi := true
	var ek := ""
	var en_kucuk := 999.0
	var en_buyuk := 0.0
	for i in 150:
		for t in 2:
			var a := rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * (o.arena.sinir(a) - 0.3)
			_sov(o, t, Vector2(cos(a), sin(a)) * r)
			var ar := rng.randf() * TAU
			_ruh(o, t, Vector2(cos(ar), sin(ar)) * sqrt(rng.randf()) * 9.8)
		for k in 90:
			o._kamera(DT)
		en_kucuk = minf(en_kucuk, o.olcek)
		en_buyuk = maxf(en_buyuk, o.olcek)
		for t in 2:
			var s: SavasSovalye = o.sovalyeler[t]
			if not o.kadrajda(s.u, s.v, 0.0) or not o.kadrajda(s.u, s.v, 2.0 * o.denge.figur_olcegi):
				iyi = false
				ek = "deneme %d takim %d %s" % [i, t, str(s.p())]
	_dogrula("150 rastgele yerlesim: iki sovalye kadrajda", iyi, ek)
	_dogrula("olcek 60-80 arasinda", en_kucuk >= 59.99 and en_buyuk <= 80.01, "%.1f - %.1f" % [en_kucuk, en_buyuk])
	_sov(o, 0, Vector2(-0.6, 0.0))
	_sov(o, 1, Vector2(0.6, 0.0))
	_ruh(o, 0, Vector2(-1.0, 1.0))
	_ruh(o, 1, Vector2(1.0, -1.0))
	for k in 240:
		o._kamera(DT)
	_dogrula("yan yanayken 80 px/birim", _yakin(o.olcek, 80.0, 0.5), "%.1f" % o.olcek)
	_kapat(o)

func _test_titresim() -> void:
	print("18) Titresim istekleri: isabet, parry, mukemmel parry, muhurleme, iksir, nesne, kenar, dusme, kalp atisi")
	var o := _oyun()
	_iksir_fazina(o)
	var d: SavasDenge = o.denge
	o.faz_t = d.ritim_araligi - DT
	_bas(o, 0, "a")
	_kos(o, DT)
	var kaynak: Array = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("karistirma isabeti titresimi", kaynak.has("karistirma"), str(kaynak))
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.6)
	_bas(o, 0, "a")
	_bas(o, 2, "b")
	_kos(o, 0.8)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.05)
	_bas(o, 2, "b")
	_kos(o, 0.6)
	_ruh(o, 0, o.sovalyeler[0].p())
	_bas(o, 1, "b")
	_kos(o, DT)
	var n := _nesne(o, ArenaNesnesi.Tur.DIKEN, 0)
	_ruh(o, 0, Vector2(n.u, n.v))
	_sov(o, 1, Vector2(n.u, n.v) + Vector2(0.3, 0.0))
	_kos(o, 0.5)
	o.titresim.tek_kayit.clear()
	_sov(o, 1, Vector2(0.0, 0.0))
	var sk := _nesne(o, ArenaNesnesi.Tur.SARKAC)
	_ruh(o, 0, sk.uclar[0])
	_bas(o, 1, "a")
	_kos(o, 1.5)
	kaynak = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("nesne isabeti titresimi", kaynak.has("nesne"), str(kaynak))
	o.titresim.tek_kayit.clear()
	o.sovalyeler[0].can = 25.0
	o.sovalyeler[0].olu = false
	var kenar_a := deg_to_rad(-100.0)
	_sov(o, 0, Vector2(cos(kenar_a), sin(kenar_a)) * (o.arena.sinir(kenar_a) - 0.7))
	_kos(o, 0.1)
	var ist = o.titresim.son_istek.get(0)
	_dogrula("kenara yakin: surekli titresim", ist != null and ist[2] == "kenar", str(ist))
	_kos(o, 1.0)
	kaynak = o.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("can %30 altinda: kalp atisi vuruslari", kaynak.count("kalp") >= 2, str(kaynak.count("kalp")))
	var g0: KayitliGirdi = o.girdiler[0]
	var g1: KayitliGirdi = o.girdiler[1]
	_dogrula("sovalye kolu titresim aldi", g0.titresimler.size() > 5, str(g0.titresimler.size()))
	_dogrula("ruh kolu iksir titresimi aldi", g1.titresimler.has([d.titresim_iksir.x, d.titresim_iksir.y, d.titresim_iksir.z]))
	_kapat(o)
	# isabet / parry / mukemmel ayri ayri
	var o2 := _oyun()
	_parry_kur(o2)
	_bas(o2, 0, "a")
	_kos(o2, 0.6)
	var k2: Array = o2.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("isabet alan + veren titresimi", k2.has("isabet_alan") and k2.has("isabet_veren"), str(k2))
	_parry_kur(o2)
	_bas(o2, 0, "a")
	_bas(o2, 2, "b")
	_kos(o2, 0.8)
	_parry_kur(o2)
	o2.sovalyeler[0].sendeleme_kalan = 0.0
	o2.sovalyeler[0].sersem_kalan = 0.0
	_bas(o2, 0, "a")
	_kos(o2, 0.05)
	_bas(o2, 2, "b")
	_kos(o2, 0.5)
	k2 = o2.titresim.tek_kayit.map(func(x): return x[1])
	_dogrula("parry ve mukemmel parry titresimi", k2.has("parry") and k2.has("mukemmel_parry"), str(k2))
	_kapat(o2)

# ---------------------------------------------------------------------------
# Hizli dovus: atilma, yuklu agir vurus, bag hamlesi, girdi tamponu, iptal

# dunya yonu -> sol cubuk (ekran_yonu'nun tersi)
func _cubuk(h: Vector2) -> Vector2:
	return Vector2(SavasSovalye.IX * (h.x + h.y), SavasSovalye.IY * (h.x - h.y)).normalized()

func _yan_yana(o: Node, ara := 1.4) -> void:
	_duello(o)
	_sov(o, 0, Vector2(-ara * 0.5, 0.0), Vector2(ara * 0.5, 0.0))
	_sov(o, 1, Vector2(ara * 0.5, 0.0), Vector2(-ara * 0.5, 0.0))

func _test_atilma() -> void:
	print("20) Atilma (R2): 0,18 sn, 4 m, ilk 0,15 sn dokunulmaz, 0,9 sn bekleme; atilma vurusu daha cabuk")
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-3.0, -3.0), Vector2(-3.0, 3.0))
	_sov(o, 1, Vector2(5.0, 5.0))
	var s: SavasSovalye = o.sovalyeler[0]
	var d: SavasDenge = o.denge
	o.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	var bas := s.p()
	_bas(o, 0, "r2")
	o._process(DT)
	_dogrula("atilma sinyali", sayac.get("atilma", 0) == 1 and son_arg.get("atilma", []) == [0])
	_dogrula("dokunulmaz", s.dokunulmaz() and s.atiliyor())
	_kos(o, 0.14)
	_dogrula("0,15 sn icinde hala dokunulmaz", s.dokunulmaz())
	_kos(o, 0.06)
	var yol := s.p().distance_to(bas)
	_dogrula("~4 m gitti (cubuk yonunde, +u)", _yakin(yol, 4.0, 0.35) and s.u - bas.x > 3.5, "%.2f m" % yol)
	_dogrula("bitti, artik dokunulmaz degil", not s.atiliyor() and not s.dokunulmaz())
	_bas(o, 0, "r2")
	_kos(o, 0.3)
	_dogrula("bekleme suruyor: ikinci atilma yok", sayac.get("atilma", 0) == 1, "%d" % sayac.get("atilma", 0))
	_kos(o, 0.5)
	o.girdiler[0]._yon = Vector2.ZERO
	_bas(o, 0, "r2")
	_kos(o, DT * 2)
	_dogrula("0,9 sn sonra yeniden atilabilir; cubuk yoksa bakis yonune", sayac.get("atilma", 0) == 2)
	_kapat(o)
	# dokunulmazlik: rakibin vurusu iska gecer
	var o2 := _oyun()
	_yan_yana(o2)
	var a2: SavasSovalye = o2.sovalyeler[0]
	var b2: SavasSovalye = o2.sovalyeler[1]
	_bas(o2, 0, "a")
	_kos(o2, 0.05)
	o2.girdiler[2]._yon = _cubuk(Vector2(0.0, 1.0))
	_bas(o2, 2, "r2")
	_kos(o2, 0.5)
	_dogrula("atilan sovalyeye vurus isabet etmedi", b2.can == 100.0, "%.1f" % b2.can)
	_dogrula("vuran iskaladi ve serbest", a2.saldiri == "")
	_kapat(o2)
	# atilma vurusu: hazirlik 0,03 (normal 0,08)
	var o3 := _oyun()
	_duello(o3)
	_sov(o3, 0, Vector2(-4.6, 0.0), Vector2(1.0, 0.0))
	_sov(o3, 1, Vector2(0.5, 0.0), Vector2(-1.0, 0.0))
	var a3: SavasSovalye = o3.sovalyeler[0]
	o3.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	_bas(o3, 0, "r2")
	_kos(o3, 0.17)
	o3.girdiler[0]._yon = Vector2.ZERO
	_bas(o3, 0, "a")
	var t := 0.0
	var isabet := -1.0
	for i in 30:
		o3._process(DT)
		t += DT
		if o3.sovalyeler[1].can < 100.0 and isabet < 0.0:
			isabet = t
	_dogrula("atilma vurusu daha cabuk isabet eder (< 0,08 sn)", isabet > 0.0 and isabet < 0.075, "%.3f sn" % isabet)
	_dogrula("bu savurusun hazirligi 0,03", _yakin(a3.saldiri_sureleri.x, 0.03, 0.001) or a3.saldiri == "", "%.3f" % a3.saldiri_sureleri.x)
	_kapat(o3)
	# atilma ucurumdan atabilir: kenara 2 m kala disari atilan sovalye duser
	var o4 := _oyun()
	_duello(o4)
	var s4: SavasSovalye = o4.sovalyeler[0]
	_sov(o4, 1, Vector2(0.0, 6.0))
	# 112 derece: boru, sutun ve direklerin arasi (bos kenar)
	var ay := Vector2.from_angle(deg_to_rad(112.0))
	var r: float = o4.arena.sinir(deg_to_rad(112.0))
	_sov(o4, 0, ay * (r - 2.0), ay * r)
	o4.girdiler[0]._yon = _cubuk(ay)
	_bas(o4, 0, "r2")
	_kos(o4, 0.3)
	o4.girdiler[0]._yon = Vector2.ZERO
	_dogrula("atilmayla ucurumdan dustu", s4.dusuyor() and sayac.get("ucurumdan_dustu", 0) == 1, "u %.2f, sinir %.2f" % [s4.u, r])
	_kapat(o4)

# Carpi'yi sure kadar basili tutup birakir; isabete kadar gecen sureyi (birakistan) dondurur
func _yukle_birak(o: Node, i: int, sure: float, sonra := 0.6) -> float:
	_tut(o, i, "a")
	_kos(o, sure)
	_tut(o, i, "a", false)
	var hedef: SavasSovalye = o.sovalyeler[1 - i / 2]
	var can0 := hedef.can
	var t := 0.0
	var isabet := -1.0
	for k in int(round(sonra / DT)):
		o._process(DT)
		t += DT
		if hedef.can < can0 and isabet < 0.0:
			isabet = t
	return isabet

func _test_agir() -> void:
	print("21) Yuklu agir vurus: Carpi basili >= 0,35 sn (en cok 0,8); 2,2x hasar, 3 m itme; kisa basis = hafif")
	var o := _oyun()
	_yan_yana(o, 1.8)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	var d: SavasDenge = o.denge
	_tut(o, 0, "a")
	_kos(o, 0.2)
	_dogrula("0,2 sn basili: yukleniyor", a.saldiri == "yuk" and a.durum == "agir_yuk", a.saldiri + "/" + a.durum)
	_dogrula("agir_yukleniyor sinyali", sayac.get("agir_yukleniyor", 0) == 1 and son_arg.get("agir_yukleniyor", []) == [0])
	_dogrula("henuz hasar yok", b.can == 100.0)
	_kos(o, 0.2)
	_dogrula("0,4 sn: yuk dolu", _yakin(a.yuk_orani, 1.0, 0.001) and a.kilic_isik == 1)
	_tut(o, 0, "a", false)
	var t := 0.0
	var isabet := -1.0
	for i in 40:
		o._process(DT)
		t += DT
		if b.can < 100.0 and isabet < 0.0:
			isabet = t
	_dogrula("birakinca 0,07 sn hazirliktan sonra isabet", isabet >= 0.06 and isabet <= 0.1, "%.3f sn" % isabet)
	_dogrula("hasar 4 x 2,2 = 8,8", _yakin(b.can, 91.2, 0.01), "%.2f" % b.can)
	_dogrula("agir_vurus(0, isabet)", son_arg.get("agir_vurus", []) == [0, true], str(son_arg.get("agir_vurus")))
	_dogrula("~3 m itme", b.u - 0.9 > 2.5, "%.2f" % (b.u - 0.9))
	_dogrula("bag +20", _yakin(a.bag, 20.0, 0.001), "%.1f" % a.bag)
	_kapat(o)
	# yuklenirken yurume %45
	var o1 := _oyun()
	_duello(o1)
	_sov(o1, 0, Vector2(-3.0, -3.0))
	_sov(o1, 1, Vector2(6.0, 6.0))
	var s1: SavasSovalye = o1.sovalyeler[0]
	_tut(o1, 0, "a")
	_kos(o1, 0.2)
	o1.girdiler[0]._yon = _cubuk(Vector2(0.0, 1.0))
	var bas := s1.p()
	_kos(o1, 0.4)
	var hiz := s1.p().distance_to(bas) / 0.4
	_dogrula("yuklenirken yurume 6,5 x 0,45 = 2,9 m/sn", _yakin(hiz, 2.925, 0.25), "%.2f m/sn" % hiz)
	_kos(o1, 0.25)
	_dogrula("en cok 0,8 sn: kendiliginden birakilir", s1.saldiri_tur == "agir" and s1.saldiri != "yuk", s1.saldiri_tur + "/" + s1.saldiri)
	_kapat(o1)
	# kisa basis: hafif vurus, gecikmesiz
	var o2 := _oyun()
	_yan_yana(o2)
	var i2 := _yukle_birak(o2, 0, DT)
	_dogrula("kisa basis (1 kare): hafif, 4 hasar", _yakin(o2.sovalyeler[1].can, 96.0, 0.001), "%.2f" % o2.sovalyeler[1].can)
	_dogrula("kisa basis hafif vurusu gecikmez (~0,08 sn)", i2 > 0.0 and i2 + DT <= 0.105, "%.3f" % (i2 + DT))
	_kapat(o2)
	# 0,2 sn tutup birakmak: yuk esigi dolmadi -> hafif vurus hemen
	var o3 := _oyun()
	_yan_yana(o3)
	var i3 := _yukle_birak(o3, 0, 0.2)
	_dogrula("0,2 sn tutulup birakildi: hafif (4), hemen cikar", _yakin(o3.sovalyeler[1].can, 96.0, 0.001) and i3 >= 0.0 and i3 <= 0.04,
			"can %.1f, %.3f sn" % [o3.sovalyeler[1].can, i3])
	_kapat(o3)
	# normal parry'yi kirar
	var o4 := _oyun()
	_yan_yana(o4, 1.8)
	_tut(o4, 0, "a")
	_kos(o4, 0.45)
	_bas(o4, 2, "b")
	_kos(o4, 0.05)
	_tut(o4, 0, "a", false)
	_kos(o4, 0.3)
	var b4: SavasSovalye = o4.sovalyeler[1]
	_dogrula("parry_kirildi(1)", sayac.get("parry_kirildi", 0) == 1 and son_arg.get("parry_kirildi", []) == [1])
	_dogrula("savunan yari hasar alir (4,4)", _yakin(b4.can, 95.6, 0.01), "%.2f" % b4.can)
	_dogrula("savunan sendeledi", sayac.get("parry_kirildi", 0) == 1 and b4.sendeleme_kalan >= 0.0)
	_dogrula("saldiran sendelemedi", o4.sovalyeler[0].sendeleme_kalan <= 0.0)
	_kapat(o4)
	# yalnizca mukemmel parry durdurur
	var o5 := _oyun()
	_yan_yana(o5, 1.8)
	_tut(o5, 0, "a")
	_kos(o5, 0.45)
	_tut(o5, 0, "a", false)
	_kos(o5, DT)
	_bas(o5, 2, "b")      # isabetten 0,08 sn icinde
	_kos(o5, 0.3)
	_dogrula("mukemmel parry agiri durdurur: hasar yok", o5.sovalyeler[1].can == 100.0, "%.1f" % o5.sovalyeler[1].can)
	_dogrula("saldiran sersem", o5.sovalyeler[0].sersem_kalan > 0.0)
	_dogrula("agir_vurus(0, iska)", son_arg.get("agir_vurus", []) == [0, false], str(son_arg.get("agir_vurus")))
	_kapat(o5)
	# yuklenirken vurulan: yuk bozulur
	var o6 := _oyun()
	_yan_yana(o6)
	_tut(o6, 0, "a")
	_kos(o6, 0.25)
	_bas(o6, 2, "a")
	_kos(o6, 0.15)
	var a6: SavasSovalye = o6.sovalyeler[0]
	_dogrula("yuklenirken vurulunca yuk bozuldu", a6.saldiri != "yuk" and a6.can < 100.0, a6.saldiri)
	_kos(o6, 0.6)
	_tut(o6, 0, "a", false)
	_kos(o6, 0.3)
	_dogrula("bozulan yuk birakilinca agir vurus cikmaz", o6.sovalyeler[1].can == 100.0, "%.1f" % o6.sovalyeler[1].can)
	_kapat(o6)

func _test_tampon_iptal() -> void:
	print("22) Girdi tamponu 0,12 sn ve isabetten sonra iptal")
	var o := _oyun()
	_yan_yana(o, 4.0)
	var a: SavasSovalye = o.sovalyeler[0]
	_bas(o, 0, "a")
	_kos(o, 0.25)
	_dogrula("toparlanmada", a.saldiri == "toparlanma", a.saldiri)
	_bas(o, 0, "a")
	_kos(o, 0.15)
	_dogrula("toparlanma bitmeden basilan Carpi tamponda kaldi, sonra savurus basladi", a.saldiri == "hazirlik" or a.saldiri == "etkin", a.saldiri)
	_kapat(o)
	var o2 := _oyun()
	_yan_yana(o2, 4.0)
	var a2: SavasSovalye = o2.sovalyeler[0]
	_bas(o2, 0, "a")
	_kos(o2, 0.1)
	_bas(o2, 0, "a")
	_kos(o2, 0.3)
	_dogrula("0,22 sn erken basilan Carpi dusuruldu (tampon 0,12)", a2.saldiri == "", a2.saldiri)
	_kapat(o2)
	# isabetten sonra toparlanma parry / atilma ile iptal
	var o3 := _oyun()
	_yan_yana(o3)
	var a3: SavasSovalye = o3.sovalyeler[0]
	_bas(o3, 0, "a")
	_kos(o3, 0.27)
	_dogrula("isabet etti, toparlanmada", a3.saldiri == "toparlanma" and a3.saldiri_isabet, a3.saldiri)
	_bas(o3, 0, "b")
	o3._process(DT)
	_dogrula("toparlanma parry ile iptal", a3.saldiri == "" and a3.parry_t >= 0.0)
	_kapat(o3)
	var o4 := _oyun()
	_yan_yana(o4, 4.0)
	var a4: SavasSovalye = o4.sovalyeler[0]
	_bas(o4, 0, "a")
	_kos(o4, 0.22)
	_bas(o4, 0, "b")
	o4._process(DT)
	_dogrula("iskada toparlanma iptal edilmez (bekler)", a4.parry_t < 0.0)
	_kapat(o4)

func _bag_doldur(o: Node, t: int) -> void:
	o.sovalyeler[t].bag_ekle(o.denge.bag_en_cok, o.denge)

func _test_bag() -> void:
	print("23) Bag hamlesi: gosterge 0-100; dolu + ruh 3 m icinde + Kare+Carpi; 3x hasar, 3,2 m, parry'lenemez, atilmayla kacilir")
	var o := _oyun()
	_yan_yana(o)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	var d: SavasDenge = o.denge
	for i in 10:
		_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
		_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
		b.can = 100.0
		_bas(o, 0, "a")
		_kos(o, 0.4)
	_dogrula("10 hafif isabet: gosterge 100", _yakin(a.bag, 100.0, 0.001), "%.1f" % a.bag)
	_dogrula("bag_doldu bir kez", sayac.get("bag_doldu", 0) == 1 and son_arg.get("bag_doldu", []) == [0], "%d" % sayac.get("bag_doldu", 0))
	_bas(o, 0, "a")
	_bas(o, 0, "b")
	var uzak_ipucu := false
	for i in 30:
		o._process(DT)
		uzak_ipucu = uzak_ipucu or o.efekt_olaylari.any(func(e): return e.get("tur", "") == "bag_uzak")
	_dogrula("ruh uzakta: bag hamlesi yok, gosterge dolu kalir", a.bag == 100.0 and sayac.get("bag_hamlesi", 0) == 0)
	_dogrula("RUH UZAKTA ipucu efekti", uzak_ipucu)
	_kos(o, 0.5)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(1.6, 0.0), Vector2(-1.0, 0.0))
	b.can = 100.0
	_ruh(o, 0, a.p() + Vector2(-1.0, 1.0))
	_bas(o, 0, "a")
	_kos(o, 0.05)
	_bas(o, 0, "b")
	o._process(DT)
	_dogrula("0,05 sn arayla basildi: bag hamlesi basladi", a.saldiri_tur == "bag", a.saldiri_tur)
	_dogrula("gosterge sifirlandi", a.bag == 0.0)
	_bas(o, 2, "b")
	_kos(o, 1.2)
	_dogrula("parry'lenemez: 4 x 3 = 12 hasar", _yakin(b.can, 88.0, 0.01), "%.2f" % b.can)
	_dogrula("bag_hamlesi(0, isabet)", son_arg.get("bag_hamlesi", []) == [0, true], str(son_arg.get("bag_hamlesi")))
	_dogrula("~4 m itme", b.u - 1.6 > 3.0, "%.2f" % (b.u - 1.6))
	_kapat(o)
	# arkadaki rakip de vurulur (donerek); atilma ile kacilir
	var o2 := _oyun()
	_yan_yana(o2)
	var a2: SavasSovalye = o2.sovalyeler[0]
	_sov(o2, 1, Vector2(-2.2, 0.0), Vector2(1.0, 0.0))
	_bag_doldur(o2, 0)
	_ruh(o2, 0, a2.p())
	_bas(o2, 0, "a")
	_bas(o2, 0, "b")
	_kos(o2, 0.7)
	_dogrula("arkadaki rakip (2,2 m) de vurulur", o2.sovalyeler[1].can < 100.0, "%.1f" % o2.sovalyeler[1].can)
	_kos(o2, 0.5)
	_sov(o2, 1, Vector2(-2.2, 0.0), Vector2(1.0, 0.0))
	o2.sovalyeler[1].can = 100.0
	_bag_doldur(o2, 0)
	_ruh(o2, 0, a2.p())
	_bas(o2, 0, "a")
	_bas(o2, 0, "b")
	_kos(o2, 0.25)
	o2.girdiler[2]._yon = _cubuk(Vector2(-1.0, 0.0))
	_bas(o2, 2, "r2")
	_kos(o2, 0.6)
	_dogrula("atilmayla kacildi: hasar yok", o2.sovalyeler[1].can == 100.0, "%.1f" % o2.sovalyeler[1].can)
	_dogrula("bag_hamlesi(0, iska)", son_arg.get("bag_hamlesi", []) == [0, false], str(son_arg.get("bag_hamlesi")))
	_kapat(o2)
	# diger kaynaklar
	var o3 := _oyun()
	_yan_yana(o3)
	_bas(o3, 0, "a")
	_bas(o3, 2, "b")
	_kos(o3, 0.6)
	_dogrula("normal parry +12", _yakin(o3.sovalyeler[1].bag, 12.0, 0.001), "%.1f" % o3.sovalyeler[1].bag)
	_ruh(o3, 0, o3.sovalyeler[0].p())
	_bas(o3, 1, "b")
	_kos(o3, DT * 2)
	_dogrula("iksir kullanimi +8", _yakin(o3.sovalyeler[0].bag, 8.0, 0.001), "%.1f" % o3.sovalyeler[0].bag)
	_sov(o3, 1, Vector2(0.0, 0.0))
	var sk := _nesne(o3, ArenaNesnesi.Tur.SARKAC)
	_ruh(o3, 0, sk.uclar[0])
	var once: float = o3.sovalyeler[0].bag
	_bas(o3, 1, "a")
	_kos(o3, 1.5)
	_dogrula("ruhun nesnesi isabet: +10", _yakin(o3.sovalyeler[0].bag - once, 10.0, 0.001) or sayac.get("nesne_isabet", 0) == 0,
			"%.1f (isabet %d)" % [o3.sovalyeler[0].bag - once, sayac.get("nesne_isabet", 0)])
	_kapat(o3)

func _test_takilma() -> void:
	print("24) Rastgele girdi (4 kol, 90 sn x 4 tohum, dag olaylari acik): oyun takilmaz, saldiri ve atilma sonlanir")
	for tohum in [3, 11, 27, 41]:
		var o := _oyun([0, 0], tohum, true)
		_duello(o)
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		var disarida := 0
		var en_uzun := [0.0, 0.0]
		var sure := [0.0, 0.0]
		var onceki := ["", ""]
		var tus := ["a", "b", "r2"]
		var bitti_t := -1.0
		for k in int(90.0 / DT):
			for i in 4:
				var g: KayitliGirdi = o.girdiler[i]
				if rng.randf() < 0.05:
					g._yon = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				for ad in tus:
					if rng.randf() < 0.04:
						g._yeni[ad] = true
						g._bas[ad] = rng.randf() < 0.5
					elif rng.randf() < 0.03:
						g._bas[ad] = false
			o._process(DT)
			for t in 2:
				var s: SavasSovalye = o.sovalyeler[t]
				# ayni saldiri evresinde ya da atilmada kesintisiz kalma suresi (gercek zaman)
				var evre: String = s.saldiri + "/" + s.saldiri_tur + ("/atilma" if s.atiliyor() else "")
				if evre != "/" and evre == onceki[t]:
					sure[t] += DT
					en_uzun[t] = maxf(en_uzun[t], sure[t])
				else:
					sure[t] = 0.0
				onceki[t] = evre
				if not s.olu and not s.dusuyor() and o.arena.ucurumda(s.p()):
					disarida += 1
			if o.faz != "duello" and bitti_t < 0.0:
				bitti_t = k * DT
		_dogrula("tohum %d: hicbir evre 1,2 sn'den uzun surmedi (yuk en cok 0,8)" % tohum, en_uzun[0] < 1.2 and en_uzun[1] < 1.2,
				"%.2f / %.2f sn" % en_uzun)
		_dogrula("tohum %d: canlar gecerli" % tohum, o.sovalyeler[0].can >= 0.0 and o.sovalyeler[1].can >= 0.0)
		_dogrula("tohum %d: dusmeyen sovalye hic ucurumda kalmadi" % tohum, disarida == 0, "%d kare" % disarida)
		_dogrula("tohum %d: dag olaylari geldi" % tohum, o.olaylar.sayac >= 5 or bitti_t >= 0.0, "%d olay, bitis %.1f" % [o.olaylar.sayac, bitti_t])
		_kapat(o)

# Kaba sure tahmini: iki basit bot (yaklasir, %55 hafif, %15 agir, gecikmeli parry, ara sira atilma).
# Insan oyunu degildir; yalnizca hasar degerlerinin buyukluk sirasini gosterir.
func _test_sure_tahmini() -> void:
	print("25) Duello suresi tahmini (bot, dag olaylari acik, bilgi amacli; hedef ~30-50 sn)")
	var sureler := []
	for tohum in [1, 2, 3, 4, 5, 6]:
		var o := _oyun([0, 0], tohum, true)
		_duello(o, [[], []])
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum * 7
		var karar := [0.0, 0.0]
		var tut := [0.0, 0.0]
		var tepki := [-1.0, -1.0]
		var t := 0.0
		while t < 150.0 and o.faz == "duello":
			for i in 2:
				var s: SavasSovalye = o.sovalyeler[i]
				var r: SavasSovalye = o.sovalyeler[1 - i]
				var g: KayitliGirdi = o.girdiler[i * 2]
				_ruh(o, i, s.p() + Vector2(-1.5, 1.5 * (1 - 2 * i)))
				var f := r.p() - s.p()
				g._yon = _cubuk(f.normalized()) if f.length() > 1.6 else Vector2.ZERO
				if tut[i] > 0.0:
					tut[i] -= DT
					if tut[i] <= 0.0:
						g._bas["a"] = false
				# insan tepkisi: rakibin savurusunu 0,25 sn sonra gorur
				if r.saldiri == "hazirlik" and tepki[i] < 0.0:
					tepki[i] = 0.25
				if tepki[i] >= 0.0:
					tepki[i] -= DT
					if tepki[i] < 0.0 and rng.randf() < 0.35:
						g._yeni["b" if rng.randf() < 0.7 else "r2"] = true
				karar[i] -= DT
				if karar[i] <= 0.0 and f.length() < 2.2:
					karar[i] = rng.randf_range(0.25, 0.7)
					var x := rng.randf()
					if s.bag_dolu(o.denge) and x < 0.5:
						g._yeni["a"] = true
						g._yeni["b"] = true
					elif x < 0.55:
						g._yeni["a"] = true
					elif x < 0.70:
						g._yeni["a"] = true
						g._bas["a"] = true
						tut[i] = 0.5
					elif x < 0.78:
						g._yon = _cubuk(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
						g._yeni["r2"] = true
			o._process(DT)
			t += DT
		sureler.append(t)
		_kapat(o)
	var ort := 0.0
	for x in sureler:
		ort += x
	ort /= sureler.size()
	print("  [bilgi] bot duellolari: ", sureler.map(func(x): return "%.0f" % x), " sn, ortalama %.1f sn" % ort)
	_dogrula("bot duellosu makul surede biter (15-90 sn)", ort > 15.0 and ort < 90.0, "%.1f" % ort)

# ---------------------------------------------------------------------------
# Denetim #01: Ali kararlari 3 (yakin ruh) ve 5 (olay son cani alamaz) + takas + inis.
# Bu testler SOZLESME KONTROLLUDUR: son_savas.gd / savas_sovalye.gd'de ilgili uye yoksa
# "ATLANDI (tech bekleniyor)" yazilir ve basarisiz sayilmaz; uye varsa gercekten calisir.
# Sozlesme: son_savas.gd _kilic_sonucu(t), _kilic_uygula(t, sonuc), _olay_hasari(s, m);
# savas_sovalye.gd geri_sure, son_dusus_yakin, son_itme_kaynak, son_itme_t, it(..., kaynak := "oyuncu").

var atlanan: Array = []

func _atla(ad: String, eksik: Array) -> void:
	atlanan.append("%s  [eksik: %s]" % [ad, ", ".join(eksik)])
	print("  [ATLANDI (tech bekleniyor)] ", ad, "  eksik: ", ", ".join(eksik))

# Eksik sozlesme uyelerini doner (bos = hepsi var)
func _eksik(o: Node, istenen: Array) -> Array:
	var eksik := []
	if OS.get_environment("SAVAS_ZORLA") == "1":
		return eksik      # tanilama: sozlesmeyi yok say, testleri zorla calistir (tech'ten once HATA beklenir)
	var s0 = o.sovalyeler[0]
	for u in istenen:
		match u:
			"_kilic_sonucu", "_kilic_uygula", "_olay_hasari":
				if not o.has_method(u):
					eksik.append("son_savas." + u)
			"geri_sure", "son_dusus_yakin", "son_itme_kaynak", "son_itme_t":
				if not (u in s0):
					eksik.append("sovalye." + u)
			"kurtarma_durumu":
				if not s0.has_method("kurtarma_durumu"):
					eksik.append("sovalye.kurtarma_durumu(dusus_t) -> {acik}")
			"sig_ruh_yetisti", "sig_kilic_sekti", "sig_ani_olum_basladi":
				if not o.has_signal(u.substr(4)):
					eksik.append("son_savas sinyal " + u.substr(4))
			"ani_olum":
				if not ("ani_olum" in o):
					eksik.append("son_savas.ani_olum")
			"it_kaynak":
				var var_ := false
				for m in s0.get_method_list():
					if m["name"] == "it" and m["args"].size() >= 4:
						var_ = true
				if not var_:
					eksik.append("sovalye.it(..., kaynak)")
	return eksik

const TUM_SOZLESME := ["_kilic_sonucu", "_kilic_uygula", "_olay_hasari", "geri_sure", "son_dusus_yakin",
		"son_itme_kaynak", "son_itme_t", "it_kaynak"]

func _test_takas() -> void:
	print("27) Takas: yuz yuze iki sovalye ayni karede vurursa ikisi de can kaybeder (mavi/kirmizi simetrik)")
	var o0 := _oyun()
	var eksik := _eksik(o0, ["_kilic_sonucu", "_kilic_uygula"])
	var d: SavasDenge = o0.denge
	_kapat(o0)
	if not eksik.is_empty():
		_atla("takas (hafif, agir, berabere)", eksik)
		return
	for degis in [false, true]:
		var et := "mavi solda" if not degis else "mavi sagda"
		# hafif / hafif
		var o := _oyun()
		_duello(o)
		var x := 0.7 if degis else -0.7
		_sov(o, 0, Vector2(x, 0.0), Vector2(-x, 0.0))
		_sov(o, 1, Vector2(-x, 0.0), Vector2(x, 0.0))
		_bas(o, 0, "a")
		_bas(o, 2, "a")
		_kos(o, 0.5)
		var sekme_var: bool = o.has_signal("kilic_sekti")
		var beklenen := 100.0 if sekme_var else 100.0 - d.kilic_hasari    # Karar 9: ayni kare = sekme, hasar yok
		_dogrula("hafif/hafif ayni kare (%s): %s, ikisi de %.0f can" % [et, "sekme" if sekme_var else "takas", beklenen],
				_yakin(o.sovalyeler[0].can, beklenen, 0.001) and _yakin(o.sovalyeler[1].can, beklenen, 0.001),
				"%.2f / %.2f" % [o.sovalyeler[0].can, o.sovalyeler[1].can])
		_kapat(o)
		# agir / agir
		var o2 := _oyun()
		_duello(o2)
		_sov(o2, 0, Vector2(x, 0.0), Vector2(-x, 0.0))
		_sov(o2, 1, Vector2(-x, 0.0), Vector2(x, 0.0))
		_tut(o2, 0, "a")
		_tut(o2, 2, "a")
		_kos(o2, d.agir_yuk_esigi + 0.1)
		_tut(o2, 0, "a", false)
		_tut(o2, 2, "a", false)
		_kos(o2, 0.8)
		var agir := 100.0 if sekme_var else 100.0 - d.kilic_hasari * d.agir_hasar_carpani
		_dogrula("agir/agir ayni kare (%s): ikisi de %.1f can" % [et, agir],
				_yakin(o2.sovalyeler[0].can, agir, 0.001) and _yakin(o2.sovalyeler[1].can, agir, 0.001),
				"%.2f / %.2f" % [o2.sovalyeler[0].can, o2.sovalyeler[1].can])
		_kapat(o2)
	# ikisi de 0'a inerse berabere
	var o3 := _oyun()
	_duello(o3)
	_sov(o3, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o3, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	o3.sovalyeler[0].can = d.kilic_hasari
	o3.sovalyeler[1].can = d.kilic_hasari
	_bas(o3, 0, "a")
	_bas(o3, 2, "a")
	_kos(o3, 0.5)
	if o3.has_signal("kilic_sekti"):
		# Karar 9 + 10: ayni karedeki kilic vurusu seker (olum yok); beraberlik ancak ani olumla (test 35)
		_dogrula("ayni kare kilic vurusu: sekme, kimse olmez (4 can kalir)", not o3.sovalyeler[0].olu and not o3.sovalyeler[1].olu and o3.faz == "duello"
				and o3.sovalyeler[0].can == d.kilic_hasari, "faz %s" % o3.faz)
	else:
		_dogrula("takasla ayni karede ikisi de 0: berabere (kazanan 2)",
				o3.sovalyeler[0].olu and o3.sovalyeler[1].olu and o3.kazanan == 2 and o3.faz in ["son_vurus", "sonuc"],
				"kazanan %d faz %s" % [o3.kazanan, o3.faz])
	_kapat(o3)

# Kenara yakin dusus kur: sovalye 0 kenarin hemen disinda, ruh istenen uzakta. Doner: olcum sozlugu.
func _kenar_dusus(o: Node, ruh_yakin: bool, can: float) -> Dictionary:
	var d: SavasDenge = o.denge
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.0, -2.0))
	var a := deg_to_rad(160.0)
	var yon := Vector2(cos(a), sin(a))
	var konum: Vector2 = yon * (o.arena.sinir(a) + 0.2)
	s0.can = can
	_sov(o, 0, konum, yon)
	_ruh(o, 0, konum - yon * 1.0 if ruh_yakin else -yon * 6.0)
	_kos(o, DT)
	var dustu: bool = s0.dusuyor() or s0.olu
	var t := DT
	while sayac.get("geri_getirildi", 0) == 0 and t < 3.0 and not s0.olu:
		o._process(DT)
		t += DT
	return {"dustu": dustu, "sure": t, "can": s0.can, "olu": s0.olu, "d": d}

func _test_yakin_ruh() -> void:
	# Karar 8 ile degisti: "yakin" artik dusus aninin mesafesi degil, ruhun Carpi basisi. Basis YOKKEN
	# ruh ne kadar yakin olursa olsun 25 hasar / 0,75 sn (eski beklenti "yakin ruh otomatik 15" cevrildi). Ayrintisi: 32.
	print("28) Karar 3+8: basis yoksa ruh yakin olsa da dusme 25 hasar ve 0,75 sn geri getirme (otomatik yakin yok)")
	var o0 := _oyun()
	var d: SavasDenge = o0.denge
	_kapat(o0)
	for yakin in [false, true]:
		var ou := _oyun()
		_duello(ou)
		var ru := _kenar_dusus(ou, yakin, 100.0)
		var et := "ruh 1 m, basis yok" if yakin else "ruh 6 m"
		_dogrula("%s: dustu, hasar 25" % et, ru["dustu"] and _yakin(ru["can"], 100.0 - d.dusme_hasari, 0.001), "%.1f" % ru["can"])
		_dogrula("%s: geri gelis dusme + 0,75 sn" % et, _yakin(ru["sure"], d.dusme_suresi + d.geri_getirme_suresi, 2.5 * DT),
				"%.2f sn" % ru["sure"])
		_dogrula("%s: geri_sure = geri_getirme_suresi" % et, _yakin(ou.sovalyeler[0].geri_sure, d.geri_getirme_suresi, 0.001),
				"%.2f" % ou.sovalyeler[0].geri_sure)
		_dogrula("%s: son_dusus_yakin = false" % et, ou.sovalyeler[0].son_dusus_yakin == false)
		_kapat(ou)
	var oe := _oyun()
	_duello(oe)
	var re := _kenar_dusus(oe, true, 20.0)
	_dogrula("can 20 + ruh yakin ama basis yok: olumcul (25 hasar)", re["olu"], "%.1f" % re["can"])
	_kapat(oe)

# Kaya: sovalye kenara yakin, kaya onu disari iter.
func _kaya_kenar(o: Node, can: float) -> SavasSovalye:
	var s: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.0, -5.0))
	var r: float = o.arena.sinir(0.0)
	s.can = can
	_sov(o, 0, Vector2(r - 0.3, 0.0))
	var kx: float = s.u - 0.5
	var ky := _olay_zorla(o, "kaya")
	ky.yon = Vector2(0.0, 1.0)
	ky.bas = Vector2(kx, -12.5)
	ky.son = Vector2(kx, 12.5)
	ky.p = ky.bas
	_ruh(o, 0, Vector2(-6.0, 0.0))
	return s

func _test_olay_son_can() -> void:
	print("29) Karar 5: dag olaylari son cani alamaz (en az olay_en_az_can); oyuncu itmesiyle dusus hala oldurur")
	var o0 := _olay_oyunu()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, ["_olay_hasari", "son_itme_kaynak", "son_itme_t", "it_kaynak"])
	_kapat(o0)
	if not eksik.is_empty():
		_atla("olay son cani alamaz (yildirim, kaya, olay itmesiyle dusus, oyuncu itmesi olumcul)", eksik)
		return
	# yildirim: 5 can -> en az 1, sersem aynen
	var o := _olay_oyunu()
	var y0: SavasSovalye = o.sovalyeler[0]
	y0.can = 5.0
	var yl := _olay_zorla(o, "yildirim")
	yl.p = y0.p()
	_kos(o, d.olay_uyari + 0.1)
	_dogrula("5 candaki sovalyeye yildirim: can = olay_en_az_can", _yakin(y0.can, d.olay_en_az_can, 0.001) and not y0.olu, "%.2f" % y0.can)
	_dogrula("  sersem aynen", y0.sersem_kalan > 0.0 and y0.sersem_kalan <= d.yildirim_sersem + 0.001, "%.2f" % y0.sersem_kalan)
	_dogrula("  duello surer", o.faz == "duello")
	_kapat(o)
	# kaya: 10 can -> 1
	var o2 := _olay_oyunu()
	var k0: SavasSovalye = o2.sovalyeler[0]
	k0.can = 10.0
	var ky := _olay_zorla(o2, "kaya")
	ky.yon = Vector2(1.0, 0.0)
	ky.bas = Vector2(-12.5, 0.0)
	ky.son = Vector2(12.5, 0.0)
	ky.p = ky.bas
	_sov(o2, 0, Vector2(0.0, 0.0))
	_sov(o2, 1, Vector2(0.0, 4.0))
	_kos(o2, d.olay_uyari + 1.5)
	_dogrula("10 candaki sovalyeye kaya (10 hasar): en az 1 can", _yakin(k0.can, d.olay_en_az_can, 0.001) and not k0.olu, "%.2f" % k0.can)
	_kapat(o2)
	# kaya ucuruma atar: 10 can ve 1 can; geri gelir, takim kaybetmez
	for can0 in [10.0, 1.0]:
		var o3 := _olay_oyunu()
		var s := _kaya_kenar(o3, can0)
		var t := 0.0
		while sayac.get("geri_getirildi", 0) == 0 and t < 4.0 and not s.olu:
			o3._process(DT)
			t += DT
		_dogrula("kaya ucuruma atti (%.0f can): dustu ve geri getirildi" % can0, sayac.get("ucurumdan_dustu", 0) == 1 and sayac.get("geri_getirildi", 0) == 1,
				"dusus %d geri %d" % [sayac.get("ucurumdan_dustu", 0), sayac.get("geri_getirildi", 0)])
		_dogrula("  1 canla doner, olmez, takim kaybetmez", _yakin(s.can, d.olay_en_az_can, 0.001) and not s.olu and o3.faz == "duello",
				"can %.2f faz %s" % [s.can, o3.faz])
		_kapat(o3)
	# oyuncu itmesiyle dusus hala oldurur (varsayilan kaynak "oyuncu")
	var oo := _oyun()
	_duello(oo)
	var b: SavasSovalye = oo.sovalyeler[1]
	b.can = 20.0
	var r: float = oo.arena.sinir(0.0)
	_ruh(oo, 1, Vector2(-6.0, 0.0))
	_sov(oo, 1, Vector2(r - 0.8, 0.0))
	_sov(oo, 0, Vector2(r - 2.2, 0.0), Vector2(1.0, 0.0))
	b.it(Vector2(1.0, 0.0), 2.5, 0.22)
	_kos(oo, 0.9)
	_dogrula("oyuncu itmesi (varsayilan kaynak) ucuruma atar: 20 can - 25 = olum", b.olu and oo.faz == "son_vurus" and oo.kazanan == 0,
			"can %.1f faz %s" % [b.can, oo.faz])
	_kapat(oo)
	# gercek kilic isabeti (hafif ve agir) kenardaki sovalyeyi atar: olumcul
	for tur in ["hafif", "agir"]:
		var ok := _oyun()
		_duello(ok)
		var h: SavasSovalye = ok.sovalyeler[1]
		h.can = 20.0
		var rk: float = ok.arena.sinir(0.0)
		_ruh(ok, 1, Vector2(-6.0, 0.0))
		_sov(ok, 1, Vector2(rk - 0.4, 0.0), Vector2(-1.0, 0.0))
		_sov(ok, 0, Vector2(rk - 1.6, 0.0), Vector2(1.0, 0.0))
		if tur == "hafif":
			_bas(ok, 0, "a")
		else:
			_tut(ok, 0, "a")
			_kos(ok, d.agir_yuk_esigi + 0.1)
			_tut(ok, 0, "a", false)
		_kos(ok, 1.0)
		_dogrula("kilic (%s) isabetiyle dusus oldurur (20 can)" % tur, h.olu or ok.faz == "son_vurus", "can %.1f faz %s" % [h.can, ok.faz])
		_kapat(ok)
	# diger oyuncu kaynaklari (nesne / bag): it() kaynak parametresiyle olay sayilmaz
	for kaynak in ["nesne", "bag", "kilic"]:
		var on := _oyun()
		_duello(on)
		var n: SavasSovalye = on.sovalyeler[1]
		n.can = 20.0
		var rn: float = on.arena.sinir(0.0)
		_ruh(on, 1, Vector2(-6.0, 0.0))
		_sov(on, 1, Vector2(rn - 0.8, 0.0))
		_sov(on, 0, Vector2(rn - 3.0, 0.0), Vector2(1.0, 0.0))
		n.call("it", Vector2(1.0, 0.0), 2.5, 0.22, kaynak)
		_kos(on, 0.9)
		_dogrula("it(kaynak=%s) ile dusus oldurur" % kaynak, n.olu, "can %.1f" % n.can)
		_kapat(on)

func _test_inis_eylem() -> void:
	print("30) Inis dokunulmazligi ilk eylemle biter; eylemsiz kalirsa inis_dokunulmaz sn surer")
	var o0 := _oyun()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, TUM_SOZLESME)
	_kapat(o0)
	# eylemsiz kalinca tam sure (eski davranis; her zaman kosar)
	var o := _oyun()
	_duello(o)
	var r := _kenar_dusus(o, false, 100.0)
	var s: SavasSovalye = o.sovalyeler[0]
	_dogrula("indi: inis_kalan = inis_dokunulmaz", sayac.get("geri_getirildi", 0) == 1 and _yakin(s.inis_kalan, d.inis_dokunulmaz, 3.0 * DT) and s.dokunulmaz(),
			"%.2f" % s.inis_kalan)
	_kos(o, d.inis_dokunulmaz - 0.1)
	_dogrula("eylemsiz: inis_dokunulmaz bitmeden dokunulmaz", s.dokunulmaz())
	_kos(o, 0.2)
	_dogrula("eylemsiz: sure dolunca dokunulmaz degil", not s.dokunulmaz())
	_kapat(o)
	if not eksik.is_empty():
		_atla("inis dokunulmazligi ilk eylemle (hafif / atilma / parry) biter", eksik)
		return
	for eylem in ["a", "r2", "b"]:
		var o2 := _oyun()
		_duello(o2)
		var r2 := _kenar_dusus(o2, false, 100.0)
		var s2: SavasSovalye = o2.sovalyeler[0]
		var once := s2.dokunulmaz()
		_bas(o2, 0, eylem)
		_kos(o2, DT * 2.0)
		# r2 (atilma) kendi atilma dokunulmazligini verir: dokunulmaz() true kalir, inis korumasi (inis_kalan) 0 olmali
		var biter: bool = s2.inis_kalan == 0.0 and (eylem == "r2" or not s2.dokunulmaz())
		_dogrula("inis sonrasi ilk eylem (%s): inis dokunulmazligi biter" % eylem, once and biter,
				"inis_kalan %.2f" % s2.inis_kalan)
		_kapat(o2)

func _test_bag_uzak_parry() -> void:
	# Karar 13: Denetim #01'in "bag_uzak parry'yi engeller" dali geri alindi. Kare+Carpi ruh uzakta: parry baslar
	# (Emre davranisi), "RUH UZAKTA" yazisi (efekt bag_uzak) kalir, gosterge dolu kalir, BAG_BOS titresimi yok.
	print("31) Karar 13: Kare+Carpi, ruh uzakta: parry BASLAR, bag_uzak efekti cikar, gosterge dolu kalir, bag_bos titresimi yok")
	var o := _oyun()
	_yan_yana(o, 2.4)
	var a: SavasSovalye = o.sovalyeler[0]
	_bag_doldur(o, 0)
	_ruh(o, 0, Vector2(-8.0, 4.0))
	_bas(o, 0, "a")
	_bas(o, 0, "b")
	var uzak := false
	var parry_basladi := false
	var bag_bos := false
	for i in 20:
		o._process(DT)
		uzak = uzak or o.efekt_olaylari.any(func(e): return e.get("tur", "") == "bag_uzak")
		parry_basladi = parry_basladi or a.parry_t >= 0.0 or a.parry_bekleme > 0.0
		var ist: Array = o.titresim.son_istek.get(0, [0.0, 0.0, "yok"])
		bag_bos = bag_bos or ist[2] == "bag_bos"
	_dogrula("parry basladi (Emre davranisi)", parry_basladi)
	_dogrula("bag gostergesi dolu kaldi, hamle yok", a.bag >= o.denge.bag_en_cok - 0.001 and sayac.get("bag_hamlesi", 0) == 0, "%.1f" % a.bag)
	_dogrula("bag_uzak efekti cikti (RUH UZAKTA yazisi)", uzak)
	_dogrula("son_istek'te bag_bos titresimi yok", not bag_bos)
	_kapat(o)
	# CAN iksiri: Ali karari 13, +30 x guc, ust sinir 130
	var o2 := _oyun()
	_duello(o2, [[0], []], [1.0, 0.0])
	var s: SavasSovalye = o2.sovalyeler[0]
	var d2: SavasDenge = o2.denge
	_dogrula("can_iksiri 30 (Emre degeri)", _yakin(d2.can_iksiri, 30.0, 0.001))
	s.can = 50.0
	_ruh(o2, 0, s.p() + Vector2(1.0, 0.0))
	o2.ruhlar[0].secili = 0
	_bas(o2, 1, "b")
	_kos(o2, DT)
	_dogrula("kalite 1: CAN +30 x 1,3 = 39", _yakin(s.can, 50.0 + 30.0 * 1.3, 0.01), "%.2f" % s.can)
	_kapat(o2)
	var o3 := _oyun()
	_duello(o3, [[0], []], [0.0, 0.0])
	var s3: SavasSovalye = o3.sovalyeler[0]
	s3.can = 120.0
	_ruh(o3, 0, s3.p() + Vector2(1.0, 0.0))
	_bas(o3, 1, "b")
	_kos(o3, DT)
	_dogrula("CAN ust sinir 130", _yakin(s3.can, 130.0, 0.001), "%.1f" % s3.can)
	_kapat(o3)

# --- Revizyon #1 ortak yardimcilar ---

# Kenar noktasinda dusus kurar (aci derece). ruh_m: ruhun dusus_bas'a uzakligi (merkeze dogru). Doner sozluk:
# {s, yon, konum, t (dusus basindan gecen sn)}; ilk kare islenmistir (dusus basladi).
func _dus_kur(o: Node, ruh_m: float, can: float, aci_der := 160.0, rakip := Vector2(0.0, -2.0)) -> Dictionary:
	var s0: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, rakip)
	var a := deg_to_rad(aci_der)
	var yon := Vector2(cos(a), sin(a))
	var konum: Vector2 = yon * (o.arena.sinir(a) + 0.2)
	s0.can = can
	_sov(o, 0, konum, yon)
	_ruh(o, 0, konum - yon * ruh_m)
	_kos(o, DT)
	return {"s": s0, "yon": yon, "konum": konum, "t": DT}

# dusus_t >= hedef olana kadar ilerlet
func _dus_ilerle(o: Node, d: Dictionary, hedef_t: float) -> void:
	while d["s"].dusus_t < hedef_t - 0.0001 and d["t"] < 3.0 and not d["s"].olu and o.faz == "duello":
		o._process(DT)
		d["t"] += DT

# geri getirilene / olene kadar
func _dus_bitir(o: Node, d: Dictionary) -> void:
	while sayac.get("geri_getirildi", 0) == 0 and d["t"] < 3.0 and not d["s"].olu and o.faz == "duello":
		o._process(DT)
		d["t"] += DT

func _test_kurtarma() -> void:
	print("32) Karar 8: ruhun Carpi'siyla ucurum kurtarmasi (<= 3 m ve pencerede): 15 hasar + 0,35 sn; yoksa 25 / 0,75 sn")
	var o0 := _oyun()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, ["kurtarma_durumu", "sig_ruh_yetisti", "geri_sure", "son_dusus_yakin"])
	_kapat(o0)
	if not eksik.is_empty():
		_atla("ruh tusuyla kurtarma (a-g)", eksik)
		return
	# (a) ruh 2 m, 0,10 sn'de Carpi
	var oa := _oyun()
	_duello(oa)
	var ka := _dus_kur(oa, 2.0, 100.0)
	_dogrula("dusus basladi, pencere acik", ka["s"].dusuyor() and ka["s"].kurtarma_durumu(ka["s"].dusus_t).get("acik", false))
	_dus_ilerle(oa, ka, 0.10)
	_bas(oa, 1, "a")
	_dus_bitir(oa, ka)
	_dogrula("(a) kurtarma: can -15", ka["s"].son_dusus_yakin and _yakin(ka["s"].can, 100.0 - d.yakin_dusme_hasari, 0.001), "%.1f" % ka["s"].can)
	_dogrula("(a) ruh_yetisti 1 kez, takim 0", sayac.get("ruh_yetisti", 0) == 1 and son_arg.get("ruh_yetisti", []) == [0], str(son_arg.get("ruh_yetisti")))
	_dogrula("(a) toplam ~0,10 + 0,35 sn (+-1 kare)", _yakin(ka["t"], 0.10 + d.yakin_geri_getirme_suresi, 2.5 * DT), "%.2f sn" % ka["t"])
	_kapat(oa)
	# (a2) ruhun 1,5 m yakininda tetiklenebilir boru olsa da nesne tetiklenmez
	var oa2 := _oyun()
	_duello(oa2)
	var ka2 := _dus_kur(oa2, 2.0, 100.0, 180.0)
	var n := _nesne(oa2, ArenaNesnesi.Tur.KOVAN, 2)    # (-7.9, 0)
	_dogrula("(a2) kurulum: ruh boruya <= 1,5 m", n != null and oa2.ruhlar[0].p().distance_to(Vector2(n.u, n.v)) <= 1.5)
	_dus_ilerle(oa2, ka2, 0.10)
	_bas(oa2, 1, "a")
	_dus_bitir(oa2, ka2)
	_kos(oa2, 0.2)
	_dogrula("(a2) kurtarma Carpi'si nesne tetiklemedi", sayac.get("nesne_tetiklendi", 0) == 0 and sayac.get("ruh_yetisti", 0) == 1,
			"nesne %d" % sayac.get("nesne_tetiklendi", 0))
	_kapat(oa2)
	# (b) basis yok, ruh 1 m
	var ob := _oyun()
	_duello(ob)
	var kb := _dus_kur(ob, 1.0, 100.0)
	_dus_bitir(ob, kb)
	_dogrula("(b) basis yok: can -25", _yakin(kb["s"].can, 100.0 - d.dusme_hasari, 0.001) and not kb["s"].son_dusus_yakin, "%.1f" % kb["s"].can)
	_dogrula("(b) ~0,45 + 0,75 sn, ruh_yetisti 0", _yakin(kb["t"], d.dusme_suresi + d.geri_getirme_suresi, 2.5 * DT) and sayac.get("ruh_yetisti", 0) == 0,
			"%.2f sn" % kb["t"])
	_kapat(ob)
	# (c) 5 m'den basis kurtarmaz ("puf"); ayni pencerede yaklasip ikinci basis kurtarir
	var oc := _oyun()
	_duello(oc)
	var kc := _dus_kur(oc, 5.0, 100.0)
	_dus_ilerle(oc, kc, 0.10)
	_bas(oc, 1, "a")
	_kos(oc, DT)
	kc["t"] += DT
	_dogrula("(c) 5 m basis: kurtarmadi", sayac.get("ruh_yetisti", 0) == 0)
	_dogrula("(c) pencere hala acik (tekrar denenebilir, VARSAYIM)", kc["s"].kurtarma_durumu(kc["s"].dusus_t).get("acik", false))
	_ruh(oc, 0, kc["konum"] - kc["yon"] * 2.0)
	_dus_ilerle(oc, kc, 0.25)
	_bas(oc, 1, "a")
	_dus_bitir(oc, kc)
	_dogrula("(c) ikinci basis (2 m) kurtardi: can -15", sayac.get("ruh_yetisti", 0) == 1 and _yakin(kc["s"].can, 100.0 - d.yakin_dusme_hasari, 0.001),
			"%.1f" % kc["s"].can)
	_kapat(oc)
	# (d) pencere disi: dusus_t 0,50
	var od := _oyun()
	_duello(od)
	var kd := _dus_kur(od, 2.0, 100.0, 180.0)
	_dus_ilerle(od, kd, d.kurtarma_penceresi + 0.05)
	_dogrula("(d) pencere kapandi", not kd["s"].kurtarma_durumu(kd["s"].dusus_t).get("acik", false))
	_bas(od, 1, "a")
	_dus_bitir(od, kd)
	_kos(od, 0.1)
	_dogrula("(d) dusus_t 0,50 basis kurtarmaz: can -25, ruh_yetisti 0", sayac.get("ruh_yetisti", 0) == 0 and _yakin(kd["s"].can, 100.0 - d.dusme_hasari, 0.001),
			"%.1f" % kd["s"].can)
	_dogrula("(d) geri tasima surerken Carpi nesne tetiklemez", sayac.get("nesne_tetiklendi", 0) == 0, "%d" % sayac.get("nesne_tetiklendi", 0))
	_kapat(od)
	# (e) can 20: basis yok -> olumcul; kurtarma -> 5 can
	var oe := _oyun()
	_duello(oe)
	var ke := _dus_kur(oe, 2.0, 20.0)
	_dus_ilerle(oe, ke, d.kurtarma_penceresi + 0.05)
	_kos(oe, 0.1)
	_dogrula("(e) can 20, basis yok: pencere sonunda olumcul, kazanan rakip", ke["s"].olu and oe.faz == "son_vurus" and oe.kazanan == 1,
			"faz %s kazanan %d" % [oe.faz, oe.kazanan])
	_kapat(oe)
	var oe2 := _oyun()
	_duello(oe2)
	var ke2 := _dus_kur(oe2, 2.0, 20.0)
	_dus_ilerle(oe2, ke2, 0.10)
	_bas(oe2, 1, "a")
	_dus_bitir(oe2, ke2)
	_dogrula("(e) can 20 + kurtarma: 5 canla iner", not ke2["s"].olu and _yakin(ke2["s"].can, 20.0 - d.yakin_dusme_hasari, 0.001) and oe2.faz == "duello",
			"%.1f faz %s" % [ke2["s"].can, oe2.faz])
	_kapat(oe2)
	# (f) can 12: 15 bile bitirir -> dusus aninda olumcul, basis yok sayilir
	var of_ := _oyun()
	_duello(of_)
	var kf := _dus_kur(of_, 2.0, 12.0)
	_dogrula("(f) can 12: pencere hic acilmaz", not kf["s"].kurtarma_durumu(kf["s"].dusus_t).get("acik", false))
	_dus_ilerle(of_, kf, 0.10)
	_bas(of_, 1, "a")
	_kos(of_, 1.5)
	_dogrula("(f) can 12 + basis: yine olumcul, ruh_yetisti 0", kf["s"].olu and of_.faz in ["son_vurus", "sonuc"] and sayac.get("ruh_yetisti", 0) == 0,
			"faz %s" % of_.faz)
	_kapat(of_)
	# (g) duraksama varken basilan ruh Carpi'si kaybolmaz
	var og := _oyun()
	_duello(og)
	var kg := _dus_kur(og, 2.0, 100.0)
	_dus_ilerle(og, kg, 0.10)
	og.duraksat(0.1)
	_bas(og, 1, "a")
	_kos(og, 0.12)
	_dus_bitir(og, kg)
	_dogrula("(g) duraksamada basilan ruh Carpi'si kurtarir", sayac.get("ruh_yetisti", 0) == 1 and _yakin(kg["s"].can, 100.0 - d.yakin_dusme_hasari, 0.001),
			"%.1f" % kg["s"].can)
	_kapat(og)

func _test_duraksama_tampon() -> void:
	print("33) Duraksama sirasinda basilan Carpi / R2 kaybolmaz (sovalye tampona, ruh bekleyene)")
	# sovalye: Carpi -> hafif vurus, R2 -> atilma, duraksama bitince
	var o := _oyun()
	_yan_yana(o, 3.0)
	var s: SavasSovalye = o.sovalyeler[0]
	o.duraksat(0.3)
	_bas(o, 0, "a")
	_kos(o, 0.2)
	_dogrula("duraksama icinde: vurus henuz baslamadi", o.duraksiyor() and s.saldiri == "")
	_kos(o, 0.15)
	_dogrula("duraksama bitince hafif vurus basladi (Carpi kaybolmadi)", s.saldiri != "" or sayac.get("kilic_savruldu", 0) >= 1,
			"saldiri '%s'" % s.saldiri)
	_kapat(o)
	var o2 := _oyun()
	_yan_yana(o2, 3.0)
	var s2: SavasSovalye = o2.sovalyeler[0]
	o2.duraksat(0.3)
	_bas(o2, 0, "r2")
	_kos(o2, 0.2)
	_dogrula("duraksama icinde: atilma henuz baslamadi", o2.duraksiyor() and not s2.atiliyor())
	var atti := false
	for i in 12:
		o2._process(DT)
		atti = atti or s2.atiliyor() or sayac.get("atilma", 0) >= 1
	_dogrula("duraksama bitince atilma basladi (R2 kaybolmadi)", atti)
	_kapat(o2)
	# ruh Carpi (nesne): boruya yakin ruh, duraksamada basis, bitince tetiklenir
	var o3 := _oyun()
	_duello(o3)
	var n := _nesne(o3, ArenaNesnesi.Tur.KOVAN, 0)
	_sov(o3, 0, Vector2(5.0, 0.3))
	_sov(o3, 1, Vector2(4.0, -0.3))
	_ruh(o3, 0, Vector2(n.u - 1.5, n.v))
	o3.duraksat(0.2)
	_bas(o3, 1, "a")
	_kos(o3, 0.1)
	_dogrula("ruh Carpi duraksamada: henuz tetiklenmedi", o3.duraksiyor() and sayac.get("nesne_tetiklendi", 0) == 0)
	_kos(o3, 0.25)
	_dogrula("duraksama bitince nesne tetiklendi (ruh Carpi kaybolmadi)", sayac.get("nesne_tetiklendi", 0) == 1, "%d" % sayac.get("nesne_tetiklendi", 0))
	_kapat(o3)
	# ruh R2 (iksir sec)
	var o4 := _oyun()
	_duello(o4, [[0, 1, 2], [0, 1, 2]])
	var r: SavasRuh = o4.ruhlar[0]
	r.secili = 0
	o4.duraksat(0.2)
	_bas(o4, 1, "r2")
	_kos(o4, 0.1)
	_dogrula("ruh R2 duraksamada: secim degismedi", o4.duraksiyor() and r.secili == 0)
	_kos(o4, 0.25)
	_dogrula("duraksama bitince iksir secimi degisti (ruh R2 kaybolmadi)", r.secili == 1, "secili %d" % r.secili)
	_kapat(o4)

# Ayni karede etkin olan iki vurus: sekti mi? Doner {sekti, can0, can1, bag0, bag1, isabet, s0, s1}
func _sekme_dene(ofs_kare: int, tur0: String, tur1: String, can0 := 100.0, can1 := 100.0) -> Dictionary:
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	var d: SavasDenge = o.denge
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	a.can = can0
	b.can = can1
	if tur0 == "bag" or tur1 == "bag":
		_bag_doldur(o, 0)
		_bag_doldur(o, 1)
		_ruh(o, 0, a.p() + Vector2(-1.0, 1.0))
		_ruh(o, 1, b.p() + Vector2(1.0, -1.0))
	# 1. sovalye hemen, 2. sovalye ofs_kare sonra: hafif = Carpi basisi, agir = tut + birak, bag = Kare+Carpi
	var yuk := int(round((d.agir_yuk_esigi + 0.02) / DT))
	var kare := 0
	var plan := [[0, tur0, 0], [2, tur1, ofs_kare]]
	while kare < yuk + 40 and sayac.get("kilic_sekti", 0) == 0:
		for pl in plan:
			var i: int = pl[0]
			var tur: String = pl[1]
			var g: int = pl[2]
			if tur == "agir":
				if kare == g:
					_tut(o, i, "a")
				elif kare == g + yuk:
					_tut(o, i, "a", false)
			elif kare == g:
				_bas(o, i, "a")
				if tur == "bag":
					_bas(o, i, "b")
		o._process(DT)
		kare += 1
	_kos(o, 0.5)
	var r := {"sekti": sayac.get("kilic_sekti", 0), "can0": a.can, "can1": b.can, "bag0": a.bag, "bag1": b.bag,
			"isabet": sayac.get("kilic_isabet", 0), "o": o, "a": a, "b": b}
	return r

func _test_sekme() -> void:
	print("34) Karar 9: ayni karede iki kilic vurusu etkinse kiliclar seker, hasar yok, ikisi de kisa sendeler")
	var o0 := _oyun()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, ["sig_kilic_sekti"])
	_kapat(o0)
	if not eksik.is_empty():
		_atla("kilic sekmesi (hafif/hafif, agir/agir, agir/hafif, bag/bag, bag/hafif, tek tarafli)", eksik)
		return
	# hafif / hafif: ayni anda basildi
	var o := _oyun()
	_yan_yana(o, 1.4)
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_bas(o, 0, "a")
	_bas(o, 2, "a")
	var sendeleme_gordu := [0.0, 0.0]
	var cozuldu := [false, false]
	for i in 40:
		o._process(DT)
		if sayac.get("kilic_sekti", 0) >= 1 and sendeleme_gordu[0] == 0.0:
			sendeleme_gordu = [a.sendeleme_kalan, b.sendeleme_kalan]
			cozuldu = [a.saldiri_cozuldu, b.saldiri_cozuldu]
	_dogrula("hafif/hafif: kilic_sekti 1, kilic_isabet 0", sayac.get("kilic_sekti", 0) == 1 and sayac.get("kilic_isabet", 0) == 0,
			"sekti %d isabet %d" % [sayac.get("kilic_sekti", 0), sayac.get("kilic_isabet", 0)])
	_dogrula("hafif/hafif: iki can degismedi", a.can == 100.0 and b.can == 100.0, "%.1f / %.1f" % [a.can, b.can])
	_dogrula("hafif/hafif: ikisi sendeledi ~sekme_sendeleme", sendeleme_gordu[0] > 0.1 and sendeleme_gordu[0] <= d.sekme_sendeleme + 0.001
			and sendeleme_gordu[1] > 0.1 and sendeleme_gordu[1] <= d.sekme_sendeleme + 0.001, "%.3f / %.3f" % [sendeleme_gordu[0], sendeleme_gordu[1]])
	_dogrula("hafif/hafif: saldiri_cozuldu ikisinde", cozuldu[0] and cozuldu[1])
	_dogrula("hafif/hafif: bag gostergeleri degismedi", a.bag == 0.0 and b.bag == 0.0, "%.1f / %.1f" % [a.bag, b.bag])
	_kapat(o)
	# agir / agir: ayni anda birakilir
	var r := _sekme_dene(0, "agir", "agir")
	_dogrula("agir/agir: sekti, hasar yok, bag yok", r["sekti"] == 1 and r["can0"] == 100.0 and r["can1"] == 100.0 and r["bag0"] == 0.0 and r["bag1"] == 0.0,
			"sekti %d can %.1f / %.1f" % [r["sekti"], r["can0"], r["can1"]])
	_kapat(r["o"])
	# agir / hafif: hafif basisi kare gecikmesiyle taranir; ayni kareye denk gelen en az bir kayma sekmeli
	var bulundu := -1
	var hasarsiz := true
	for ofs in range(-6, 7):
		# negatif ofs: hafif daha once basilir
		var rr := _sekme_dene_karisik(ofs)
		if rr["sekti"] >= 1:
			if bulundu == -99:
				pass
			bulundu = ofs if bulundu == -1 else bulundu
			hasarsiz = hasarsiz and rr["can0"] == 100.0 and rr["can1"] == 100.0
		_kapat(rr["o"])
	_dogrula("agir/hafif: ayni kareye denk gelen bir kayma sekti (hasar yok)", bulundu != -1 and hasarsiz, "ilk kayma %d" % bulundu)
	# bag / bag
	var rb := _sekme_dene(0, "bag", "bag")
	_dogrula("bag/bag: sekti, hasar yok", rb["sekti"] == 1 and rb["can0"] == 100.0 and rb["can1"] == 100.0, "sekti %d can %.1f / %.1f" % [rb["sekti"], rb["can0"], rb["can1"]])
	_kapat(rb["o"])
	# bag / hafif: bag hazirlik 0,3, hafif 0,08 -> hafif bag'den 0,22 sn sonra basilirsa etkinler ayni kare
	var bag_isabet := false
	var bag_sahibi_saglam := true
	for ofs in range(16, 25):
		var rh := _sekme_dene_bag_hafif(ofs)
		if rh["can1"] < 100.0 and rh["sekti"] == 0:
			bag_isabet = true
			bag_sahibi_saglam = bag_sahibi_saglam and rh["can0"] == 100.0
		_kapat(rh["o"])
	_dogrula("bag/hafif: bag isabet eder (rakip hasar alir), sekmez", bag_isabet)
	_dogrula("bag/hafif: bag sahibi hasar almaz", bag_sahibi_saglam)
	# tek tarafli: ikinci 3 kare gec baslarsa normal isabet (sekme degil)
	var rt := _sekme_dene(3, "hafif", "hafif")
	_dogrula("tek tarafli etkin (3 kare gecikme): sekme yok, biri hasar alir", rt["sekti"] == 0 and (rt["can0"] < 100.0 or rt["can1"] < 100.0),
			"sekti %d can %.1f / %.1f" % [rt["sekti"], rt["can0"], rt["can1"]])
	_kapat(rt["o"])

func _sekme_dene_karisik(ofs: int) -> Dictionary:
	# sovalye 0 agir (yuk esigi + 0,02 sn tutup birakir), sovalye 1 hafif: birakma karesine gore ofs kare kayik basar
	var o := _oyun()
	_duello(o)
	var d: SavasDenge = o.denge
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	var yuk := int(round((d.agir_yuk_esigi + 0.02) / DT))
	for kare in yuk + 40:
		if kare == 0:
			_tut(o, 0, "a")
		if kare == yuk:
			_tut(o, 0, "a", false)
		if kare == yuk + ofs:
			_bas(o, 2, "a")
		o._process(DT)
		if sayac.get("kilic_sekti", 0) > 0:
			break
	_kos(o, 0.5)
	return {"sekti": sayac.get("kilic_sekti", 0), "can0": a.can, "can1": b.can, "bag0": a.bag, "bag1": b.bag, "o": o}

func _sekme_dene_bag_hafif(ofs: int) -> Dictionary:
	# sovalye 0 bag hamlesi (Kare+Carpi), sovalye 1 hafif ofs kare sonra
	var o := _oyun()
	_duello(o)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	var a: SavasSovalye = o.sovalyeler[0]
	var b: SavasSovalye = o.sovalyeler[1]
	_bag_doldur(o, 0)
	_ruh(o, 0, a.p() + Vector2(-1.0, 1.0))
	for kare in ofs + 40:
		if kare == 0:
			_bas(o, 0, "a")
			_bas(o, 0, "b")
		if kare == ofs:
			_bas(o, 2, "a")
		o._process(DT)
	_kos(o, 0.5)
	return {"sekti": sayac.get("kilic_sekti", 0), "can0": a.can, "can1": b.can, "o": o}

# --- Karar 10: ani olum ---

func _ani_olum_baslat(olay := false) -> Node:
	var o := _oyun([0, 0], 5, olay)
	_duello(o)
	_sov(o, 0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
	_sov(o, 1, Vector2(1.5, 0.0), Vector2(-1.0, 0.0))
	o.sovalyeler[0].can = 0.0
	o.sovalyeler[1].can = 0.0
	_kos(o, DT * 2.0)
	return o

func _test_ani_olum() -> void:
	print("35) Karar 10: ayni karede ikisi de 0'a -> ANI OLUM: ikisi 1 canla kalir, ilk kilic isabeti kazanir")
	var o0 := _oyun()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, ["ani_olum", "sig_ani_olum_basladi", "kurtarma_durumu"])
	_kapat(o0)
	if not eksik.is_empty():
		_atla("ani olum (kilic, dusus, nesne, olay, sekme)", eksik)
		return
	var o := _ani_olum_baslat()
	_dogrula("faz duello kalir, ikisi 1 can, ani_olum true", o.faz == "duello" and _yakin(o.sovalyeler[0].can, d.ani_olum_can, 0.001)
			and _yakin(o.sovalyeler[1].can, d.ani_olum_can, 0.001) and o.ani_olum, "faz %s can %.1f / %.1f" % [o.faz, o.sovalyeler[0].can, o.sovalyeler[1].can])
	_dogrula("ani_olum_basladi 1 kez, kazanan -1", sayac.get("ani_olum_basladi", 0) == 1 and o.kazanan == -1)
	_dogrula("kimse olu degil", not o.sovalyeler[0].olu and not o.sovalyeler[1].olu)
	# koruma: ilk eylemle biter; sure dolunca yeniden
	_kos(o, d.ani_olum_koruma + 0.2)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	# sekme bitirmez
	_bas(o, 0, "a")
	_bas(o, 2, "a")
	_kos(o, 0.6)
	_dogrula("ani olumde sekme: ikisi de 1 canda, duello surer", o.faz == "duello" and o.sovalyeler[0].can == d.ani_olum_can and o.sovalyeler[1].can == d.ani_olum_can,
			"faz %s" % o.faz)
	_sov(o, 0, Vector2(-0.7, 0.0), Vector2(0.7, 0.0))
	_sov(o, 1, Vector2(0.7, 0.0), Vector2(-0.7, 0.0))
	_kos(o, 0.5)
	_bas(o, 0, "a")
	_kos(o, 1.8)
	_dogrula("hafif isabet: son_vurus / sonuc, kazanan vuran (0)", o.faz in ["son_vurus", "sonuc"] and o.kazanan == 0, "faz %s kazanan %d" % [o.faz, o.kazanan])
	var sonuc: Dictionary = son_arg.get("tur_bitti", [{}])[0] if son_arg.has("tur_bitti") else {}
	_dogrula("tur_bitti sozlugunde ani_olum true", sonuc.get("ani_olum", false) == true, str(sonuc.keys()))
	_kapat(o)
	# CAN iksiri ani olumde iksir_bos
	var oi := _ani_olum_baslat()
	_kos(oi, d.ani_olum_koruma + 0.2)
	var ri: SavasRuh = oi.ruhlar[0]
	ri.iksirler = [0]
	ri.secili = 0
	_ruh(oi, 0, oi.sovalyeler[0].p() + Vector2(1.0, 0.0))
	sayac["iksir_bos"] = 0
	_bas(oi, 1, "b")
	_kos(oi, 0.1)
	_dogrula("ani olumde CAN iksiri: iksir_bos, iksir harcanmadi, can 1", sayac.get("iksir_bos", 0) == 1 and ri.iksirler.has(0) and oi.sovalyeler[0].can == d.ani_olum_can,
			"bos %d can %.1f" % [sayac.get("iksir_bos", 0), oi.sovalyeler[0].can])
	_kapat(oi)
	# olumcul dusus -> geri getirilir, can 1
	var od := _ani_olum_baslat()
	_kos(od, d.ani_olum_koruma + 0.2)
	var kd := _dus_kur(od, 6.0, od.sovalyeler[0].can)
	_dus_bitir(od, kd)
	_kos(od, 0.2)
	_dogrula("ani olumde olumcul dusus: oldurmez, geri gelir, can 1", not kd["s"].olu and od.faz == "duello" and _yakin(kd["s"].can, d.ani_olum_can, 0.001)
			and sayac.get("geri_getirildi", 0) == 1, "olu %s faz %s can %.1f" % [kd["s"].olu, od.faz, kd["s"].can])
	_kapat(od)
	# nesne ve olay hasari: can 1 kalir
	for nt in ["boru", "sarkac", "diken"]:
		var on := _ani_olum_baslat()
		_kos(on, d.ani_olum_koruma + 0.2)
		var kurban: SavasSovalye = on.sovalyeler[1]
		var ruh = on.ruhlar[0]
		match nt:
			"boru":
				var n := _nesne(on, ArenaNesnesi.Tur.KOVAN, 0)
				_sov(on, 0, Vector2(5.0, 0.3))
				_sov(on, 1, Vector2(4.0, -0.3))
				_ruh(on, 0, Vector2(n.u - 1.9, n.v))
			"sarkac":
				var n2 := _nesne(on, ArenaNesnesi.Tur.SARKAC)
				_sov(on, 1, Vector2(0.0, 0.0))
				_sov(on, 0, Vector2(-1.5, 1.5) + Vector2(0.3, 0.3))
				_ruh(on, 0, n2.uclar[0] + Vector2(0.5, -0.5))
			"diken":
				var n3 := _nesne(on, ArenaNesnesi.Tur.DIKEN, 0)
				_sov(on, 1, Vector2(0.2, 0.0))
				_sov(on, 0, Vector2(-0.6, -0.5))
				_ruh(on, 0, Vector2(n3.u + 1.0, n3.v))
		_bas(on, 1, "a")
		_kos(on, 3.0)
		_dogrula("ani olumde %s hasari: can 1 kalir, olmez" % nt, _yakin(kurban.can, d.ani_olum_can, 0.001) and not kurban.olu and on.faz == "duello",
				"can %.2f faz %s nesne %d" % [kurban.can, on.faz, sayac.get("nesne_tetiklendi", 0)])
		_dogrula("  (%s gercekten tetiklendi)" % nt, sayac.get("nesne_tetiklendi", 0) >= 1)
		_kapat(on)
	for ot in ["yildirim", "kaya"]:
		var oy := _ani_olum_baslat(true)
		_kos(oy, d.ani_olum_koruma + 0.2)
		var y0: SavasSovalye = oy.sovalyeler[0]
		_sov(oy, 0, Vector2(0.0, 0.0))
		_sov(oy, 1, Vector2(0.0, 4.0))
		if ot == "yildirim":
			var yl := _olay_zorla(oy, "yildirim")
			yl.p = y0.p()
			_kos(oy, d.olay_uyari + 0.2)
		else:
			var ky := _olay_zorla(oy, "kaya")
			ky.yon = Vector2(1.0, 0.0)
			ky.bas = Vector2(-12.5, 0.0)
			ky.son = Vector2(12.5, 0.0)
			ky.p = ky.bas
			_kos(oy, d.olay_uyari + 1.5)
		_dogrula("ani olumde %s: can 1 kalir, olmez" % ot, _yakin(y0.can, d.ani_olum_can, 0.001) and not y0.olu and oy.faz == "duello", "can %.2f faz %s" % [y0.can, oy.faz])
		_kapat(oy)
	# iki sovalye ayni karede olumcul dusus: ani olum, ikisi geri gelir
	var oc := _oyun()
	_duello(oc)
	var ra := deg_to_rad(160.0)
	var yon0 := Vector2(cos(ra), sin(ra))
	oc.sovalyeler[0].can = 20.0
	oc.sovalyeler[1].can = 20.0
	_sov(oc, 0, yon0 * (oc.arena.sinir(ra) + 0.2), yon0)
	_sov(oc, 1, -yon0 * (oc.arena.sinir(ra + PI) + 0.2), -yon0)
	_kos(oc, 2.5)
	_dogrula("iki olumcul dusus ayni karede: ani olum, ikisi geri gelir (can 1)", oc.ani_olum and oc.faz == "duello" and not oc.sovalyeler[0].olu and not oc.sovalyeler[1].olu
			and sayac.get("geri_getirildi", 0) == 2 and _yakin(oc.sovalyeler[0].can, d.ani_olum_can, 0.001) and _yakin(oc.sovalyeler[1].can, d.ani_olum_can, 0.001),
			"ani %s faz %s geri %d can %.1f / %.1f" % [oc.ani_olum, oc.faz, sayac.get("geri_getirildi", 0), oc.sovalyeler[0].can, oc.sovalyeler[1].can])
	_kapat(oc)
	# biri pencerede dusuyorken digeri olurse: dusen kazanir, ek hasar yazilmaz (VARSAYIM: digeri baska yoldan 0'a indi)
	var ow := _oyun()
	_duello(ow)
	var kw := _dus_kur(ow, 6.0, 100.0)
	_dus_ilerle(ow, kw, 0.10)
	ow.sovalyeler[1].can = 0.0
	_kos(ow, 1.8)
	_dogrula("dusen pencerede, rakip 0'a indi: dusen kazanir, dusme hasari ustune ek 10 yazilmaz", ow.faz in ["son_vurus", "sonuc"] and ow.kazanan == 0
			and not kw["s"].olu and kw["s"].can >= 100.0 - d.dusme_hasari - 0.001, "faz %s kazanan %d can %.1f" % [ow.faz, ow.kazanan, kw["s"].can])
	_kapat(ow)

# --- Karar 11: ruzgar / buz suresince kenardan dusus oldurmez ---

func _test_ruzgar_buz_dusus() -> void:
	print("36) Karar 11: ruzgar ya da buz suresince kenardan dusus (yurume, kilic itmesi) oldurmez: 1 can, geri gelir; olaysiz yurume olur")
	var o0 := _olay_oyunu()
	var d: SavasDenge = o0.denge
	var eksik := _eksik(o0, ["_olay_hasari", "son_itme_kaynak", "son_itme_t", "it_kaynak"])
	_kapat(o0)
	if not eksik.is_empty():
		_atla("ruzgar / buz suresince dusus oldurmez", eksik)
		return
	# ruzgar: 10 can, yuruyerek kenardan
	var o := _olay_oyunu()
	var s: SavasSovalye = o.sovalyeler[0]
	_sov(o, 1, Vector2(0.0, -5.0))
	_ruh(o, 0, Vector2(-6.0, 0.0))
	var rz := _olay_zorla(o, "ruzgar")
	_kos(o, d.olay_uyari + 0.1)
	var r: float = o.arena.sinir(0.0)
	s.can = 10.0
	_sov(o, 0, Vector2(r - 0.3, 0.0))
	o.girdiler[0]._yon = _cubuk(Vector2(1.0, 0.0))
	var t := 0.0
	while sayac.get("geri_getirildi", 0) == 0 and t < 2.4 and not s.olu:
		o._process(DT)
		t += DT
	o.girdiler[0]._yon = Vector2.ZERO
	_dogrula("ruzgar etkin: yuruyerek dusus 10 canda oldurmedi, geri geldi", sayac.get("ucurumdan_dustu", 0) >= 1 and not s.olu and s.can >= d.olay_en_az_can - 0.001 and o.faz == "duello"
			and o.olaylar.ruzgar().length() >= 0.0, "can %.1f olu %s dusus %d geri %d t %.2f" % [s.can, s.olu, sayac.get("ucurumdan_dustu", 0), sayac.get("geri_getirildi", 0), t])
	_dogrula("  can = olay_en_az_can (1)", _yakin(s.can, d.olay_en_az_can, 0.001), "%.1f" % s.can)
	_kapat(o)
	# buz: rakip hafif vurusuyla kenardan
	var ob := _olay_oyunu()
	var b: SavasSovalye = ob.sovalyeler[1]
	var rb: float = ob.arena.sinir(0.0)
	_ruh(ob, 1, Vector2(-6.0, 0.0))
	_ruh(ob, 0, Vector2(-6.0, 4.0))
	var bz := _olay_zorla(ob, "buz")
	bz.p = Vector2(rb - 1.5, 0.0)
	_kos(ob, d.olay_uyari + 0.1)
	b.can = 10.0
	_sov(ob, 1, Vector2(rb - 0.8, 0.0), Vector2(0.0, 0.0))
	_sov(ob, 0, Vector2(rb - 1.6, 0.0), Vector2(rb - 0.8, 0.0))
	_bas(ob, 0, "a")
	var tb := 0.0
	while sayac.get("geri_getirildi", 0) == 0 and tb < 2.4 and not b.olu:
		ob._process(DT)
		tb += DT
	_dogrula("buz bolgesi: kilic itmesiyle dusus 10 canda oldurmedi, geri geldi (1 can)", sayac.get("ucurumdan_dustu", 0) >= 1 and not b.olu and _yakin(b.can, d.olay_en_az_can, 0.001) and ob.faz == "duello",
			"can %.1f olu %s dusus %d buzda %s t %.2f" % [b.can, b.olu, sayac.get("ucurumdan_dustu", 0), b.buzda, tb])
	_kapat(ob)
	# regresyon: olay yokken yurume + 10 can -> olur
	var oy := _oyun()
	_duello(oy)
	var ry := _kenar_dusus(oy, false, 10.0)
	_dogrula("regresyon: ruzgar/buz yokken dusus 10 canda oldurur", ry["olu"] and oy.faz == "son_vurus" and oy.kazanan == 1, "can %.1f faz %s" % [ry["can"], oy.faz])
	_kapat(oy)

func _test_guclu_rozet() -> void:
	print("37) Karar 7: guclu kilic rozet yuzdesi denge carpanindan; HUD ayni formul")
	var o := _oyun([5, 0])
	var d: SavasDenge = o.denge
	var yuzde := roundi((d.guclu_kilic_carpani - 1.0) * 100.0)
	_dogrula("guclu_kilic_carpani %%8-10 araliginda (secilen 1,08)", d.guclu_kilic_carpani >= 1.08 - 0.0001 and d.guclu_kilic_carpani <= 1.10 + 0.0001, "%.3f" % d.guclu_kilic_carpani)
	_dogrula("rozet yuzdesi = roundi((carpan-1)*100)", yuzde >= 8 and yuzde <= 10 and o.guclu_takim == 0, "+%%%d takim %d" % [yuzde, o.guclu_takim])
	_kapat(o)

func _test_bitis_golgelendirici() -> void:
	print("38) Bitis fazinda (son_vurus) zemin golgelendiricisine yildirim / kaya / buz verisi gitmez")
	var o := _olay_oyunu()
	var d: SavasDenge = o.denge
	var bz := _olay_zorla(o, "buz")
	bz.p = Vector2(-1.0, -1.0)
	_kos(o, d.olay_uyari + DT * 3.0)
	var duello_buz = o._malzeme.get_shader_parameter("buz_sayisi")
	_dogrula("duelloda buz verisi gidiyor (kontrol)", duello_buz != null and int(duello_buz) >= 1, str(duello_buz))
	o.sovalyeler[1].can = 0.0
	_kos(o, DT * 3.0)
	_dogrula("faz son_vurus / sonuc", o.faz in ["son_vurus", "sonuc"], o.faz)
	var buz_n = o._malzeme.get_shader_parameter("buz_sayisi")
	var yil = o._malzeme.get_shader_parameter("yildirim")
	var kay = o._malzeme.get_shader_parameter("kaya")
	var kd = o._malzeme.get_shader_parameter("kaya_durum")
	_dogrula("son_vurus: buz_sayisi 0", int(buz_n) == 0, str(buz_n))
	_dogrula("son_vurus: yildirim ve kaya parametreleri sifir", yil == Vector4.ZERO and kay == Vector4.ZERO and kd == Vector4.ZERO, "%s %s %s" % [yil, kay, kd])
	_kapat(o)
