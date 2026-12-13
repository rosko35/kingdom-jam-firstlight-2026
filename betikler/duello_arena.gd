class_name DuelloArena
extends RefCounted

# Duello arenasi: duz, dikdortgen tas zemin; kenarlarda duvar (cikilmaz), icinde yalniz kolonlar.
# Godot fizigi yok: daire / kutu testleri elde yapilir. Hepsi belirlenimci.

const DengeT := preload("res://betikler/duello_denge.gd")

var yari := Vector2(13.0, 8.0)
var kolonlar: Array[Vector3] = []     # (u, v, yaricap)
var son_kolon := -1                   # isin_kolon'un son buldugu kolon (yoksa -1)

func _init(d: DengeT) -> void:
	yari = d.arena_yari
	kolonlar.assign(d.kolonlar)

# Daireyi (p, r) duvarlarin icine ve kolonlarin disina tasir.
func coz(p: Vector2, r: float) -> Vector2:
	for _i in 4:
		p.x = clampf(p.x, -yari.x + r, yari.x - r)
		p.y = clampf(p.y, -yari.y + r, yari.y - r)
		var temiz := true
		for k in kolonlar:
			var c := Vector2(k.x, k.y)
			var f := p - c
			var m := k.z + r
			var l := f.length()
			if l < m - 0.00001:
				temiz = false
				if l < 0.0001:
					# tam merkezde: arena merkezine dogru (nokta simetrik secim)
					f = -c.normalized() if c.length() > 0.001 else Vector2(1.0, 0.0)
					l = 1.0
				p = c + f / l * m
		if temiz:
			break
	return p

func gecerli(p: Vector2, r: float) -> bool:
	if absf(p.x) > yari.x - r + 0.0001 or absf(p.y) > yari.y - r + 0.0001:
		return false
	for k in kolonlar:
		if p.distance_to(Vector2(k.x, k.y)) < k.z + r - 0.0001:
			return false
	return true

# Isinlanma vb.: istenen noktaya en yakin gecerli nokta.
func gecerli_nokta(p: Vector2, r: float) -> Vector2:
	if gecerli(p, r):
		return p
	return coz(p, r)

# p'den delta kadar kayar. Donus: [yeni konum, engelin kestigi oran 0..1 (0 = serbest)].
func kaydir(p: Vector2, delta: Vector2, r: float) -> Array:
	var l := delta.length()
	if l < 0.000001:
		return [p, 0.0]
	var hedef := p + delta
	var c := coz(hedef, r)
	var kesilen := (hedef - c).dot(delta / l) / l
	return [c, clampf(kesilen, 0.0, 1.0)]

# a -> b parcasinin r kadar sismis kolonlara ilk degdigi oran (0..1); degmiyorsa -1.
func isin_kolon(a: Vector2, b: Vector2, r: float) -> float:
	var en := -1.0
	son_kolon = -1
	var ab := b - a
	var l2 := ab.length_squared()
	for i in kolonlar.size():
		var k := kolonlar[i]
		var c := Vector2(k.x, k.y)
		var m := k.z + r
		var ac := a - c
		if ac.length_squared() <= m * m:
			son_kolon = i
			return 0.0
		if l2 < 0.0000001:
			continue
		var bb := ac.dot(ab)
		var cc := ac.length_squared() - m * m
		var disk := bb * bb - l2 * cc
		if disk < 0.0:
			continue
		var t := (-bb - sqrt(disk)) / l2
		if t >= 0.0 and t <= 1.0 and (en < 0.0 or t < en):
			en = t
			son_kolon = i
	return en

# Aradaki gorus kolonla kesiliyor mu
func gorus(a: Vector2, b: Vector2, r := 0.3) -> bool:
	return isin_kolon(a, b, r) < 0.0

# Daire duvara degiyor / disinda mi
func duvarda(p: Vector2, r: float) -> bool:
	return absf(p.x) > yari.x - r or absf(p.y) > yari.y - r

# p'den yon'e dogru en yakin engele (duvar ya da kolon) uzaklik; en_cok'tan uzaksa en_cok.
func engele_uzaklik(p: Vector2, yon: Vector2, r: float, en_cok: float) -> float:
	var en := en_cok
	if yon.x > 0.0001:
		en = minf(en, (yari.x - r - p.x) / yon.x)
	elif yon.x < -0.0001:
		en = minf(en, (-yari.x + r - p.x) / yon.x)
	if yon.y > 0.0001:
		en = minf(en, (yari.y - r - p.y) / yon.y)
	elif yon.y < -0.0001:
		en = minf(en, (-yari.y + r - p.y) / yon.y)
	var t := isin_kolon(p, p + yon * en_cok, r)
	if t >= 0.0:
		en = minf(en, t * en_cok)
	return maxf(en, 0.0)
