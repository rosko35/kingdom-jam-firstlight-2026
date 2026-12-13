extends ColorRect

# Duello zemini: efektler/duello.gdshader malzemesini kurar ve her kare besler (kamera, kolonlar,
# mesaleler, dinamik isiklar). Alev toplari, patlamalar ve ulti toplari zemine kisa sureli renkli isik
# dusurur (en cok 8 isik). Buyuk patlamada 0,12 sn hucre parlamasi (beyaz flas degil), son vurusta
# cevre hafif kararir. Sim'e dokunmaz. yer tutucu

const Malzeme := preload("res://betikler/duello_malzeme.gd")
const GOLGE := preload("res://efektler/duello.gdshader")

const MAVI_ISIK := Color(0.35, 0.72, 1.0)
const KIRMIZI_ISIK := Color(1.0, 0.50, 0.22)

var oyun: Node = null
var _m: ShaderMaterial
var _gecici: Array = []          # {u, v, z, r, renk, guc, t, omur}
var _parlama := 0.0
var _kararma := 0.0
var _son_gercek := -1.0

func kur(o: Node) -> void:
	oyun = o
	_m = ShaderMaterial.new()
	_m.shader = GOLGE
	material = _m
	_m.set_shader_parameter("rampa", Dokular.rampa(Malzeme.LISTE))
	var atlas: Texture2D = await Dokular.atlas(self, Dokular.KARO, Dokular.YAZI_BOYU, 400, Malzeme.LISTE)
	_m.set_shader_parameter("atlas", atlas)

static func takim_isigi(t: int) -> Color:
	return MAVI_ISIK if t == 0 else KIRMIZI_ISIK

func _gecici_ek(u: float, v: float, z: float, r: float, renk: Color, guc: float, omur: float) -> void:
	_gecici.append({"u": u, "v": v, "z": z, "r": r, "renk": renk, "guc": guc, "t": 0.0, "omur": omur})
	if _gecici.size() > 6:
		_gecici.pop_front()

