class_name SkillKaro
extends RefCounted

# Beceri karosu (13 Aralik, Emre istegi): MMORPG beceri cubugu tarzinda kucuk ikon karosu.
# Ikonlar arayuz/skill_ikon/<ad>.png (Emre'nin verdigi piksel ikonlar, 24-41 px; EN YAKIN KOMSU
# suzgecle cizilmeli: cagiran dugumun texture_filter'i NEAREST olsun).
# Beklemede: ikon grilesir / kararir ve renkli hali ASAGIDAN YUKARI dolar; ustunde kalan saniye.
# Kullanim (bir CanvasItem'in _draw'inda):
#   SkillKaro.ciz(self, Vector2(x, y), 44.0, "dash", kalan / toplam, kalan, cerceve_rengi)
# Tus ikonu ayri: KolAyari.ikon(yuva, "daire") karonun ALTINA, dogrusal suzgecli bir dugumde.

const ADLAR := ["kilic_dalgasi", "blok", "heal", "dash", "isinlanma", "alev_topu", "tekme"]
static var _doku := {}

static func ikon(ad: String) -> Texture2D:
	if not _doku.has(ad):
		var yol := "res://arayuz/skill_ikon/%s.png" % ad
		_doku[ad] = load(yol) if ResourceLoader.exists(yol) else null
	return _doku[ad]

# konum: karonun sol ust kosesi; boy: kenar (px); oran: 0 = hazir, 1 = yeni kullanildi (kalan / toplam);
# kalan_sn > 0 ise ustune yazilir (yazi verilirse); etkin false = kullanilamaz (kaynak yetmiyor), soluk.
static func ciz(ci: CanvasItem, konum: Vector2, boy: float, ad: String, oran := 0.0, kalan_sn := 0.0,
		cerceve := Color(0.75, 0.68, 0.5, 0.9), yazi: Font = null, etkin := true) -> void:
	var r := Rect2(konum, Vector2(boy, boy))
	ci.draw_rect(r.grow(2.0), Color(0.03, 0.03, 0.05, 0.85))
	var d := ikon(ad)
	oran = clampf(oran, 0.0, 1.0)
	if d != null:
		var kb := Vector2(d.get_size())
		if oran <= 0.0:
			ci.draw_texture_rect(d, r, false, Color(1, 1, 1, 1) if etkin else Color(0.55, 0.55, 0.6, 0.9))
		else:
			# gri / karanlik taban + asagidan yukari dolan renkli kisim
			ci.draw_texture_rect(d, r, false, Color(0.30, 0.30, 0.34, 1.0))
			var dolu := 1.0 - oran
			if dolu > 0.0:
				var hedef := Rect2(konum.x, konum.y + boy * oran, boy, boy * dolu)
				var kaynak := Rect2(0.0, kb.y * oran, kb.x, kb.y * dolu)
				ci.draw_texture_rect_region(d, hedef, kaynak, Color(0.8, 0.8, 0.85, 1.0))
				ci.draw_line(Vector2(konum.x, hedef.position.y), Vector2(konum.x + boy, hedef.position.y),
						Color(1, 1, 1, 0.55), 1.0)
	ci.draw_rect(r.grow(1.0), cerceve if oran <= 0.0 else Color(cerceve.r, cerceve.g, cerceve.b, 0.45), false, 2.0)
	if oran > 0.0 and kalan_sn > 0.0 and yazi != null:
		var m := "%d" % int(ceil(kalan_sn)) if kalan_sn >= 1.0 else "%.1f" % kalan_sn
		var fs := int(boy * 0.42)
		var en := yazi.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(konum.x + (boy - en) * 0.5, konum.y + boy * 0.5 + fs * 0.36)
		ci.draw_string_outline(yazi, p, m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
		ci.draw_string(yazi, p, m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 1))
