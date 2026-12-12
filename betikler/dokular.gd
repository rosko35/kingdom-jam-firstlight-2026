class_name Dokular
extends RefCounted

# ASCII malzeme tablosu. GORSEL_YON.md 3. bolumun yapisi; renkler Alev Diyari icin.
# Sira = malzeme kimligi. Golgelendirici ve betikler bu kimlikleri kullanir.

enum M { BOS, BAZALT, CATLAK, KIZGIN, LAV, ALEV, OBSIDYEN, SUNAK, KOPRU, KOR, KAPI, DUMAN }

const ENCOK_HARF := 10
const KARO := Vector2i(6, 10)
const YAZI_BOYU := 10

# g: karanliktan aydinliga harf takimi
# c: karanliktan aydinliga 5 durak renk rampasi
# fill: dolgunun harfe orani (0,3-0,66)
# top: rampanin cikabilecegi ust sinir (0 = sinir yok)
# neutral: rengi griye cekme orani
const MALZEME := [
	{"g": [" "], "c": ["#000000", "#000000"], "fill": 0.0},
	{"g": [".", ",", ":", ";", "=", "+", "x", "X", "#", "M"],
	 "c": ["#0b0a0a", "#241f1d", "#453b35", "#6d5d51", "#9a8373"], "fill": 0.5, "top": 0.82},
	{"g": [".", ",", "`", ":", "/", "\\", "x", "#"],
	 "c": ["#0d0908", "#2a1d17", "#50362a", "#7d5540", "#a87a56"], "fill": 0.46},
	{"g": [".", ",", ":", ";", "=", "+", "*", "#", "@"],
	 "c": ["#1c0e0a", "#341312", "#5a1c12", "#8c3216", "#c8501a"], "fill": 0.58, "top": 0.88},
	{"g": ["_", "-", "~", "~", "=", "≈", "*", "#", "@"],
	 "c": ["#2a0a04", "#5c1a06", "#a63a0a", "#ff7a1a", "#ffb040"], "fill": 0.62},
	{"g": [".", "'", "^", "*", "#", "@"],
	 "c": ["#4a0f03", "#a32a06", "#ff6a16", "#ffb13c", "#fff0b4"], "fill": 0.5, "top": 0.78},
	{"g": [".", ":", "-", "=", "#"],
	 "c": ["#060608", "#121018", "#231f2c", "#3a3348", "#554a63"], "fill": 0.55},
	{"g": [".", ":", "-", "=", "+", "*", "%", "#", "@"],
	 "c": ["#1a1a20", "#45434e", "#847f90", "#c3bccb", "#f0ebf4"], "fill": 0.5, "neutral": 0.35},
	{"g": [".", ",", ":", ";", "=", "+", "#"],
	 "c": ["#1c1006", "#4a2c0e", "#7a4a1a", "#b07a30", "#e0b062"], "fill": 0.6},
	{"g": [".", "x", "X", "%"],
	 "c": ["#3a0610", "#7c0f1e", "#d01c2e", "#ff4650", "#ffb4b4"], "fill": 0.5},
	{"g": [".", "+", "*", "#", "@"],
	 "c": ["#2a1a04", "#6a4a10", "#c08a22", "#f2c14e", "#fff0b0"], "fill": 0.5},
	{"g": [".", "-", "~", "~", "=", "≈"],
	 "c": ["#161418", "#3a3640", "#6b6572", "#9a94a4", "#c6c0cf"], "fill": 0.4, "neutral": 0.6},
]

static func yazi_tipi(kalinlik := 400) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["SF Mono", "Menlo", "Consolas", "Courier New", "monospace"])
	f.font_weight = kalinlik
	return f

# Rampa: satir = malzeme, sutun 0..15 renk basamagi, sutun 16 = meta
# liste: baska bir malzeme tablosu (or. Golge Mahzeni); bos = MALZEME (Alev Diyari)
static func rampa(liste: Array = []) -> ImageTexture:
	if liste.is_empty():
		liste = MALZEME
	var img := Image.create_empty(17, liste.size(), false, Image.FORMAT_RGBAF)
	for y in liste.size():
		var m: Dictionary = liste[y]
		var c: Array = m["c"]
		for i in 16:
			var t := i / 15.0 * (c.size() - 1)
			var k := mini(c.size() - 2, floori(t))
			img.set_pixel(i, y, Color(c[k]).lerp(Color(c[k + 1]), t - k))
		img.set_pixel(16, y, Color(
			m["g"].size() / 16.0,
			m.get("fill", 0.5),
			m.get("top", 0.0),
			m.get("neutral", 0.0)))
	return ImageTexture.create_from_image(img)

# Harf atlasi: satir = malzeme, sutun = harf sirasi; beyaz harf, alfa = ortu.
# Bir kare bekler (await).
static func atlas(sahip: Node, karo := KARO, boy := YAZI_BOYU, kalinlik := 400, liste: Array = []) -> ImageTexture:
	if liste.is_empty():
		liste = MALZEME
	# Basliksiz (headless) calismada cizim yok; SubViewport kurmak cikista cokmeye yol aciyordu
	# (--quit-after ve test betikleri 139 ile bitiyordu). Ayni sonuc: bos atlas.
	if DisplayServer.get_name() == "headless":
		return ImageTexture.create_from_image(Image.create_empty(
				ENCOK_HARF * karo.x, liste.size() * karo.y, false, Image.FORMAT_RGBA8))
	var yazi := yazi_tipi(kalinlik)
	var vp := SubViewport.new()
	vp.size = Vector2i(ENCOK_HARF * karo.x, liste.size() * karo.y)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cizer := Node2D.new()
	cizer.draw.connect(func() -> void:
		var taban := (karo.y - yazi.get_height(boy)) / 2.0 + yazi.get_ascent(boy)
		for y in liste.size():
			var g: Array = liste[y]["g"]
			for x in g.size():
				if g[x] == " ":
					continue
				var en := yazi.get_char_size(g[x].unicode_at(0), boy).x
				var yer := Vector2(x * karo.x + (karo.x - en) / 2.0, y * karo.y + taban)
				cizer.draw_char(yazi, yer, g[x], boy, Color.WHITE))
	vp.add_child(cizer)
	sahip.add_child(vp)
	await RenderingServer.frame_post_draw
	var boyut := vp.size
	var tex := vp.get_texture()
	var img: Image = tex.get_image() if tex != null else null
	vp.queue_free()
	if img == null:
		# basliksiz (headless) calismada gercek cizim yok: bos atlas
		img = Image.create_empty(boyut.x, boyut.y, false, Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(img)
