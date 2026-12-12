shader_type canvas_item;
render_mode unshaded;

// Golge Mahzeni oda golgelendiricisi (bir ekran yarisi = bir oda).
// Alev Diyari'nin zemin.gdshader'i ile ayni ASCII kurallari: malzeme basina harf takimi ve rampa,
// once dolgu sonra harf, isik rampada KONUM secer, izgara dunyaya civili, bulaniklik yok.
// Isik alaninin disi zifiri karanlik (siyah). Isik merkezden kenara keskin bantlarla kararir.
// Duvar ve sutunlar gercek dikey kutudur: hucrenin isininda kameraya en yakin kati yuzey cizilir.
// ust_katman = true: ayni hesap, ama yalnizca bir figurun ONUNDE kalan sutun/duvar hucreleri
// (karakter katmaninin ustune cizilir; figur sutunun arkasina gecince ortulur).

uniform sampler2D rampa : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 hucre = vec2(6.0, 10.0);
uniform ivec2 karo = ivec2(6, 10);
uniform vec2 kam_px = vec2(0.0);
uniform float olcek = 64.0;
uniform float zaman = 0.0;

uniform vec4 oda = vec4(0.0, 0.0, 16.0, 16.0);   // dunya: u0, v0, u1, v1
uniform float duvar_kalin = 0.6;
uniform float arka_boy = 2.6;
uniform float on_boy = 0.5;
uniform int perde_taraf = 1;       // ortak duvar: 0 = u0 tarafi (ekranda sol ust), 1 = u1 tarafi (sag alt)
uniform float perde_boy = 1.0;     // perde on taraftaysa yuksekligi (arka taraftaysa arka_boy)
uniform float sutun_boy = 2.8;
uniform vec4 sutunlar[8];          // dunya kutusu: u0, v0, u1, v1
uniform int sutun_sayisi = 0;
uniform vec4 isiklar[4];           // u, v, yaricap, guc
uniform vec4 isik_renk[4];
uniform int isik_sayisi = 0;
uniform int bant = 6;
uniform vec4 muhurler[3];          // u, v, kirik (0/1), vurus orani 0..1
uniform float muhur_parlama[3];
uniform int muhur_sayisi = 0;
uniform float muhur_r = 0.8;
uniform float perde_isik = 0.22;
uniform float tam_aydinlik = 0.0;  // yalnizca hata ayiklama araci (oyunda 0)
uniform bool ust_katman = false;
uniform vec4 figurler[8];          // kuresel ekran px: x0, y0, x1, y1
uniform float figur_derinlik[8];   // figurun ayak altindaki (u - v)
uniform int figur_sayisi = 0;

const float IX = 0.70710678;
const float IY = 0.35355339;
const float K = 1.2247449;        // 1 m yukseklik = (u + K, v - K)

const int DOSEME = 1;
const int CATLAK = 2;
const int DUVAR = 3;
const int SUTUN = 4;
const int PERDE = 5;
const int MUHUR = 6;
const int MUHUR_KIRIK = 7;
const int MOLOZ = 8;
const int KEMIK = 9;
const int MESALE = 10;
const int DERZ = 11;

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

// Kutunun bu hucre isininda kameraya en yakin noktasi (en buyuk t). Yoksa -1.
// yuz: 0 ust, 1 +u yuzu (ekranda sag alta bakan), 2 -v yuzu (sol alta bakan)
float kutu_t(float u, float v, vec4 k, float boy, out int yuz) {
	float tu1 = (k.z - u) / K;
	float tv1 = (v - k.y) / K;
	float t0 = max(0.0, max((k.x - u) / K, (v - k.w) / K));
	float t1 = min(boy, min(tu1, tv1));
	yuz = 0;
	if (t1 < t0) { return -1.0; }
	if (t1 >= boy - 0.0001) { yuz = 0; }
	else if (tu1 <= tv1) { yuz = 1; }
	else { yuz = 2; }
	return t1;
}

