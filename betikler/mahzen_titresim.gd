class_name MahzenTitresim
extends RefCounted

# Golge Mahzeni kol titresimi (Alev Diyari'ndaki titresim.gd yaklasimi):
# - Surekli: golem sovalyeye yaklastikca (denge.titresim_golem_mesafesi'nden) artan dusuk titresim;
#   yalnizca golem isiktayken ya da kovalarken (K8: karanlikta yaklasma sizmasin).
# - Tek vurus (tek()): yakalanma guclu 0,5 sn, muhur vurusu kisa, muhur kirilinca orta,
#   kivilcim birakinca ruhta kisa. Tek vurus suresince o kolun surekli titresimi bekler.
#   Tek vurus bir motoru, o anda suren surekli istegin altina indirmez: her motor max(tek, surekli).
# - Gecikmeli vurus (tek_gecikmeli()): yakalanmadan sonra muhur kapandi vurusu gibi. Kuyruk
#   duraklatmada, oyun disinda ve tur basinda (hepsini_durdur) temizlenir.
# Oyun disinda ve duraklatmada hicbir kol titremez (Girdi.titresim_acik).

var son_istek := {}               # girdi indeksi -> [zayif, guclu, kaynak] (test icin)
var _gonderilen := {}             # girdi indeksi -> [zayif, guclu, kalan_sure]
var _tek_kalan := [0.0, 0.0, 0.0, 0.0]
var tek_kayit: Array = []         # [girdi, kaynak] (test icin; tur basinda temizlenir)
var _gecikmeli: Array = []        # [kalan_sure, girdi, deger, kaynak]

func tek(oyun: Node, i: int, deger: Vector3, kaynak: String) -> void:
	var g: Girdi = oyun.girdiler[i]
	if not g.titresim_acik:
		return
	var zayif := deger.x
	var guclu := deger.y
	var suren = son_istek.get(i)
	if suren != null:
		zayif = maxf(zayif, suren[0])
		guclu = maxf(guclu, suren[1])
	g.titret(zayif, guclu, deger.z)
	_tek_kalan[i] = deger.z
	_gonderilen.erase(i)
	tek_kayit.append([i, kaynak])

# gecikme sn sonra tek() gibi calisir; oyun disinda / duraklatmada bekleyenler atilir.
func tek_gecikmeli(i: int, deger: Vector3, kaynak: String, gecikme: float) -> void:
	_gecikmeli.append([gecikme, i, deger, kaynak])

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
	if not acik:
		_gecikmeli.clear()
	elif not _gecikmeli.is_empty():
		var bekleyen: Array = []
		for q in _gecikmeli:
			q[0] -= dt
			if q[0] <= 0.0:
				tek(oyun, q[1], q[2], q[3])
			else:
				bekleyen.append(q)
		_gecikmeli = bekleyen
	var istekler := {}
	if acik:
		for t in 2:
			var s: MahzenSovalye = oyun.sovalyeler[t]
			var gl: Golem = oyun.golemler[t]
			var uzak := Vector2(gl.u - s.u, gl.v - s.v).length()
			var gorunur: bool = gl.durum == "kovalama" or oyun.isik_seviyesi(t, gl.u, gl.v) > 0.0
			if gorunur and uzak < d.titresim_golem_mesafesi:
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
	_gecikmeli.clear()
	son_istek = {}
	tek_kayit.clear()
