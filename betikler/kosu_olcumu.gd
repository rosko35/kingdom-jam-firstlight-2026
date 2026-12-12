extends SceneTree

# Hayat Kosusu denge olcum araci (yalnizca olcum; oyunda ve testlerde kullanilmaz).
# Kullanim:
#   Godot --headless --path . --script res://betikler/kosu_olcumu.gd -- [senaryo] [anahtar=deger ...]
# Senaryolar: aa (varsayilan; 4 akilli bot), yardim (esin sovalyesi akilli / yardimci / yok), tuzaksiz (kor kosu).
# Anahtarlar:
#   ntoh=16     tohum sayisi (1..ntoh)
#   sapma=0.3   tuzakci basma zamanlama sapmasi (+-sn); verilmezse 0.3 ve 0.5 ikisi de kosulur
#   tepki=0.22  kosucu tepki gecikmesi tabani (sn); + U(0; tepki_yayi=0.15). 0 = kusursuz bot (eski davranis)
#   hamle=1     tuzakci ruh hamlesini kullanir (KosuBot.hamle_kullan)
#   <alan>=deger  KosuDenge alan ezmesi (or. ruzgar_uyari=0.75, ucus_hizi=10); uyari_k=1.5 dort uyariyi birden carpar
#   ayrinti=1   her kosuyu ayri yazar
# VARSAYIMLAR (insan benzeri bot):
#   - Insan bot gibi kusursuz degil: kosucu uyariyi uyari basladiktan 0,22 + U(0; 0,15) sn sonra fark eder
#     (insan tepkisi ~0,22-0,37 sn); tuzakci dugmeye basma aninda +-0,3 (iyi) ya da +-0,5 (acemi) sn sapar.
#   - Bu iki sapma TOHUMLU ve rastgele; ayni tohum ayni sonucu verir. Gercek insan olcumu degildir:
#     takim oynayinca sayilar degisir. Hedef tur suresi 60-90 sn (Ali karari, 12 Aralik).
#   - Tur sonu = oyunun bittigi an (ikinci bitiren ya da sure siniri 150 sn). Bitmeyen kosu = sure siniri doldu.
#   - Bolum basina olum: olum anindaki kosucu v'si, bolum_sinirlari'na (checkpoint kayasi ortasi) gore 5 bolume atilir.
#   - Genis bosluk penceresi: [kalkis kenari - 1, inis kenari + 4] m; icindeki olumler "gb" sayilir
#     (inis kayasindaki tuzaklar dahil). Sayilar sapma / tepkiye duyarlidir.
const DT := 1.0 / 60.0
const TURLER := ["dusen_kaya", "kutuk", "ruh_alevi", "ruzgar"]

var kayit: Array = []
var _olumler: Array = []        # [takim, neden, v]
var _oyun_ref: Node = null

func _sinyal(a = null, b = null, c = null, d = null) -> void:
	var args := [a, b, c, d].filter(func(x): return x != null)
	var ad: String = args.pop_back()
	kayit.append([ad, args])
	if ad == "kosucu_oldu" and _oyun_ref != null:
		_olumler.append([args[0], args[1], float(_oyun_ref.kosucular[args[0]].v)])

func _oyun(ayar: Dictionary) -> Node:
	var o: Node = load("res://sahneler/hayat_kosusu.tscn").instantiate()
	var d: KosuDenge = load("res://betikler/kosu_denge.tres").duplicate()
	for k in ayar:
		d.set(k, ayar[k])
	o.denge = d
	root.add_child(o)
	o.set_process(false)
	o.get_node("Yari0/Karakterler").set_process(false)
	o.get_node("Yari1/Karakterler").set_process(false)
	o.get_node("Arayuz/Gosterge").set_process(false)
	o.sahte_kollar = []
	o.tur_sifirla()
	kayit = []
	_olumler = []
	_oyun_ref = o
	for ad in ["tuzak_uyari", "tuzak_isabet", "kosucu_oldu", "yardim_kilit", "yardim_yakaladi", "kil_payi", "ruh_hamlesi"]:
		o.connect(ad, _sinyal.bind(ad))
	return o

