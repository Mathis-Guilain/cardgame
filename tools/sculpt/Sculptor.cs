// 2e étape de la sculpture : fond les formes d'un personnage (écrites par dump_figures.gd)
// en une seule peau lisse, avec couleurs, plis, mèches et ombres des creux.
//   csc /o+ /out:Sculptor.exe Sculptor.cs     (livré avec Windows, rien à installer)
//   Sculptor.exe <dossier> [nom...]           -> <nom>.mesh et un aperçu <nom>.png
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Threading.Tasks;

struct V {
    public double x, y, z;
    public V(double a, double b, double c) { x = a; y = b; z = c; }
    public static V operator +(V a, V b) { return new V(a.x + b.x, a.y + b.y, a.z + b.z); }
    public static V operator -(V a, V b) { return new V(a.x - b.x, a.y - b.y, a.z - b.z); }
    public static V operator *(V a, double k) { return new V(a.x * k, a.y * k, a.z * k); }
    public double Dot(V b) { return x * b.x + y * b.y + z * b.z; }
    public double Len() { return Math.Sqrt(x * x + y * y + z * z); }
    public V Unit() { double l = Len(); return l < 1e-12 ? new V(0, 1, 0) : this * (1 / l); }
    public V Cross(V b) { return new V(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x); }
}

class Shape {
    public string kind; public int stuff; public V color; public bool flat; public double[] q; public int id;
    public V ax, ay, az, o, s; // axes unitaires, origine, échelle
    public double k, reach; public V center;
    public V Local(V p) { V d = p - o; return new V(d.Dot(ax), d.Dot(ay), d.Dot(az)); }
    public double Dist(V p) {
        V l = Local(p);
        switch (kind) {
            case "ball": case "dent": case "tint": return Oval(l, s);
            case "cone": {
                double r1 = q[0] * s.x, r2 = q[1] * s.x, h = q[2] * s.y / 2;
                double rad = Math.Sqrt(l.x * l.x + l.z * l.z * (s.x * s.x) / (s.z * s.z)), t = (l.y + h) / (2 * h);
                if (q[3] > 0) { // capsule effilée
                    double c = Math.Max(0, Math.Min(1, t)), dy = l.y - (c * 2 * h - h);
                    return Math.Sqrt(rad * rad + dy * dy) - (r1 + (r2 - r1) * c);
                }
                double cc = Math.Max(0, Math.Min(1, t)), side = (rad - (r1 + (r2 - r1) * cc)) * 2 * h / Math.Sqrt(4 * h * h + (r1 - r2) * (r1 - r2)), cap = Math.Abs(l.y) - h;
                double b = Math.Min(0.01, Math.Max(r1, r2) * 0.3); side += b; cap += b;
                return Math.Min(Math.Max(side, cap), 0) + Math.Sqrt(Math.Max(side, 0) * Math.Max(side, 0) + Math.Max(cap, 0) * Math.Max(cap, 0)) - b;
            }
            case "ring": {
                double m = (q[0] + q[1]) / 2, r = (q[1] - q[0]) / 2; V u = new V(l.x / s.x, l.y / s.y, l.z / s.z);
                double a = Math.Sqrt(u.x * u.x + u.z * u.z) - m; return (Math.Sqrt(a * a + u.y * u.y) - r) * Math.Min(s.x, Math.Min(s.y, s.z));
            }
            case "lathe": {
                double dep = q[0]; int n = (q.Length - 1) / 2; double y = l.y / s.y; int i = 0;
                double r, slope = 0; double top = q[2 * n], bot = q[2];
                if (y <= bot) r = q[1]; else if (y >= top) r = q[2 * n - 1]; else {
                    while (i < n - 2 && y > q[4 + 2 * i]) i++;
                    double y0 = q[2 + 2 * i], y1 = q[4 + 2 * i], r0 = q[1 + 2 * i], r1 = q[3 + 2 * i], t = (y - y0) / Math.Max(1e-6, y1 - y0);
                    double rm = i > 0 ? q[2 * i - 1] : r0, rp = i < n - 2 ? q[5 + 2 * i] : r1;
                    double m0 = (r1 - rm) / 2, m1 = (rp - r0) / 2, t2 = t * t, t3 = t2 * t;
                    r = (2 * t3 - 3 * t2 + 1) * r0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * r1 + (t3 - t2) * m1; r = Math.Max(0.001, r); slope = (r1 - r0) / Math.Max(1e-6, y1 - y0);
                }
                double d = Oval2(l.x / s.x, l.z / s.z, r, r * dep) / Math.Sqrt(1 + Math.Min(9, slope * slope)), cy = y > top ? y - top : bot - y;
                return (cy > 0 ? Math.Sqrt(cy * cy + Math.Max(0, d) * Math.Max(0, d)) : Math.Max(d, cy)) * Math.Min(s.x, s.z);
            }
            case "box": { V a = new V(Math.Abs(l.x) - q[0] * s.x, Math.Abs(l.y) - q[1] * s.y, Math.Abs(l.z) - q[2] * s.z); return Math.Max(a.x, Math.Max(a.y, a.z)); }
        }
        return 1e9;
    }
    static double Oval(V p, V r) {
        double a = p.x / r.x, b = p.y / r.y, c = p.z / r.z, k0 = Math.Sqrt(a * a + b * b + c * c); a /= r.x; b /= r.y; c /= r.z;
        double k1 = Math.Sqrt(a * a + b * b + c * c); return k1 < 1e-9 ? -Math.Min(r.x, Math.Min(r.y, r.z)) : k0 * (k0 - 1) / k1;
    }
    static double Oval2(double x, double z, double a, double b) {
        double u = x / a, v = z / b, k0 = Math.Sqrt(u * u + v * v); u /= a; v /= b; double k1 = Math.Sqrt(u * u + v * v); return k1 < 1e-9 ? -Math.Min(a, b) : k0 * (k0 - 1) / k1;
    }
}

