shader_type canvas_item;
render_mode unshaded;

// Vice City Tatili golgelendiricisi (tek ekran, SABIT kamera): gun batiminda sahil kenarinda ormanlik bir
// aciklik. Diger oyunlarla ayni ASCII kurallari: malzeme basina harf takimi ve rampa, once dolgu sonra harf,
// isik rampada KONUM secer, izgara dunyaya civili, bulaniklik / bloom yok, kare basina gurultu yok (deniz,
// kopuk ve yapraklar yalnizca zamanla yavasca kipirdar). Arkadan one: gok (gun batimi gecisi, gunes),
// deniz (turkuaz, gunes yansimasi), kopuk, kum, cimenli aciklik, kenarlarda orman zemini, onde calilar.
// Iki dukkan tezgahi (u, v) eksenli kutu + dort direk + seritli tente + kameraya bakan koyu tabela
// (neon yazi karakter katmaninda). Palmiyeler: govde silindiri + sarkik yaprak tacı.
// Konumlar ekran eksenli metre (a, b): u = (a + b) / kok2, v = (a - b) / kok2. YER TUTUCU (Kaan).

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 64.0;
uniform float zaman = 0.0;
uniform vec4 sinirlar = vec4(-10.7, -7.25, -3.5, 12.9);   // ufuk, kiyi, aciklik, orman (b)
uniform vec4 dukkanlar[2];        // u, v, yari en, tezgah boyu
uniform float tente_boyu = 2.3;
uniform vec4 palmiyeler[8];       // u, v, govde boyu, egim
uniform int palmiye_sayisi = 0;
uniform vec4 calilar[8];          // u, v, yaricap, boy
uniform int cali_sayisi = 0;
// Renk derecelendirme ve neon isik (takim karari: dogal renk + derecelendirme + neon isik)
uniform float renk_tonlama = 0.45;   // 0 = ham dogal renk
uniform float ortam_isigi = 0.78;    // alacakaranlik ortam isigi
uniform float doygunluk_siniri = 0.6; // buyuk yuzeylerde (derecelendirme sonrasi)
uniform float zemin_isigi = 1.3;     // oynanis alani ek aydinlatma
uniform vec4 isiklar[12];             // u, v, z, yaricap (m)
uniform vec4 isik_renkleri[12];       // r, g, b, guc
uniform int isik_sayisi = 0;

#include "res://efektler/tatil_renk.gdshaderinc"

const float IX = 0.70710678;
const float IY = 0.35355339;
const float K = 1.2247449;        // 1 m yukseklik = (u + K, v - K)

const int KUM = 1;
const int ISLAK_KUM = 2;
const int DENIZ = 3;
const int KOPUK = 4;
const int CIMEN = 5;
const int TOPRAK = 6;
const int YAPRAK = 7;
const int GOVDE = 8;
const int AHSAP = 9;
const int TENTE = 10;
const int GOK = 11;
const int GUNES = 12;
const int TABELA = 13;
const int CALI = 14;

// Palet (takim karari; betikler/tatil_malzeme.gd ile ayni): koyu mor, mor, macenta, mercan pembe, mercan, turuncu, sicak sari
const vec3 KOYU_MOR = vec3(0.231, 0.078, 0.420);
const vec3 MOR = vec3(0.482, 0.125, 0.561);
const vec3 MACENTA = vec3(0.788, 0.204, 0.608);
const vec3 MERCAN_PEMBE = vec3(0.953, 0.416, 0.471);
const vec3 MERCAN = vec3(0.973, 0.459, 0.447);
const vec3 TURUNCU = vec3(1.0, 0.608, 0.333);
const vec3 SICAK_SARI = vec3(1.0, 0.706, 0.345);
// dukkan rengi (neon ve boyali tente): cicekci macenta, kolyeci pembe-turuncu
vec3 dukkan_rengi(int i) { return i == 0 ? MACENTA : TURUNCU; }