func _yaris(kip: Array, tohum: int, sapma: float, ayar: Dictionary, tepki: float, hamle: bool, limit := 200.0) -> Dictionary:
	var o := _oyun(ayar)
	for i in 4:
		var b := KosuBot.new(o, i, kip[i], tohum)
		b.tepki = tepki
		b.hamle_kullan = hamle
		o.girdiler[i] = b
	for i in [0, 2]:
		o.girdiler[i].zamanlama_hatasi = sapma
	var n := 0
	while o.faz == "geri_sayim" and n < 1000:
		o._process(DT); n += 1
	n = 0
	var bekle := [0.0, 0.0]
	var olu := [0.0, 0.0]
	while o.faz != "sonuc" and n < int(60 * limit):
		o._process(DT); n += 1
		for t in 2:
			var k: KosuKosucu = o.kosucular[t]
			if k.bitirdi:
				continue
			if not k.canli() or k.durum in ["dusus", "olu", "dogma", "yakalandi"]:
				olu[t] += DT
			elif k.yerde and k.hiz.length() < 1.0:
				bekle[t] += DT
	var s: Dictionary = o.sonuc.duplicate()
	s["son"] = o.zaman
	s["bekle"] = bekle
	s["olu"] = olu
	var bas := [{}, {}]
	var isb := [{}, {}]
	for k in kayit:
		var a: Array = k[1]
		if k[0] == "tuzak_uyari":
			bas[a[0]][a[1]] = bas[a[0]].get(a[1], 0) + 1
		elif k[0] == "tuzak_isabet":
			isb[a[0]][a[1]] = isb[a[0]].get(a[1], 0) + 1
	s["bas"] = bas
	s["isb"] = isb
	for ad in ["yardim_kilit", "yardim_yakaladi", "kil_payi", "ruh_hamlesi"]:
		s[ad] = kayit.filter(func(k): return k[0] == ad).size()
	s["olum_listesi"] = _olumler.duplicate()
	s["bolum_sinirlari"] = o.parkur.bolum_sinirlari.duplicate()
	s["genis"] = o.parkur.genis_bosluklar.duplicate(true)
	_oyun_ref = null
	o.queue_free()
	return s

func _initialize() -> void:
	process_frame.connect(_calis, CONNECT_ONE_SHOT)

func _ayar_coz(args: Array) -> Dictionary:
	var a := {}
	for x in args:
		if "=" in x:
			var p: PackedStringArray = x.split("=")
			a[p[0]] = float(p[1])
	return a

func _bolum(v: float, sinirlar: Array) -> int:
	for i in sinirlar.size():
		if v < float(sinirlar[i]):
			return i
	return sinirlar.size()

func _ort(a: Array) -> float:
	return a.reduce(func(x, y): return x + y, 0.0) / maxf(1, a.size())

func _ozet(etiket: String, kip: Array, ayar: Dictionary, tohumlar: Array, sapmalar: Array, tepki: float, hamle: bool, ayrinti := false) -> Dictionary:
	var sureler := []
	var ilkler := []
	var bitmeyen := 0
	var olum := 0
	var kosu := 0
	var bas := {}
	var isb := {}
	var kazan := [0, 0, 0]
	var tb := 0.0
	var to := 0.0
	var bolum_olum := [0, 0, 0, 0, 0]
	var gb_olum := {}      # genis bosluk sirasi -> sayi
	var gb_neden := {}
	var kil := 0
	for sap in sapmalar:
		for t in tohumlar:
			var s := _yaris(kip, t, sap, ayar, tepki, hamle)
			var b: Array = s["bitirdi"]
			for i in 2:
				if not b[i]:
					bitmeyen += 1
				tb += s["bekle"][i]
				to += s["olu"][i]
				olum += s["olumler"][i]
				kosu += 1
				for k in s["bas"][i]:
					bas[k] = bas.get(k, 0) + s["bas"][i][k]
				for k in s["isb"][i]:
					isb[k] = isb.get(k, 0) + s["isb"][i][k]
			sureler.append(s["son"])
			var f := []
			for i in 2:
				if b[i]:
					f.append(s["sureler"][i])
			if not f.is_empty():
				ilkler.append(f.min())
			kazan[int(s["kazanan"])] += 1
			kil += s["kil_payi"]
			for ol in s["olum_listesi"]:
				var v: float = ol[2]
				bolum_olum[mini(4, _bolum(v, s["bolum_sinirlari"]))] += 1
				var gi := 0
				for g in s["genis"]:
					if v >= float(g["v0"]) - 1.0 and v <= float(g["v1"]) + 4.0:
						gb_olum[gi] = gb_olum.get(gi, 0) + 1
						var key := "%d:%s" % [gi, ol[1]]
						gb_neden[key] = gb_neden.get(key, 0) + 1
					gi += 1
			if ayrinti:
				print("   tohum %d sap %.1f sure %s olum %s bitti %s kaz %s" % [t, sap, s["sureler"], s["olumler"], b, s["kazanan"]])
	sureler.sort()
	ilkler.sort()
	var oran := ""
	var diger_b := 0
	var diger_i := 0
	for k in TURLER:
		oran += "%s %d/%d=%.0f%% " % [k, isb.get(k, 0), bas.get(k, 0), 100.0 * isb.get(k, 0) / maxf(1, bas.get(k, 0))]
		if k != "ruzgar":
			diger_b += bas.get(k, 0)
			diger_i += isb.get(k, 0)
	var diger_oran: float = 100.0 * diger_i / maxf(1, diger_b)
	var ruzgar_oran: float = 100.0 * isb.get("ruzgar", 0) / maxf(1, bas.get("ruzgar", 0))
	var ortanca: float = sureler[sureler.size() / 2]
	print("%s | tur sonu med %.1f ort %.1f [%.1f..%.1f] | ilk bitis med %.1f | bitmeyen %d/%d | olum/kosu %.1f | kazanan M%d K%d B%d" % [
		etiket, ortanca, _ort(sureler), sureler[0], sureler[-1],
		ilkler[ilkler.size() / 2] if ilkler.size() > 0 else -1.0, bitmeyen, kosu, float(olum) / kosu, kazan[0], kazan[1], kazan[2]])
	print("     isabet (basma = uyari sayisi): ", oran, "| diger uc ort %.0f%% ruzgar %.0f%% oran %.2f" % [diger_oran, ruzgar_oran, ruzgar_oran / maxf(0.1, diger_oran)])
	print("     bolum basina olum (toplam, kosu basina): B1 %d B2 %d B3 %d B4 %d B5 %d | %s" % [
		bolum_olum[0], bolum_olum[1], bolum_olum[2], bolum_olum[3], bolum_olum[4],
		", ".join(bolum_olum.map(func(x): return "%.2f" % (float(x) / kosu)))])
	print("     genis bosluk olumleri (sira: sayi): %s neden %s | kosu basina yem bekleme %.1f sn, olu/dusus %.1f sn | kil payi %d" % [gb_olum, gb_neden, tb / kosu, to / kosu, kil])
	return {"ortanca": ortanca, "ruzgar": ruzgar_oran, "diger": diger_oran, "bitmeyen": bitmeyen, "kosu": kosu}