class Groove { public V a, b; public double r; }

class Mesh { public List<V> p = new List<V>(), n = new List<V>(), c = new List<V>(); public List<double> w = new List<double>(); public List<int> stuff = new List<int>(); public List<int> f = new List<int>(); }

class Sculptor {
    static readonly CultureInfo I = CultureInfo.InvariantCulture;
    const int SKIN = 1, CLOTH = 2, HAIR = 3, FELT = 4, FUR = 5, FEATHER = 6, LEAF = 7, SNOW = 8, WOOD = 9, METAL = 10, SHELL = 11, EARTH = 12, LEATHER = 13;
    List<Shape> solids = new List<Shape>(), dents = new List<Shape>(), tints = new List<Shape>(), kept = new List<Shape>(); List<Groove> grooves = new List<Groove>();
    double voxel = 0.012; List<double[]> fine = new List<double[]>(); double mouthY = -99, mouthZ;
    Dictionary<long, int[]> grid = new Dictionary<long, int[]>(); const double CELL = 0.1; int seed;

    static double Num(string s) { return double.Parse(s, I); }
    void Load(string path) {
        bool jaw = path.EndsWith("_jaw.txt");
        foreach (string line in File.ReadAllLines(path)) {
            string[] w = line.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
            if (w[0] == "voxel") { voxel = Num(w[1]); continue; }
            if (w[0] == "mouth") { mouthY = Num(w[1]); mouthZ = Num(w[2]); continue; }
            if (w[0] == "fine") { double[] d = new double[7]; for (int i = 0; i < 7; i++) d[i] = Num(w[i + 1]); fine.Add(d); continue; }
            double[] v = new double[w.Length - 1]; for (int i = 1; i < w.Length; i++) v[i - 1] = Num(w[i]);
            if (w[0] == "groove") { grooves.Add(new Groove { a = new V(v[17], v[18], v[19]), b = new V(v[20], v[21], v[22]), r = v[23] }); continue; }
            Shape s = new Shape { kind = w[0], stuff = (int)v[0], color = new V(v[1], v[2], v[3]), flat = v[4] > 0 };
            bool keep = s.kind.StartsWith("keep_"); if (keep) s.kind = s.kind.Substring(5);
            V ax = new V(v[5], v[6], v[7]), ay = new V(v[8], v[9], v[10]), az = new V(v[11], v[12], v[13]);
            s.s = new V(ax.Len(), ay.Len(), az.Len()); s.ax = ax.Unit(); s.ay = ay.Unit(); s.az = az.Unit(); s.o = new V(v[14], v[15], v[16]);
            s.q = new double[v.Length - 17]; Array.Copy(v, 17, s.q, 0, s.q.Length);
            double small = 0;
            switch (s.kind) {
                case "ball": case "dent": case "tint": s.reach = Math.Max(s.s.x, Math.Max(s.s.y, s.s.z)); small = Math.Min(s.s.x, Math.Min(s.s.y, s.s.z)); break;
                case "cone": s.reach = Math.Sqrt(Math.Pow(s.q[2] * s.s.y / 2, 2) + Math.Pow(Math.Max(s.q[0], s.q[1]) * s.s.x, 2)) + 0.05; small = Math.Max(s.q[0], s.q[1]) * s.s.x; break;
                case "ring": s.reach = s.q[1] * Math.Max(s.s.x, Math.Max(s.s.y, s.s.z)); small = (s.q[1] - s.q[0]) / 2; break;
                case "lathe": double m = 0; for (int i = 1; i < s.q.Length; i++) m = Math.Max(m, Math.Abs(s.q[i])); s.reach = m * 1.5 * Math.Max(s.s.x, s.s.y); small = 0.2; break;
                default: s.reach = new V(s.q[0], s.q[1], s.q[2]).Len(); break;
            }
            s.k = Math.Min(0.035, small * 0.5); if (s.stuff == HAIR) s.k = Math.Min(0.03, small * 0.7); if (s.stuff == METAL || s.stuff == SHELL) s.k *= 0.5; if (s.stuff == EARTH) s.k *= 0.5; s.center = s.o;
            if (keep) kept.Add(s); else if (s.kind == "dent") dents.Add(s); else if (s.kind == "tint") tints.Add(s);
            else if (s.flat && !jaw) { s.s = s.s + new V(0.008, 0.008, 0.03); if (s.kind == "cone") { s.s = new V(1, 1, 1); s.q[0] += 0.004; s.q[1] += 0.004; } tints.Add(s); }
            else { s.id = solids.Count; if (s.kind == "cone" && s.q[3] > 0) { s.q[0] = Math.Max(s.q[0], 0.0048); s.q[1] = Math.Max(s.q[1], 0.0045); } solids.Add(s); }
        }
        seed = Path.GetFileName(path).Length * 7;
        // Une grille : chaque case connaît les formes proches.
        var g = new Dictionary<long, List<int>>();
        foreach (Shape s in solids) {
            int r = (int)Math.Ceiling((s.reach + 0.2) / CELL); int cx = (int)Math.Floor(s.center.x / CELL), cy = (int)Math.Floor(s.center.y / CELL), cz = (int)Math.Floor(s.center.z / CELL);
            for (int x = -r; x <= r; x++) for (int y = -r; y <= r; y++) for (int z = -r; z <= r; z++) {
                V mid = new V((cx + x + 0.5) * CELL, (cy + y + 0.5) * CELL, (cz + z + 0.5) * CELL);
                if (s.kind != "lathe" && s.Dist(mid) > 0.27 && (mid - s.center).Len() > 0.1) continue;
                long key = Key(cx + x, cy + y, cz + z); List<int> l; if (!g.TryGetValue(key, out l)) g[key] = l = new List<int>(); l.Add(s.id);
            }
        }
        foreach (var e in g) grid[e.Key] = e.Value.ToArray();
    }
    static long Key(int x, int y, int z) { return ((long)(x + 1000) << 40) | ((long)(y + 1000) << 20) | (long)(z + 1000); }
    int[] Near(V p) { int[] l; return grid.TryGetValue(Key((int)Math.Floor(p.x / CELL), (int)Math.Floor(p.y / CELL), (int)Math.Floor(p.z / CELL)), out l) ? l : null; }

