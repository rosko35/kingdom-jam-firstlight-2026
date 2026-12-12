class_name DagOlaylari
extends RefCounted

# Son Savas dag olaylari (takim karari 12 Aralik; daralan arenanin yerine duelloyu zamanla sikistirir).
# Duellonun olay_baslangici'nci saniyesinden itibaren olaylar gelir; iki olay arasi olay_araligi_bas'tan
# olay_araligi_son'a iner. Sira tohumlu karisik torba: her dortlu turda dort olay birer kez.
# Her olayin olay_uyari sn'lik uyarisi var, sonra etkisi:
#   ruzgar  : ruzgar_suresi boyunca sovalyeleri yon'e surukler; itmeler ruzgar yonunde uzar.
#   yildirim: hedef sovalyenin (iki takima sirayla) yakininda halka; dusunce icindekilere hasar + sersem.
#   kaya    : terasi boydan boya gecen kaya (yolu uyarida seritle gorunur); carptigina hasar + itme.
#   buz     : buz_suresi boyunca bolgede buz (kayma, itme carpani). En cok buz_en_cok bolge.
# Etkilerin sovalyelere uygulanmasi son_savas.gd'de (sovalyeler orada). Bu sinif yalnizca zamanlama,
# yer secimi ve durum tutar; tum rastgelelik kendi tohumlu rng'sinden gelir (tekrarlanabilir).

const TURLER := ["ruzgar", "yildirim", "kaya", "buz"]

class Olay:
	var tur := ""
	var sira := 0                 # kacinci olay (1'den)
	var durum := "uyari"          # uyari, etkin, bitti
	var t := 0.0                  # bu durumda gecen sure
	var takim := -1               # yildirim: hedef takim
	var p := Vector2.ZERO         # yildirim / buz merkezi; kaya: su anki yeri
	var yon := Vector2.ZERO       # ruzgar ve kaya yonu (birim)
	var bas := Vector2.ZERO       # kaya yolu
	var son := Vector2.ZERO
	var vurulanlar: Array = []    # bu olayda etkilenen takimlar (bir kez)

	func kaya_yeri(d: SavasDenge) -> Vector2:
		if durum != "etkin":
			return bas
		return bas + yon * minf(t * d.kaya_hizi, bas.distance_to(son))

var d: SavasDenge
var rng := RandomNumberGenerator.new()
var torba: Array = []             # siradaki olay turleri
var siradaki := ""                # bir sonraki olayin turu (arayuz)
var sonraki_t := 0.0              # bir sonraki uyarinin duello zamani
var olaylar: Array = []           # suren olaylar (uyari / etkin)
var sayac := 0                    # baslayan olay sayisi
var gecmis: Array = []            # [tur, duello zamani] (test: tekrarlanabilirlik, siklik)
var parlama := 0.0                # yildirim parlamasi (kalan sn)
var _yildirim_sira := 0
# Bu karenin degisiklikleri: {"ne": "uyari" / "etkin" / "bitti", "olay": Olay}
var bu_kare: Array = []

func _init(p_d: SavasDenge, tohum: int) -> void:
	d = p_d
	rng.seed = tohum
	sonraki_t = d.olay_baslangici
	_torba_doldur()
	siradaki = torba[0]

