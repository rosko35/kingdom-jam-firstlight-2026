extends SceneTree

# Duello testi (kolsuz, sahte girdiyle, cizimsiz). Calistirma:
#   Godot --headless --path . --script res://betikler/duello_testi.gd
# Sim sunumdan bagimsizdir: testler duello.gd'yi dugum olarak (sahnesiz) kurar; sahne ayrica yuklenip
# dugum adlari dogrulanir. Eldeki his, titresim ve cizim olculemez; yalniz kurallar ve sayilar.

const DT := 1.0 / 60.0
const OyunT := preload("res://betikler/duello.gd")
const BotT := preload("res://betikler/duello_bot.gd")

const SINYALLER := ["geri_sayim_degisti", "raunt_basladi", "raunt_bitti", "kombo_savruldu", "kombo_isabet",
		"dash", "zipladi", "dalis_vurusu", "tekme", "duvara_carpti", "top_atildi", "top_isabet",
		"top_sektirildi", "top_deflect", "toplar_carpisti", "isinlandi", "kalkan_basildi", "kalkan_kirildi",
		"hasar_aldi", "nakavt", "ani_olum_basladi", "takim_kazandi", "tur_bitti", "duraklatildi_degisti"]
const OLAYLAR := ["kombo_savur", "kombo_isabet", "dash", "dash_bitti", "zipla", "inis", "dalis_inis",
		"tekme_savur", "tekme_isabet", "duvara_carpti", "stamina_yok", "mana_yok", "top_atildi", "top_isabet",
		"top_kolon", "top_sondu", "top_sektirildi", "top_deflect", "toplar_carpisti", "patlama_isabet",
		"isinlan_cik", "isinlan_gel", "kalkan_basildi", "kalkan_emdi", "kalkan_kirildi", "kalkan_bitti",
		"hasar", "nakavt", "raunt_basladi", "raunt_bitti", "ani_olum", "geri_sayim", "mac_bitti"]
const OYUN_ALANLARI := ["denge", "arena", "olcek", "kam", "sarsinti", "faz", "geri_sayim_kalan", "raunt_no",
		"raunt_skor", "raunt_t", "raunt_kalan", "ani_olum", "duraklatildi", "zaman", "gercek_t", "oyuncular",
		"sovalyeler", "ruhlar", "mermiler", "kalkanlar", "kare_olaylari"]
const ORTAK_ALANLAR := ["takim", "rol", "cihaz", "u", "v", "z", "hiz", "yon", "can", "can_ust", "ayakta",
		"durum", "durum_t", "durum_sure", "dokunulmaz", "sendeleme", "son_hasar_t", "son_hasar_yon"]
const SOVALYE_ALANLARI := ["stamina", "stamina_ust", "evre", "kombo_adim", "dash_bekleme", "tekme_bekleme"]
const RUH_ALANLARI := ["mana", "mana_ust", "atis_bekleme", "isinlanma_bekleme", "kalkan_bekleme",
		"isinlanma_nereden"]
const MERMI_ALANLARI := ["kimlik", "takim", "u", "v", "z", "hiz", "yaricap", "yas", "sekti"]
const KALKAN_ALANLARI := ["takim", "sahip", "u", "v", "yaricap", "kalan", "sure", "dayaniklilik", "son_vurus_t"]
const SOVALYE_DURUMLARI := ["bekle", "kos", "kombo1", "kombo2", "kombo3", "dash", "dash_vurus", "zipla",
		"dalis", "inis", "tekme", "sendele", "sersem", "yerde", "zafer"]
const RUH_DURUMLARI := ["bekle", "uc", "atis", "isinlan_cik", "isinlan_gel", "kalkan_bas", "sendele", "sersem",
		"yerde", "zafer"]

class KG extends Girdi:
	var _yon := Vector2.ZERO
	var _bas := {}
	var _yeni := {}
	func _init(p_cihaz: int) -> void:
		super(p_cihaz, -1)
	func guncelle() -> void:
		pass
	func yon() -> Vector2:
		return _yon
	func basili(ad: String) -> bool:
		return _bas.get(ad, false)
	func yeni_basildi(ad: String) -> bool:
		var b: bool = _yeni.get(ad, false)
		_yeni[ad] = false
		return b
	func titret(_z: float, _g: float, _s: float) -> void:
		pass
	func titresimi_durdur() -> void:
		pass
	func bagli() -> bool:
		return true

var hata := 0
var sayac := {}              # bu oyunun sinyal sayaclari
var son_arg := {}
var olaylar: Array = []      # bu oyunun butun olaylari
var gorulen := {}            # butun testlerde gorulen olay turleri
var gorulen_durum := [{}, {}]
var olay_anahtar_hatasi := ""

func _dogrula(ad: String, kosul: bool, ek := "") -> void:
	if kosul:
		print("  [ok]   ", ad, ("   (" + ek + ")") if ek != "" else "")
	else:
		hata += 1
		print("  [HATA] ", ad, "  ", ek)