    static double Hash(int x, int y, int z) { unchecked { uint h = (uint)(x * 374761393 + y * 668265263 + z * 1274126177); h = (h ^ (h >> 13)) * 1274126177; return ((h ^ (h >> 16)) & 0xffffff) / 16777215.0; } }
    static double Noise(double x, double y, double z) {
        int i = (int)Math.Floor(x), j = (int)Math.Floor(y), k = (int)Math.Floor(z); double u = x - i, v = y - j, w = z - k; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
        double a = 0; for (int n = 0; n < 8; n++) a += Hash(i + (n & 1), j + ((n >> 1) & 1), k + (n >> 2)) * ((n & 1) == 1 ? u : 1 - u) * (((n >> 1) & 1) == 1 ? v : 1 - v) * ((n >> 2) == 1 ? w : 1 - w); return a;
    }
    static double Clamp(double x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
    static double Step(double a, double b, double x) { double t = Clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); }

    // Le détail propre à chaque matière : plis, mèches, poils, bosses.
    static double Detail(int stuff, V p, Shape s) {
        switch (stuff) {
            case CLOTH: { double f = Noise(p.x * 7 + p.y * 3, p.y * 4 - p.x * 2, p.z * 6), g = Noise(p.x * 15 - p.y * 9, p.y * 9, p.z * 13 + 5); return (Math.Abs(f - 0.5) * 2 - 0.5) * -0.007 - (g - 0.5) * 0.002; }
            case HAIR: {
                V l = s.Local(p); double turn = Math.Atan2(l.x, l.z);
                if (s.kind == "cone") return 0;
                double thin = Math.Min(s.s.x, Math.Min(s.s.y, s.s.z)); if (thin < 0.05) return 0;
                return 0.0015 * Math.Sin(turn * 34 + 5 * Noise(p.x * 8, p.y * 8, p.z * 8)) + 0.006 * Math.Sin(turn * 13 + p.y * 9);
            }
            case FUR: { double f = Noise(p.x * 42, p.y * 15 + p.z * 5, p.z * 34); double g = Noise(p.x * 16, p.y * 6, p.z * 16); return (f - 0.5) * 0.005 + (g - 0.5) * 0.018; }
            case FEATHER: { double row = p.y * 13 + Math.Sin(p.x * 26 + Math.Floor(p.y * 13) * 1.6) * 0.35; return (row - Math.Floor(row) - 0.5) * -0.004; }
            case SNOW: return (Noise(p.x * 6, p.y * 6, p.z * 6) - 0.5) * 0.05 + (Noise(p.x * 19, p.y * 19, p.z * 19) - 0.5) * 0.006;
            case EARTH: return (Noise(p.x * 14, p.y * 14, p.z * 14) - 0.5) * 0.036 + (Noise(p.x * 34, p.y * 34, p.z * 34) - 0.5) * 0.004;
            case LEAF: return (Noise(p.x * 9, p.y * 5, p.z * 9) - 0.5) * 0.012 + 0.0025 * Math.Sin(Math.Atan2(p.x, p.z) * 22 + p.y * 14);
            case WOOD: return (Noise(p.x * 9, p.y * 3, p.z * 9) - 0.5) * 0.007;
            case LEATHER: return (Math.Abs(Noise(p.x * 9 + p.y * 4, p.y * 7, p.z * 9) - 0.5) - 0.2) * -0.02;
            case SKIN: return 0;
            case FELT: return (Noise(p.x * 5, p.y * 5, p.z * 5) - 0.5) * 0.014;
            case SHELL: return (Noise(p.x * 24, p.y * 24, p.z * 24) - 0.5) * 0.004;
        }
        return 0;
    }