func _process(_dt: float) -> void:
	if oyun == null or _m == null or oyun.arena == null:
		return
	var dt := 0.0
	if oyun.gercek_t != _son_gercek:
		if _son_gercek >= 0.0 and not oyun.duraklatildi:
			dt = clampf(oyun.gercek_t - _son_gercek, 0.0, 0.05)
		_son_gercek = oyun.gercek_t
		for e in oyun.kare_olaylari:
			var tr := takim_isigi(e["takim"]) if e["takim"] >= 0 else Color(1.0, 0.8, 0.5)
			match e["tur"]:
				"toplar_carpisti":
					_gecici_ek(e["u"], e["v"], 1.0, 8.5, Color(1.0, 0.72, 0.36), 1.7, 0.55)
					_parlama = 1.0
				"top_isabet", "top_kolon":
					_gecici_ek(e["u"], e["v"], 0.8, 3.6, tr, 1.0, 0.28)
				"top_sektirildi", "ulti_isabet", "ulti_top_sondu":
					_gecici_ek(e["u"], e["v"], 0.8, 3.0, Color(0.8, 0.95, 1.0), 0.9, 0.2)
				"dalis_inis":
					_gecici_ek(e["u"], e["v"], 0.4, 3.4, Color(0.9, 0.95, 1.0), 0.8, 0.25)
				"isinlan_cik", "isinlan_gel":
					_gecici_ek(e["u"], e["v"], 0.8, 2.6, Color(0.5, 0.9, 1.0), 0.8, 0.25)
				"kombo_isabet":
					if e.get("adim", 1) == 3:
						_gecici_ek(e["u"], e["v"], 0.8, 2.8, Color(1.0, 0.95, 0.8), 0.8, 0.16)
				"nakavt":
					_gecici_ek(e["u"], e["v"], 0.8, 4.5, Color(1.0, 0.95, 0.85), 1.1, 0.4)
	_parlama = maxf(0.0, _parlama - dt / 0.12)
	var hedef_k := 1.0 if oyun.faz == "son_vurus" else 0.0
	_kararma = lerpf(_kararma, hedef_k, 1.0 - exp(-dt * 10.0)) if dt > 0.0 else _kararma
	var kalan: Array = []
	for g in _gecici:
		g["t"] += dt
		if g["t"] < g["omur"]:
			kalan.append(g)
	_gecici = kalan

	var gr: Array = Malzeme.gorus(oyun)
	_m.set_shader_parameter("olcek", gr[0])
	_m.set_shader_parameter("kam_px", gr[1])
	_m.set_shader_parameter("zaman", oyun.gercek_t)
	_m.set_shader_parameter("yari", oyun.arena.yari)
	_m.set_shader_parameter("kolon_h", float(oyun.denge.kolon_boyu))
	_m.set_shader_parameter("parlama", _parlama)
	_m.set_shader_parameter("kararma", _kararma)
	var kol: Array = []
	for k in oyun.arena.kolonlar:
		kol.append(Vector4(k.x, k.y, k.z, 0.0))
	var kol_n := mini(kol.size(), 8)
	kol.resize(8)
	for i in range(kol_n, 8):
		kol[i] = Vector4.ZERO
	_m.set_shader_parameter("kolonlar", PackedVector4Array(kol))
	_m.set_shader_parameter("kolon_sayisi", kol_n)
	var mes: Array = []
	for q in Malzeme.mesaleler(oyun.arena.yari):
		mes.append(Vector4(q.x, q.y, q.z, 1.0 if q.z > 1.5 else 0.8))
	var mes_n := mini(mes.size(), 8)
	mes.resize(8)
	for i in range(mes_n, 8):
		mes[i] = Vector4.ZERO
	_m.set_shader_parameter("mesaleler", PackedVector4Array(mes))
	_m.set_shader_parameter("mesale_sayisi", mes_n)
	# dinamik isiklar: once patlamalar, sonra ulti toplari, sonra toplar
	var isik: Array = []
	var renk: Array = []
	for g in _gecici:
		var k: float = 1.0 - g["t"] / g["omur"]
		var c: Color = g["renk"]
		isik.append(Vector4(g["u"], g["v"], g["z"], g["r"] * (0.6 + 0.4 * k)))
		renk.append(Vector4(c.r, c.g, c.b, g["guc"] * k))
	for ul in oyun.ultiler:              # buyuyen topun isigi zemine vurur
		if isik.size() >= 8 or ul["asama"] == "toparlanma":
			continue
		var tp: Vector3 = ul["top"]
		var cl := takim_isigi(ul["takim"]).lerp(Color(1.0, 0.85, 0.6), 0.4)
		var bk: float = clampf(ul["t"] / maxf(oyun.denge.ulti_birikim, 0.01), 0.0, 1.0)
		if ul["asama"] == "aura":
			tp = Vector3(oyun.sovalyeler[ul["takim"]].u, oyun.sovalyeler[ul["takim"]].v, 1.0)
		isik.append(Vector4(tp.x, tp.y, tp.z, 2.0 + 4.5 * bk))
		renk.append(Vector4(cl.r, cl.g, cl.b, 0.6 + 1.0 * bk))
	for um in oyun.ulti_toplar:
		if isik.size() >= 8:
			break
		var cu := takim_isigi(um["takim"])
		isik.append(Vector4(um["u"], um["v"], um["z"], 3.4))
		renk.append(Vector4(cu.r, cu.g, cu.b, 1.0))
	for m in oyun.mermiler:
		if isik.size() >= 8:
			break
		var c3 := takim_isigi(m.takim)
		isik.append(Vector4(m.u, m.v, m.z, 3.0))
		renk.append(Vector4(c3.r, c3.g, c3.b, 0.95))
	var n := isik.size()
	isik.resize(8)
	renk.resize(8)
	for i in range(n, 8):
		isik[i] = Vector4.ZERO
		renk[i] = Vector4.ZERO
	_m.set_shader_parameter("isiklar", PackedVector4Array(isik))
	_m.set_shader_parameter("isik_renk", PackedVector4Array(renk))
	_m.set_shader_parameter("isik_sayisi", n)
