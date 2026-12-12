shader_type canvas_item;

// Vice City Tatili figur katmani renk derecelendirmesi: karakterler, altinlar, maskotlar, parcaciklar ve dunya
// yazilari kendi renklerinde cizilir; zeminle ayni split-toning (tatil_renk.gdshaderinc) daha hafif uygulanir
// (guc = renk_tonlama x figur_tonlama_orani) ki okunur kalsinlar. Bulaniklik yok.

#include "res://efektler/tatil_renk.gdshaderinc"

uniform float guc = 0.27;

void fragment() {
	vec4 c = COLOR;
	c.rgb = tatil_derece(c.rgb, guc);
	COLOR = c;
}