    struct Hit { public double d; public int stuff; public V color; public bool any; }
    Hit Field(V p, bool color) {
        Hit h = new Hit { d = 0.3 }; int[] near = Near(p); if (near == null) return h; h.any = true;
        double[] by = new double[14]; int[] best = new int[14]; double[] low = new double[14]; for (int i = 0; i < 14; i++) { by[i] = 1e9; low[i] = 1e9; best[i] = -1; }
        double[] dist = color ? new double[near.Length] : null;
        for (int i = 0; i < near.Length; i++) {
            Shape s = solids[near[i]]; double d = s.Dist(p); if (color) dist[i] = d; int c = s.stuff;
            if (d < low[c]) { low[c] = d; best[c] = near[i]; }
            double a = by[c], k = s.k; if (a > 1e8) by[c] = d; else { double t = Math.Max(k - Math.Abs(a - d), 0) / k; by[c] = Math.Min(a, d) - t * t * k * 0.25; }
        }
        for (int c = 1; c < 14; c++) {
            if (best[c] < 0) continue;
            if (Math.Abs(by[c]) < 0.05) by[c] -= Detail(c, p, solids[best[c]]);
            if (c == SKIN || c == SNOW || c == SHELL || c == FUR || c == LEAF || c == FEATHER || c == WOOD || c == LEATHER) {
                foreach (Shape s in dents) if ((p - s.o).Len() < s.reach + 0.06) { double t = -s.Dist(p), k = Math.Min(0.012, s.reach * 0.35), u = Math.Max(k - Math.Abs(by[c] - t), 0) / k; by[c] = Math.Max(by[c], t) + u * u * k * 0.25; }
            }
            if (c == SKIN || c == CLOTH || c == FELT) foreach (Groove g in grooves) {
                double t = Seg(p, g.a, g.b); if (t < g.r * 4) { double u = t / (g.r * 2.2); by[c] += g.r * 0.6 * Math.Exp(-u * u * 1.6); }
            }
            if (by[c] < h.d) { h.d = by[c]; h.stuff = c; }
        }
        if (!color || h.stuff == 0) return h;
        V sum = new V(0, 0, 0); double w = 0;
        for (int i = 0; i < near.Length; i++) { Shape s = solids[near[i]]; if (s.stuff != h.stuff) continue; double e = Math.Exp(-(dist[i] - low[h.stuff]) / 0.006); sum += s.color * e; w += e; }
        V col = sum * (1 / Math.Max(w, 1e-9));
        foreach (Shape s in tints) { if (s.kind == "tint" && s.stuff == 0 && false) continue; if ((p - s.o).Len() > s.reach + 0.05) continue; double d = s.Dist(p); double soft = s.flat ? 0.003 : Math.Min(0.35 * Math.Min(s.s.x, s.s.y), 0.02); double a = 1 - Step(-soft, soft * 0.6, d); if (h.stuff == HAIR || h.stuff == FELT && !s.flat && s.s.x < 0.1) a = 0; col = col * (1 - a) + s.color * a; }
        h.color = Shade(col, h.stuff, p, solids[best[h.stuff]]); return h;
    }
    static double Seg(V p, V a, V b) { V ab = b - a, ap = p - a; double t = Clamp(ap.Dot(ab) / Math.Max(1e-9, ab.Dot(ab))); return (ap - ab * t).Len(); }
    static V Mix(V a, V b, double t) { return a * (1 - t) + b * t; }
    static V Shade(V c, int stuff, V p, Shape s) {
        double big = Noise(p.x * 5, p.y * 5, p.z * 5), mid = Noise(p.x * 17, p.y * 17, p.z * 17), small = Noise(p.x * 60, p.y * 60, p.z * 60); double k = 1;
        switch (stuff) {
            case SKIN: c = Mix(c, new V(c.x * 1.06, c.y * 0.8, c.z * 0.76), Step(0.45, 0.8, mid) * 0.12); c = Mix(c, new V(c.x * 0.9, c.y * 0.88, c.z * 0.8), Step(0.4, 0.8, big) * 0.25); k = 1; break;
            case HAIR: { V l = s.Local(p); k = 0.86 + 0.24 * Noise(Math.Atan2(l.x, l.z) * 3 + s.id * 7, l.y * 4, 1); break; }
            case FUR: k = 0.78 + 0.2 * Noise(p.x * 42, p.y * 15 + p.z * 5, p.z * 34) + 0.3 * (big - 0.5); break;
            case CLOTH: case FELT: k = 0.93 + 0.14 * big; break;
            case FEATHER: { double row = p.y * 13 + Math.Sin(p.x * 26 + Math.Floor(p.y * 13) * 1.6) * 0.35; k = 0.78 + 0.35 * (row - Math.Floor(row)); break; }
            case METAL: c = Mix(c, new V(0.24, 0.13, 0.07), Step(0.55, 0.8, mid * 0.4 + big * 0.6) * 0.35); k = 1; break;
            case WOOD: k = 0.82 + 0.28 * Noise(p.x * 22, p.y * 3, p.z * 22); c = Mix(c, new V(0.22, 0.14, 0.09), Step(0.55, 0.75, mid * 0.4 + big * 0.6) * 0.35); break;
            case LEAF: k = 0.84 + 0.26 * mid; c = Mix(c, new V(0.3, 0.24, 0.1), Step(0.6, 0.85, big) * 0.5); break;
            case SHELL: k = 0.9 + 0.2 * mid; c = Mix(c, c * 0.6, Step(0.68, 0.76, small * 0.5 + mid * 0.5) * 0.7); break;
            case SNOW: k = 0.9 + 0.12 * mid; c = Mix(c, new V(0.42, 0.42, 0.42), Step(0.62, 0.9, big) * 0.25); break;
            case EARTH: k = 0.8 + 0.34 * mid; break;
            case LEATHER: k = 0.86 + 0.25 * mid; break;
        }
        return c * k;
    }

