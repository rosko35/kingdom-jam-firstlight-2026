shader_type canvas_item;
render_mode unshaded;

// Alev Diyari zemin + alev golgelendiricisi.
// GORSEL_YON.md bes kurali: malzeme basina harf takimi ve rampa; once dolgu sonra harf;
// kucuk hucre; isik rampada KONUM secer; izgara dunyaya civili.
// Alevler yatik kutu degil, gercek dikey sutundur: ekran hucresi, sutunun hangi
// yuksekliginde oldugu hesaplanarak bulunur (bkz. sutun_t).

uniform sampler2D rampa : filter_nearest, repeat_disable;    // 17 x malzeme
uniform sampler2D atlas : filter_nearest, repeat_disable;    // harf atlasi
uniform sampler2D engeller : filter_nearest, repeat_disable; // 3 x engel
uniform int engel_sayisi = 0;

uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 48.0;

uniform float lav_v = -20.0;
uniform float bitis_v = 240.0;
uniform float serit_yari = 4.0;
uniform float serit0_u = -6.0;
uniform float serit1_u = 6.0;
uniform float ayirici_yari = 2.0;
uniform float zaman = 0.0;
// serit kenari seridi (plan 10): figur.gd TAKIM_RENGI ile ayni; alev_diyari.gd baglayabilir
uniform vec3 takim0_renk = vec3(0.2902, 0.6588, 1.0);
uniform vec3 takim1_renk = vec3(1.0, 0.3529, 0.2902);

const float IX = 0.70710678;
const float IY = 0.35355339;
const float IZ = 0.86602540;
const float K = 1.2247449;        // IZ / (2*IY): 1 m yukseklik = (u + K, v - K)
const vec3 LUM = vec3(0.3, 0.59, 0.11);
const float U_OFS = 64.0;
const float V_OFS = 512.0;

const int BAZALT = 1;
const int CATLAK = 2;
const int KIZGIN = 3;
const int LAV = 4;
const int ALEV = 5;
const int OBSIDYEN = 6;
const int SUNAK = 7;
const int KOPRU = 8;
const int KOR = 9;
const int KAPI = 10;
const int DUMAN = 11;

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

float fbm(vec2 p) {
	return 0.6 * vn(p) + 0.3 * vn(p * 2.1 + 7.3) + 0.1 * vn(p * 4.3 + 19.1);
}

// Tabani [umin,umax]x[vmin,vmax], z0'dan baslayip boy kadar yukselen sutun.
// Bu hucre sutunun neresine denk geliyor? Gelmiyorsa -1.
float sutun_t(float u, float v, vec4 kutu, float z0, float boy) {
	float t0 = max(z0, max((kutu.x - u) / K, (v - kutu.w) / K));
	float t1 = min(z0 + boy, min((kutu.z - u) / K, (v - kutu.y) / K));
	return t1 < t0 ? -1.0 : t0;
}