void fragment() {
	// ust katman: hicbir figur kutusu bu pikseli kapsamiyorsa hemen cik (geri kalan hesap bosuna)
	if (ust_katman) {
		bool kapsandi = false;
		for (int i = 0; i < figur_sayisi; i++) {
			vec4 r = figurler[i];
			if (FRAGCOORD.x >= r.x && FRAGCOORD.x <= r.z && FRAGCOORD.y >= r.y && FRAGCOORD.y <= r.w) {
				kapsandi = true;
				break;
			}
		}
		if (!kapsandi) { discard; }
	}

	// --- izgara dunyaya civili ---
	vec2 pw = FRAGCOORD.xy + kam_px;
	vec2 hv = floor(pw / hucre);
	vec2 pr = ((hv + 0.5) * hucre) / olcek;
	float a = pr.x / IX;
	float b = pr.y / IY;
	float u = (a + b) * 0.5;
	float v = (a - b) * 0.5;
	float n = hash1(hv);

	// --- kameraya en yakin kati yuzey ---
	float en_t = -1.0;
	int tip = 0;            // 0 yok, 1 zemin, 2 duvar, 3 sutun, 4 perde
	int yuz = 0;
	int duvar_i = -1;
	int sutun_i = -1;
	if (u >= oda.x && u <= oda.z && v >= oda.y && v <= oda.w) {
		en_t = 0.0;
		tip = 1;
	}
	float dk = duvar_kalin;
	for (int i = 0; i < 4; i++) {
		vec4 w;
		float hb;
		if (i == 0) { w = vec4(oda.x - dk, oda.y - dk, oda.x, oda.w + dk); hb = arka_boy; }       // sol ust
		else if (i == 1) { w = vec4(oda.x - dk, oda.w, oda.z + dk, oda.w + dk); hb = arka_boy; }  // sag ust
		else if (i == 2) { w = vec4(oda.z, oda.y - dk, oda.z + dk, oda.w + dk); hb = on_boy; }    // sag alt
		else { w = vec4(oda.x - dk, oda.y - dk, oda.z + dk, oda.y); hb = on_boy; }               // sol alt
		bool perde = (perde_taraf == 0 && i == 0) || (perde_taraf == 1 && i == 2);
		if (perde && i == 2) { hb = perde_boy; }
		int yz;
		float t = kutu_t(u, v, w, hb, yz);
		if (t > en_t) {
			en_t = t;
			tip = perde ? 4 : 2;
			yuz = yz;
			duvar_i = i;
		}
	}
	for (int i = 0; i < sutun_sayisi; i++) {
		int yz;
		float t = kutu_t(u, v, sutunlar[i], sutun_boy, yz);
		if (t > en_t) {
			en_t = t;
			tip = 3;
			yuz = yz;
			sutun_i = i;
		}
	}

	if (tip == 0) {
		if (ust_katman) { discard; }
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec3 P = vec3(u + K * en_t, v - K * en_t, en_t);

		// ust katman: yalnizca figurlerin onunde kalan sutun / duvar hucreleri. Hucreyi kapsayan
		// figur kutularinin HEPSI yuzeyin arkasindaysa ortulur (biri ondeyse ortulmez).
		if (ust_katman) {
			if (tip == 1) { discard; }
			int kapsayan = 0;
			int arkada = 0;
			float dp = P.x - P.y;
			for (int i = 0; i < figur_sayisi; i++) {
				vec4 r = figurler[i];
				if (FRAGCOORD.x >= r.x && FRAGCOORD.x <= r.z && FRAGCOORD.y >= r.y && FRAGCOORD.y <= r.w) {
					kapsayan += 1;
					if (figur_derinlik[i] < dp - 0.05) { arkada += 1; }
				}
			}
			if (kapsayan == 0 || arkada < kapsayan) { discard; }
		}

		// --- isik: en guclu kaynak, keskin bantlar ---
		float L = 0.0;
		vec3 ton = vec3(0.0);
		float tsum = 0.0;
		for (int i = 0; i < isik_sayisi; i++) {
			vec4 k = isiklar[i];
			float d = length(P.xy - k.xy);
			if (tip == 3) {
				// sutun: isik sutunun tabanindaki EN YAKIN noktadan olculur (yuzey noktasi sutunun
				// ustunde/yaninda kaydigi icin isik havuzunun icinde #000 dikdortgen kaliyordu)
				vec4 sk = sutunlar[sutun_i];
				d = length(clamp(k.xy, sk.xy, sk.zw) - k.xy);
			}
			if (d < k.z) {
				float f = (1.0 - d / k.z) * k.w;
				L = max(L, f);
				ton += isik_renk[i].rgb * f;
				tsum += f;
			}
		}
		ton = tsum > 0.0 ? ton / tsum : vec3(1.0);
		float ton_k0 = 0.55;
		vec2 yerel = P.xy - oda.xy;
		float jit = (hash1(floor(yerel * 3.0) + vec2(5.0, 9.0)) - 0.5) * 0.45;
		float Lq = 0.0;
		if (L > 0.0) {
			float fb = float(bant);
			Lq = clamp(ceil(L * fb + jit) / fb, 1.0 / fb, 1.0);
		}

		int m = 0;
		float s = 0.5;
		float yuz_k = 1.0;
		float ton_k = ton_k0;
		bool parla = false;

		if (tip == 1) {
			// --- tas doseme: 2 m karolar, satirlar kaydirilmis ---
			float sira = floor(yerel.y / 2.0);
			float lu2 = yerel.x + mod(sira, 2.0);
			vec2 tid = vec2(floor(lu2 / 2.0), sira);
			vec2 tf = vec2(fract(lu2 / 2.0), fract(yerel.y / 2.0));
			float derz = max(abs(tf.x - 0.5), abs(tf.y - 0.5)) * 2.0;
			float th = hash1(tid + vec2(3.1, 7.7));
			m = th > 0.76 ? CATLAK : DOSEME;
			s = 0.30 + 0.30 * th + 0.22 * vn(yerel * 1.3) + 0.12 * n;
			if (derz > 0.91) { m = DERZ; s = 0.25 + 0.2 * n; }
			// dekor: moloz ve kemik (3 m hucrelerde seyrek, iki odada ayni)
			vec2 dc = floor(yerel / 3.0);
			float dh = hash1(dc + vec2(11.0, 4.0));
			vec2 dorta = (dc + vec2(0.25) + 0.5 * vec2(hash1(dc + 1.7), hash1(dc + 5.3))) * 3.0;
			vec2 dfark = yerel - dorta;
			float dd = length(dfark * vec2(1.0, 1.4));
			if (dh > 0.80 && dd < 0.5 + 0.25 * vn(yerel * 4.0)) {
				m = MOLOZ;
				s = 0.25 + 0.65 * vn(yerel * 5.0);
			} else if (dh > 0.62 && dh < 0.70 && abs(dfark.x * 0.6 + dfark.y * 0.8) < 0.09 && length(dfark) < 0.55) {
				m = KEMIK;                 // yere atilmis uzun kemik
				s = 0.55 + 0.35 * n;
			} else if (dh > 0.62 && dh < 0.70 && length(dfark - vec2(0.45, -0.2)) < 0.16) {
				m = KEMIK;                 // kafatasi
				s = 0.8;
			}
			// --- muhurler: yalnizca isikta gorunur ---
			for (int i = 0; i < muhur_sayisi; i++) {
				vec4 mh = muhurler[i];
				vec2 mf = P.xy - mh.xy;
				float d = length(mf);
				if (d < muhur_r) {
					float ac = atan(mf.y, mf.x);
					float r = d / muhur_r;
					if (mh.z > 0.5) {
						m = MUHUR_KIRIK;
						s = (r > 0.82) ? 0.55 : 0.22 + 0.15 * n;
						if (abs(sin(ac * 3.0 + d * 5.0)) < 0.16) { s = 0.75; }
						if (abs(sin(ac * 2.0 + 1.3)) < 0.10) { s = 0.02; }
					} else {
						m = MUHUR;
						parla = true;
						s = 0.18;
						if (r > 0.80) { s = 0.92; }                                       // dis halka
						else if (r > 0.52 && r < 0.66) { s = 0.82; }                      // ic halka
						else if (r > 0.66 && r < 0.80 && sin(ac * 9.0) > 0.25) { s = 0.6; } // run dizisi
						else if (r < 0.24) { s = 1.0; }                                   // merkez isaret
						else if (r < 0.52 && abs(sin(ac * 3.0)) < 0.16) { s = 0.7; }      // ucgen cizgiler
						// vurus catlaklari, kademeli: 1 vurus = tek kalin catlak, 2 vurus = uc catlak
						if (mh.w > 0.0) {
							float yon0 = ac + d * 1.6;
							float yaricap_c = 0.075;
							float c1 = abs(mod(yon0 - 1.3 + PI, TAU) - PI) * max(d, 0.1);
							float c2 = abs(mod(yon0 - 3.4 + PI, TAU) - PI) * max(d, 0.1);
							float c3 = abs(mod(yon0 - 5.5 + PI, TAU) - PI) * max(d, 0.1);
							float cm = (mh.w < 0.5) ? c1 : min(c1, min(c2, c3));
							if (cm < yaricap_c) {
								m = MUHUR_KIRIK;       // kirik malzemenin koyu gri rampasi: mor zeminde net okunur
								s = 0.3;
								parla = false;
							}
						}
						s = clamp(s + muhur_parlama[i] * 1.5, 0.0, 1.0);
					}
				}
			}
		} else if (tip == 2) {
			// --- duvar ---
			float boy = (duvar_i <= 1) ? arka_boy : on_boy;
			float boyuna = (duvar_i == 0 || duvar_i == 2) ? (P.y - oda.y) : (P.x - oda.x);
			if (yuz == 0) {
				m = DERZ;
				s = 0.45 + 0.3 * n;
				yuz_k = 0.85;
			} else {
				float tsira = floor(P.z / 0.4);
				float al = boyuna + mod(tsira, 2.0) * 0.4;
				vec2 bf = vec2(fract(al / 0.8), fract(P.z / 0.4));
				float bh = hash1(vec2(floor(al / 0.8), tsira) + vec2(13.0, 2.0));
				m = DUVAR;
				s = 0.35 + 0.35 * bh + 0.12 * n;
				if (bf.x < 0.09 || bf.y < 0.14) { s *= 0.3; }
				yuz_k = (yuz == 1) ? 1.0 : 0.82;
				// sonuk mesale kovanlari: arka duvarlarda 5,3 m arayla
				if (duvar_i <= 1) {
					float mk = mod(boyuna - 2.67, 5.33);
					if (abs(mk) < 0.17 || abs(mk - 5.33) < 0.17) {
						if (P.z > 1.45 && P.z < 1.95) { m = MESALE; s = 0.4 + 0.4 * step(1.75, P.z); }
						else if (P.z > 1.25 && P.z <= 1.45 && (abs(mk) < 0.06 || abs(mk - 5.33) < 0.06)) { m = MESALE; s = 0.3; }
					}
				}
				// zemin hizasinda koyu supurgelik
				if (P.z < 0.12) { s *= 0.5; }
			}
		} else if (tip == 3) {
			// --- sutun ---
			m = SUTUN;
			float boyuna = (yuz == 1) ? P.y : P.x;
			if (yuz == 0) {
				s = 0.5 + 0.2 * n;
				yuz_k = 0.9;
			} else {
				s = 0.32 + 0.4 * abs(sin(boyuna * 8.5)) + 0.1 * n;
				if (P.z < 0.3 || P.z > sutun_boy - 0.35) { s = 0.75 + 0.2 * n; }   // taban ve baslik
				if (abs(P.z - 0.3) < 0.05 || abs(P.z - (sutun_boy - 0.35)) < 0.05) { s = 0.1; }
				yuz_k = (yuz == 1) ? 1.0 : 0.78;
			}
		} else {
			// --- ortak perde duvari: hayalet ortu, yavasca dalgalanir ---
			m = PERDE;
			float boyuna = (duvar_i == 0 || duvar_i == 2) ? P.y : P.x;
			float dalga = sin(boyuna * 2.3 + P.z * 1.7 - zaman * 1.2);
			s = 0.35 + 0.3 * dalga + 0.2 * abs(sin(boyuna * 6.0)) + 0.1 * n;
			if (yuz == 0) { s += 0.2; }
			L = max(L, perde_isik);
			Lq = max(Lq, perde_isik);
			ton = mix(ton, vec3(0.8, 0.6, 1.0), 0.6);
			ton_k = 0.6;
		}

		if (tam_aydinlik > 0.0) {
			Lq = max(Lq, tam_aydinlik);
			if (tsum <= 0.0) { ton = vec3(1.0); }
		}
		if (parla && Lq > 0.0) {
			// muhur isikta parlar: isigin kenarinda bile canli
			Lq = max(Lq, 0.85);
			ton_k = 0.1;
		}

		if (m == 0 || Lq <= 0.0) {
			// karanlik yuzey: ust katmanda figuru ORTMEZ (karanlikta sovalye silueti ve halkasi
			// kaybolmasin; sutun zaten gorunmuyor)
			if (ust_katman) { discard; }
			COLOR = vec4(0.0, 0.0, 0.0, 1.0);
		} else {
			vec4 meta = texelFetch(rampa, ivec2(16, m), 0);
			float sp = clamp(s * (0.4 + 0.6 * Lq) + 0.5 * Lq - 0.12, 0.0, 1.0);
			vec3 c = texelFetch(rampa, ivec2(int(round(sp * 15.0)), m), 0).rgb;
			c *= mix(vec3(1.0), ton, ton_k) * (0.5 + 0.85 * Lq) * yuz_k;
			vec3 hr = c * 1.3 + vec3(6.0, 6.0, 8.0) / 255.0;
			float mx = max(hr.r, max(hr.g, hr.b));
			if (mx > 1.0) { hr /= mx; }
			vec3 dolgu = min(c * meta.g, hr * (meta.g / 1.3));
			float br = clamp((0.2 + 0.8 * s) * (0.25 + 0.75 * Lq), 0.0, 1.0);
			int say = max(1, int(round(meta.r * 16.0)));
			int k = min(say - 1, int(round(clamp(br * 1.1, 0.0, 1.0) * float(say - 1))));
			ivec2 ic2 = ivec2(fract(pw / hucre) * vec2(karo));
			float alfa = texelFetch(atlas, ivec2(k, m) * karo + ic2, 0).a;
			// ust katman hafif saydam: sutunun arkasindaki figur seziliyor (bulaniklik yok, duz karisim)
			COLOR = vec4(mix(dolgu, hr, alfa), ust_katman ? 0.8 : 1.0);
		}
	}
}