    void Region(Mesh m, V lo, V hi, double h, bool coarse) {
        int nx = (int)Math.Ceiling((hi.x - lo.x) / h) + 2, ny = (int)Math.Ceiling((hi.y - lo.y) / h) + 2, nz = (int)Math.Ceiling((hi.z - lo.z) / h) + 2;
        float[] f = new float[nx * ny * nz];
        // Un premier passage grossier évite de calculer le vide.
        const int B = 6;
        Parallel.For(0, (nz + B - 1) / B, bz => { for (int by = 0; by * B < ny; by++) for (int bx = 0; bx * B < nx; bx++) {
            V mid = lo + new V((bx + 0.5) * B * h, (by + 0.5) * B * h, (bz + 0.5) * B * h); double d = Field(mid, false).d; double r = B * h * 0.87 + 0.075; bool skip = Math.Abs(d) > r;
            for (int z = bz * B; z < Math.Min(nz, bz * B + B); z++) for (int y = by * B; y < Math.Min(ny, by * B + B); y++) for (int x = bx * B; x < Math.Min(nx, bx * B + B); x++)
                f[x + nx * (y + ny * z)] = (float)(skip ? d : Field(lo + new V(x * h, y * h, z * h), false).d);
        } });
        int[] vid = new int[nx * ny * nz]; int first = m.p.Count;
        for (int z = 0; z < nz - 1; z++) for (int y = 0; y < ny - 1; y++) for (int x = 0; x < nx - 1; x++) {
            int i0 = x + nx * (y + ny * z); vid[i0] = -1; V sum = new V(0, 0, 0); int cnt = 0;
            for (int e = 0; e < 12; e++) {
                int ax = e >> 2, u = e & 1, v = (e >> 1) & 1; int ox = ax == 0 ? 0 : u, oy = ax == 1 ? 0 : (ax == 0 ? u : v), oz = ax == 2 ? 0 : v; if (ax == 1) { ox = u; oz = v; }
                int a = i0 + ox + nx * (oy + ny * oz), b = a + (ax == 0 ? 1 : ax == 1 ? nx : nx * ny); double fa = f[a], fb = f[b]; if ((fa < 0) == (fb < 0)) continue;
                double t = fa / (fa - fb); sum += new V(x + ox + (ax == 0 ? t : 0), y + oy + (ax == 1 ? t : 0), z + oz + (ax == 2 ? t : 0)); cnt++;
            }
            if (cnt > 0) { vid[i0] = m.p.Count; m.p.Add(lo + sum * (h / cnt)); }
        }
        int count = m.p.Count - first; V[] pos = new V[count], nor = new V[count], col = new V[count]; int[] st = new int[count];
        Parallel.For(0, count, i => {
            V p = m.p[first + i], start = p, n = Grad(p, h * 0.4);
            for (int k = 0; k < 3; k++) { double d = Field(p, false).d; p = p - n * (d * 0.8); n = Grad(p, h * 0.4); }
            if ((p - start).Len() > h * 1.2) { p = start; n = Grad(p, h * 0.4); }
            Hit hit = Field(p, true); double ao = 0, w = 0;
            for (int k = 1; k <= 5; k++) { double r = 0.008 * k * k, e = 1.0 / k; ao += e * Clamp(Field(p + n * r, false).d / r); w += e; }
            ao = ao / w; ao = 0.42 + 0.58 * Math.Pow(ao, 1.25); double rise = Field(p - n * 0.012, false).d; // les arêtes s'usent, les creux noircissent
            col[i] = hit.color * (ao * (0.93 + 0.1 * Clamp((rise + 0.012) / 0.012))); pos[i] = p; nor[i] = n; st[i] = hit.stuff;
        });
        for (int i = 0; i < count; i++) { m.p[first + i] = pos[i]; m.n.Add(nor[i]); m.c.Add(col[i]); m.stuff.Add(st[i]); m.w.Add(Mouth(pos[i], st[i])); }
        for (int z = 1; z < nz - 1; z++) for (int y = 1; y < ny - 1; y++) for (int x = 1; x < nx - 1; x++) {
            int i0 = x + nx * (y + ny * z); bool ins = f[i0] < 0;
            for (int ax = 0; ax < 3; ax++) {
                int d = ax == 0 ? 1 : ax == 1 ? nx : nx * ny; if ((f[i0 + d] < 0) == ins) continue;
                int u = ax == 0 ? nx : ax == 1 ? nx * ny : 1, v = ax == 0 ? nx * ny : ax == 1 ? 1 : nx;
                int a = vid[i0 - u - v], b = vid[i0 - v], c = vid[i0], e = vid[i0 - u]; if (a < 0 || b < 0 || c < 0 || e < 0) continue;
                V mid = (m.p[a] + m.p[c]) * 0.5; if (mid.y < -0.2 || (m.n[a].z < -0.45 && m.n[c].z < -0.45)) continue; // on ne voit jamais son dos
                bool inside = false;
                if (coarse) foreach (double[] r in fine) if (Math.Abs(mid.x - r[0]) < r[3] - h && Math.Abs(mid.y - r[1]) < r[4] - h && Math.Abs(mid.z - r[2]) < r[5] - h) inside = true;
                if (inside) continue;
                // Godot : les faces visibles tournent dans le sens des aiguilles d'une montre.
                if (ins) m.f.AddRange(new[] { a, c, b, a, e, c }); else m.f.AddRange(new[] { a, b, c, a, c, e });
            }
        }
    }
    V Grad(V p, double e) { return new V(Field(p + new V(e, 0, 0), false).d - Field(p - new V(e, 0, 0), false).d, Field(p + new V(0, e, 0), false).d - Field(p - new V(0, e, 0), false).d, Field(p + new V(0, 0, e), false).d - Field(p - new V(0, 0, e), false).d).Unit(); }