func _calis() -> void:
	var args := OS.get_cmdline_user_args()
	var senaryo := "aa"
	if args.size() > 0 and not ("=" in args[0]):
		senaryo = args[0]
	var ayar := _ayar_coz(args)
	var tepki: float = ayar.get("tepki", 0.22)
	ayar.erase("tepki")
	var hamle: bool = float(ayar.get("hamle", 0.0)) > 0.5
	ayar.erase("hamle")
	var ntoh: int = int(ayar.get("ntoh", 16))
	ayar.erase("ntoh")
	var sapmalar := [0.3, 0.5]
	if ayar.has("sapma"):
		sapmalar = [float(ayar["sapma"])]
		ayar.erase("sapma")
	var uk: float = float(ayar.get("uyari_k", 1.0))
	ayar.erase("uyari_k")
	if uk != 1.0:
		var d0 := KosuDenge.new()
		var ru: float = float(ayar.get("ruzgar_uyari", d0.ruzgar_uyari))
		ayar["dusen_uyari"] = snappedf(float(ayar.get("dusen_uyari", d0.dusen_uyari)) * uk, 0.01)
		ayar["kutuk_uyari"] = snappedf(float(ayar.get("kutuk_uyari", d0.kutuk_uyari)) * uk, 0.01)
		ayar["alev_uyari"] = snappedf(float(ayar.get("alev_uyari", d0.alev_uyari)) * uk, 0.01)
		ayar["ruzgar_uyari"] = snappedf(ru * uk, 0.01)
	var ayrinti: bool = float(ayar.get("ayrinti", 0.0)) > 0.5
	ayar.erase("ayrinti")
	var tohumlar := range(1, ntoh + 1)
	var AAAA := ["akilli", "akilli", "akilli", "akilli"]
	var et := "%s %s tepki %.2f hamle %s" % [senaryo, ayar, tepki, hamle]
	match senaryo:
		"aa":
			_ozet(et, AAAA, ayar, tohumlar, sapmalar, tepki, hamle, ayrinti)
		"yardim":
			_ozet(et + " K-sov=akilli", AAAA, ayar, tohumlar, sapmalar, tepki, hamle, ayrinti)
			_ozet(et + " K-sov=yardimci", ["akilli", "akilli", "yardimci", "akilli"], ayar, tohumlar, sapmalar, tepki, hamle, ayrinti)
			_ozet(et + " K-sov=yok", ["akilli", "akilli", "yok", "akilli"], ayar, tohumlar, sapmalar, tepki, hamle, ayrinti)
		"tuzaksiz":
			_ozet(et, ["yok", "kor", "yok", "kor"], ayar, [1], [0.0], 0.0, false, true)
	quit()