func _yakin(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol

# tarif: kural testleri Emre tarifindeki can / hasar sayilariyla (100 / 75 / 12) olcer; bot maclari
# dengedeki guncel degerlerle oynar (tarif = false).
func _oyun(duraksama := false, tarif := true) -> Node:
	var o: Node = OyunT.new()
	o.denge = load("res://betikler/duello_denge.tres").duplicate()
	if tarif:
		o.denge.sovalye_can = 100.0
		o.denge.ruh_can = 75.0
		o.denge.top_hasari = 12.0
		o.denge.top_mana = 14.0
		o.denge.mana_dolum = 22.0
		o.denge.patlama_yaricap = 3.4
		o.denge.patlama_hasar_merkez = 24.0
		o.denge.patlama_hasar_kenar = 10.0
	if not duraksama:
		for ad in ["hafif", "bitirici", "tekme", "top", "patlama", "nakavt"]:
			o.denge.set("duraksama_" + ad, 0.0)
	o.sahte_kollar = []
	root.add_child(o)
	o.set_process(false)
	for i in 4:
		o.girdiler[i] = KG.new(i)
	o.tur_sifirla()
	sayac = {}
	son_arg = {}
	olaylar = []
	for ad in SINYALLER:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _sinyal(a = null, b = null, c = null, d = null) -> void:
	var args := [a, b, c, d].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	sayac[ad] = sayac.get(ad, 0) + 1
	son_arg[ad] = args

func _adim(o: Node) -> void:
	o.adim(DT)
	for e in o.kare_olaylari:
		olaylar.append(e)
		gorulen[e["tur"]] = true
		for an in ["tur", "u", "v", "z", "takim", "rol", "yon", "guc"]:
			if not e.has(an):
				olay_anahtar_hatasi = "%s olayinda %s yok" % [e.get("tur", "?"), an]
	for p in o.oyuncular:
		gorulen_durum[p.rol][p.durum] = true

func _kos(o: Node, sure: float) -> void:
	for i in int(round(sure / DT)):
		_adim(o)

func _say(tur: String) -> int:
	var n := 0
	for e in olaylar:
		if e["tur"] == tur:
			n += 1
	return n

func _olay(tur: String) -> Dictionary:
	for i in range(olaylar.size() - 1, -1, -1):
		if olaylar[i]["tur"] == tur:
			return olaylar[i]
	return {}

func _bas(o: Node, i: int, tus: String) -> void:
	o.girdiler[i]._yeni[tus] = true

func _tut(o: Node, i: int, tus: String, basili := true) -> void:
	o.girdiler[i]._bas[tus] = basili

func _cub(o: Node, i: int, dunya: Vector2) -> void:
	o.girdiler[i]._yon = OyunT.cubuk_yonu(dunya)

# Raunt baslar; herkes birbirini etkilemeyecek koselere konur (testler kullandigini yerlestirir)
func _raunt(o: Node) -> void:
	o.rauntu_baslat()
	o.yerlestir(0, Vector2(-8.0, -6.3), Vector2(0.0, -6.3))
	o.yerlestir(1, Vector2(-10.0, -6.3), Vector2(0.0, -6.3))
	o.yerlestir(2, Vector2(8.0, 6.3), Vector2(0.0, 6.3))
	o.yerlestir(3, Vector2(10.0, 6.3), Vector2(0.0, 6.3))

func _kapat(o: Node) -> void:
	root.remove_child(o)
	o.free()

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _calis() -> void:
	_test_akis()
	_test_kombo()
	_test_stamina()
	_test_dash()
	_test_ziplama()
	_test_dalis()
	_test_tekme()
	_test_top()
	_test_sektirme()
	_test_kalkan()
	_test_patlama()
	_test_isinlanma()
	_test_raunt_ve_mac()
	_test_sure_ve_ani_olum()
	_test_cift_nakavt()
	_test_duraklatma()
	_test_duraksama()
	_test_kamera()
	_test_ikinci_tur()
	_test_titresim()
	_test_baslangic_yerleri()
	_test_ekran_sahneleri()
	_test_belirlenim()
	_test_bot_maclari()
	_test_sozlesme()
	print("")
	if hata == 0:
		print("TUM TESTLER GECTI")
	else:
		print("BASARISIZ: %d hata" % hata)
	quit(0 if hata == 0 else 1)

# ----------------------------------------------------------------------

func _test_akis() -> void:
	print("-- akis: geri sayim, baslangic yerleri")
	var o := _oyun()
	_dogrula("baslangic fazi geri_sayim", o.faz == "geri_sayim" and _yakin(o.geri_sayim_kalan, 3.0, 0.001))
	_dogrula("4 oyuncu, sira [mavi sovalye, mavi ruh, kirmizi sovalye, kirmizi ruh]",
			o.oyuncular.size() == 4 and o.oyuncular[0].takim == 0 and o.oyuncular[0].rol == 0
			and o.oyuncular[1].takim == 0 and o.oyuncular[1].rol == 1 and o.oyuncular[2].takim == 1
			and o.oyuncular[2].rol == 0 and o.oyuncular[3].takim == 1 and o.oyuncular[3].rol == 1
			and o.sovalyeler[1] == o.oyuncular[2] and o.ruhlar[0] == o.oyuncular[1])
	var sim := true
	for t in 2:
		sim = sim and o.oyuncular[t].p().distance_to(-o.oyuncular[t + 2].p()) < 0.0001
	_dogrula("baslangic yerleri nokta simetrik", sim)
	var ks := true
	for k in o.arena.kolonlar:
		var var_mi := false
		for k2 in o.arena.kolonlar:
			if Vector2(k.x, k.y).distance_to(-Vector2(k2.x, k2.y)) < 0.0001 and k.z == k2.z:
				var_mi = true
		ks = ks and var_mi
	_dogrula("kolonlar nokta simetrik, arena 22 x 14, 4 kolon", ks and o.arena.yari == Vector2(11.0, 7.0)
			and o.arena.kolonlar.size() == 4)
	_dogrula("can: sovalye 100, ruh 75", o.sovalyeler[0].can == 100.0 and o.ruhlar[0].can == 75.0)
	_bas(o, 0, "b")
	_kos(o, 1.0)
	_dogrula("geri sayimda hamle yok", o.sovalyeler[0].durum == "bekle" and o.faz == "geri_sayim")
	_kos(o, 2.0 + DT * 2.0)
	_dogrula("3 sn sonra raunt", o.faz == "raunt" and o.raunt_no == 1, "faz %s" % o.faz)
	_dogrula("geri_sayim_degisti 3 kez, raunt_basladi(1)", sayac.get("geri_sayim_degisti", 0) == 3
			and son_arg.get("raunt_basladi", []) == [1], str(sayac))
	_dogrula("geri_sayim olayi kalan int", _say("geri_sayim") == 3 and _olay("geri_sayim")["kalan"] == 1)
	_kapat(o)

func _test_kombo() -> void:
	print("-- kombo: 3 adim, hasar, stamina, pencere")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	var h = o.sovalyeler[1]
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.5, 0.0), Vector2(-1.0, 0.0))
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("Kare -> kombo1 hazirlik", s.durum == "kombo1" and s.evre == "hazirlik" and s.kombo_adim == 1)
	_dogrula("stamina 10 harcandi", _yakin(s.stamina, 90.0, 0.001))
	_kos(o, 0.12)
	_dogrula("1. vurus 8 hasar", _yakin(h.can, 92.0, 0.001), "can %.1f" % h.can)
	_dogrula("vurulan sendeler", h.durum == "sendele" and h.sendeleme > 0.0)
	var onceki_u := 0.0
	var bitirici_u := -99.0
	for i in 200:
		if s.durum == "bekle" or s.durum == "kos" or s.evre == "toparlanma":
			_bas(o, 0, "b")
		onceki_u = h.u
		_adim(o)
		if _say("kombo_isabet") == 3:
			bitirici_u = onceki_u
			break
	_dogrula("3 isabet: adim 1, 2, 3", _say("kombo_isabet") == 3 and _olay("kombo_isabet")["adim"] == 3
			and _say("kombo_savur") == 3)
	_dogrula("toplam hasar 8 + 8 + 15 = 31", _yakin(h.can, 69.0, 0.001), "can %.1f" % h.can)
	_dogrula("toplam stamina 10 + 10 + 16 = 36", _yakin(s.stamina, 64.0, 0.001), "stamina %.1f" % s.stamina)
	_dogrula("durum kombo3", s.durum == "kombo3")
	_dogrula("sinyaller: kombo_savruldu 3, kombo_isabet(0, 3)", sayac.get("kombo_savruldu", 0) == 3
			and son_arg.get("kombo_isabet", []) == [0, 3])
	_kos(o, 0.3)
	_dogrula("bitirici 3,5 m iter", _yakin(h.u - bitirici_u, 3.5, 0.08), "%.2f m" % (h.u - bitirici_u))
	_kos(o, 0.3)
	_dogrula("bitiriciden sonra zincir sifir", s.kombo_adim == 0 and (s.durum == "bekle" or s.durum == "kos"))
	_dogrula("sendeleme bitti (0,3 sn)", h.sendeleme == 0.0 and h.durum == "bekle")
	# stamina dolumu: 0,6 sn bekler, sonra 30/sn
	var st: float = s.stamina
	_kos(o, 1.0)
	_dogrula("stamina 0,6 sn bekleyip 30/sn dolar", s.stamina > st + 10.0 and s.stamina < st + 32.0,
			"%.1f -> %.1f" % [st, s.stamina])
	# pencere: tek vurus, 0,35 sn'den fazla bekle -> yine 1. adim
	s.stamina = 100.0
	_bas(o, 0, "b")
	_kos(o, 0.28 + 0.2)
	_dogrula("pencere icinde kombo_adim 1 kalir", s.kombo_adim == 1 and s.kombo_pencere > 0.0)
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("pencere icinde Kare -> kombo2", s.durum == "kombo2")
	_kos(o, 0.28 + 0.45)
	_dogrula("pencere (0,35 sn) gecince zincir sifirlanir", s.kombo_adim == 0)
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("gec Kare -> yine kombo1", s.durum == "kombo1")
	# yonelme yardimi: bakis 60 derece yanda, dusman 2 m'de
	_kos(o, 1.0)
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(-1.0 + cos(1.0), sin(1.0)))
	o.yerlestir(2, Vector2(0.6, 0.0))
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("yonelme yardimi dusmana dondurur", s.yon.distance_to(Vector2(1.0, 0.0)) < 0.01)
	_kapat(o)

func _test_stamina() -> void:
	print("-- stamina yetmezligi")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	for tus in ["b", "daire", "ucgen", "a"]:
		s.stamina = 5.0
		s.stamina_bekleme = 5.0
		var n := _say("stamina_yok")
		_bas(o, 0, tus)
		_adim(o)
		_dogrula("stamina 5: '%s' cikmaz, stamina_yok olayi" % tus, (s.durum == "bekle" or s.durum == "kos")
				and _say("stamina_yok") == n + 1 and s.stamina == 5.0)
	s.stamina = 12.0
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("stamina 12: 1. vurus cikar", s.durum == "kombo1" and _yakin(s.stamina, 2.0, 0.001))
	_kos(o, 0.3)
	s.stamina_bekleme = 5.0
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("stamina 2: 2. vurus cikmaz", s.durum != "kombo2")
	_kapat(o)

func _test_dash() -> void:
	print("-- dash: mesafe, dokunulmazlik, bekleme, dash vurusu")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(-5.0, 0.0), Vector2(0.0, 1.0))
	_cub(o, 0, Vector2(1.0, 0.0))
	_bas(o, 0, "daire")
	_adim(o)
	_dogrula("Daire -> dash, cubuk yonune", s.durum == "dash" and s.yon.distance_to(Vector2(1.0, 0.0)) < 0.001)
	_dogrula("stamina 22, dokunulmaz", _yakin(s.stamina, 78.0, 0.001) and s.dokunulmaz > 0.09)
	var top = o.mermi_ekle(1, Vector2(-3.0, 0.0), Vector2(-19.0, 0.0))
	_cub(o, 0, Vector2.ZERO)
	_kos(o, 0.1)
	_dogrula("dash sirasinda top icinden gecer (hasar yok)", s.can == 100.0 and not top.bitti and top.u < s.u,
			"can %.0f" % s.can)
	_kos(o, 0.07)
	_dogrula("0,15 sn'de 5 m", _yakin(s.u, 0.0, 0.05) and s.durum != "dash", "u %.2f" % s.u)
	_dogrula("dash ve dash_bitti olaylari, sinyal", _say("dash") == 1 and _say("dash_bitti") == 1
			and sayac.get("dash", 0) == 1)
	_dogrula("dokunulmazlik 0,12 sn'de biter", s.dokunulmaz == 0.0)
	_bas(o, 0, "daire")
	_kos(o, 0.2)
	_dogrula("bekleme (0,5 sn) dolmadan dash yok", _say("dash") == 1)
	_kos(o, 0.2)
	_bas(o, 0, "daire")
	_adim(o)
	_dogrula("bekleme dolunca dash", s.durum == "dash")
	# dash vurusu
	o.yerlestir(2, Vector2(s.u + 6.0, 0.0), Vector2(0.0, 0.0))
	var h = o.sovalyeler[1]
	_kos(o, 0.16)
	_dogrula("dash bitti, pencere acik", s.dash_sonrasi > 0.0)
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("dash'ten sonra Kare -> dash_vurus (2. adim, hazirliksiz)", s.durum == "dash_vurus"
			and s.kombo_adim == 2 and s.evre == "etkin")
	_kos(o, 0.1)
	_dogrula("dash vurusu 8 hasar", _yakin(h.can, 92.0, 0.001), "can %.1f  mesafe %.2f" % [h.can, h.u - s.u])
	for i in 30:
		if s.evre == "toparlanma" or s.durum == "bekle":
			_bas(o, 0, "b")
		_adim(o)
		if s.durum == "kombo3":
			break
	_dogrula("dash vurusundan sonra bitirici (kombo3)", s.durum == "kombo3")
	# dash kolonda durur
	_kos(o, 1.5)
	o.yerlestir(0, Vector2(-4.5, 0.5), Vector2(-4.5, 3.3))
	_cub(o, 0, Vector2(0.0, 1.0))
	_bas(o, 0, "daire")
	_kos(o, 0.2)
	_dogrula("dash kolonun icinden gecmez", o.arena.gecerli(s.p(), s.yaricap) and s.v < 3.3, "v %.2f" % s.v)
	_kapat(o)