    // De combien un point suit le menton quand la bouche s'ouvre.
    double Mouth(V p, int stuff) {
        if (mouthY < -50 || (stuff != SKIN && stuff != HAIR)) return 0; double x = Math.Abs(p.x), wide = 0.002 + 0.09 * Step(0.07, 0.15, x);
        double below = Step(mouthY + wide, mouthY - wide, p.y), front = Step(-0.03, 0.13, p.z - mouthZ), neck = stuff == SKIN ? Step(mouthY - 0.22, mouthY - 0.14, p.y) : Step(mouthY - 0.75, mouthY - 0.5, p.y);
        return below * front * neck * (1 - Step(0.16, 0.25, x));
    }

    static void Run(string folder, string name) {
        var watch = System.Diagnostics.Stopwatch.StartNew(); var s = new Sculptor(); s.Load(Path.Combine(folder, name + ".txt")); Mesh m = new Mesh();
        V lo = new V(9, 9, 9), hi = new V(-9, -9, -9);
        foreach (Shape a in s.solids) { double r = a.reach + 0.04; if (a.kind == "lathe") { r = 0; for (int i = 1; i < a.q.Length; i += 2) r = Math.Max(r, a.q[i] * a.s.x); r += 0.05; double y0 = a.o.y + a.q[2] * a.s.y, y1 = a.o.y + a.q[a.q.Length - 1] * a.s.y; lo = new V(Math.Min(lo.x, a.o.x - r), Math.Min(lo.y, y0 - 0.05), Math.Min(lo.z, a.o.z - r)); hi = new V(Math.Max(hi.x, a.o.x + r), Math.Max(hi.y, y1 + 0.05), Math.Max(hi.z, a.o.z + r)); continue; }
            lo = new V(Math.Min(lo.x, a.o.x - r), Math.Min(lo.y, a.o.y - r), Math.Min(lo.z, a.o.z - r)); hi = new V(Math.Max(hi.x, a.o.x + r), Math.Max(hi.y, a.o.y + r), Math.Max(hi.z, a.o.z + r)); }
        lo.y = Math.Max(lo.y, -0.25);
        s.Region(m, lo, hi, s.voxel, true);
        foreach (double[] r in s.fine) s.Region(m, new V(r[0] - r[3], r[1] - r[4], r[2] - r[5]), new V(r[0] + r[3], r[1] + r[4], r[2] + r[5]), r[6], false);
        s.Save(Path.Combine(folder, name + ".mesh"), m);
        if (!name.EndsWith("_jaw")) Picture(Path.Combine(folder, name + ".png"), m, s);
        Console.WriteLine("{0} : {1} points, {2} triangles, {3:0.0} s", name, m.p.Count, m.f.Count / 3, watch.Elapsed.TotalSeconds);
    }

