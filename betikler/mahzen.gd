class_name Mahzen
extends RefCounted

# Golge Mahzeni dunyasi: iki oda u ekseninde yan yana, aralarinda ortak (perde) duvar.
# Oda t, t takiminin odasidir. Iki odanin yerlesimi birebir aynidir (yerel koordinat ayni,
# yalnizca u ekseninde kaydirilmis). Carpisma elle: daire ~ kutu, eksen eksen kayarak.

var d: MahzenDenge
var oda_u0: Array = [0.0, 0.0]       # odanin dunyadaki u baslangici
var muhurler: Array = [[], []]       # takim -> [Muhur]
var kirma_sirasi: Array = [[], []]   # takim -> kirilan muhurlarin sirasi (son kirilan sonda)
var _astar := AStarGrid2D.new()      # iki oda ayni oldugu icin tek izgara, yerel koordinatta

func _init(p_d: MahzenDenge) -> void:
	d = p_d
	oda_u0 = [0.0, d.oda_eni + d.ara_duvar]
	_yol_izgarasi_kur()

func dunya(oda: int, yerel_p: Vector2) -> Vector2:
	return Vector2(oda_u0[oda] + yerel_p.x, yerel_p.y)

func yerel(oda: int, p: Vector2) -> Vector2:
	return Vector2(p.x - oda_u0[oda], p.y)

func oda_rect(oda: int) -> Rect2:
	return Rect2(oda_u0[oda], 0.0, d.oda_eni, d.oda_boyu)

# Ruhun hangi odada sayildigi: ortak duvarin ortasina gore.
func oda_bul(u: float) -> int:
	return 0 if u < d.oda_eni + d.ara_duvar * 0.5 else 1

# Ruhun gezebilecegi alan: iki oda + aradaki duvar.
func toplam_rect() -> Rect2:
	return Rect2(0.0, 0.0, d.oda_eni * 2.0 + d.ara_duvar, d.oda_boyu)

func sutun_kutulari(oda: int) -> Array:
	var l := []
	for k in d.sutunlar:
		l.append(Rect2(k.position + Vector2(oda_u0[oda], 0.0), k.size))
	return l

# Daireyi (yaricap r, kutu yaklasimi) odanin icinde, sutunlara girmeden kaydirir.
# Eksen eksen: once u, sonra v; boylece duvar ve sutun yuzeyinde kayar.
func kaydir(oda: int, p: Vector2, delta: Vector2, r: float) -> Vector2:
	var ic := oda_rect(oda).grow(-r)
	var kutular := sutun_kutulari(oda)
	var q := p
	q.x = clampf(q.x + delta.x, ic.position.x, ic.end.x)
	for k in kutular:
		var g: Rect2 = k.grow(r)
		if _icinde(g, q):
			if delta.x > 0.0:
				q.x = g.position.x - 0.0005
			elif delta.x < 0.0:
				q.x = g.end.x + 0.0005
	q.y = clampf(q.y + delta.y, ic.position.y, ic.end.y)
	for k in kutular:
		var g2: Rect2 = k.grow(r)
		if _icinde(g2, q):
			if delta.y > 0.0:
				q.y = g2.position.y - 0.0005
			elif delta.y < 0.0:
				q.y = g2.end.y + 0.0005
	return q

func _icinde(k: Rect2, p: Vector2) -> bool:
	return p.x > k.position.x and p.x < k.end.x and p.y > k.position.y and p.y < k.end.y

# Nokta bir sutunun (r kadar genisletilmis) icinde mi
func sutunda(oda: int, p: Vector2, r := 0.0) -> bool:
	for k in sutun_kutulari(oda):
		if _icinde(k.grow(r), p):
			return true
	return false

# --- golem yol bulma ---

func _yol_izgarasi_kur() -> void:
	var h := d.yol_hucresi
	var nx := int(ceil(d.oda_eni / h))
	var ny := int(ceil(d.oda_boyu / h))
	_astar.region = Rect2i(0, 0, nx, ny)
	_astar.cell_size = Vector2(h, h)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var r := d.golem_yaricapi + d.yol_izgara_payi
	for x in nx:
		for y in ny:
			var m := Vector2((x + 0.5) * h, (y + 0.5) * h)
			var dolu := m.x < r or m.y < r or m.x > d.oda_eni - r or m.y > d.oda_boyu - r
			if not dolu:
				for k in d.sutunlar:
					if _icinde(k.grow(r), m):
						dolu = true
						break
			_astar.set_point_solid(Vector2i(x, y), dolu)