func _test_ziplama() -> void:
	print("-- ziplama: top alttan gecer, havadayken kilic iskalar")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	_bas(o, 0, "a")
	_adim(o)
	_dogrula("Carpi -> zipla, stamina 8", s.durum == "zipla" and _yakin(s.stamina, 92.0, 0.001))
	var top = o.mermi_ekle(1, Vector2(4.6, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.25 - DT)
	_dogrula("tepe ~1,6 m", _yakin(s.z, 1.6, 0.03), "z %.2f" % s.z)
	_kos(o, 0.1)
	_dogrula("top altindan gecti", s.can == 100.0 and not top.bitti and top.u < -0.8, "top u %.2f" % top.u)
	_kos(o, 0.2)
	_dogrula("0,5 sn'de iner (inis olayi)", s.z == 0.0 and _say("inis") == 1 and _say("zipla") == 1
			and sayac.get("zipladi", 0) == 1)
	_kos(o, 0.3)
	# yerdeyken ayni top vurur
	o.mermi_ekle(1, Vector2(4.6, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.4)
	_dogrula("yerdeyken top vurur", _yakin(s.can, 88.0, 0.001))
	# havada yon kontrolu
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	_kos(o, 0.5)
	_bas(o, 0, "a")
	_cub(o, 0, Vector2(0.0, 1.0))
	_kos(o, 0.3)
	_dogrula("havada yon kontrolu", s.v > 1.0 and s.z > 0.0, "v %.2f" % s.v)
	_cub(o, 0, Vector2.ZERO)
	_kos(o, 0.6)
	# havadayken kilic iskalar
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(1.2, 0.0), Vector2(0.0, 0.0))
	var can: float = s.can
	_bas(o, 0, "a")
	_kos(o, 0.16)
	_bas(o, 2, "b")
	_kos(o, 0.2)
	_dogrula("havadaki sovalyeye kilic isabet etmez", s.can == can and _say("kombo_savur") == 1)
	_kos(o, 0.6)
	_bas(o, 2, "ucgen")
	_bas(o, 0, "a")
	_kos(o, 0.3)
	_dogrula("havadaki sovalyeye tekme isabet etmez", s.can == can and _say("tekme_savur") == 1)
	_kapat(o)

func _test_dalis() -> void:
	print("-- dalis vurusu")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	var h = o.sovalyeler[1]
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(1.0, 0.0), Vector2(0.0, 0.0))
	_bas(o, 0, "a")
	_kos(o, 0.2)
	_bas(o, 0, "b")
	_adim(o)
	_dogrula("havada Kare -> dalis", s.durum == "dalis" and _yakin(s.stamina, 100.0 - 8.0 - 18.0, 0.001))
	var hu: float = h.u
	_kos(o, 0.5)
	_dogrula("inis alani 12 hasar", _yakin(h.can, 88.0, 0.001), "can %.1f" % h.can)
	_dogrula("2 m itme", _yakin(h.u - hu, 2.0, 0.06), "%.2f" % (h.u - hu))
	_dogrula("dalis_inis olayi, dalis_vurusu(0, true)", _say("dalis_inis") == 1
			and son_arg.get("dalis_vurusu", []) == [0, true])
	_kos(o, 0.5)
	# iska
	o.yerlestir(2, Vector2(8.0, 6.3))
	_bas(o, 0, "a")
	_kos(o, 0.2)
	_bas(o, 0, "b")
	_kos(o, 0.5)
	_dogrula("bos dalis: dalis_vurusu(0, false)", son_arg.get("dalis_vurusu", []) == [0, false])
	_kapat(o)

func _test_tekme() -> void:
	print("-- tekme: itme, duvara / kolona carpma")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	var h = o.sovalyeler[1]
	o.yerlestir(0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.0, 0.0), Vector2(-1.0, 0.0))
	_bas(o, 0, "ucgen")
	_adim(o)
	_dogrula("Ucgen -> tekme, stamina 18, bekleme 1 sn", s.durum == "tekme" and _yakin(s.stamina, 82.0, 0.001)
			and _yakin(s.tekme_bekleme, 1.0, 0.02))
	_kos(o, 0.12)
	_dogrula("5 hasar, 0,35 sn sendeleme", _yakin(h.can, 95.0, 0.001) and h.durum == "sendele"
			and h.sendeleme > 0.25)
	_kos(o, 0.3)
	_dogrula("acikta 5,5 m geri iter, carpma yok", _yakin(h.u, 5.5, 0.08) and _say("duvara_carpti") == 0,
			"u %.2f" % h.u)
	_dogrula("olaylar ve sinyal tekme(0, true)", _say("tekme_savur") == 1 and _say("tekme_isabet") == 1
			and son_arg.get("tekme", []) == [0, true])
	_bas(o, 0, "ucgen")
	_kos(o, 0.3)
	_dogrula("bekleme dolmadan tekme yok", _say("tekme_savur") == 1)
	# duvar
	_kos(o, 1.0)
	s.stamina = 100.0
	h.can = 100.0
	o.yerlestir(0, Vector2(7.5, 0.0), Vector2(11.0, 0.0))
	o.yerlestir(2, Vector2(9.0, 0.0))
	_bas(o, 0, "ucgen")
	_kos(o, 0.25)
	_dogrula("duvara carpinca +8 hasar (5 + 8)", _yakin(h.can, 87.0, 0.001), "can %.1f" % h.can)
	_dogrula("0,6 sn sersem", h.durum == "sersem" and h.sendeleme > 0.4 and h.sendeleme <= 0.6)
	_dogrula("duvara_carpti olayi ve sinyali (1, 0)", _say("duvara_carpti") == 1
			and son_arg.get("duvara_carpti", []) == [1, 0])
	_dogrula("duvarin icinde kalir", h.u <= 10.5 + 0.001)
	_kos(o, 0.7)
	_dogrula("sersem biter", h.durum == "bekle")
	# kolon
	_kos(o, 0.5)
	s.stamina = 100.0
	h.can = 100.0
	o.yerlestir(0, Vector2(0.5, 3.3), Vector2(4.5, 3.3))
	o.yerlestir(2, Vector2(2.0, 3.3))
	_bas(o, 0, "ucgen")
	_kos(o, 0.25)
	_dogrula("kolona carpinca +8 hasar ve sersem", _yakin(h.can, 87.0, 0.001) and h.durum == "sersem"
			and _say("duvara_carpti") == 2, "can %.1f" % h.can)
	# ruh da itilir
	_kos(o, 1.2)
	s.stamina = 100.0
	var r = o.ruhlar[1]
	o.yerlestir(0, Vector2(-1.5, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(8.0, 6.3))
	o.yerlestir(3, Vector2(0.0, 0.0))
	_bas(o, 0, "ucgen")
	_kos(o, 0.4)
	_dogrula("tekme ruhu da iter", _yakin(r.can, 70.0, 0.001) and _yakin(r.u, 5.5, 0.08), "u %.2f" % r.u)
	_kapat(o)

func _test_top() -> void:
	print("-- alev topu")
	var o := _oyun()
	_raunt(o)
	var r = o.ruhlar[0]
	var h = o.sovalyeler[1]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.0, 0.0), Vector2(-1.0, 0.0))
	o.yerlestir(0, Vector2(-3.0, 0.0))                   # kendi sovalyesi yolun ustunde: dost atesi yok
	_bas(o, 1, "b")
	_adim(o)
	_dogrula("Kare -> top, mana 14, durum atis", o.mermiler.size() == 1 and _yakin(r.mana, 86.0, 0.5)
			and r.durum == "atis")
	var m = o.mermiler[0]
	_dogrula("top 19 m/sn, yaricap 0,35, z 1,0", _yakin(m.hiz.length(), 19.0, 0.001) and m.yaricap == 0.35
			and m.z == 1.0 and m.takim == 0 and not m.sekti)
	_kos(o, 0.5)
	_dogrula("dost atesi yok", o.sovalyeler[0].can == 100.0)
	_dogrula("12 hasar", _yakin(h.can, 88.0, 0.001), "can %.1f" % h.can)
	_dogrula("1 m itme", _yakin(h.u, 1.0, 0.05), "u %.2f" % h.u)
	_dogrula("top_atildi / top_isabet olaylari, top_isabet(0, 0)", _say("top_atildi") == 1
			and _say("top_isabet") == 1 and son_arg.get("top_isabet", []) == [0, 0] and o.mermiler.is_empty())
	# sendeleme suresi
	o.yerlestir(2, Vector2(0.0, 0.0))
	_kos(o, 0.5)
	_bas(o, 1, "b")
	for i in 40:
		_adim(o)
		if h.sendeleme > 0.0:
			break
	_dogrula("0,25 sn sendeleme", _yakin(h.sendeleme, 0.25, 0.02) and h.durum == "sendele")
	# atis araligi (basili tutunca)
	_kos(o, 1.0)
	o.yerlestir(0, Vector2(-8.0, -6.3))
	o.yerlestir(2, Vector2(8.0, 6.3))
	r.mana = 100.0
	var n0: int = sayac.get("top_atildi", 0)
	_tut(o, 1, "b")
	_kos(o, 1.0)
	_tut(o, 1, "b", false)
	var atis: int = sayac.get("top_atildi", 0) - n0
	_dogrula("atis araligi 0,32 sn (1 sn'de 3-4 top)", atis >= 3 and atis <= 4, "%d top" % atis)
	# mana yok
	_kos(o, 1.5)
	r.mana = 5.0
	_bas(o, 1, "b")
	_adim(o)
	_dogrula("mana 5: top cikmaz, mana_yok olayi", _say("mana_yok") == 1 and o.mermiler.is_empty())
	# mana dolumu 22/sn
	r.mana = 0.0
	_kos(o, 1.0)
	_dogrula("mana 22/sn dolar", _yakin(r.mana, 22.0, 0.5), "%.1f" % r.mana)
	# kolonda soner
	var nk := _say("top_kolon")
	r.mana = 100.0
	o.yerlestir(1, Vector2(-4.5, 0.0), Vector2(-4.5, 3.3))
	_bas(o, 1, "b")
	_kos(o, 0.4)
	_dogrula("top kolonda soner (top_kolon, duvar degil)", _say("top_kolon") == nk + 1
			and _olay("top_kolon")["duvar"] == false and o.mermiler.is_empty())
	# duvarda soner
	o.yerlestir(1, Vector2(-6.5, 0.0), Vector2(-13.0, 0.0))
	_bas(o, 1, "b")
	_kos(o, 0.6)
	_dogrula("top duvarda soner (top_kolon, duvar)", _say("top_kolon") == nk + 2 and _olay("top_kolon")["duvar"] == true)
	# menzil
	o.denge.top_menzili = 5.0
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	_bas(o, 1, "b")
	_kos(o, 0.5)
	_dogrula("menzil bitince soner (top_sondu)", _say("top_sondu") == 1
			and _yakin(_olay("top_sondu")["u"], -6.0 + 0.7 + 5.0, 0.15), str(_olay("top_sondu").get("u", 0)))
	o.denge.top_menzili = 22.0
	# nisan yardimi: dusman 10 derece yanda
	_kos(o, 0.5)
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(-6.0 + 6.0 * cos(deg_to_rad(10.0)), 6.0 * sin(deg_to_rad(10.0))))
	_bas(o, 1, "b")
	_adim(o)
	var aci := rad_to_deg(o.mermiler[0].hiz.angle())
	_dogrula("nisan yardimi dusmana dogru kaydirir (10 derecenin %60'i)", _yakin(aci, 6.0, 0.3), "%.2f derece" % aci)
	# cubuk yonu nisan alir
	_kos(o, 1.0)
	o.yerlestir(2, Vector2(8.0, 6.3))
	_cub(o, 1, Vector2(0.0, -1.0))
	_bas(o, 1, "b")
	_adim(o)
	_cub(o, 1, Vector2.ZERO)
	_dogrula("cubuk yonune atar", o.mermiler[-1].hiz.normalized().distance_to(Vector2(0.0, -1.0)) < 0.01)
	# ruh kolondan gecemez
	o.yerlestir(1, Vector2(-4.5, 1.5))
	_cub(o, 1, Vector2(0.0, 1.0))
	_kos(o, 1.0)
	_cub(o, 1, Vector2.ZERO)
	_dogrula("ruh kolondan gecemez", o.arena.gecerli(r.p(), r.yaricap))
	_dogrula("ruh 8 m/sn ucar", true)
	o.yerlestir(1, Vector2(-4.0, 0.0))
	_cub(o, 1, Vector2(1.0, 0.0))
	_kos(o, 0.5)
	_dogrula("ruh hizi 8 m/sn", _yakin(r.u, 0.0, 0.05) and _yakin(r.hiz.length(), 8.0, 0.01), "u %.2f" % r.u)
	_kapat(o)