    static float Q(double x) { return (float)(Math.Round(x * 4096) / 4096); } // des nombres courts : fichiers plus légers
    void Save(string path, Mesh m) {
        using (var w = new BinaryWriter(File.Create(path))) {
            var parts = new SortedDictionary<int, List<int>>();
            for (int i = 0; i < m.f.Count; i += 3) { int c = m.stuff[m.f[i]]; if (m.stuff[m.f[i + 1]] == m.stuff[m.f[i + 2]]) c = m.stuff[m.f[i + 1]]; if (c == 0) continue; List<int> l; if (!parts.TryGetValue(c, out l)) parts[c] = l = new List<int>(); l.Add(m.f[i]); l.Add(m.f[i + 1]); l.Add(m.f[i + 2]); }
            w.Write(parts.Count);             foreach (var e in parts) {
                var map = new Dictionary<int, int>(); var order = new List<int>(); var idx = new List<int>();
                foreach (int v in e.Value) { int k; if (!map.TryGetValue(v, out k)) { map[v] = k = order.Count; order.Add(v); } idx.Add(k); }
                bool talks = false; foreach (int v in order) if (m.w[v] > 0.01) talks = true;
                w.Write(e.Key); w.Write(order.Count); w.Write(idx.Count); w.Write(talks ? 1 : 0);
                foreach (int v in order) { w.Write(Q(m.p[v].x)); w.Write(Q(m.p[v].y)); w.Write(Q(m.p[v].z)); }
                foreach (int v in order) { w.Write((float)m.n[v].x); w.Write((float)m.n[v].y); w.Write((float)m.n[v].z); }
                foreach (int v in order) { w.Write((float)Clamp(m.c[v].x)); w.Write((float)Clamp(m.c[v].y)); w.Write((float)Clamp(m.c[v].z)); w.Write(1f); }
                if (talks) foreach (int v in order) { double a = m.w[v]; w.Write(Q(m.p[v].x)); w.Write(Q(m.p[v].y - 0.05 * a)); w.Write(Q(m.p[v].z - 0.012 * a)); }
                foreach (int v in idx) w.Write(v);
            }
        }
    }