void fragment() {
	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 pr = ((hv + 0.5) * hucre) / olcek;
	float a = pr.x / IX;
	float b = pr.y / IY;
	float u = (a + b) * 0.5;
	float v = (a - b) * 0.5;

	float n = hash1(hv);
	float n2 = hash1(hv + vec2(37.0, 11.0));

	int m = 0;
	float s = n;
	float em = 0.0;
	float isik = 0.0;
	vec3 vurgu = vec3(0.0);
	vec3 kenar_renk = vec3(0.0);

	bool serit0 = abs(u - serit0_u) < serit_yari;
	bool serit1 = abs(u - serit1_u) < serit_yari;
	bool menzilde = v > -16.0 && v < bitis_v + 10.0;

	// --- zemin ---
	if (!menzilde) {
		m = 0;
	} else if (serit0 || serit1) {
		float du = abs(fract(u * 0.25) - 0.5) * 2.0;
		float dv = abs(fract(v * 0.25) - 0.5) * 2.0;
		float derz = max(du, dv);
		float obek = vn(vec2(u, v) * 0.55);
		s = 0.30 + 0.42 * obek + 0.16 * n + 0.14 * (1.0 - derz);
		if (derz > 0.90) { s *= 0.5; }
		m = (vn(vec2(u, v) * 0.22 + vec2(31.0, 7.0)) > 0.70) ? CATLAK : BAZALT;
		float kenar = min(abs(abs(u - serit0_u) - serit_yari), abs(abs(u - serit1_u) - serit_yari));
		if (kenar < 0.35) {
			m = OBSIDYEN;
			s = 0.55 + 0.3 * n;
			kenar_renk = serit0 ? takim0_renk : takim1_renk;
		}
	} else if (abs(u) < ayirici_yari) {
		m = OBSIDYEN;
		s = 0.2 + 0.5 * vn(vec2(u, v) * 0.8) + 0.2 * n;
		isik += 0.06;
	} else {
		m = 0;
	}

	if (menzilde && (serit0 || serit1) && abs(v - bitis_v) < 1.6) {
		m = KAPI;
		s = 0.35 + 0.5 * n;
		isik += 0.6;
	}

	int ust = 0;
	float ust_s = s;
	float ust_t = 1e9;          // en onde duran sutun parcasi

	// --- engeller ---
	for (int i = 0; i < engel_sayisi; i++) {
		vec4 e0 = texelFetch(engeller, ivec2(0, i), 0);
		vec4 e1 = texelFetch(engeller, ivec2(1, i), 0);
		vec4 e2 = texelFetch(engeller, ivec2(2, i), 0);
		int tur = int(e0.r + 0.5);
		vec4 kutu = vec4(e0.g - U_OFS, e0.b - V_OFS, e0.a - U_OFS, e1.r - V_OFS);
		float durum = e1.g;
		float boy = e1.b;
		float z0 = e1.a;
		float hedef = e2.r;

		float du = max(max(kutu.x - u, u - kutu.z), 0.0);
		float dv = max(max(kutu.y - v, v - kutu.w), 0.0);
		float d = sqrt(du * du + dv * dv);
		bool ic = (du <= 0.0 && dv <= 0.0);

		// ---- zemin izi ----
		if (tur == 0) {                        // alev duvari: komur hendegi
			if (ic) {
				m = CATLAK;
				s = 0.12 + 0.3 * vn(vec2(u, v) * 3.0) + (durum > 0.25 ? 0.25 : 0.0);
			}
		} else if (tur == 1) {                 // gayzer deligi
			if (ic) {
				m = CATLAK;
				float r = length(vec2(u - (kutu.x + kutu.z) * 0.5, v - (kutu.y + kutu.w) * 0.5));
				s = (r < 0.75) ? (durum > 0.4 ? 0.85 + 0.15 * sin(zaman * 22.0) : 0.06) : 0.35 * n;
			}
			if (durum > 0.4 && durum < 0.75) { isik += 1.0 * exp(-d * 1.3); }
		} else if (tur == 3) {                 // yanan kopru
			if (ic) {
				if (durum > 0.25) {
					// kalaslar 1 m, aralarinda 0,2 m'lik dar yarik: koyu bosluk (karar 12);
					// obsidyen rampasinin alt ucu, isiksiz (lav gibi okunmasin)
					if (fract(v - kutu.y) > 0.80) {
						m = OBSIDYEN;
						s = 0.05 + 0.10 * n;
					} else {
						m = KOPRU;
						s = 0.3 + 0.55 * hash1(floor(vec2(u * 2.0, v * 0.9)));
						if (durum < 0.75) { s *= 0.6 + 0.4 * sin(zaman * 40.0); }
					}
				} else {
					m = LAV;
					s = 0.3 + 0.5 * fbm(vec2(u, v) * 1.5 - vec2(0.0, zaman * 0.4));
					em = 1.0;
				}
			}
			isik += 0.5 * exp(-d * 0.35);
		} else if (tur == 4) {                 // kor yagmuru uyari halkasi
			float rr = (kutu.z - kutu.x) * 0.5;
			vec2 mrk = vec2((kutu.x + kutu.z) * 0.5, (kutu.y + kutu.w) * 0.5);
			float dr = length(vec2(u - mrk.x, v - mrk.y));
			if (durum < 0.75) {
				float halka = rr * (1.0 - 0.55 * durum);
				if (abs(dr - halka) < 0.3) {
					// takim halkasindan ayrim: daralan halka, x/o harfleri, ~6 Hz yanip sonme (zaman ile)
					ust = KOR; ust_s = (fract(zaman * 6.0) < 0.5) ? 0.9 : 0.35; ust_t = 0.0;
				}
				isik += 0.3 * exp(-dr * 0.8);
			}
		} else if (tur == 5) {                 // kizgin zemin
			if (ic) {
				m = KIZGIN;
				float damar = abs(sin(u * 1.7 + v * 0.9 + sin(v * 0.6) * 1.5));
				s = clamp(0.16 + 0.78 * pow(damar, 7.0) + 0.14 * n, 0.0, 1.0);
			}
			isik += 0.5 * exp(-d * 0.95);
		} else if (tur == 6) {                 // sunak kaidesi
			if (ic) { m = SUNAK; s = 0.3 + 0.5 * n; }
			isik += (0.3 + 1.8 * durum) * exp(-d * 0.85);
		} else if (tur == 7) {                 // odun isigi / hedef isareti / sondurme parlamasi
			isik += durum * exp(-d * 0.75);
		}

		// ---- hedef isareti: ruhun nisan aldigi engelin cevresi ----
		if (hedef > 0.5) {
			float cerceve = min(
				min(abs(u - kutu.x), abs(u - kutu.z)),
				min(abs(v - kutu.y), abs(v - kutu.w)));
			bool serit_ici = u > kutu.x - 0.6 && u < kutu.z + 0.6 && v > kutu.y - 0.6 && v < kutu.w + 0.6;
			if (serit_ici && cerceve < 0.17) {
				ust = KOR;
				ust_s = 1.0;
				ust_t = -1.0;
				vurgu = e2.gba * (0.50 + 0.28 * sin(zaman * 9.0));
			}
		}

		// ---- dikey alev sutunu ----
		bool alevli = (tur == 0 && durum > 0.25)
				|| (tur == 1 && durum > 0.75)
				|| (tur == 2 && durum > 0.5)
				|| (tur == 4 && durum > 0.75)
				|| (tur == 6 && durum > 0.5)
				|| tur == 8 || tur == 9;
		if (alevli && boy > 0.01) {
			float t = sutun_t(u, v, kutu, z0, boy);
			if (t >= 0.0 && t < ust_t) {
				float yuk = clamp((t - z0) / boy, 0.0, 1.0);
				vec2 fp = vec2(u + K * t, v - K * t);
				// yukari akan dil: zaman hem akis hem titresim
				float dil = fbm(vec2(fp.x * 1.5, fp.y * 1.5 - zaman * 3.2) + vec2(0.0, yuk * 1.4));
				float kipir = 0.08 * sin(zaman * 13.0 + fp.x * 3.0);
				float esik = 0.20 + 0.86 * yuk * yuk + kipir;
				if (dil > esik) {
					ust = ALEV;
					ust_t = t;
					ust_s = clamp(1.05 - 0.75 * yuk + 0.3 * (dil - esik), 0.0, 1.0);
					em = max(em, 1.0);
				} else if (dil > esik - 0.16 && yuk > 0.45) {
					ust = DUMAN;
					ust_t = t;
					ust_s = clamp(0.25 + 0.5 * (1.0 - yuk), 0.0, 1.0);
				}
			}
			float yogun = (tur == 1) ? 2.6 : ((tur == 9) ? 1.3 : 2.0);
			isik += yogun * durum * exp(-d * 0.8);
		}

		// ---- sonmus alevin tuten hendegi ----
		if (tur == 0 && durum < 0.75 && boy > 0.01) {
			float t2 = sutun_t(u, v, kutu, 0.0, 1.2);
			if (t2 >= 0.0 && t2 < ust_t) {
				float yuk2 = t2 / 1.2;
				float dm = fbm(vec2(u * 1.1, v * 1.1 - zaman * 1.1));
				if (dm > 0.42 + 0.5 * yuk2) {
					ust = DUMAN;
					ust_t = t2;
					ust_s = 0.2 + 0.4 * (1.0 - yuk2);
				}
			}
			if (durum > 0.25) {       // yeniden yanma uyarisi: tabanda kor
				isik += 0.9 * exp(-d * 1.4) * (0.5 + 0.5 * sin(zaman * 26.0));
			}
		}
	}

	// --- lav ---
	float lav_uzak = v - lav_v;
	float lav_eni = serit1_u + serit_yari + 1.5;
	if (menzilde && lav_uzak < 0.0 && abs(u) < lav_eni) {
		m = LAV;
		ust = (ust == KOR) ? ust : 0;
		// kabuk plakalari ve aralarindaki parlak dikisler
		float plaka = fbm(vec2(u * 0.26, v * 0.26 + zaman * 0.05));
		float dikis = 1.0 - min(abs(plaka - 0.5) * 17.0, 1.0);
		float plaka2 = fbm(vec2(u * 0.55 + 13.0, v * 0.55 - zaman * 0.09));
		float dikis2 = 1.0 - min(abs(plaka2 - 0.5) * 22.0, 1.0);
		float akis = vn(vec2(u * 0.75, v * 0.75 - zaman * 0.45));
		float kabarcik = pow(vn(vec2(u * 2.3, v * 2.3 - zaman * 1.1)), 12.0);
		s = clamp(0.015 + 0.90 * pow(dikis, 1.3) + 0.55 * pow(dikis2, 1.5)
				+ 0.6 * kabarcik + 0.04 * akis, 0.0, 1.0);
		if (lav_uzak > -1.1) { s = clamp(s + 0.45, 0.0, 1.0); }   // kabaran on dalga
		em = 1.0;
	}
	isik += 2.4 * exp(-max(lav_uzak, 0.0) * 0.34);

	if (ust != 0) {
		m = ust;
		s = ust_s;
		if (ust == ALEV || ust == KOR) { em = 1.0; }
		if (ust == DUMAN) { em = 0.0; }
	}

	if (m == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 meta = texelFetch(rampa, ivec2(16, m), 0);

		vec3 ortam = vec3(0.17, 0.16, 0.23);
		vec3 ates = vec3(1.00, 0.54, 0.22);
		float ii = min(isik, 2.6);
		vec3 l = ortam * (0.9 + 0.2 * n2) + ates * ii + vec3(1.0, 0.82, 0.55) * em * 1.3;
		float lum = dot(l, LUM);
		l = mix(l, vec3(lum), meta.a);

		// --- isik rampada KONUM secer (carpan degil) ---
		float yukari = min(max(lum - 0.40, 0.0), 0.75);
		float asagi = max(0.40 - lum, 0.0);
		float sp = clamp(s + 0.85 * yukari - 0.85 * asagi, 0.0, 1.0);
		if (meta.b > 0.0 && sp > s) { sp = min(sp, max(s, meta.b)); }

		// sicak isik / soguk golge
		vec3 lton = l / max(lum, 0.0001);
		vec3 c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb
				* mix(vec3(1.0), lton, 0.72) * (0.50 + 0.72 * min(lum, 1.25));
		if (m == OBSIDYEN && ust == 0 && kenar_renk.r + kenar_renk.g + kenar_renk.b > 0.0) {
			c = mix(c, kenar_renk * (0.55 + 0.6 * min(lum, 1.25)), 0.65);
		}
		if (vurgu.r + vurgu.g + vurgu.b > 0.0) { c = vurgu; }

		vec3 hr = c * 1.25 + vec3(8.0, 8.0, 6.0) / 255.0;
		float mx = max(hr.r, max(hr.g, hr.b));
		if (mx > 1.0) { hr /= mx; }

		vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.25));

		float br = clamp((0.2 + 0.8 * s) * (0.18 + 0.82 * min(1.3, lum)), 0.0, 1.0);
		int say = max(1, int(round(meta.r * 16.0)));
		int k = min(say - 1, int(round(clamp(br * 1.15, 0.0, 1.0) * float(say - 1))));
		float alfa = 0.0;
		if (br * (0.3 + s) >= 0.035) {
			ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
			alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
		}
		COLOR = vec4(mix(dolgu, hr, alfa), 1.0);
	}
}
