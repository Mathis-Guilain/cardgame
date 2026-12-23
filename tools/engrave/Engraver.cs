// Transforme les dessins des cartes en vieilles illustrations : un trait net, des ombres en
// aplats, quelques hachures dans les creux, une ou deux couleurs passées, papier vieilli.
//   csc /o+ /r:System.Drawing.dll /out:Engraver.exe Engraver.cs   (livré avec Windows)
//   Engraver.exe <dossier des .png> <dossier de sortie>
// Entrées (écrites par rasterize.gd) : cards/x.png + cards/x.bg.png, strange/x.png + .bg.png,
// memories/x.png, frames/x.png. Sorties : les mêmes noms en .jpg.
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

class Pic {
    public int w, h; public float[] r, g, b;
    public Pic(int W, int H) { w = W; h = H; r = new float[W * H]; g = new float[W * H]; b = new float[W * H]; }
    public static Pic Load(string p) {
        using (var m = new Bitmap(p)) {
            var o = new Pic(m.Width, m.Height); var d = m.LockBits(new Rectangle(0, 0, o.w, o.h), ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb); byte[] x = new byte[d.Stride * o.h]; Marshal.Copy(d.Scan0, x, 0, x.Length); m.UnlockBits(d);
            for (int j = 0; j < o.h; j++) for (int i = 0; i < o.w; i++) { int q = j * d.Stride + i * 3, k = i + j * o.w; o.b[k] = x[q] / 255f; o.g[k] = x[q + 1] / 255f; o.r[k] = x[q + 2] / 255f; }
            return o;
        }
    }
    // Réduit de moitié et enregistre.
    public void Save(string p, long quality, int step) {
        int W = w / step, H = h / step; using (var m = new Bitmap(W, H, PixelFormat.Format24bppRgb)) {
            var d = m.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, m.PixelFormat); byte[] x = new byte[d.Stride * H];
            for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
                float R = 0, G = 0, B = 0; for (int a = 0; a < step; a++) for (int c = 0; c < step; c++) { int k = i * step + c + (j * step + a) * w; R += r[k]; G += g[k]; B += b[k]; }
                float n = step * step; int q = j * d.Stride + i * 3; x[q] = By(B / n); x[q + 1] = By(G / n); x[q + 2] = By(R / n);
            }
            Marshal.Copy(x, 0, d.Scan0, x.Length); m.UnlockBits(d);
            var codec = ImageCodecInfo.GetImageEncoders().First(e => e.MimeType == "image/jpeg"); var ps = new EncoderParameters(1); ps.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, quality); m.Save(p, codec, ps);
        }
    }
    static byte By(float v) { return (byte)Math.Max(0, Math.Min(255, v * 255 + 0.5f)); }
}

