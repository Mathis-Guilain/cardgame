// Lisse les matières du jeu (art/textures) pour un rendu plus dessin animé : les photos
// deviennent des aplats aux bords nets, comme peints au pinceau, et leur relief s'adoucit.
// À lancer UNE fois après make_textures.gd (deux fois lisserait trop).
//   csc /o+ /out:Smoother.exe Smoother.cs     (csc est livré avec Windows, rien à installer)
//   Smoother.exe <dossier d'entrée> <dossier de sortie>
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;

class Smoother {
    static int W, H;
    static double[] Load(string p) {
        using (var m = new Bitmap(p)) {
            W = m.Width; H = m.Height; var d = m.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb); byte[] x = new byte[d.Stride * H]; Marshal.Copy(d.Scan0, x, 0, x.Length); m.UnlockBits(d);
            double[] o = new double[W * H * 3]; for (int j = 0; j < H; j++) for (int i = 0; i < W * 3; i++) o[j * W * 3 + i] = x[j * d.Stride + i] / 255.0; return o;
        }
    }
    static void Save(string p, double[] a) {
        using (var m = new Bitmap(W, H, PixelFormat.Format24bppRgb)) {
            var d = m.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, m.PixelFormat); byte[] x = new byte[d.Stride * H];
            for (int j = 0; j < H; j++) for (int i = 0; i < W * 3; i++) x[j * d.Stride + i] = (byte)Math.Max(0, Math.Min(255, a[j * W * 3 + i] * 255 + 0.5));
            Marshal.Copy(x, 0, d.Scan0, x.Length); m.UnlockBits(d); var e = ImageCodecInfo.GetImageEncoders().First(c => c.MimeType == "image/jpeg"); var ps = new EncoderParameters(1); ps.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 90L); m.Save(p, e, ps);
        }
    }
    // Les bords se rejoignent : la matière se répète sans couture.
    static int At(int x, int y) { return (((y % H) + H) % H * W + ((x % W) + W) % W) * 3; }
    // Kuwahara : chaque point prend la moyenne du voisin le plus uni (8 secteurs adoucis).
    static double[] Paint(double[] a, int r) {
        double[] o = new double[a.Length];
        Parallel.For(0, H, y => {
            for (int x = 0; x < W; x++) {
                double[] n = new double[8], v = new double[8]; double[,] c = new double[8, 3];
                for (int j = -r; j <= r; j++) for (int i = -r; i <= r; i++) {
                    int q = i * i + j * j; if (q > r * r) continue; int k = At(x + i, y + j); double L = 0.3 * a[k + 2] + 0.59 * a[k + 1] + 0.11 * a[k];
                    int s = q == 0 ? -1 : (int)Math.Floor((Math.Atan2(j, i) + Math.PI) / (Math.PI / 4)) & 7;
                    for (int t = 0; t < 8; t++) { double w = s < 0 ? 0.125 : t == s ? 1 : t == ((s + 1) & 7) || t == ((s + 7) & 7) ? 0.35 : 0; if (w == 0) continue; n[t] += w; v[t] += w * L * L; for (int e = 0; e < 3; e++) c[t, e] += w * a[k + e]; }
                }
                double sum = 0; int at = At(x, y);
                for (int t = 0; t < 8; t++) { double m = (0.3 * c[t, 2] + 0.59 * c[t, 1] + 0.11 * c[t, 0]) / n[t], sd = Math.Max(0, v[t] / n[t] - m * m), w = 1 / Math.Pow(1 + 2500 * sd, 4) + 1e-12; sum += w; for (int e = 0; e < 3; e++) o[at + e] += w * c[t, e] / n[t]; }
                for (int e = 0; e < 3; e++) o[at + e] /= sum;
            }
        });
        return o;
    }
    static double[] Blur(double[] a, int r) {
        double[] t = a; for (int pass = 0; pass < 4; pass++) { double[] s = t, o = new double[a.Length]; bool across = pass % 2 == 0; Parallel.For(0, H, y => { for (int x = 0; x < W; x++) for (int e = 0; e < 3; e++) { double m = 0; for (int k = -r; k <= r; k++) m += s[At(across ? x + k : x, across ? y : y + k) + e]; o[At(x, y) + e] = m / (2 * r + 1); } }); t = o; } return t;
    }
    static void Main(string[] v) {
        Directory.CreateDirectory(v[1]);
        foreach (string p in Directory.GetFiles(v[0], "*.jpg")) {
            string name = Path.GetFileNameWithoutExtension(p); double[] a = Load(p); int unit = W / 512;
            if (name.EndsWith("_n")) { a = Blur(a, 2 * unit); for (int i = 0; i < a.Length; i += 3) { a[i + 1] = 0.5 + (a[i + 1] - 0.5) * 0.7; a[i + 2] = 0.5 + (a[i + 2] - 0.5) * 0.7; } }
            else {
                a = Paint(a, 4 * unit); double[] mean = new double[3]; for (int i = 0; i < a.Length; i++) mean[i % 3] += a[i] * 3 / a.Length; for (int i = 0; i < a.Length; i++) a[i] = mean[i % 3] + (a[i] - mean[i % 3]) * 0.8;
            }
            Save(Path.Combine(v[1], name + ".jpg"), a);
        }
        Console.WriteLine("matières lissées");
    }
}
