class_name MahzenTitresim
extends RefCounted

# Golge Mahzeni kol titresimi (Alev Diyari'ndaki titresim.gd yaklasimi):
# - Surekli: golem sovalyeye yaklastikca (denge.titresim_golem_mesafesi'nden) artan dusuk titresim.
# - Tek vurus (tek()): yakalanma guclu 0,5 sn, muhur vurusu kisa, muhur kirilinca orta,
#   kivilcim birakinca ruhta kisa. Tek vurus suresince o kolun surekli titresimi bekler.
# Oyun disinda ve duraklatmada hicbir kol titremez (Girdi.titresim_acik).

var son_istek := {}               # girdi indeksi -> [zayif, guclu, kaynak] (test icin)
var _gonderilen := {}             # girdi indeksi -> [zayif, guclu, kalan_sure]
var _tek_kalan := [0.0, 0.0, 0.0, 0.0]
var tek_kayit: Array = []         # [girdi, kaynak] (test icin; tur basinda temizlenir)

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String) -> void:
	var g: Girdi = oyun.girdiler[i]
	if not g.titresim_acik:
		return
	g.titret(deger.x, deger.y, deger.z)
	_tek_kalan[i] = deger.z
	_gonderilen.erase(i)
	tek_kayit.append([i, kaynak])

func guncelle(dt: float, oyun: Node) -> void:
	var d: MahzenDenge = oyun.denge
	var acik: bool = oyun.durum == "oyun" and not oyun.duraklatildi
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if g.titresim_acik and not acik:
			g.titresimi_durdur()
			_gonderilen.erase(i)
			_tek_kalan[i] = 0.0
		g.titresim_acik = acik
		_tek_kalan[i] = maxf(0.0, _tek_kalan[i] - dt)
	var istekler := {}
	if acik:
		for t in 2:
			var s: MahzenSovalye = oyun.sovalyeler[t]
			var gl: Golem = oyun.golemler[t]
			var uzak := Vector2(gl.u - s.u, gl.v - s.v).length()
			if uzak < d.titresim_golem_mesafesi:
				var k := 1.0 - uzak / d.titresim_golem_mesafesi
				istekler[t * 2] = [lerpf(d.titresim_golem_zayif_az, d.titresim_golem_zayif_cok, k),
						d.titresim_golem_guclu_cok * k, "golem"]
	son_istek = istekler
	for i in 4:
		var g: Girdi = oyun.girdiler[i]
		if _tek_kalan[i] > 0.0:
			continue
		var eski = _gonderilen.get(i)
		if not istekler.has(i):
			if eski != null:
				g.titresimi_durdur()
				_gonderilen.erase(i)
			continue
		var ist: Array = istekler[i]
		var yeniden: bool = eski == null or absf(eski[0] - ist[0]) > 0.02 \
				or absf(eski[1] - ist[1]) > 0.02 or eski[2] <= dt * 2.0
		if yeniden:
			g.titret(ist[0], ist[1], d.titresim_yenileme)
			_gonderilen[i] = [ist[0], ist[1], d.titresim_yenileme]
		else:
			eski[2] -= dt

func hepsini_durdur(oyun: Node) -> void:
	for i in 4:
		oyun.girdiler[i].titresimi_durdur()
	_gonderilen.clear()
	_tek_kalan = [0.0, 0.0, 0.0, 0.0]
	son_istek = {}
	tek_kayit.clear()
