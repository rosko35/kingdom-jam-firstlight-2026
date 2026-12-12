// Vice City Tatili ortak renk derecelendirmesi (zemin golgelendiricisi ve figur katmani ayni fonksiyonu kullanir).
// Takim karari (Emre, 12 Aralik): malzemeler GERCEK DUNYA renginde; ustune parlakliga gore split-toning:
// golgeler mora (#3B146B -> #7B208F), orta tonlar hafifce macenta-pembeye, acik tonlar mercan / turuncu-sariya.
// Guc tek bir degerle (denge: renk_tonlama; 0 = ham dogal renk). Bulaniklik / bloom yok; yalnizca hucre rengi.

float tatil_parlaklik(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// Doygunluk siniri: (en buyuk - en kucuk) / en buyuk oranini sinira ceker (ton korunur)
vec3 tatil_doygunluk_siniri(vec3 c, float sinir) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	if (mx <= 0.0001) { return c; }
	float d = (mx - mn) / mx;
	if (d <= sinir) { return c; }
	float yeni_mn = mx * (1.0 - sinir);
	// her kanali [mn, mx] araligindan [yeni_mn, mx] araligina tasi
	return mix(vec3(yeni_mn), vec3(mx), (c - vec3(mn)) / max(mx - mn, 0.0001));
}

vec3 tatil_derece(vec3 c, float guc) {
	if (guc <= 0.0) { return c; }
	float l = tatil_parlaklik(c);
	vec3 golge = mix(vec3(0.231, 0.078, 0.420), vec3(0.482, 0.125, 0.561), smoothstep(0.0, 0.35, l));
	vec3 orta = mix(vec3(0.788, 0.204, 0.608), vec3(0.953, 0.416, 0.471), 0.5);
	vec3 acik = mix(vec3(0.973, 0.459, 0.447), vec3(1.0, 0.706, 0.345), smoothstep(0.55, 0.95, l));
	float wg = 1.0 - smoothstep(0.05, 0.45, l);
	float wa = smoothstep(0.45, 0.9, l);
	float wo = clamp(1.0 - wg - wa, 0.0, 1.0) * 0.55;    // orta tonlar yalnizca hafifce
	float wt = wg + wo + wa;
	vec3 ton = (golge * wg + orta * wo + acik * wa) / max(wt, 0.0001);
	// tonu hucrenin parlakligina oturt (renk kayar, parlaklik buyuk olcude korunur)
	vec3 renkli = ton * (l / max(tatil_parlaklik(ton), 0.02));
	renkli = min(renkli, vec3(1.0));
	vec3 sonuc = mix(c, renkli, clamp(guc * min(wt, 1.0), 0.0, 1.0));
	// karalar siyah kalmasin: en karanlik hucreler hafif mor havaya kalkar
	sonuc += vec3(0.231, 0.078, 0.420) * 0.18 * guc * wg;
	return sonuc;
}