func _hucre(yerel_p: Vector2) -> Vector2i:
	var h := d.yol_hucresi
	return Vector2i(clampi(int(yerel_p.x / h), 0, _astar.region.size.x - 1),
			clampi(int(yerel_p.y / h), 0, _astar.region.size.y - 1))

func _bos_hucre(c: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(c):
		return c
	for yaricap in range(1, 8):
		for dx in range(-yaricap, yaricap + 1):
			for dy in range(-yaricap, yaricap + 1):
				var n := c + Vector2i(dx, dy)
				if _astar.is_in_boundsv(n) and not _astar.is_point_solid(n):
					return n
	return c

# Dunya koordinatinda yol: ara noktalar hucre ortalari; hedef erisilebilirse son nokta hedefin kendisi.
func yol_bul(oda: int, baslangic: Vector2, hedef: Vector2) -> PackedVector2Array:
	var a := _bos_hucre(_hucre(yerel(oda, baslangic)))
	var hy := yerel(oda, hedef)
	var b := _bos_hucre(_hucre(hy))
	var ids := _astar.get_id_path(a, b, true)
	var yol := PackedVector2Array()
	var h := d.yol_hucresi
	for i in range(1, ids.size()):
		yol.append(dunya(oda, Vector2((ids[i].x + 0.5) * h, (ids[i].y + 0.5) * h)))
	var ic := oda_rect(oda).grow(-d.golem_yaricapi)
	if ic.has_point(hedef) and not sutunda(oda, hedef, d.golem_yaricapi) and (ids.is_empty() or ids[ids.size() - 1] == b):
		if yol.size() > 0:
			yol[yol.size() - 1] = hedef
		else:
			yol.append(hedef)
	return yol

# --- muhurler ---

# Tur basinda: 3 muhur rastgele, IKI ODADA AYNI yerel konumda (ayna degil, birebir).
func muhurleri_yerlestir(rng: RandomNumberGenerator) -> void:
	var yerler := []
	for deneme in 4000:
		if yerler.size() >= d.muhur_sayisi:
			break
		var p := Vector2(rng.randf_range(d.muhur_kenar_payi, d.oda_eni - d.muhur_kenar_payi),
				rng.randf_range(d.muhur_kenar_payi, d.oda_boyu - d.muhur_kenar_payi))
		if not muhur_yeri_uygun(p, yerler):
			continue
		yerler.append(p)
	if yerler.size() < d.muhur_sayisi:
		# olmazsa (cok sikisik denge degerleri) sabit yedek yerler
		yerler = [Vector2(2.5, 7.5), Vector2(8.0, 2.5), Vector2(13.5, 13.5)].slice(0, d.muhur_sayisi)
	muhurleri_kur(yerler)

func muhur_yeri_uygun(p: Vector2, digerleri: Array) -> bool:
	for k in d.sutunlar:
		if _icinde(k.grow(d.muhur_sutun_payi), p):
			return false
	if p.distance_to(d.golem_baslangic) < d.muhur_golem_payi:
		return false
	if p.distance_to(d.sovalye_baslangic) < d.muhur_sovalye_payi:
		return false
	for q in digerleri:
		if p.distance_to(q) < d.muhur_arasi:
			return false
	return true

# Yerel konumlardan iki odanin muhurlerini kurar.
func muhurleri_kur(yerler: Array) -> void:
	muhurler = [[], []]
	kirma_sirasi = [[], []]
	for t in 2:
		for i in yerler.size():
			var w := dunya(t, yerler[i])
			muhurler[t].append(Muhur.new(t, i, w.x, w.y))

func kirik_sayisi(t: int) -> int:
	var n := 0
	for m in muhurler[t]:
		if m.kirik:
			n += 1
	return n

# Sovalyenin kilic menzilindeki en yakin kirilmamis VE aydinlik muhur; yoksa null.
# Karanlik muhur hedef alinmaz (K1/A1).
func menzildeki_muhur(t: int, p: Vector2, menzil: float) -> Muhur:
	var en: Muhur = null
	var en_d := INF
	for m in muhurler[t]:
		if m.kirik or not m.aydinlik:
			continue
		var dd := p.distance_to(Vector2(m.u, m.v))
		if dd <= menzil and dd < en_d:
			en = m
			en_d = dd
	return en

# --- isik ---

# Isik seviyesi 0..1: isiklarin en guclusu (merkezde 1, kenarda 0). isiklar: oda isik listesi.
static func isik_seviyesi(isiklar: Array, u: float, v: float) -> float:
	var en := 0.0
	for i in isiklar:
		var r: float = i["r"]
		var dd := Vector2(u - i["u"], v - i["v"]).length()
		if dd < r:
			en = maxf(en, 1.0 - dd / r)
	return en