float hash1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash1(i);
	float b = hash1(i + vec2(1.0, 0.0));
	float c = hash1(i + vec2(0.0, 1.0));
	float d = hash1(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 ab_of(vec2 uv) {
	return vec2((uv.x + uv.y) * IX, (uv.x - uv.y) * IX);
}

// Dikey silindir [z0, tepe]: hucre isininda kameraya en yakin nokta (en buyuk t). Yoksa -99.
float silindir_t(vec2 w, vec4 c, float z0, out bool ust) {
	vec2 q = w - c.xy;
	vec2 d = vec2(K, -K);
	float A = dot(d, d);
	float B = 2.0 * dot(q, d);
	float C = dot(q, q) - c.z * c.z;
	float D = B * B - 4.0 * A * C;
	ust = false;
	if (D < 0.0) { return -99.0; }
	float s = sqrt(D);
	float t1 = (-B - s) / (2.0 * A);
	float t2 = (-B + s) / (2.0 * A);
	float a = max(t1, z0);
	float b = min(t2, c.w);
	if (b < a) { return -99.0; }
	ust = b >= c.w - 0.0001;
	return b;
}

// Eksen hizali kutu (u, v, z): kameraya en yakin nokta. yuz: 0 +u yuzu, 1 -v yuzu, 2 ust.
float kutu_t(vec2 w, vec3 mn, vec3 mx, out int yuz) {
	float xa = (mn.x - w.x) / K;
	float xb = (mx.x - w.x) / K;
	float ya = (w.y - mx.y) / K;
	float yb = (w.y - mn.y) / K;
	float t0 = max(max(xa, ya), mn.z);
	float t1 = min(min(xb, yb), mx.z);
	yuz = 2;
	if (t1 < t0) { return -99.0; }
	if (t1 == xb) { yuz = 0; } else if (t1 == yb) { yuz = 1; }
	return t1;
}

// Gok (alacakaranlik): ustte koyu mor-lacivert, ufukta macenta / mercan serit
vec3 gok_rengi(float k) {
	vec3 c0 = vec3(0.10, 0.08, 0.24);
	vec3 c1 = vec3(0.20, 0.10, 0.36);
	vec3 c2 = vec3(0.42, 0.16, 0.50);
	vec3 c3 = vec3(0.72, 0.26, 0.52);
	vec3 c4 = vec3(0.93, 0.46, 0.44);
	if (k < 0.45) { return mix(c0, c1, k / 0.45); }
	if (k < 0.72) { return mix(c1, c2, (k - 0.45) / 0.27); }
	if (k < 0.9) { return mix(c2, c3, (k - 0.72) / 0.18); }
	return mix(c3, c4, (k - 0.9) / 0.1);
}

void fragment() {
	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 pr = ((hv + 0.5) * hucre) / olcek;
	float a0 = pr.x / IX;
	float b0 = pr.y / IY;
	vec2 w = vec2((a0 + b0) * 0.5, (a0 - b0) * 0.5);
	vec2 ab0 = ab_of(w);
	float n = hash1(hv);
	vec2 dr = vec2(K, -K);
	float ufuk = sinirlar.x;
	float kiyi = sinirlar.y;
	float aciklik = sinirlar.z;
	float orman = sinirlar.w;

	float en_t = 0.0;
	int tip = 1;        // 0 gok, 1 zemin, 2 palmiye govdesi, 3 palmiye taci, 4 cali, 5 tezgah, 6 direk, 7 tente, 8 tabela
	int yuz = 2;
	bool ust = false;
	int sira = -1;
	vec3 P3 = vec3(0.0);

	if (ab0.y < ufuk) { tip = 0; en_t = -50.0; }

	// palmiyeler: govde ve sarkik yaprak taci
	for (int i = 0; i < palmiye_sayisi; i++) {
		vec4 p = palmiyeler[i];
		bool u2;
		// egim: govde yukari dogru yana kayar (ekranda); alt ve ust ayri silindir yerine ortalama kayma
		float t = silindir_t(w, vec4(p.xy, 0.2, p.z), -0.01, u2);
		if (t > en_t) { en_t = t; tip = 2; sira = i; }
		// tac: z = boy duzleminde, kenara dogru sarkar (iki adim duzeltme)
		float tz = p.z + 0.1;
		for (int k = 0; k < 2; k++) {
			vec2 q = w + dr * tz - p.xy;
			float r = length(q);
			tz = p.z + 0.1 - 0.6 * r * r / 1.8;
		}
		vec2 q2 = w + dr * tz - p.xy;
		float r2 = length(q2);
		float ac = atan(q2.y, q2.x);
		float yap = 1.35 * (0.45 + 0.55 * pow(abs(cos(ac * 3.5 + p.w * 0.6 + 0.04 * sin(zaman * 0.9 + float(i)))), 0.7));
		if (r2 < yap && tz > en_t) { en_t = tz; tip = 3; sira = i; P3 = vec3(q2, r2 / yap); }
	}
	// calilar
	for (int i = 0; i < cali_sayisi; i++) {
		bool u2;
		float t = silindir_t(w, calilar[i], 0.0, u2);
		if (t > en_t) { en_t = t; tip = 4; ust = u2; sira = i; }
	}
	// dukkanlar: tezgah, direkler, tente, tabela
	for (int i = 0; i < 2; i++) {
		vec4 d = dukkanlar[i];
		float h = d.z;
		int y2;
		float t = kutu_t(w, vec3(d.x - h, d.y - h, 0.0), vec3(d.x + h, d.y + h, d.w), y2);
		if (t > en_t) { en_t = t; tip = 5; yuz = y2; sira = i; }
		for (int k = 0; k < 4; k++) {
			vec2 c = d.xy + vec2(k < 2 ? -h + 0.06 : h - 0.06, (k == 0 || k == 2) ? -h + 0.06 : h - 0.06);
			t = kutu_t(w, vec3(c - 0.06, 0.0), vec3(c + 0.06, tente_boyu), y2);
			if (t > en_t) { en_t = t; tip = 6; yuz = y2; sira = i; }
		}
		float th = h + 0.3;
		t = kutu_t(w, vec3(d.x - th, d.y - th, tente_boyu), vec3(d.x + th, d.y + th, tente_boyu + 0.16), y2);
		if (t > en_t) { en_t = t; tip = 7; yuz = y2; sira = i; }
		// tabela: kameraya bakan dikey levha (a sabit araliginda, b = arka kenar), tentenin ustunde
		vec2 dab = ab_of(d.xy);
		// isin yukseldikce b buyur (kameraya yaklasir): b(t) = b0 + 1,732 t
		float tb = ((dab.y - 0.2) - ab0.y) / 1.7320508;
		float la = ab0.x - dab.x;
		if (tb > tente_boyu + 0.12 && tb < tente_boyu + 0.86 && abs(la) < 1.55 && tb > en_t) {
			en_t = tb; tip = 8; sira = i; P3 = vec3(la, tb - tente_boyu, 0.0);
		}
	}

	vec3 P = vec3(w + dr * en_t, en_t);
	vec2 ab = ab_of(P.xy);
	int m = 0;
	float s = 0.5;
	bool isik_yok = false;
	vec3 boya = vec3(1.0);
	float boya_k = 0.0;
	// ekranda yukaridan asagiya oran (gok gecisi)
	float ekran_y = FRAGCOORD.y;
	float ufuk_y = ufuk * olcek * 0.5 - kam_px.y;

	if (tip == 0) {
		m = GOK;
		float k = clamp(ekran_y / max(ufuk_y, 1.0), 0.0, 1.0);
		boya = gok_rengi(k);
		boya_k = 1.0;
		isik_yok = true;
		s = 0.32 + 0.1 * n;
		// ince yatay bulut seritleri (yavas kayar)
		float bulut = vn(vec2(hv.x * 0.07 + zaman * 0.05, hv.y * 0.9));
		if (bulut > 0.72 && k > 0.25) { s = 0.62; boya = mix(boya, vec3(0.62, 0.30, 0.60), 0.35); }
		// gunes: ufukta yarim disk, alt yarisinda iki ince bosluk
		vec2 gm = vec2(-kam_px.x, ufuk_y);
		vec2 gd = (FRAGCOORD.xy - gm) / vec2(1.0, 1.0);
		float gr = 2.6 * olcek;
		if (length(gd) < gr) {
			float yk = -gd.y / gr;
			bool bosluk = (yk < 0.32 && yk > 0.24) || (yk < 0.14 && yk > 0.09);
			if (!bosluk) {
				m = GUNES;
				s = 0.45 + 0.5 * yk;
				boya_k = 0.0;
			}
		}
	} else if (tip == 1) {
		float b = ab.y;
		float a = ab.x;
		float kiyi_d = kiyi + 0.22 * sin(a * 0.8 + zaman * 0.7);
		if (b < kiyi_d - 0.25) {
			// deniz: yavas dalga cizgileri ve gunes yansimasi
			m = DENIZ;
			float dalga = sin(a * 1.7 + b * 5.0 + zaman * 0.8) * 0.5 + 0.5;
			s = 0.42 + 0.22 * dalga * vn(vec2(a * 0.6, b * 2.0)) + 0.06 * n;
			float yans = abs(a) / (0.35 + 0.14 * (b - ufuk));
			if (yans < 1.0 && dalga > 0.72) {
				// gunes yansimasi: dalga tepelerinde turuncu-pembe pariltilar
				m = KOPUK;
				boya = TURUNCU;
				boya_k = 0.85 * (1.0 - yans);
				s = 0.6 + 0.2 * (1.0 - yans);
			}
		} else if (b < kiyi_d) {
			m = KOPUK;
			s = 0.55 + 0.3 * n;
		} else if (b < kiyi_d + 0.7) {
			m = ISLAK_KUM;
			s = 0.5 + 0.15 * n;
		} else {
			float sinir = aciklik + 0.7 * (vn(vec2(a * 0.35, 1.0)) - 0.5);
			if (b < sinir) {
				m = KUM;
				s = 0.45 + 0.18 * vn(vec2(a * 1.3, b * 2.4)) + 0.08 * n;
			} else {
				m = CIMEN;
				s = 0.36 + 0.2 * vn(vec2(a * 0.9, b * 1.6)) + 0.1 * n;
				// toprak lekeleri ve kenarlara dogru orman zemini
				float kenar = max(abs(a) - 12.2, b - orman + 0.6);
				if (vn(vec2(a * 0.45 + 3.0, b * 0.7)) > 0.8 || kenar + 0.8 * vn(vec2(a * 0.8, b * 0.8)) > 0.0) {
					m = TOPRAK;
					s = 0.42 + 0.14 * n;
				}
				// cicekli otlar (seyrek, pembe)
				if (m == CIMEN && n > 0.992) {
					boya = vec3(1.0, 0.72, 0.82);
					boya_k = 0.6;
					s = 0.7;
				}
			}
		}
	} else if (tip == 2) {
		m = GOVDE;
		vec2 q = P.xy - palmiyeler[sira].xy;
		float bogum = fract(P.z / 0.28);
		s = 0.42 + 0.2 * clamp(dot(normalize(q + 0.0001), vec2(-0.6, 0.8)), 0.0, 1.0) + 0.06 * n;
		if (bogum < 0.18) { s *= 0.55; }
	} else if (tip == 3) {
		m = YAPRAK;
		float r = P3.z;
		s = 0.38 + 0.36 * (1.0 - r) + 0.1 * n;
		if (r < 0.14) { m = GOVDE; s = 0.5; }    // tac ortasi (hindistan cevizi)
	} else if (tip == 4) {
		m = CALI;
		s = (ust ? 0.55 : 0.32) + 0.2 * vn(P.xy * 3.0 + vec2(P.z * 2.0)) + 0.06 * n;
	} else if (tip == 5) {
		m = AHSAP;
		vec4 d = dukkanlar[sira];
		if (yuz == 2) {
			s = 0.66 + 0.1 * n;
		} else {
			float yer = yuz == 0 ? P.y : P.x;
			s = 0.42 + 0.1 * n;
			if (fract((yer - d.y) / 0.36) < 0.12) { s = 0.24; }
			// tezgahin onunde boyali serit: cicekci pembe, kolyeci turkuaz
			if (P.z > d.w - 0.3 && P.z < d.w - 0.12) {
				m = TENTE;
				boya = dukkan_rengi(sira);
				boya_k = 1.0;
				s = 0.6;
			}
		}
	} else if (tip == 6) {
		m = AHSAP;
		s = 0.5 + 0.08 * n;
	} else if (tip == 7) {
		m = TENTE;
		vec2 q = P.xy - dukkanlar[sira].xy;
		float serit = fract((q.x - q.y) / 0.5);
		bool beyaz = serit < 0.5;
		boya = beyaz ? vec3(1.0, 0.9, 0.82) : (dukkan_rengi(sira));
		boya_k = 1.0;
		s = (yuz == 2 ? 0.62 : 0.42) + 0.06 * n;
	} else if (tip == 8) {
		m = TABELA;
		s = 0.3 + 0.1 * n;
		// neon cerceve (yazi karakter katmaninda)
		float kx = abs(P3.x) - 1.42;
		float kz = min(abs(P3.y - 0.18), abs(P3.y - 0.8));
		if ((kx > 0.0 && P3.y > 0.18 && P3.y < 0.8) || (kz < 0.05 && abs(P3.x) < 1.48)) {
			m = TENTE;
			boya = dukkan_rengi(sira);
			boya_k = 1.0;
			isik_yok = true;
			s = 0.75 + 0.15 * sin(zaman * 3.0 + float(sira));
		}
	}

	bool vurgu = (m == TENTE) || (m == GUNES);   // neon cerceve, boyali serit ve gunes: doygunluk siniri gevsek

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		// --- isik: alacakaranlik ortam isigi + ufuktaki gun batimi (yonlu) + neon / lamba isiklari (noktasal) ---
		// Her hucre icin hesaplanir; mesafeyle yumusak (surekli) azalir, sert bant yok. Bulaniklik / bloom yok.
		vec3 isik = vec3(1.0);
		if (!isik_yok) {
			float derin = clamp((ab.y - kiyi) / (orman - kiyi), 0.0, 1.2);
			// ortam: serin, one ve kenarlara dogru hafif azalir
			isik = vec3(0.86, 0.84, 1.0) * (ortam_isigi * (1.0 - 0.12 * derin - 0.08 * smoothstep(10.5, 14.0, abs(ab.x))));
			// gun batimi: ufuktan gelen sicak yonlu isik; kiyiya ve yukseklige dogru guclu
			float gb = 0.42 * (1.0 - smoothstep(0.0, 13.0, ab.y - ufuk)) + 0.05 * min(P.z, 3.0);
			isik += vec3(1.0, 0.52, 0.40) * gb;
			// oynanis alani (aciklik, orman zemini, calilar): kumsala yakin parlaklik (Emre 13 Aralik)
			float alan_k = (tip == 4) ? 1.0 : ((tip == 1) ? smoothstep(aciklik - 1.5, aciklik + 0.5, ab.y) : 0.0);
			isik *= mix(1.0, zemin_isigi, alan_k);
			// noktasal isiklar: tabelalar, palmiye dibi lambalari
			for (int i = 0; i < 12; i++) {
				if (i >= isik_sayisi) { break; }
				vec4 Lp = isiklar[i];
				vec3 fark = P - Lp.xyz;
				fark.z *= 1.4;
				float d = length(fark) / max(Lp.w, 0.01);
				float f = 1.0 / (1.0 + d * d * 2.2) * (1.0 - smoothstep(1.6, 2.6, d));
				isik += isik_renkleri[i].rgb * (isik_renkleri[i].a * f);
			}
		}
		float Ll = tatil_parlaklik(isik);
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
		vec3 c;
		if (isik_yok) {
			c = texelFetch(rampa, ivec2(int(round(clamp(s, 0.0, 1.0) * 15.0)), m), 0).rgb;
		} else {
			// rampa konumu malzemenin kendi dokusunu verir; isik rengi ve gucu ustune carpilir
			float sp = clamp(0.3 + s * 0.6 + 0.12 * (Ll - 0.8), 0.0, 0.95);
			c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			c *= isik * 1.15;
		}
		if (boya_k > 0.0) {
			c = mix(c, c * boya * 1.15, boya_k);
		}
		if (m == GOK) {
			c = boya * (0.96 + 0.06 * s);
		}
		// renk derecelendirme (split-toning) ve buyuk yuzeylerde doygunluk siniri
		c = tatil_derece(min(c, vec3(1.0)), renk_tonlama);
		c = tatil_doygunluk_siniri(c, vurgu ? max(doygunluk_siniri, 0.8) : doygunluk_siniri);
		// harf ile dolgu arasi fark kucuk (sert sicrama yok)
		vec3 hr = c * 1.12 + vec3(4.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }
		vec3 dolgu = c * meta.g;
		float br = clamp((0.2 + 0.8 * s) * (isik_yok ? 1.0 : clamp(0.35 + 0.55 * Ll, 0.0, 1.2)), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
		ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
		float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		COLOR = vec4(mix(dolgu, hr, alfa), 1.0);
	}
}