class Engraver {
    static float Hash(int x, int y, int s) { unchecked { uint h = (uint)(x * 374761393 + y * 668265263 + s * 1274126177); h = (h ^ (h >> 13)) * 1274126177; return ((h ^ (h >> 16)) & 0xffffff) / 16777215f; } }
    static float Noise(float x, float y, int s) { int i = (int)Math.Floor(x), j = (int)Math.Floor(y); float u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); return (Hash(i, j, s) * (1 - u) + Hash(i + 1, j, s) * u) * (1 - v) + (Hash(i, j + 1, s) * (1 - u) + Hash(i + 1, j + 1, s) * u) * v; }
    static float Fbm(float x, float y, int s) { return Noise(x, y, s) * 0.5f + Noise(x * 2.1f, y * 2.1f, s + 1) * 0.28f + Noise(x * 4.3f, y * 4.3f, s + 2) * 0.22f; }
    static float Cl(float v) { return v < 0 ? 0 : v > 1 ? 1 : v; }
    static float St(float a, float b, float x) { float t = Cl((x - a) / (b - a)); return t * t * (3 - 2 * t); }

    // Distance (et indice) du point `on` le plus proche, pour chaque pixel.
    static float[] Dist(bool[] on, int w, int h, int[] who) {
        float[] g = new float[w * h]; int[] y0 = new int[w * h]; float[] o = new float[w * h];
        Parallel.For(0, w, x => {
            int last = -100000; for (int y = 0; y < h; y++) { if (on[x + y * w]) last = y; g[x + y * w] = y - last; y0[x + y * w] = last; }
            last = 200000; for (int y = h - 1; y >= 0; y--) { if (on[x + y * w]) last = y; if (last - y < g[x + y * w]) { g[x + y * w] = last - y; y0[x + y * w] = last; } }
        });
        Parallel.For(0, h, y => {
            int[] v = new int[w]; double[] z = new double[w + 1]; int k = 0; v[0] = 0; z[0] = -1e20; z[1] = 1e20; Func<int, double> f = q => { double a = Math.Min(g[q + y * w], 5000); return a * a; };
            for (int q = 1; q < w; q++) { double s; while (true) { s = ((f(q) + (double)q * q) - (f(v[k]) + (double)v[k] * v[k])) / (2.0 * q - 2.0 * v[k]); if (s <= z[k] && k > 0) k--; else break; } k++; v[k] = q; z[k] = s; z[k + 1] = 1e20; }
            k = 0; for (int q = 0; q < w; q++) { while (z[k + 1] < q) k++; double dx = q - v[k]; o[q + y * w] = (float)Math.Sqrt(dx * dx + f(v[k])); if (who != null) { int yy = y0[v[k] + y * w]; who[q + y * w] = yy < 0 || yy >= h ? q + y * w : v[k] + yy * w; } }
        });
        return o;
    }
    static float[] Blur(float[] a, int w, int h, int r) {
        float[] t = new float[w * h], o = new float[w * h];
        for (int pass = 0; pass < 2; pass++) {
            float[] src = pass == 0 ? a : o;
            Parallel.For(0, h, y => { float s = 0; for (int x = -r; x <= r; x++) s += src[Math.Max(0, Math.Min(w - 1, x)) + y * w]; for (int x = 0; x < w; x++) { t[x + y * w] = s / (2 * r + 1); s += src[Math.Min(w - 1, x + r + 1) + y * w] - src[Math.Max(0, x - r) + y * w]; } });
            Parallel.For(0, w, x => { float s = 0; for (int y = -r; y <= r; y++) s += t[x + Math.Max(0, Math.Min(h - 1, y)) * w]; for (int y = 0; y < h; y++) { o[x + y * w] = s / (2 * r + 1); s += t[x + Math.Min(h - 1, y + r + 1) * w] - t[x + Math.Max(0, y - r) * w]; } });
        }
        return o;
    }
    static void Hsv(float r, float g, float b, out float h, out float s, out float v) { v = Math.Max(r, Math.Max(g, b)); float m = Math.Min(r, Math.Min(g, b)), d = v - m; s = v <= 0 ? 0 : d / v; h = d <= 0 ? 0 : v == r ? ((g - b) / d + 6) % 6 : v == g ? (b - r) / d + 2 : (r - g) / d + 4; h /= 6; }
    static float Turn(float a, float b) { float d = Math.Abs(a - b); return Math.Min(d, 1 - d); }

    static Pic Shake(Pic a, Pic bg, float u, int seed, float fur) {
        Pic o = new Pic(a.w, a.h);
        Parallel.For(0, a.h, y => { for (int x = 0; x < a.w; x++) {
            float dx = (Fbm(x / (34f * u), y / (34f * u), seed + 40) - 0.5f) * 2.2f * u + (Noise(x / (6f * u), y / (6f * u), seed + 42) - 0.5f) * 0.15f * u, dy = (Fbm(x / (34f * u), y / (34f * u), seed + 50) - 0.5f) * 2.2f * u + (Noise(x / (6f * u), y / (6f * u), seed + 52) - 0.5f) * 0.15f * u;
            if (fur > 0) { float t = (Noise(x / (1.5f * u), y / (3.4f * u), seed + 60) - 0.5f) * 2 * fur * u; dx += t * 0.7f; dy += t; }
            int sx = Math.Max(0, Math.Min(a.w - 1, (int)(x + dx))), sy = Math.Max(0, Math.Min(a.h - 1, (int)(y + dy))), k = sx + sy * a.w, i = x + y * a.w; o.r[i] = a.r[k]; o.g[i] = a.g[k]; o.b[i] = a.b[k];
        } });
        if (bg != null) { Pic c = Shake(bg, null, u, seed, fur); bg.r = c.r; bg.g = c.g; bg.b = c.b; }
        return o;
    }

    // Une encre passée proche de la teinte demandée.
    static readonly float[][] INKS = { new[] { 0.01f, 0.62f, 0.25f, 0.19f }, new[] { 0.09f, 0.72f, 0.47f, 0.2f }, new[] { 0.14f, 0.74f, 0.6f, 0.27f }, new[] { 0.28f, 0.42f, 0.48f, 0.27f }, new[] { 0.48f, 0.3f, 0.46f, 0.44f }, new[] { 0.6f, 0.3f, 0.4f, 0.52f }, new[] { 0.78f, 0.44f, 0.3f, 0.42f }, new[] { 0.93f, 0.62f, 0.3f, 0.32f } };
    static float[] Pigment(float hue) { return INKS.OrderBy(i => Turn(i[0], hue)).First(); }

    static float Line(float phase, float dark, float soft) { float f = phase - (float)Math.Floor(phase); float w = Math.Abs(f - 0.5f) * 2; return 1 - St(dark - soft, dark + soft, w); }

    static void Print(string from, string bgPath, string to, bool night) {
        Pic a = Pic.Load(from), bg = File.Exists(bgPath) ? Pic.Load(bgPath) : null; int w = a.w, h = a.h, n = w * h; int seed = Path.GetFileName(from).Sum(c => (int)c) * 31;
        float u = w / 300f; // une unité du dessin
        string furs = Path.Combine(Path.GetDirectoryName(typeof(Engraver).Assembly.Location), "furry.txt"); bool furry = File.Exists(furs) && File.ReadAllText(furs).Split(' ', '\r', '\n').Contains(Path.GetFileNameWithoutExtension(from));
        a = Shake(a, bg, u, seed, furry ? 0.7f : 0f);
        bool[] ink = new bool[n], free = new bool[n], back = new bool[n]; float[] lum = new float[n];
        for (int i = 0; i < n; i++) {
            lum[i] = 0.3f * a.r[i] + 0.59f * a.g[i] + 0.11f * a.b[i]; ink[i] = lum[i] < 0.185f && Math.Max(a.r[i], Math.Max(a.g[i], a.b[i])) < 0.25f; back[i] = bg != null && Math.Abs(a.r[i] - bg.r[i]) + Math.Abs(a.g[i] - bg.g[i]) + Math.Abs(a.b[i] - bg.b[i]) < 0.02f; if (back[i]) ink[i] = false; free[i] = !ink[i]; }
        int[] near = new int[n]; float[] thick = Dist(free, w, h, near);
        // Le trait d'origine est gardé, net et plein, à peine plus ou moins appuyé.
        float[] ridge = new float[n]; int rr = (int)(2.6f * u); { float[] t = new float[n]; Parallel.For(0, h, y => { for (int x = 0; x < w; x++) { float m = 0; for (int k = -rr; k <= rr; k += 2) { int q = x + k; if (q >= 0 && q < w) m = Math.Max(m, thick[q + y * w]); } t[x + y * w] = m; } }); Parallel.For(0, w, x => { for (int y = 0; y < h; y++) { float m = 0; for (int k = -rr; k <= rr; k += 2) { int q = y + k; if (q >= 0 && q < h) m = Math.Max(m, t[x + q * w]); } ridge[x + y * w] = m; } }); }
        bool[] solid = new bool[n], edge = new bool[n]; float[] core = new float[n]; int[] src = new int[n];
        Parallel.For(0, h, y => { for (int x = 0; x < w; x++) { int i = x + y * w; src[i] = i; if (!ink[i]) continue; float m = ridge[i]; float press = 0.1f + 0.12f * Fbm(x / (14f * u), y / (14f * u), seed);
            if (m > 2.7f * u) { solid[i] = true; core[i] = 1; } else { float keep = Math.Max(m * press, m - 1.9f * u); core[i] = St(keep - 1.2f, keep + 1.2f, thick[i]); src[i] = near[i]; } } });
        Parallel.For(0, h, y => { for (int x = 0; x < w; x++) { int i = x + y * w; if (ink[i]) { edge[i] = thick[i] >= ridge[i] - 1.6f || solid[i] && thick[i] < 2; continue; } if (x + 1 < w && y + 1 < h) { int e = i + 1, f = i + w; if (!ink[e] && Math.Abs(a.r[i] - a.r[e]) + Math.Abs(a.g[i] - a.g[e]) + Math.Abs(a.b[i] - a.b[e]) > 0.09f || !ink[f] && Math.Abs(a.r[i] - a.r[f]) + Math.Abs(a.g[i] - a.g[f]) + Math.Abs(a.b[i] - a.b[f]) > 0.09f) edge[i] = true; } } });
        float[] room = Dist(edge, w, h, null); float R = 15f * u; float[] bump = new float[n]; Parallel.For(0, n, i => { float t = Math.Min(room[i] / R, 1); bump[i] = (float)Math.Sqrt(1 - (1 - t) * (1 - t)); }); bump = Blur(bump, w, h, (int)(1.3f * u)); float[] soft = Blur(bump, w, h, (int)(3.2f * u));
        // Où est le sujet, et à quelle distance.
        bool[] subject = new bool[n]; for (int i = 0; i < n; i++) subject[i] = !back[src[i]] || solid[i]; float[] away = Dist(subject, w, h, null);
        // Une ou deux teintes, prises dans le dessin.
        float[] hist = new float[24]; for (int i = 0; i < n; i += 3) { if (!subject[i] || ink[i]) continue; float H, Sa, V; Hsv(a.r[i], a.g[i], a.b[i], out H, out Sa, out V); if (Sa > 0.25f) hist[(int)(H * 24) % 24] += Sa * V; }
        for (int i = 0; i < 24; i++) hist[i] = hist[i] + 0.0001f; float[] sm = new float[24]; for (int i = 0; i < 24; i++) sm[i] = hist[i] + 0.6f * (hist[(i + 1) % 24] + hist[(i + 23) % 24]);
        int one = Array.IndexOf(sm, sm.Max()); float h1 = (one + 0.5f) / 24, h2 = -1, best = 0; for (int i = 0; i < 24; i++) if (Turn(i / 24f, one / 24f) > 0.15f && sm[i] > best) { best = sm[i]; h2 = (i + 0.5f) / 24; } if (best < sm.Max() * 0.12f) h2 = -1;
        float[] p1 = Pigment(h1), p2 = h2 < 0 ? p1 : Pigment(h2); if (p2 == p1) p2 = INKS[4];
        float sp = 3.3f * u; Pic o = new Pic(w, h);
        float[][] ways = { new[] { -0.62f, 0.78f }, new[] { 0.5f, 0.87f }, new[] { -0.17f, 0.98f }, new[] { 0.94f, 0.34f } };
        Parallel.For(0, h, y => { for (int x = 0; x < w; x++) {
            int i = x + y * w, q = src[i]; float wob = (Fbm(x / (16f * u), y / (16f * u), seed + 5) - 0.5f) * 1.4f * u; float rough = 0.03f * (Noise(x / (0.8f * u), y / (0.8f * u), seed + 9) - 0.5f);
            float gx = bump[y * w + Math.Min(w - 1, x + 3)] - bump[y * w + Math.Max(0, x - 3)], gy = bump[Math.Min(h - 1, y + 3) * w + x] - bump[Math.Max(0, y - 3) * w + x]; float gl = (float)Math.Sqrt(gx * gx + gy * gy + 0.0042f);
            float lit = (0.55f * gx + 0.75f * gy) / gl; float L = lum[q]; float mark = 0, tone = 1; bool sub = subject[i];
            float cx = (x - w / 2f) / (w / 2f), cy = (y - h / 2f) / (h / 2f), rim = (float)Math.Sqrt(cx * cx * 0.9f + cy * cy * 0.95f);
            if (sub) {
                float T = (float)Math.Pow(L, 0.85) * (0.86f + 0.42f * lit) + 0.07f;  if (solid[i]) T = 0.03f; T = Cl(T);
                int key = ((int)(a.r[q] * 7.5f)) * 5 + ((int)(a.g[q] * 7.5f)) * 3 + (int)(a.b[q] * 7.5f); float[] v = ways[Math.Abs(key) % 4];
                float bend = soft[i] * R * 0.6f; float ph = (x * v[0] + y * v[1] + bend + wob) / sp, ph2 = (x * v[1] * 0.92f - y * v[0] * 0.92f + bend * 0.6f - wob) / (sp * 1.08f);
                tone = (0.6f + 0.2f * St(0.2f, 0.32f, T) + 0.2f * St(0.5f, 0.62f, T)) * (0.34f + 0.66f * St(0.06f, 0.34f, L)); if (T < 0.52f) mark = Line(ph, Cl((0.52f - T) * 0.95f) + rough, 0.1f) * St(0.52f, 0.44f, T); if (T < 0.2f) mark = Math.Max(mark, Line(ph2, (0.2f - T) * 1.6f + rough, 0.1f)); if (solid[i]) mark = 1;
            } else {
                float glow = St(0, 46f * u, away[i]); float T = 0.98f - 0.2f * glow - 0.42f * St(0.62f, 1.25f, rim) + (L - 0.66f) * 0.62f; T = Math.Min(T, 0.97f); float cloud = Fbm(x / (42f * u), y / (13f * u), seed + 3) - 0.5f; T = Cl(T + cloud * 0.3f);
                float ph = (y + wob * 1.6f + cloud * 9f * u + (y > 0.8f * h ? 5f * u * Noise(x / (15f * u), y / (5f * u), seed + 2) : 0)) / (sp * 1.12f); tone = 0.74f + 0.26f * St(0.25f, 0.8f, T); mark = Line(ph, Cl(0.6f - T * 0.8f) + rough, 0.12f) * 0.6f;
                mark *= St(0.4f * u, 1.7f * u, away[i]); // un filet de lumière autour du sujet
            }
            mark = Math.Max(mark, core[i]); mark *= 0.96f + 0.04f * Noise(x / (1.3f * u), y / (1.3f * u), seed + 7);
            // Le papier, puis l'aquarelle un peu décalée, puis l'encre.
            float stain = Fbm(x / (60f * u), y / (60f * u), seed + 11), grain = Noise(x / 1.7f, y / 1.7f, seed + 12) * 0.5f + Noise(x / 5f, y / 3.2f, seed + 13) * 0.5f; float age = 1 - 0.2f * St(0.5f, 0.85f, stain) - 0.26f * St(0.72f, 1.3f, rim) + (grain - 0.5f) * 0.035f;
            float pr = 0.845f * age, pg = 0.765f * age * (1 - 0.05f * stain), pb = 0.605f * age * (1 - 0.12f * stain);
            int sx = Math.Max(0, x - (int)(0.9f * u)), sy = Math.Max(0, y - (int)(0.6f * u)), k = src[sx + sy * w]; float H, Sa, V; Hsv(a.r[k], a.g[k], a.b[k], out H, out Sa, out V);
            float wash = subject[sx + sy * w] ? St(0.16f, 0.5f, Sa) * (0.84f + 0.12f * Fbm(x / (30f * u), y / (30f * u), seed + 14)) : 0.16f; float[] pig = !subject[sx + sy * w] ? new[] { 0f, 0.6f, 0.53f, 0.4f } : (Turn(H, p1[0]) <= Turn(H, p2[0]) ? p1 : p2);
            if (night) { // la même plaque, à l'envers : des traits clairs grattés dans le noir
                float scratch = 1 - mark; float Td = sub ? Cl(L * 1.5f * (0.75f + 0.6f * lit)) : 0.06f + 0.16f * St(1.1f, 0.35f, rim); float vis = sub ? scratch * St(0.02f, 0.5f, Td + 0.18f) : scratch * Td; float hot = St(0.45f, 0.8f, a.r[i] - (a.g[i] + a.b[i]) * 0.5f);
                float dr = 0.055f + vis * 0.66f, dg = 0.045f + vis * 0.6f, db = 0.055f + vis * 0.5f; if (Sa > 0.2f && sub) { dr = dr * (1 - wash * 0.4f) + dr * pig[1] * 1.7f * wash * 0.4f; dg = dg * (1 - wash * 0.4f) + dg * pig[2] * 1.7f * wash * 0.4f; db = db * (1 - wash * 0.4f) + db * pig[3] * 1.7f * wash * 0.4f; }
                o.r[i] = Math.Max(dr, a.r[i] * hot) * (0.94f + 0.1f * grain); o.g[i] = Math.Max(dg * (1 - hot), a.g[i] * hot * 0.8f) * (0.94f + 0.1f * grain); o.b[i] = Math.Max(db * (1 - hot), a.b[i] * hot * 0.6f) * (0.94f + 0.1f * grain); continue; }
            float mr = 1 - wash * (1 - pig[1]), mg = 1 - wash * (1 - pig[2]), mb = 1 - wash * (1 - pig[3]); pr *= mr * tone; pg *= mg * tone; pb *= mb * (0.1f + 0.9f * tone);
            float e = mark * 0.93f; o.r[i] = pr * (1 - e) + 0.105f * e; o.g[i] = pg * (1 - e) + 0.08f * e; o.b[i] = pb * (1 - e) + 0.07f * e;
        } });
        Border(o, u, seed, night); o.Save(to, 80, 2);
    }

    // Le double filet de la planche, imprimé d'une main pas très sûre.
    static void Border(Pic o, float u, int seed, bool night) {
        for (int y = 0; y < o.h; y++) for (int x = 0; x < o.w; x++) {
            float d = Math.Min(Math.Min(x, o.w - 1 - x), Math.Min(y, o.h - 1 - y)) / u + (Noise(x / (7f * u), y / (7f * u), seed) - 0.5f) * 0.5f; float e = Math.Max(1 - St(0.55f, 0.85f, Math.Abs(d - 3.1f)), 1 - St(0.2f, 0.45f, Math.Abs(d - 5f))); if (e <= 0) continue; int i = x + y * o.w;
            float k = night ? 0.5f : 0.1f; e *= 0.85f; o.r[i] = o.r[i] * (1 - e) + k * e; o.g[i] = o.g[i] * (1 - e) + k * 0.86f * e; o.b[i] = o.b[i] * (1 - e) + k * 0.72f * e;
        }
    }

    // Cadres et dos : du vieux papier (ou du vieux cuir) sous l'impression.
    static void Age(string from, string to) {
        Pic a = Pic.Load(from); int w = a.w, h = a.h, seed = Path.GetFileName(from).Sum(c => (int)c) * 17; float u = w / 320f;
        Parallel.For(0, h, y => { for (int x = 0; x < w; x++) {
            int i = x + y * w; float stain = Fbm(x / (70f * u), y / (70f * u), seed), fiber = Noise(x / (7f * u), y / (0.9f * u), seed + 1), grain = Noise(x / 1.6f, y / 1.6f, seed + 2); float d = Math.Min(Math.Min(x, w - 1 - x), Math.Min(y, h - 1 - y)) / u; float ragged = d + (Fbm(x / (11f * u), y / (11f * u), seed + 3) - 0.5f) * 13f;
            float k = 1 - 0.17f * St(0.46f, 0.8f, stain) + (fiber - 0.5f) * 0.025f + (grain - 0.5f) * 0.03f; k *= 0.62f + 0.38f * St(-1f, 15f, ragged);
            float ring = Math.Abs((float)Math.Sqrt(Math.Pow(x / u - 236, 2) + Math.Pow(y / u - 316, 2)) - 41 + 2 * (Noise(x / (9f * u), y / (9f * u), seed + 5) - 0.5f)); if (seed % 3 == 0) k *= 1 - 0.13f * (1 - St(0.8f, 2.4f, ring)); // une tasse a été posée là
            float fold = Math.Abs(x / u + y / u * 0.9f - 62 + 5 * Noise(y / (12f * u), 0, seed)); k *= 1 - 0.14f * (1 - St(0, 1.3f, fold)); // un coin corné
            float worn = (1 - St(1.2f, 4.5f, ragged)) * 0.45f; float L = 0.3f * a.r[i] + 0.59f * a.g[i] + 0.11f * a.b[i]; float light = L < 0.4f ? worn : 0;
            a.r[i] = (a.r[i] * (1 - light) + 0.62f * light) * k; a.g[i] = (a.g[i] * (1 - light) + 0.54f * light) * k * (1 - 0.03f * stain); a.b[i] = (a.b[i] * (1 - light) + 0.4f * light) * k * (1 - 0.09f * stain);
        } });
        a.Save(to, 86, 1);
    }

    static void Main(string[] v) {
        foreach (string f in new[] { "cards", "cards/strange", "memories", "frames" }) {
            string d = Path.Combine(v[0], f); if (!Directory.Exists(d)) continue; string to = Path.Combine(v[1], f); Directory.CreateDirectory(to); int n = 0;
            var all = Directory.GetFiles(d, "*.png").Where(p => !p.EndsWith(".bg.png") && (v.Length < 3 || v.Skip(2).Contains(Path.GetFileNameWithoutExtension(p)))).ToArray();
            Parallel.ForEach(all, new ParallelOptions { MaxDegreeOfParallelism = 5 }, p => { string o = Path.Combine(to, Path.GetFileNameWithoutExtension(p) + ".jpg"); if (f == "frames") Age(p, o); else Print(p, p.Replace(".png", ".bg.png"), o, f.EndsWith("strange")); System.Threading.Interlocked.Increment(ref n); });
            Console.WriteLine(f + " : " + n + " images");
        }
    }
}