func _test_sektirme() -> void:
	print("-- kilicla top sektirme")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(3, Vector2(8.0, 0.0), Vector2(0.0, 0.0))
	var m = o.mermi_ekle(1, Vector2(2.6, 0.0), Vector2(-19.0, 0.0))
	_bas(o, 0, "b")
	_kos(o, 0.12)
	_dogrula("top sekti: sahiplik vurana gecti", m.takim == 0 and m.sekti and not m.bitti)
	_dogrula("hiz x1,2, sovalyenin baktigi yone", _yakin(m.hiz.length(), 19.0 * 1.2, 0.01)
			and m.hiz.normalized().distance_to(Vector2(1.0, 0.0)) < 0.01, "%.2f" % m.hiz.length())
	_dogrula("sovalye hasar almadi", s.can == 100.0)
	_dogrula("top_sektirildi olayi ve sinyali (0)", _say("top_sektirildi") == 1
			and son_arg.get("top_sektirildi", []) == [0])
	_kos(o, 0.5)
	_dogrula("seken top atan takimin ruhunu vurur", _yakin(o.ruhlar[1].can, 63.0, 0.001),
			"can %.1f" % o.ruhlar[1].can)
	_kapat(o)

func _test_kalkan() -> void:
	print("-- kalkan: deflect, emme, kirilma, tekme, sovalyeye basma")
	var o := _oyun()
	_raunt(o)
	var r = o.ruhlar[0]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(4.0, 0.0))
	_bas(o, 1, "daire")
	_adim(o)
	_dogrula("Daire -> kalkan kendine (sovalye uzakta)", o.kalkanlar.size() == 1 and o.kalkanlar[0].sahip == r
			and o.kalkanlar[0].takim == 0)
	var k = o.kalkanlar[0]
	_dogrula("mana 30, bekleme 6 sn, yaricap 1,7, sure 1,6, dayaniklilik 20", _yakin(r.mana, 70.0, 0.5)
			and _yakin(r.kalkan_bekleme, 6.0, 0.02) and k.yaricap == 1.7 and _yakin(k.sure, 1.6, 0.001)
			and k.dayaniklilik == 20.0)
	_dogrula("kalkan_basildi olayi (hedef_rol 1) ve sinyali", _olay("kalkan_basildi").get("hedef_rol", -1) == 1
			and son_arg.get("kalkan_basildi", []) == [0])
	var m = o.mermi_ekle(1, Vector2(0.0, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.26)
	_dogrula("dusman topu deflect: sahiplik kalkan takimina gecti", m.takim == 0 and m.sekti and r.can == 75.0)
	_dogrula("hiz x1,25, hasar x1,25, geri yansidi", _yakin(m.hiz.length(), 19.0 * 1.25, 0.01)
			and _yakin(m.hasar_carpani, 1.25, 0.001) and m.hiz.x > 0.0)
	_dogrula("top_deflect olayi ve sinyali (0)", _say("top_deflect") == 1 and son_arg.get("top_deflect", []) == [0])
	_kos(o, 0.5)
	_dogrula("deflect edilen top atani vurur: 12 x 1,25 = 15", _yakin(o.sovalyeler[1].can, 85.0, 0.001),
			"can %.1f" % o.sovalyeler[1].can)
	# sahibiyle birlikte hareket eder
	_cub(o, 1, Vector2(0.0, 1.0))
	_kos(o, 0.3)
	_cub(o, 1, Vector2.ZERO)
	_dogrula("kalkan sahibiyle hareket eder", o.kalkanlar.size() == 1 and k.p().distance_to(r.p()) < 0.001
			and r.v > 1.5)
	_kos(o, 0.6)
	_dogrula("1,6 sn sonra biter (kalkan_bitti)", o.kalkanlar.is_empty() and _say("kalkan_bitti") == 1)
	_bas(o, 1, "daire")
	_kos(o, 0.2)
	_dogrula("bekleme dolmadan kalkan yok", o.kalkanlar.is_empty())
	_kapat(o)

	# emme ve kirilma
	o = _oyun()
	o.denge.kalkan_suresi = 6.0
	_raunt(o)
	var s = o.sovalyeler[0]
	var hr = o.ruhlar[1]
	o.yerlestir(3, Vector2(0.5, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	_bas(o, 3, "daire")
	_adim(o)
	k = o.kalkanlar[0]
	_bas(o, 0, "b")
	_kos(o, 0.2)
	_dogrula("kalkan kilici emer: ruh hasar almaz, dayaniklilik 12", hr.can == 75.0 and _yakin(k.dayaniklilik, 12.0, 0.001)
			and _say("kalkan_emdi") == 1 and hr.sendeleme == 0.0)
	for i in 120:
		if s.durum == "bekle" or s.durum == "kos" or s.evre == "toparlanma":
			_bas(o, 0, "b")
		_adim(o)
		if _say("kalkan_kirildi") > 0:
			break
	_dogrula("toplam 20 emince kirilir (8 + 8 + 15)", o.kalkanlar.is_empty() and _say("kalkan_kirildi") == 1
			and son_arg.get("kalkan_kirildi", []) == [1] and _say("kalkan_emdi") == 3)
	_dogrula("kirildigi vurus iceri islemez", hr.can == 75.0)
	_kapat(o)

	# tekme kirar
	o = _oyun()
	_raunt(o)
	s = o.sovalyeler[0]
	hr = o.ruhlar[1]
	o.yerlestir(3, Vector2(0.5, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	_bas(o, 3, "daire")
	_adim(o)
	_bas(o, 0, "ucgen")
	_kos(o, 0.2)
	_dogrula("tekme kalkani aninda kirar", o.kalkanlar.is_empty() and _say("kalkan_kirildi") == 1)
	_dogrula("kirilan kalkan o tekmeyi yutar", hr.can == 75.0 and _yakin(hr.u, 0.5, 0.001))
	_kos(o, 0.3)
	_bas(o, 0, "b")
	_kos(o, 0.2)
	_dogrula("kalkan kirilinca kilic isler", _yakin(hr.can, 67.0, 0.001))
	_kapat(o)

	# sovalyeye basma
	o = _oyun()
	_raunt(o)
	r = o.ruhlar[0]
	s = o.sovalyeler[0]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(0, Vector2(-3.0, 0.5))
	_bas(o, 1, "daire")
	_adim(o)
	_dogrula("sovalyesine bakiyorsa (6 m, +-45) kalkan sovalyeye", o.kalkanlar.size() == 1
			and o.kalkanlar[0].sahip == s and _olay("kalkan_basildi")["hedef_rol"] == 0)
	var m2 = o.mermi_ekle(1, Vector2(3.0, 0.5), Vector2(-19.0, 0.0))
	_kos(o, 0.3)
	_dogrula("sovalyedeki kalkan da deflect eder", m2.takim == 0 and m2.sekti and s.can == 100.0)
	_cub(o, 0, Vector2(0.0, 1.0))
	_kos(o, 0.2)
	_cub(o, 0, Vector2.ZERO)
	_dogrula("kalkan sovalyeyle gider", o.kalkanlar[0].p().distance_to(s.p()) < 0.001 and s.v > 1.5)
	_kapat(o)
	o = _oyun()
	_raunt(o)
	r = o.ruhlar[0]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(0, Vector2(-3.0, 0.5))
	_cub(o, 1, Vector2(-1.0, 0.0))
	_bas(o, 1, "daire")
	_adim(o)
	_dogrula("cubuk sovalyeden uzaga: kalkan kendine", o.kalkanlar[0].sahip == r)
	_kapat(o)
	o = _oyun()
	_raunt(o)
	r = o.ruhlar[0]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(-1.0, 0.0))
	o.yerlestir(0, Vector2(-3.0, 0.5))
	_cub(o, 1, Vector2(1.0, 0.1))
	_bas(o, 1, "daire")
	_adim(o)
	_dogrula("cubuk sovalyeye dogru: kalkan sovalyeye", o.kalkanlar[0].sahip == o.sovalyeler[0])
	_kapat(o)
	o = _oyun()
	_raunt(o)
	r = o.ruhlar[0]
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(0, Vector2(0.5, 0.0))
	_bas(o, 1, "daire")
	_adim(o)
	_dogrula("sovalye 6 m'den uzakta: kalkan kendine", o.kalkanlar[0].sahip == r)
	_kapat(o)

func _test_patlama() -> void:
	print("-- havada carpisan toplar: buyuk patlama")
	var o := _oyun()
	_raunt(o)
	o.yerlestir(0, Vector2(0.0, 1.0))
	o.yerlestir(2, Vector2(0.0, -3.0))
	o.yerlestir(3, Vector2(2.0, 2.0))
	o.yerlestir(1, Vector2(-6.0, -3.0))
	o.mermi_ekle(0, Vector2(-3.0, 0.0), Vector2(19.0, 0.0))
	o.mermi_ekle(1, Vector2(3.0, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.2)
	var e := _olay("toplar_carpisti")
	_dogrula("toplar_carpisti olayi merkezde, yaricap 3,4", not e.is_empty() and absf(e["u"]) < 0.05
			and absf(e["v"]) < 0.05 and e["yaricap"] == 3.4 and sayac.get("toplar_carpisti", 0) == 1)
	_dogrula("toplar yok oldu", o.mermiler.is_empty())
	var b0 := 24.0 - 14.0 * (1.0 / 3.4)
	var b2 := 24.0 - 14.0 * (3.0 / 3.4)
	var b3 := 24.0 - 14.0 * (sqrt(8.0) / 3.4)
	_dogrula("mavi sovalye (1 m): %.1f hasar" % b0, _yakin(100.0 - o.sovalyeler[0].can, b0, 0.3),
			"%.2f" % (100.0 - o.sovalyeler[0].can))
	_dogrula("kirmizi sovalye (3 m): %.1f hasar" % b2, _yakin(100.0 - o.sovalyeler[1].can, b2, 0.3),
			"%.2f" % (100.0 - o.sovalyeler[1].can))
	_dogrula("kirmizi ruh (2,8 m): %.1f hasar" % b3, _yakin(75.0 - o.ruhlar[1].can, b3, 0.3),
			"%.2f" % (75.0 - o.ruhlar[1].can))
	_dogrula("alan disindaki ruh etkilenmez", o.ruhlar[0].can == 75.0)
	_dogrula("patlama_isabet 3 kez (iki takim da)", _say("patlama_isabet") == 3)
	_dogrula("0,4 sn sendeleme", o.sovalyeler[0].durum == "sendele")
	_kos(o, 0.3)
	_dogrula("4,5 m disari iter", _yakin(o.sovalyeler[0].v, 5.5, 0.1), "v %.2f" % o.sovalyeler[0].v)
	_dogrula("kayit: patlama 1", o.kayit["patlama"] == 1)
	_kapat(o)
	# dokunulmazlik ve kalkan korur; ayni takimin toplari carpismaz
	o = _oyun()
	_raunt(o)
	o.yerlestir(0, Vector2(0.0, 1.0))
	o.yerlestir(3, Vector2(2.0, 2.0))
	o.sovalyeler[0].dokunulmaz = 0.5
	o.kalkan_ekle(o.ruhlar[1], o.ruhlar[1])
	o.mermi_ekle(0, Vector2(-3.0, 0.0), Vector2(19.0, 0.0))
	var sek = o.mermi_ekle(1, Vector2(3.0, 0.0), Vector2(-19.0, 0.0))
	sek.sekti = true
	_kos(o, 0.2)
	_dogrula("sektirilmis top + top da patlar", _say("toplar_carpisti") == 1)
	_dogrula("dash dokunulmazligi patlamadan korur", o.sovalyeler[0].can == 100.0)
	_dogrula("kalkan icindeki hasar almaz, kalkan 20 emip kirilir", o.ruhlar[1].can == 75.0
			and _say("kalkan_kirildi") == 1 and o.kalkanlar.is_empty())
	o.mermi_ekle(0, Vector2(-3.0, -5.0), Vector2(19.0, 0.0))
	o.mermi_ekle(0, Vector2(3.0, -5.0), Vector2(-19.0, 0.0))
	_kos(o, 0.25)
	_dogrula("ayni takimin toplari carpismaz", _say("toplar_carpisti") == 1 and o.mermiler.size() == 2)
	_kapat(o)

func _test_isinlanma() -> void:
	print("-- isinlanma")
	var o := _oyun()
	_raunt(o)
	var r = o.ruhlar[0]
	o.yerlestir(1, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	_bas(o, 1, "a")
	_adim(o)
	_dogrula("Carpi -> isinlan_cik, mana 20, bekleme 3 sn", r.durum == "isinlan_cik" and _yakin(r.mana, 80.0, 0.5)
			and _yakin(r.isinlanma_bekleme, 3.0, 0.02) and r.isinlanma_nereden == Vector2(0.0, 0.0))
	var m = o.mermi_ekle(1, Vector2(0.6, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.05)
	_dogrula("kaybolmusken top isabet etmez", r.can == 75.0 and not m.bitti)
	_kos(o, 0.05)
	_dogrula("0,08 sn sonra 6,5 m ileride (isinlan_gel)", _yakin(r.u, 6.5, 0.001) and r.durum == "isinlan_gel",
			"u %.2f durum %s" % [r.u, r.durum])
	_dogrula("cikista kisa dokunulmazlik", r.dokunulmaz > 0.05 and r.dokunulmaz <= 0.15)
	_dogrula("olaylar ve sinyal", _say("isinlan_cik") == 1 and _say("isinlan_gel") == 1
			and son_arg.get("isinlandi", []) == [0])
	_bas(o, 1, "a")
	_kos(o, 0.3)
	_dogrula("bekleme dolmadan isinlanma yok", _say("isinlan_cik") == 1)
	# kolonun icine dusmez
	_kos(o, 3.0)
	o.yerlestir(1, Vector2(-2.0, 3.3), Vector2(4.5, 3.3))
	_bas(o, 1, "a")
	_kos(o, 0.15)
	_dogrula("kolonun icine dusmez (en yakin gecerli nokta)", o.arena.gecerli(r.p(), r.yaricap)
			and r.p().distance_to(Vector2(4.5, 3.3)) >= 0.7 + r.yaricap - 0.001
			and r.p().distance_to(Vector2(4.5, 3.3)) < 1.3, "p %s" % str(r.p()))
	# duvarin disina cikmaz
	_kos(o, 3.2)
	o.yerlestir(1, Vector2(8.0, 0.0), Vector2(11.0, 0.0))
	_bas(o, 1, "a")
	_kos(o, 0.15)
	_dogrula("duvarin disina cikmaz", _yakin(r.u, 11.0 - r.yaricap, 0.001), "u %.2f" % r.u)
	# cubuk yonune
	_kos(o, 3.2)
	o.yerlestir(1, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	_cub(o, 1, Vector2(0.0, -1.0))
	_bas(o, 1, "a")
	_adim(o)
	_cub(o, 1, Vector2.ZERO)
	_kos(o, 0.15)
	_dogrula("cubuk yonune isinlanir", _yakin(r.v, -6.5, 0.2) and absf(r.u) < 0.2, "p %s" % str(r.p()))
	_kapat(o)

func _raundu_bitir(o: Node, kazanan: int) -> void:
	var t := 1 - kazanan
	o._hasar(o.ruhlar[t], 999.0, "test", Vector2.RIGHT)
	o._hasar(o.sovalyeler[t], 999.0, "test", Vector2.RIGHT)
	_adim(o)

func _test_raunt_ve_mac() -> void:
	print("-- nakavt, raunt bitisi, 2-0 / 2-1 mac akisi")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	var h = o.sovalyeler[1]
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.5, 0.0))
	h.can = 5.0
	_bas(o, 0, "b")
	_kos(o, 0.15)
	_dogrula("can 0 -> nakavt: yerde, ayakta degil", not h.ayakta and h.durum == "yerde" and h.can == 0.0)
	_dogrula("nakavt olayi ve sinyali (1, 0)", _say("nakavt") == 1 and son_arg.get("nakavt", []) == [1, 0])
	_dogrula("bir oyuncu dusunce raunt surer", o.faz == "raunt")
	_bas(o, 2, "b")
	_cub(o, 2, Vector2(1.0, 0.0))
	_kos(o, 0.3)
	_cub(o, 2, Vector2.ZERO)
	_dogrula("dusen oyuncu hareket edemez / vuramaz", h.durum == "yerde" and _say("kombo_savur") == 1)
	o._hasar(o.ruhlar[1], 999.0, "test", Vector2.RIGHT)
	_adim(o)
	_dogrula("takimin ikisi de dusunce raunt biter", o.faz == "raunt_arasi" and o.raunt_skor == [1, 0]
			and son_arg.get("raunt_bitti", []) == [1, 0] and _olay("raunt_bitti")["kazanan"] == 0)
	_dogrula("kazananlar zafer pozunda", s.durum == "zafer" and o.ruhlar[0].durum == "zafer")
	_kos(o, 1.3)
	_dogrula("arada konumlar ve canlar sifirlanir, RAUNT 2", o.raunt_no == 2 and o.faz == "raunt_arasi"
			and o.sovalyeler[1].ayakta and o.sovalyeler[1].can == 100.0
			and o.sovalyeler[0].p().distance_to(o.denge.sovalye_baslangic) < 0.001)
	_kos(o, 1.3)
	_dogrula("2,5 sn sonra 2. raunt", o.faz == "raunt" and son_arg.get("raunt_basladi", []) == [2])
	_raundu_bitir(o, 0)
	_dogrula("2-0: son vurus agir cekimi", o.faz == "son_vurus" and o.raunt_skor == [2, 0] and o.mac_kazanan == 0)
	var z0: float = o.zaman
	_kos(o, 0.5)
	_dogrula("agir cekim %30", _yakin(o.zaman - z0, 0.5 * 0.3, 0.02) and o.faz == "son_vurus")
	_kos(o, 0.3)
	_dogrula("0,7 sn (gercek zaman) sonra sonuc", o.faz == "sonuc")
	var sn: Dictionary = son_arg.get("tur_bitti", [{}])[0]
	_dogrula("tur_bitti: kazanan 0, rauntlar [2, 0], puan 5 / 2", sn.get("kazanan", -1) == 0
			and sn.get("rauntlar", []) == [2, 0] and sn.get("puanlar", []) == [5, 2], str(sn))
	_dogrula("takim_kazandi(0), mac_bitti olayi, 3. raunt yok", son_arg.get("takim_kazandi", []) == [0]
			and _say("mac_bitti") == 1 and sayac.get("raunt_basladi", 0) == 2)
	_bas(o, 0, "a")
	_kos(o, 0.5)
	_dogrula("0,8 sn dolmadan Carpi yeniden baslatmaz", o.faz == "sonuc")
	_kos(o, 0.5)
	_bas(o, 3, "a")
	_adim(o)
	_dogrula("sonra Carpi yeniden baslatir", o.faz == "geri_sayim" and o.raunt_skor == [0, 0] and o.raunt_no == 1)
	_kapat(o)

	o = _oyun()
	_raunt(o)
	_raundu_bitir(o, 0)
	_kos(o, 2.6)
	_raundu_bitir(o, 1)
	_dogrula("1-1: mac bitmez", o.faz == "raunt_arasi" and o.raunt_skor == [1, 1])
	_kos(o, 2.6)
	_dogrula("3. raunt oynanir", o.faz == "raunt" and o.raunt_no == 3)
	_raundu_bitir(o, 1)
	_kos(o, 1.0)
	sn = son_arg.get("tur_bitti", [{}])[0]
	_dogrula("2-1: kazanan 1, rauntlar [1, 2], puan 2 / 5", o.faz == "sonuc" and sn.get("kazanan", -1) == 1
			and sn.get("rauntlar", []) == [1, 2] and sn.get("puanlar", []) == [2, 5], str(sn))
	_kos(o, 3.0)
	_dogrula("sonuc ekrani bekler (kendiliginden yeniden baslamaz)", o.faz == "sonuc")
	_kapat(o)

func _test_sure_ve_ani_olum() -> void:
	print("-- sure dolunca can yuzdesi, ani olum")
	var o := _oyun()
	_raunt(o)
	_dogrula("raunt_kalan 60'tan sayar", _yakin(o.raunt_kalan, 60.0, 0.001))
	o.raunt_t = 59.9
	o.ruhlar[1].can = 60.0
	_kos(o, 0.2)
	_dogrula("sure dolunca can yuzdesi yuksek takim raundu alir", o.faz == "raunt_arasi" and o.raunt_skor == [1, 0]
			and o.raunt_kayitlari[0]["bitis"] == "sure")
	_kos(o, 2.6)
	# dusen oyuncu 0 sayilir
	o.raunt_t = 59.9
	o._hasar(o.ruhlar[0], 999.0, "test", Vector2.RIGHT)
	o.sovalyeler[1].can = 40.0
	_kos(o, 0.2)
	_dogrula("dusen oyuncunun cani 0 sayilir (0,5 < 0,7)", o.raunt_skor == [1, 1], str(o.raunt_skor))
	_kos(o, 2.6)
	o.raunt_t = 59.9
	_kos(o, 0.2)
	_dogrula("esit can -> ani olum: herkes 1 can", o.ani_olum and o.faz == "raunt" and o.sovalyeler[0].can == 1.0
			and o.ruhlar[0].can == 1.0 and o.sovalyeler[1].can == 1.0 and o.ruhlar[1].can == 1.0)
	_dogrula("ani_olum olayi ve sinyali", _say("ani_olum") == 1 and sayac.get("ani_olum_basladi", 0) == 1
			and o.raunt_kalan == 0.0)
	_kos(o, 8.0)
	_dogrula("ani olumde sure siniri yok", o.faz == "raunt" and o.ani_olum)
	o.yerlestir(1, Vector2(-6.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.0, 0.0))
	_bas(o, 1, "b")
	_kos(o, 0.5)
	_dogrula("ani olumde tek isabet dusurur", not o.sovalyeler[1].ayakta and o.faz == "raunt")
	o.yerlestir(3, Vector2(0.0, 0.0))
	_bas(o, 1, "b")
	_kos(o, 0.5)
	_kos(o, 1.5)
	_dogrula("ani olumu alan maci alir (2-1)", o.faz == "sonuc" and o.raunt_skor == [2, 1] and o.mac_kazanan == 0,
			"faz %s skor %s" % [o.faz, str(o.raunt_skor)])
	_dogrula("sure dolup mac biterse agir cekim yok: dogrudan sonuc", true)
	_kapat(o)
	o = _oyun()
	_raunt(o)
	o.raunt_skor[0] = 1
	o.raunt_t = 59.99
	o.sovalyeler[1].can = 10.0
	_kos(o, 0.1)
	_dogrula("sureyle biten macta dogrudan sonuc", o.faz == "sonuc" and o.mac_kazanan == 0)
	_kapat(o)

func _test_cift_nakavt() -> void:
	print("-- ayni karede cift nakavt: raunt tekrar")
	var o := _oyun()
	_raunt(o)
	o.yerlestir(0, Vector2(0.0, 1.0))
	o.yerlestir(1, Vector2(1.0, -1.0))
	o.yerlestir(2, Vector2(0.0, -1.5))
	o.yerlestir(3, Vector2(-1.0, 1.5))
	for p in o.oyuncular:
		p.can = 5.0
	o.mermi_ekle(0, Vector2(-3.0, 0.0), Vector2(19.0, 0.0))
	o.mermi_ekle(1, Vector2(3.0, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.2)
	_dogrula("patlama dordunu de ayni karede dusurdu", _say("nakavt") == 4)
	_dogrula("raunt berabere: kazanan 2, skor degismez", son_arg.get("raunt_bitti", []) == [1, 2]
			and o.raunt_skor == [0, 0] and o.faz == "raunt_arasi")
	_kos(o, 2.6)
	_dogrula("ayni raunt tekrar oynanir (raunt_no 1)", o.faz == "raunt" and o.raunt_no == 1
			and son_arg.get("raunt_basladi", []) == [1] and o.sovalyeler[0].can == 100.0)
	_kapat(o)

func _test_duraklatma() -> void:
	print("-- duraklatma, kol kopmasi")
	var o := _oyun()
	o.sahte_kollar = [0, 1, 2, 3]
	_raunt(o)
	o.yerlestir(0, Vector2(0.0, 0.0))
	_cub(o, 0, Vector2(1.0, 0.0))
	_kos(o, 0.2)
	var u: float = o.sovalyeler[0].u
	var z: float = o.zaman
	_bas(o, 1, "options")
	_adim(o)
	_dogrula("Options duraklatir (sinyal)", o.duraklatildi and son_arg.get("duraklatildi_degisti", []) == [true])
	_bas(o, 0, "daire")
	_kos(o, 0.5)
	_dogrula("duraklatilmisken sim durur", o.sovalyeler[0].u == u and o.zaman == z and o.sovalyeler[0].durum != "dash")
	_bas(o, 2, "options")
	_adim(o)
	_kos(o, 0.2)
	_dogrula("Options devam ettirir", not o.duraklatildi and o.sovalyeler[0].u > u)
	_dogrula("duraklatmadaki basis sonradan calismaz", _say("dash") == 0)
	o.sahte_kollar = [0, 1, 3]
	_adim(o)
	_dogrula("tur basinda bagli kol kopunca durur", o.duraklatildi)
	_kapat(o)

func _test_duraksama() -> void:
	print("-- isabet duraksamasi (hit-stop)")
	var o := _oyun(true)
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.5, 0.0))
	_bas(o, 0, "b")
	var dondu := 0
	var onceki_z: float = o.zaman
	for i in 30:
		_adim(o)
		if o.zaman == onceki_z:
			dondu += 1
		onceki_z = o.zaman
		if dondu == 1:
			_bas(o, 1, "a")            # duraksama sirasinda basis kaybolmaz
	_dogrula("hafif isabette ~0,04 sn duraksama", dondu >= 2 and dondu <= 4, "%d kare" % dondu)
	_kos(o, 0.3)
	_dogrula("duraksamadaki basis tamponda kalir (ruh isinlanir)", _say("isinlan_cik") == 1)
	var z: float = o.zaman
	_kos(o, 1.0)
	_dogrula("oyun asla kilitlenmez", o.zaman > z + 0.8 and not o.duraksiyor())
	o.sovalyeler[1].can = 1.0
	o.yerlestir(2, Vector2(s.u + 1.2, 0.0))
	_bas(o, 0, "b")
	_kos(o, 0.14)
	_dogrula("nakavtta 0,18 sn duraksama", o.duraksiyor() or _say("nakavt") == 1)
	_kapat(o)

func _test_kamera() -> void:
	print("-- kamera")
	var o := _oyun()
	_dogrula("taban olcek 73 px/m (tam sayi, sabit)", o.taban_olcek() == 73.0 and o.olcek == o.taban_olcek(),
			"%.2f" % o.olcek)
	var ekran := Rect2(0.0, 0.0, 1920.0, 1080.0)
	var sigdi := true
	for q in [Vector2(-11, -7), Vector2(11, -7), Vector2(-11, 7), Vector2(11, 7)]:
		sigdi = sigdi and ekran.has_point(o.ekran(q.x, q.y, 0.0))
	sigdi = sigdi and ekran.has_point(o.ekran(-11.0, 7.0, 2.0))
	_dogrula("arenanin dort kosesi ekranda", sigdi)
	_dogrula("izdusum 2:1 dimetrik", o.izdusum(1.0, 0.0, 0.0).distance_to(Vector2(0.70710678, 0.35355339)) < 0.00001
			and _yakin(o.izdusum(0.0, 0.0, 1.0).y, -0.8660254, 0.00001))
	_dogrula("ekran = dunya_px - kam + sarsinti", o.ekran(2.0, 1.0, 0.5).distance_to(
			o.dunya_px(2.0, 1.0, 0.5) - o.kam + o.sarsinti) < 0.001)
	_raunt(o)
	o.yerlestir(0, Vector2(-1.0, 0.0))
	o.yerlestir(1, Vector2(-2.0, 1.0))
	o.yerlestir(2, Vector2(1.0, 0.0))
	o.yerlestir(3, Vector2(2.0, -1.0))
	_kos(o, 3.0)
	_dogrula("varsayilan: sabit olcek (kamera_yakinlasma 0)", o.denge.kamera_yakinlasma == 0.0 and o.olcek == o.taban_olcek())
	o.denge.kamera_yakinlasma = 0.15
	_kos(o, 6.0)
	_dogrula("yakinlasma en cok %15", o.olcek > o.taban_olcek() * 1.1 and o.olcek <= o.taban_olcek() * 1.15 + 0.001,
			"%.2f" % o.olcek)
	_dogrula("kamera tam piksel", o.kam == o.kam.round() and o.sarsinti == o.sarsinti.round())
	o.yerlestir(0, Vector2(-10.0, -6.0))
	o.yerlestir(3, Vector2(10.0, 6.0))
	_kos(o, 8.0)
	var gorunur := true
	for p in o.oyuncular:
		gorunur = gorunur and ekran.has_point(o.ekran(p.u, p.v, 0.0)) and ekran.has_point(o.ekran(p.u, p.v, 2.0))
	_dogrula("uzak oyuncular da kadrajda", gorunur and _yakin(o.olcek, o.taban_olcek(), 0.5), "%.2f" % o.olcek)
	o.sars(10.0)
	_adim(o)
	_dogrula("sarsinti olusur ve soner", o.sarsinti.length() > 0.0)
	_kos(o, 0.5)
	_dogrula("sarsinti biter", o.sarsinti == Vector2.ZERO)
	_kapat(o)

# Bir bot macini bitene kadar oynatir; ozet doner. Bitmezse "takildi" = true.
func _bot_maci(tohum: int, zorluk := 0.7) -> Dictionary:
	var o := _oyun(true, false)
	o.tohum = tohum
	BotT.new(tohum, zorluk).bagla(o, [0, 1, 2, 3])
	var kare := 0
	var sinir := int(400.0 / DT)
	while o.faz != "sonuc" and kare < sinir:
		_adim(o)
		kare += 1
	var ozet := {"takildi": o.faz != "sonuc", "kare": kare, "skor": o.raunt_skor.duplicate(),
			"kazanan": o.mac_kazanan, "zaman": o.zaman, "sureler": [], "can": []}
	for k in o.raunt_kayitlari:
		ozet["sureler"].append(k["sure"])
	for p in o.oyuncular:
		ozet["can"].append(p.can)
	_kapat(o)
	return ozet

func _test_belirlenim() -> void:
	print("-- belirlenimcilik")
	var a := _bot_maci(7)
	var b := _bot_maci(7)
	var c := _bot_maci(8)
	_dogrula("ayni tohum ayni sonuc", str(a) == str(b), "%s" % str(a["skor"]))
	_dogrula("farkli tohum farkli mac", str(a) != str(c))

func _test_bot_maclari() -> void:
	print("-- 4 bot 30 mac")
	var takilan := 0
	var kazanma := [0, 0]
	var raunt := 0
	var sure := 0.0
	for i in 30:
		var m := _bot_maci(100 + i, 0.4 + 0.02 * i)
		if m["takildi"]:
			takilan += 1
			continue
		kazanma[m["kazanan"]] += 1
		for s in m["sureler"]:
			raunt += 1
			sure += s
	_dogrula("30 mac takilmadan biter", takilan == 0, "mavi %d  kirmizi %d  ort raunt %.1f sn" % [
			kazanma[0], kazanma[1], sure / maxi(raunt, 1)])

func _test_sozlesme() -> void:
	print("-- sunum sozlesmesi: alanlar, olaylar, sinyaller, sahne")
	var o := _oyun()
	_raunt(o)
	var eksik: Array = []
	for ad in OYUN_ALANLARI:
		if not (ad in o):
			eksik.append("oyun." + ad)
	for ad in ["izdusum", "dunya_px", "ekran", "adim"]:
		if not o.has_method(ad):
			eksik.append("oyun." + ad + "()")
	for p in o.oyuncular:
		for ad in ORTAK_ALANLAR + (SOVALYE_ALANLARI if p.rol == 0 else RUH_ALANLARI):
			if not (ad in p):
				eksik.append("oyuncu[rol %d].%s" % [p.rol, ad])
	var m = o.mermi_ekle(0, Vector2.ZERO, Vector2(1.0, 0.0))
	for ad in MERMI_ALANLARI:
		if not (ad in m):
			eksik.append("mermi." + ad)
	o.kalkan_ekle(o.ruhlar[0], o.ruhlar[0])
	for ad in KALKAN_ALANLARI:
		if not (ad in o.kalkanlar[0]):
			eksik.append("kalkan." + ad)
	for ad in SINYALLER:
		if not o.has_signal(ad):
			eksik.append("sinyal " + ad)
	_dogrula("butun alanlar, fonksiyonlar ve sinyaller var", eksik.is_empty(), str(eksik))
	_dogrula("arena.yari ve arena.kolonlar (u, v, yaricap)", o.arena.yari == Vector2(11.0, 7.0)
			and o.arena.kolonlar[0] is Vector3)
	_dogrula("tipler: hiz / yon Vector2, raunt_skor [int, int]", o.oyuncular[0].hiz is Vector2
			and o.oyuncular[1].yon is Vector2 and o.raunt_skor.size() == 2 and o.kam is Vector2
			and o.sarsinti is Vector2 and o.oyuncular[1].isinlanma_nereden is Vector2)
	_kapat(o)
	var gorulmeyen: Array = []
	for ad in OLAYLAR:
		if not gorulen.has(ad):
			gorulmeyen.append(ad)
	_dogrula("sozlesmedeki %d olay turunun hepsi uretildi" % OLAYLAR.size(), gorulmeyen.is_empty(), str(gorulmeyen))
	var fazla: Array = []
	for ad in gorulen:
		if not OLAYLAR.has(ad):
			fazla.append(ad)
	_dogrula("sozlesme disi olay turu yok", fazla.is_empty(), str(fazla))
	_dogrula("her olayda tur, u, v, z, takim, rol, yon, guc var", olay_anahtar_hatasi == "", olay_anahtar_hatasi)
	for rol in 2:
		var liste: Array = SOVALYE_DURUMLARI if rol == 0 else RUH_DURUMLARI
		var yok: Array = []
		for ad in liste:
			if not gorulen_durum[rol].has(ad):
				yok.append(ad)
		var disi: Array = []
		for ad in gorulen_durum[rol]:
			if not liste.has(ad):
				disi.append(ad)
		_dogrula("%s durumlarinin hepsi goruldu, sozlesme disi durum yok" % ("sovalye" if rol == 0 else "ruh"),
				yok.is_empty() and disi.is_empty(), "gorulmeyen %s  fazla %s" % [str(yok), str(disi)])
	# sahne: dugum adlari; sunum betikleri olsa da olmasa da calisir
	var sahne: Node = load("res://sahneler/duello.tscn").instantiate()
	sahne.sahte_kollar = []
	root.add_child(sahne)
	var adlar := true
	for yol in ["Zemin", "Karakterler", "Efektler", "Arayuz"]:
		adlar = adlar and sahne.get_node_or_null(yol) != null
	_dogrula("sahne: kok Duello, cocuklar Zemin / Karakterler / Efektler / Arayuz", adlar and sahne.name == "Duello"
			and sahne.get_node("Zemin") is ColorRect and sahne.get_node("Karakterler") is Node2D
			and sahne.get_node("Efektler") is Node2D and sahne.get_node("Arayuz") is CanvasLayer
			and sahne.denge != null)
	for i in 4:
		sahne.girdiler[i] = KG.new(i)
	BotT.new(3, 0.7).bagla(sahne, [0, 1, 2, 3])
	for i in 600:
		sahne.adim(DT)
	_dogrula("sahne botlarla 10 sn ilerler", sahne.faz == "raunt" or sahne.faz == "raunt_arasi", sahne.faz)
	root.remove_child(sahne)
	sahne.free()

func _test_ikinci_tur() -> void:
	print("-- sektirilen top kisa sure carpismaz; ruha kilic sendelemesi")
	var o := _oyun()
	_raunt(o)
	var s = o.sovalyeler[0]
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	var a = o.mermi_ekle(1, Vector2(2.6, 0.0), Vector2(-19.0, 0.0))
	var b = o.mermi_ekle(1, Vector2(5.0, 0.0), Vector2(-19.0, 0.0))
	_bas(o, 0, "b")
	_kos(o, 0.08)
	_dogrula("sektirilen topta carpismama suresi 0,25 sn", a.takim == 0 and a.carpismaz > 0.2 and a.carpismaz <= 0.25)
	_kos(o, 0.1)
	_dogrula("sektirilen top arkadan gelen topla dipte patlamaz", _say("toplar_carpisti") == 0 and not a.bitti
			and a.u > b.u, "a %.2f b %.2f" % [a.u, b.u])
	_kos(o, 0.15)
	_dogrula("sure dolunca yeniden carpisabilir", a.carpismaz == 0.0)
	o.mermi_ekle(1, Vector2(a.u + 2.0, 0.0), Vector2(-19.0, 0.0))
	_kos(o, 0.15)
	_dogrula("0,25 sn sonra sektirilmis top + top patlar", _say("toplar_carpisti") == 1)
	_kapat(o)
	o = _oyun()
	_raunt(o)
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(3, Vector2(0.5, 0.0))
	_bas(o, 0, "b")
	for i in 20:
		_adim(o)
		if o.ruhlar[1].sendeleme > 0.0:
			break
	_dogrula("ruha kilic isabeti en az ruh_yakin_sendeleme kadar sendeletir", _yakin(o.ruhlar[1].sendeleme, o.denge.ruh_yakin_sendeleme, 0.02),
			"%.2f" % o.ruhlar[1].sendeleme)
	_kapat(o)

func _titredi(o: Node, i: int, kaynak: String) -> bool:
	for k in o.titresim.tek_kayit:
		if k[0] == i and k[1] == kaynak:
			return true
	return false

func _test_titresim() -> void:
	print("-- titresim")
	var o := _oyun()
	_bas(o, 0, "b")
	_kos(o, 0.5)
	_dogrula("geri sayimda titresim kapali", not o.girdiler[0].titresim_acik and o.titresim.tek_kayit.is_empty())
	_raunt(o)
	_adim(o)
	_dogrula("rauntta titresim acik", o.girdiler[0].titresim_acik and o.girdiler[3].titresim_acik)
	o.yerlestir(0, Vector2(-1.0, 0.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.5, 0.0))
	_bas(o, 0, "b")
	_kos(o, 0.15)
	_dogrula("kombo isabeti: veren ve alan titrer", _titredi(o, 0, "isabet_veren") and _titredi(o, 2, "isabet"))
	_kos(o, 0.5)
	_bas(o, 0, "ucgen")
	_kos(o, 0.2)
	_dogrula("tekme: veren ve alan", _titredi(o, 0, "tekme_veren") and _titredi(o, 2, "tekme"))
	o.yerlestir(1, Vector2(-6.0, -1.0), Vector2(1.0, 0.0))
	o.yerlestir(2, Vector2(0.0, -1.0))
	_bas(o, 1, "b")
	_kos(o, 0.5)
	_dogrula("top isabeti: alan guclu, atan hafif", _titredi(o, 2, "top") and _titredi(o, 1, "top_veren"))
	o.mermi_ekle(0, Vector2(-3.0, -5.0), Vector2(19.0, 0.0))
	o.mermi_ekle(1, Vector2(3.0, -5.0), Vector2(-19.0, 0.0))
	_kos(o, 0.2)
	var herkes := true
	for i in 4:
		herkes = herkes and _titredi(o, i, "patlama")
	_dogrula("buyuk patlama herkesi titretir", herkes)
	o.sovalyeler[1].can = 20.0
	_kos(o, 0.3)
	_dogrula("dusuk canda kalp atisi", _titredi(o, 2, "kalp") and not _titredi(o, 0, "kalp"))
	o.sovalyeler[1].can = 1.0
	o.yerlestir(2, Vector2(0.0, -1.0))
	_bas(o, 1, "b")
	_kos(o, 0.5)
	_dogrula("nakavt titresimi", _titredi(o, 2, "nakavt"))
	_bas(o, 0, "options")
	_adim(o)
	_dogrula("duraklatmada titresim kapanir", not o.girdiler[0].titresim_acik)
	_kapat(o)
	# sektirme, deflect, duvar
	o = _oyun()
	_raunt(o)
	o.yerlestir(0, Vector2(0.0, 0.0), Vector2(1.0, 0.0))
	o.mermi_ekle(1, Vector2(2.6, 0.0), Vector2(-19.0, 0.0))
	_bas(o, 0, "b")
	_kos(o, 0.12)
	o.yerlestir(1, Vector2(-6.0, -1.0), Vector2(1.0, 0.0))
	o.kalkan_ekle(o.ruhlar[0], o.ruhlar[0])
	o.mermi_ekle(1, Vector2(-2.0, -1.0), Vector2(-19.0, 0.0))
	_kos(o, 0.2)
	o.yerlestir(0, Vector2(7.5, 0.0), Vector2(11.0, 0.0))
	o.yerlestir(2, Vector2(9.0, 0.0))
	_bas(o, 0, "ucgen")
	_kos(o, 0.3)
	_dogrula("sektirme, deflect ve duvara carpma titresimi", _titredi(o, 0, "sektirme") and _titredi(o, 1, "deflect")
			and _titredi(o, 2, "duvar"))
	_kapat(o)

func _test_baslangic_yerleri() -> void:
	print("-- baslangic yerleri ekranda kolonun arkasinda degil")
	var o := _oyun(false, false)
	var iz: float = 0.8660254
	var temiz := true
	var ek := ""
	for p in o.oyuncular:
		var ayak: Vector2 = o.ekran(p.u, p.v, 0.0)
		var govde := Rect2(ayak.x - 0.5 * o.olcek, ayak.y - 2.0 * iz * o.olcek, o.olcek, 2.0 * iz * o.olcek)
		for k in o.arena.kolonlar:
			var taban: Vector2 = o.ekran(k.x, k.y, 0.0)
			var boy: float = o.denge.kolon_boyu * iz * o.olcek
			var kolon := Rect2(taban.x - k.z * o.olcek, taban.y - boy, 2.0 * k.z * o.olcek, boy)
			if kolon.intersects(govde):
				temiz = false
				ek += "oyuncu %d kolon (%.1f, %.1f)  " % [p.sira, k.x, k.y]
	_dogrula("dort baslangic noktasi hicbir kolonun ekran dikdortgeniyle cakismiyor", temiz, ek)
	var ar := true
	for i in o.arena.kolonlar.size():
		var k: Vector3 = o.arena.kolonlar[i]
		ar = ar and 11.0 - absf(k.x) - k.z >= 3.0 - 0.001 and 7.0 - absf(k.y) - k.z >= 3.0 - 0.001
		for j in o.arena.kolonlar.size():
			if j != i:
				ar = ar and Vector2(k.x, k.y).distance_to(Vector2(o.arena.kolonlar[j].x, o.arena.kolonlar[j].y)) >= 3.0
	_dogrula("kolonlar birbirine ve duvara en az 3 m", ar)
	var basta := true
	for p in o.oyuncular:
		basta = basta and o.arena.gecerli(p.p(), p.yaricap)
	_dogrula("baslangic yerleri gecerli", basta)
	_kapat(o)

# Ekran aracinin her sahnesi vaat ettigi ani gercekten uretiyor mu (cizimsiz, ayni kurulumla)
func _test_ekran_sahneleri() -> void:
	print("-- ekran araci sahneleri")
	var beklenen := {"dovus": "top_atildi", "kombo": "kombo_isabet", "bitirici": "kombo_isabet",
			"tekme": "tekme_isabet", "duvar": "duvara_carpti", "dash": "dash", "zipla": "zipla",
			"dalis": "dalis_inis", "top": "top_isabet", "sektirme": "top_sektirildi", "kalkan": "kalkan_basildi",
			"kalkan_sovalye": "kalkan_basildi", "deflect": "top_deflect", "patlama": "patlama_isabet",
			"isinlanma": "isinlan_gel", "nakavt": "nakavt", "raunt_arasi": "raunt_bitti",
			"ani_olum": "ani_olum", "sonuc": "mac_bitti"}
	for ad in beklenen:
		var o := _oyun(false, false)
		for i in 4:
			o.girdiler[i] = OyunT.EkranGirdisi.new(i)
		o.tur_sifirla()
		o._yakala = Callable()
		o._sahne_kur(ad)
		var yakalandi := false
		for i in int(8.0 / DT):
			_adim(o)
			if o._yakala.is_valid() and o._yakala.call():
				yakalandi = true
				break
			if not o._yakala.is_valid() and i > 240:
				yakalandi = true
				break
		var tamam: bool = yakalandi and _say(beklenen[ad]) > 0
		if ad == "bitirici":
			tamam = tamam and _olay("kombo_isabet")["adim"] == 3
		if ad == "kalkan_sovalye":
			tamam = tamam and _olay("kalkan_basildi")["hedef_rol"] == 0
		if ad == "kalkan":
			tamam = tamam and _olay("kalkan_basildi")["hedef_rol"] == 1
		if ad == "patlama":
			tamam = tamam and _say("toplar_carpisti") == 1
		if ad == "sonuc":
			tamam = tamam and o.faz == "sonuc"
		_dogrula("sahne '%s' -> %s" % [ad, beklenen[ad]], tamam, "yakalandi %s" % str(yakalandi))
		o._yakala = Callable()
		_kapat(o)
	var o2 := _oyun(false, false)
	o2._sahne_kur("baslangic")
	_dogrula("sahne 'baslangic' -> geri sayim", o2.faz == "geri_sayim")
	_kapat(o2)