    // --- Un aperçu dessiné sans carte graphique ---
    static void Picture(string path, Mesh m, Sculptor s) {
        const int W = 760, H = 760; double[] zb = new double[W * H]; V[] n = new V[W * H], c = new V[W * H]; double[] g = new double[W * H]; for (int i = 0; i < zb.Length; i++) zb[i] = 1e9;
        V eye = new V(0, 1.75, 3.6), look = (new V(0, 0.98, 0) - eye).Unit(), right = look.Cross(new V(0, 1, 0)).Unit(), up = right.Cross(look); double foc = W * 1.32;
        Func<V, V> cam = p => { V d = p - eye; double z = d.Dot(look); return new V(W / 2 + d.Dot(right) / z * foc, H / 2 - d.Dot(up) / z * foc, z); };
        Action<V[], V[], V[], double> tri = (p, nn, cc, gl) => {
            V a = cam(p[0]), b = cam(p[1]), d = cam(p[2]); double area = (b.x - a.x) * (d.y - a.y) - (b.y - a.y) * (d.x - a.x); if (Math.Abs(area) < 1e-9) return;
            int x0 = Math.Max(0, (int)Math.Min(a.x, Math.Min(b.x, d.x))), x1 = Math.Min(W - 1, (int)Math.Max(a.x, Math.Max(b.x, d.x)) + 1), y0 = Math.Max(0, (int)Math.Min(a.y, Math.Min(b.y, d.y))), y1 = Math.Min(H - 1, (int)Math.Max(a.y, Math.Max(b.y, d.y)) + 1);
            for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
                double u = ((b.x - x) * (d.y - y) - (b.y - y) * (d.x - x)) / area, v = ((d.x - x) * (a.y - y) - (d.y - y) * (a.x - x)) / area, w = 1 - u - v; if (u < -1e-6 || v < -1e-6 || w < -1e-6) continue;
                double z = u * a.z + v * b.z + w * d.z; int i = x + W * y; if (z >= zb[i]) continue; zb[i] = z; n[i] = nn[0] * u + nn[1] * v + nn[2] * w; c[i] = cc[0] * u + cc[1] * v + cc[2] * w; g[i] = gl;
            } };
        for (int i = 0; i < m.f.Count; i += 3) { int a = m.f[i], b = m.f[i + 1], d = m.f[i + 2]; tri(new[] { m.p[a], m.p[b], m.p[d] }, new[] { m.n[a], m.n[b], m.n[d] }, new[] { m.c[a], m.c[b], m.c[d] }, 0); }
        foreach (Shape k in s.kept) { // les yeux et les objets, en boules et en boîtes
            if (k.kind == "box") { for (int ax = 0; ax < 3; ax++) for (int sg = -1; sg <= 1; sg += 2) { V[] e = { k.ax * (k.q[0] * k.s.x), k.ay * (k.q[1] * k.s.y), k.az * (k.q[2] * k.s.z) }; V o = k.o + e[ax] * sg, u = e[(ax + 1) % 3], v = e[(ax + 2) % 3], nn = e[ax].Unit() * sg; V[] q = { o - u - v, o + u - v, o + u + v, o - u + v }; V[] ns = { nn, nn, nn }, cs = { k.color, k.color, k.color }; tri(new[] { q[0], q[1], q[2] }, ns, cs, 0); tri(new[] { q[0], q[2], q[3] }, ns, cs, 0); } continue; }
            const int R = 12; for (int i = 0; i < R; i++) for (int j = 0; j < 2 * R; j++) { V[] q = new V[4], ns = new V[4]; for (int t = 0; t < 4; t++) { double th = Math.PI * (i + (t == 1 || t == 2 ? 1 : 0)) / R, ph = Math.PI * (j + (t >= 2 ? 1 : 0)) / R; V b = new V(Math.Sin(th) * Math.Cos(ph), Math.Cos(th), Math.Sin(th) * Math.Sin(ph)); V l; if (k.kind == "ball") l = new V(b.x * k.s.x, b.y * k.s.y, b.z * k.s.z); else if (k.kind == "cone") { double r = (b.y > 0 ? k.q[1] : k.q[0]) * k.s.x; l = new V(b.x * r, Math.Sign(Math.Round(b.y, 6)) * k.q[2] * k.s.y / 2, b.z * r); } else l = new V(0, 0, 0);
                    q[t] = k.o + k.ax * l.x + k.ay * l.y + k.az * l.z; ns[t] = (k.ax * b.x + k.ay * b.y + k.az * b.z); }
                V[] cs = { k.color, k.color, k.color }; double gl = k.kind == "ball" && k.s.x < 0.06 ? 1 : 0; tri(new[] { q[0], q[1], q[2] }, new[] { ns[0], ns[1], ns[2] }, cs, gl); tri(new[] { q[0], q[2], q[3] }, new[] { ns[0], ns[2], ns[3] }, cs, gl); }
        }
        var bmp = new Bitmap(W, H, PixelFormat.Format24bppRgb); var data = bmp.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, bmp.PixelFormat); byte[] px = new byte[data.Stride * H];
        V lamp = new V(0.1, 3.6, 1.6), cand = new V(0.55, 0.75, 1.9), rim = new V(-1.5, 2.6, -1.6);
        for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
            int i = x + W * y; V o = new V(0.02, 0.018, 0.022);
            if (zb[i] < 1e8) {
                V dir = (look + right * ((x - W / 2) / foc) + up * ((H / 2 - y) / foc)); V p = eye + dir * zb[i], nn = n[i].Unit(); V al = new V(Math.Pow(Clamp(c[i].x), 2.2), Math.Pow(Clamp(c[i].y), 2.2), Math.Pow(Clamp(c[i].z), 2.2)); V li = new V(0.10, 0.1, 0.12);
                V view = (eye - p).Unit(); double spec = 0; V[] ls = { lamp, cand, rim }; V[] lc = { new V(1, 0.84, 0.62) * 9, new V(1, 0.62, 0.34) * 1.6, new V(0.5, 0.62, 0.85) * 3.5 };
                for (int k = 0; k < 3; k++) { V l = ls[k] - p; double r2 = l.Dot(l); l = l.Unit(); double f = Math.Max(0, nn.Dot(l)) / (1 + r2); li += lc[k] * f; spec += Math.Pow(Math.Max(0, nn.Dot((l + view).Unit())), g[i] > 0 ? 90 : 18) * lc[k].x / (1 + r2) * (g[i] > 0 ? 1.0 : 0.05); }
                o = new V(al.x * li.x + spec, al.y * li.y + spec * 0.9, al.z * li.z + spec * 0.75);
            }
            Func<double, byte> t8 = v => { v *= 1.25; v = v / (1 + v * 0.55); return (byte)(255 * Clamp(Math.Pow(v, 1 / 2.2))); }; int q = y * data.Stride + x * 3; px[q] = t8(o.z); px[q + 1] = t8(o.y); px[q + 2] = t8(o.x);
        }
        System.Runtime.InteropServices.Marshal.Copy(px, 0, data.Scan0, px.Length); bmp.UnlockBits(data); bmp.Save(path, ImageFormat.Png);
    }

    static void Main(string[] a) { System.Threading.Thread.CurrentThread.CurrentCulture = I; if (a.Length > 1) for (int i = 1; i < a.Length; i++) Run(a[0], a[i]); else foreach (string f in Directory.GetFiles(a[0], "*.txt")) Run(a[0], Path.GetFileNameWithoutExtension(f)); }
}