func _torba_doldur() -> void:
	var t: Array = TURLER.duplicate()
	for i in range(t.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x = t[i]
		t[i] = t[j]
		t[j] = x
	# iki torba arasinda ayni olay ust uste gelmesin
	if not torba.is_empty() and torba.back() == t[0]:
		var x2 = t[0]
		t[0] = t[1]
		t[1] = x2
	torba.append_array(t)

# Duello zamani dt'deki aralik (uyari basindan uyari basina)
func aralik(duello_t: float) -> float:
	var k := clampf((duello_t - d.olay_baslangici) / maxf(d.olay_sikisma_suresi, 0.001), 0.0, 1.0)
	return lerpf(d.olay_araligi_bas, d.olay_araligi_son, k)

# Bir sonraki olayin uyarisina kalan sure
func kalan(duello_t: float) -> float:
	return maxf(0.0, sonraki_t - duello_t)

# sovalye_yerleri: [Vector2, Vector2] (yildirim hedefi icin); arena: kenar siniri
func guncelle(dt: float, duello_t: float, sovalye_yerleri: Array, arena: SavasArena) -> void:
	bu_kare.clear()
	parlama = maxf(0.0, parlama - dt)
	for o in olaylar:
		_ilerle(o, dt)
	olaylar = olaylar.filter(func(x): return x.durum != "bitti")
	while duello_t >= sonraki_t:
		var tur: String = torba.pop_front()
		if torba.size() < 2:
			_torba_doldur()
		siradaki = torba[0]
		_baslat(tur, sonraki_t, sovalye_yerleri, arena)
		sonraki_t += aralik(sonraki_t)

func _baslat(tur: String, zaman: float, yerler: Array, arena: SavasArena) -> void:
	sayac += 1
	var o := Olay.new()
	o.tur = tur
	o.sira = sayac
	# her olay ayni sayida rastgele sayi tuketir: sira degismedikce sonuc degismez
	var r1 := rng.randf()
	var r2 := rng.randf()
	match tur:
		"ruzgar":
			var a := r1 * TAU
			o.yon = Vector2(cos(a), sin(a))
		"yildirim":
			o.takim = _yildirim_sira % 2
			_yildirim_sira += 1
			var hedef: Vector2 = yerler[o.takim]
			var a2 := r1 * TAU
			o.p = arena.sinira_kis(hedef + Vector2(cos(a2), sin(a2)) * d.yildirim_sapma * sqrt(r2), 0.3)
		"kaya":
			var a3 := r1 * TAU
			o.yon = Vector2(cos(a3), sin(a3))
			var n := Vector2(-o.yon.y, o.yon.x)
			var c := n * (r2 * 2.0 - 1.0) * d.kaya_yol_sapma
			var l := d.arena_yaricapi + 3.5
			o.bas = c - o.yon * l
			o.son = c + o.yon * l
			o.p = o.bas
		"buz":
			var a4 := r1 * TAU
			o.p = Vector2(cos(a4), sin(a4)) * sqrt(r2) * d.buz_merkez_siniri
			# en cok buz_en_cok bolge: en eskisi erken erir
			var buzlar := olaylar.filter(func(x): return x.tur == "buz")
			while buzlar.size() >= d.buz_en_cok:
				var eski = buzlar.pop_front()
				eski.durum = "bitti"
				bu_kare.append({"ne": "bitti", "olay": eski})
			olaylar = olaylar.filter(func(x): return x.durum != "bitti")
	olaylar.append(o)
	gecmis.append([tur, zaman])
	bu_kare.append({"ne": "uyari", "olay": o})

func _ilerle(o: Olay, dt: float) -> void:
	o.t += dt
	if o.durum == "uyari":
		if o.t >= d.olay_uyari:
			o.t -= d.olay_uyari
			o.durum = "etkin"
			if o.tur == "yildirim":
				parlama = d.yildirim_parlama
			bu_kare.append({"ne": "etkin", "olay": o})
		return
	if o.durum != "etkin":
		return
	var bitis := 0.0
	match o.tur:
		"ruzgar":
			bitis = d.ruzgar_suresi
		"yildirim":
			bitis = 0.35          # yalnizca gorsel kuyruk (hasar etkin anda)
		"kaya":
			o.p = o.kaya_yeri(d)
			bitis = o.bas.distance_to(o.son) / maxf(d.kaya_hizi, 0.001)
		"buz":
			bitis = d.buz_suresi
	if o.t >= bitis:
		o.durum = "bitti"
		bu_kare.append({"ne": "bitti", "olay": o})

# Su an esen ruzgar (yoksa sifir): yon * hiz
func ruzgar() -> Vector2:
	for o in olaylar:
		if o.tur == "ruzgar" and o.durum == "etkin":
			return o.yon * d.ruzgar_hizi
	return Vector2.ZERO

# p noktasi etkin bir buz bolgesinde mi
func buzda(p: Vector2) -> bool:
	for o in olaylar:
		if o.tur == "buz" and o.durum == "etkin" and p.distance_to(o.p) <= d.buz_yaricapi:
			return true
	return false

func etkin_olaylar(tur: String) -> Array:
	return olaylar.filter(func(x): return x.tur == tur and x.durum == "etkin")

# Arayuz: su an uyarisi / etkisi suren ilk olay (yoksa null)
func suren() -> Olay:
	var en: Olay = null
	for o in olaylar:
		if o.tur == "buz" and o.durum == "etkin":
			continue
		if en == null or o.sira > en.sira:
			en = o
	return en
