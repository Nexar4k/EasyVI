// EasyVI Hub - custom controls, styled after a raised, rounded button style (raised-btn,
// raised-play, raised-stop, raised-select, nav-item, scrollbar). Compiled on your PC by the hub
// into hub\EasyVI.UI.dll. C# 5 / .NET Framework 4.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Windows.Forms;

namespace EasyVI.UI
{
    public static class Theme
    {
        // Scroll the nearest auto-scrolling page that holds this control.
        public static void ScrollPage(Control c, int delta)
        {
            for (Control q = c.Parent; q != null; q = q.Parent)
                foreach (Control k in q.Controls)
                    if (k is PageScroll) { ((PageScroll)k).ScrollBy(-delta); return; }
            Control p = c.Parent;
            while (p != null && !(p is ScrollableControl && ((ScrollableControl)p).AutoScroll)) p = p.Parent;
            if (p == null) return;
            ScrollableControl sc = (ScrollableControl)p;
            Point cur = sc.AutoScrollPosition;
            int y = -cur.Y - delta;
            if (y < 0) y = 0;
            sc.AutoScrollPosition = new Point(-cur.X, y);
        }

        // Palette
        public static Color Canvas = Color.FromArgb(24, 25, 30);     // --bg-canvas #18191e
        public static Color Sidebar = Color.FromArgb(32, 34, 41);    // --bg-sidebar #202229
        public static Color Card = Color.FromArgb(38, 40, 49);       // --bg-card #262831
        public static Color Elev = Color.FromArgb(48, 51, 63);       // --bg-elev #30333f
        public static Color Input = Color.FromArgb(27, 29, 36);      // --bg-input #1b1d24
        public static Color Text = Color.FromArgb(242, 245, 250);    // --text-main
        public static Color Muted = Color.FromArgb(180, 188, 203);   // --text-muted
        public static Color Accent1 = Color.FromArgb(232, 93, 153);  // accent 1 #e85d99
        public static Color Accent2 = Color.FromArgb(123, 92, 246);  // accent 2 #7b5cf6

        static HashSet<string> families;
        static bool Has(string name)
        {
            if (families == null)
            {
                families = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                using (InstalledFontCollection fc = new InstalledFontCollection())
                    foreach (FontFamily f in fc.Families) families.Add(f.Name);
            }
            return families.Contains(name);
        }
        // Display font: "Arial Rounded MT Bold", "Bahnschrift", "Segoe UI"
        public static Font Display(float size)
        {
            if (Has("Arial Rounded MT Bold")) return new Font("Arial Rounded MT Bold", size, FontStyle.Regular);
            if (Has("Bahnschrift SemiBold")) return new Font("Bahnschrift SemiBold", size, FontStyle.Regular);
            if (Has("Bahnschrift")) return new Font("Bahnschrift", size, FontStyle.Bold);
            return new Font("Segoe UI Semibold", size, FontStyle.Regular);
        }

        public static GraphicsPath Round(RectangleF r, float rad)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(rad * 2f, Math.Min(r.Width, r.Height));
            if (d < 2f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        public static void Prep(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
        }

        public static Color A(int alpha, int r, int g, int b) { return Color.FromArgb(alpha, r, g, b); }

        // Soft outer shadow ("0 3px 8px rgba(0,0,0,a)") or glow, drawn as stacked translucent rings.
        public static void Shadow(Graphics g, RectangleF r, float rad, float dy, float spread, Color c)
        {
            int steps = 4;
            for (int i = steps; i >= 1; i--)
            {
                float grow = spread * i / steps;
                RectangleF s = new RectangleF(r.X - grow, r.Y - grow + dy, r.Width + grow * 2, r.Height + grow * 2);
                using (GraphicsPath p = Round(s, rad + grow))
                using (SolidBrush b = new SolidBrush(Color.FromArgb(c.A / (steps + 1), c)))
                    g.FillPath(b, p);
            }
        }

        // "Raised" surface: gradient fill, border, inset top highlight, inset bottom shade.
        public static void Raised(Graphics g, RectangleF r, float rad, Brush fill, Color border, float borderW,
                                  int insetTopAlpha, int insetBottomAlpha, float insetBottomPx)
        {
            using (GraphicsPath p = Round(r, rad))
            {
                g.FillPath(fill, p);
                Region old = g.Clip;
                g.SetClip(p, CombineMode.Intersect);
                if (insetTopAlpha > 0)
                    using (Pen hi = new Pen(Color.FromArgb(insetTopAlpha, 255, 255, 255), 1f)) g.DrawLine(hi, r.X, r.Y + 1, r.Right, r.Y + 1);
                if (insetBottomAlpha > 0)
                    using (SolidBrush lo = new SolidBrush(Color.FromArgb(insetBottomAlpha, 0, 0, 0)))
                        g.FillRectangle(lo, r.X, r.Bottom - insetBottomPx, r.Width, insetBottomPx);
                g.Clip = old;
                using (Pen pen = new Pen(border, borderW)) g.DrawPath(pen, p);
            }
        }

        public static LinearGradientBrush Vertical(RectangleF r, Color top, Color bottom)
        {
            return new LinearGradientBrush(new RectangleF(r.X, r.Y - 1, r.Width, r.Height + 2), top, bottom, 90f);
        }
        // accent gradient: 135deg #e85d99 -> #7b5cf6
        public static LinearGradientBrush Brand(RectangleF r, bool hover)
        {
            Color a = hover ? Color.FromArgb(235, 112, 166) : Accent1, b = hover ? Color.FromArgb(139, 111, 247) : Accent2;
            return new LinearGradientBrush(new RectangleF(r.X - 1, r.Y - 1, r.Width + 2, r.Height + 2), a, b, 35f);
        }

        public static void TextShadowed(Graphics g, string t, Font f, Rectangle r, Color c, int shadowAlpha, TextFormatFlags flags)
        {
            if (shadowAlpha > 0)
                TextRenderer.DrawText(g, t, f, new Rectangle(r.X, r.Y + 1, r.Width, r.Height), Color.FromArgb(shadowAlpha, 0, 0, 0), flags);
            TextRenderer.DrawText(g, t, f, r, c, flags);
        }
    }

    // Base for all our controls: double-buffered, transparent outside the rounded shape, hover tracking.
    public class FancyBase : Control
    {
        protected bool Hover, Down;
        public FancyBase()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint |
                     ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            BackColor = Color.Transparent;
            ForeColor = Theme.Text;
            Font = Theme.Display(10f);
        }
        protected override void OnMouseEnter(EventArgs e) { Hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { Hover = false; Down = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { Down = true; Invalidate(); } base.OnMouseDown(e); }
        protected override void OnMouseUp(MouseEventArgs e) { Down = false; Invalidate(); base.OnMouseUp(e); }
        protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
        // Leave room around the face for the shadow and the 1px hover lift.
        protected RectangleF Face()
        {
            float y = 2f + (Down ? 1f : (Hover && Enabled ? -1f : 0f));
            return new RectangleF(2f, y, Width - 5f, Height - 7f);
        }
    }

    public enum ButtonKind { Normal, Accent, Play, Stop }

    // ---------------------------------------------------------------- buttons (raised-btn / raised-play-sm / raised-play / raised-stop)
    public class GlowButton : FancyBase
    {
        Timer sheenTimer; float sheen = -1f;
        public ButtonKind Kind { get; set; }
        public bool Accent { get { return Kind == ButtonKind.Accent; } set { Kind = value ? ButtonKind.Accent : ButtonKind.Normal; Invalidate(); } }
        public int Radius { get; set; }
        public GlowButton()
        {
            Cursor = Cursors.Hand; Radius = 6; Padding = new Padding(15, 0, 15, 0);
            sheenTimer = new Timer(); sheenTimer.Interval = 16; sheenTimer.Tick += SheenTick;
        }
        public override Size GetPreferredSize(Size proposed)
        {
            Size t = TextRenderer.MeasureText(Text, Font, Size.Empty, TextFormatFlags.NoPadding);
            return new Size(t.Width + Padding.Horizontal + 6, Math.Max(t.Height + 16, 41));    // 34px face like .raised-outline
        }
        protected override void OnTextChanged(EventArgs e) { base.OnTextChanged(e); if (AutoSize && Parent != null) Parent.PerformLayout(); Invalidate(); }
        protected override void OnMouseEnter(EventArgs e)
        {
            if (Kind == ButtonKind.Play && Enabled) { sheen = -0.5f; sheenTimer.Start(); }        // sheenSweep on hover
            base.OnMouseEnter(e);
        }
        void SheenTick(object s, EventArgs e) { sheen += 0.045f; if (sheen > 1.6f) { sheen = -1f; sheenTimer.Stop(); } Invalidate(); }
        protected override void Dispose(bool disposing) { if (disposing) sheenTimer.Dispose(); base.Dispose(disposing); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            RectangleF r = Face();
            float rad = Kind == ButtonKind.Play || Kind == ButtonKind.Stop ? 10f : Radius;
            TextFormatFlags tf = TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding;
            if (!Enabled)
            {
                using (LinearGradientBrush b = Theme.Vertical(r, Color.FromArgb(46, 49, 58), Color.FromArgb(36, 38, 46)))
                    Theme.Raised(g, r, rad, b, Theme.A(26, 255, 255, 255), 1f, 15, 50, 2f);
                TextRenderer.DrawText(g, Text, Font, Rectangle.Round(r), Color.FromArgb(110, Theme.Muted), tf);
                return;
            }
            if (Kind == ButtonKind.Play)
            {
                // .raised-play: 95deg #8b5cf6 -> #c855d6 -> #f05a8c, 1.5px white border, halo glow
                Theme.Shadow(g, r, rad, 0f, 10f, Theme.A(Hover ? 120 : 75, 220, 88, 190));
                if (!Down) Theme.Shadow(g, r, rad, 5f, 6f, Theme.A(110, 0, 0, 0));
                using (LinearGradientBrush b = new LinearGradientBrush(new RectangleF(r.X - 1, r.Y, r.Width + 2, r.Height), Color.Black, Color.Black, 5f))
                {
                    ColorBlend cb = new ColorBlend(3);
                    cb.Colors = Hover ? new Color[] { Color.FromArgb(152, 108, 248), Color.FromArgb(212, 102, 224), Color.FromArgb(246, 106, 153) }
                                      : new Color[] { Color.FromArgb(139, 92, 246), Color.FromArgb(200, 85, 214), Color.FromArgb(240, 90, 140) };
                    cb.Positions = new float[] { 0f, 0.48f, 1f };
                    b.InterpolationColors = cb;
                    Theme.Raised(g, r, rad, b, Theme.A(Hover ? 166 : 112, 255, 255, 255), 1.5f, Down ? 0 : 92, 61, 3f);
                }
                if (sheen > -1f)
                {
                    using (GraphicsPath clip = Theme.Round(r, rad))
                    {
                        Region old = g.Clip; g.SetClip(clip, CombineMode.Intersect);
                        float w = r.Width * 0.48f, x = r.X + r.Width * sheen;
                        using (GraphicsPath band = new GraphicsPath())
                        {
                            float skew = r.Height * 0.36f;
                            band.AddPolygon(new PointF[] { new PointF(x + skew, r.Y), new PointF(x + w + skew, r.Y), new PointF(x + w - skew, r.Bottom), new PointF(x - skew, r.Bottom) });
                            using (LinearGradientBrush sb = new LinearGradientBrush(new RectangleF(x - skew, r.Y, w + skew * 2, r.Height), Color.FromArgb(0, 255, 255, 255), Color.FromArgb(0, 255, 255, 255), 0f))
                            {
                                ColorBlend sbl = new ColorBlend(3);
                                sbl.Colors = new Color[] { Color.FromArgb(0, 255, 255, 255), Color.FromArgb(82, 255, 255, 255), Color.FromArgb(0, 255, 255, 255) };
                                sbl.Positions = new float[] { 0f, 0.5f, 1f };
                                sb.InterpolationColors = sbl;
                                g.FillPath(sb, band);
                            }
                        }
                        g.Clip = old;
                    }
                }
                Theme.TextShadowed(g, Text, Font, Rectangle.Round(r), Color.White, 100, tf);
                return;
            }
            if (!Down) Theme.Shadow(g, r, rad, 3f, 4f, Theme.A(92, 0, 0, 0));      // 0 3px 8px rgba(0,0,0,.36)
            if (Kind == ButtonKind.Accent)
            {
                // .raised-play-sm: accent gradient, pink glow
                if (!Down) Theme.Shadow(g, r, rad, 3f, 6f, Theme.A(56, 232, 93, 153));
                using (LinearGradientBrush b = Theme.Brand(r, Hover))
                    Theme.Raised(g, r, rad, b, Theme.A(Hover ? 107 : 71, 255, 255, 255), 1f, Down ? 0 : 71, 64, 2f);
                Theme.TextShadowed(g, Text, Font, Rectangle.Round(r), Color.White, 82, tf);
            }
            else if (Kind == ButtonKind.Stop)
            {
                // .raised-stop: 180deg #c64444 -> #922828
                using (LinearGradientBrush b = Theme.Vertical(r, Hover ? Color.FromArgb(212, 82, 82) : Color.FromArgb(198, 68, 68), Color.FromArgb(146, 40, 40)))
                    Theme.Raised(g, r, rad, b, Theme.A(92, 255, 165, 165), 1f, Down ? 0 : 38, 92, 2f);
                Theme.TextShadowed(g, Text, Font, Rectangle.Round(r), Color.White, 60, tf);
            }
            else
            {
                // .raised-btn: 180deg #3a3e4b -> #2b2e38, border rgba(255,255,255,.14), hover #464b59 -> #333744
                using (LinearGradientBrush b = Theme.Vertical(r, Hover ? Color.FromArgb(70, 75, 89) : Color.FromArgb(58, 62, 75),
                                                                 Hover ? Color.FromArgb(51, 55, 68) : Color.FromArgb(43, 46, 56)))
                    Theme.Raised(g, r, rad, b, Theme.A(Hover ? 61 : 36, 255, 255, 255), 1f, Down ? 0 : 38, 92, 2f);
                TextRenderer.DrawText(g, Text, Font, Rectangle.Round(r), Color.FromArgb(244, 246, 250), tf);
            }
        }
    }

    // ---------------------------------------------------------------- navigation tab (.nav-item)
    public class TabPill : FancyBase
    {
        bool active;
        public bool Active { get { return active; } set { active = value; Invalidate(); } }
        public TabPill() { Cursor = Cursors.Hand; Padding = new Padding(16, 0, 16, 0); Font = Theme.Display(10.5f); }
        public override Size GetPreferredSize(Size proposed)
        {
            Size t = TextRenderer.MeasureText(Text, Font, Size.Empty, TextFormatFlags.NoPadding);
            return new Size(t.Width + Padding.Horizontal, Math.Max(t.Height + 18, 40));
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            RectangleF r = new RectangleF(1, 1, Width - 3, Height - 3);
            if (active)
            {
                using (SolidBrush b = new SolidBrush(Theme.A(20, 255, 255, 255)))
                    Theme.Raised(g, r, 12f, b, Theme.A(26, 255, 255, 255), 1f, 18, 0, 0f);
                // Accent bar, laid along the bottom of a horizontal tab
                RectangleF bar = new RectangleF(r.X + 12, r.Bottom - 5, r.Width - 24, 3);
                using (GraphicsPath bp = Theme.Round(bar, 1.5f))
                using (LinearGradientBrush vb = Theme.Brand(bar, false)) g.FillPath(vb, bp);
            }
            else if (Hover)
            {
                using (GraphicsPath hp = Theme.Round(r, 12f))
                using (SolidBrush b = new SolidBrush(Theme.A(13, 255, 255, 255))) g.FillPath(b, hp);
            }
            Color c = active || Hover ? Color.White : Theme.A(194, 228, 228, 236);
            TextRenderer.DrawText(g, Text, Font, Rectangle.Round(new RectangleF(r.X, r.Y - 1, r.Width, r.Height)), c,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        }
    }

    // ---------------------------------------------------------------- dropdown (.raised-select)
    public class PillSelect : FancyBase
    {
        List<string> items = new List<string>();
        int index = -1;
        ToolStripDropDown drop;
        DateTime closedAt = DateTime.MinValue;
        public event EventHandler SelectedIndexChanged;
        public List<string> Items { get { return items; } }
        public PillSelect() { Cursor = Cursors.Hand; Size = new Size(240, 43); }
        public void SetItems(object[] list)
        {
            items.Clear();
            foreach (object o in list) items.Add(Convert.ToString(o));
            Invalidate();
        }
        public int SelectedIndex
        {
            get { return index; }
            set
            {
                int v = (value < 0 || value >= items.Count) ? -1 : value;
                if (v == index) return;
                index = v; Invalidate();
                if (SelectedIndexChanged != null) SelectedIndexChanged(this, EventArgs.Empty);
            }
        }
        public object SelectedItem
        {
            get { return index >= 0 ? items[index] : null; }
            set { SelectedIndex = value == null ? -1 : items.IndexOf(Convert.ToString(value)); }
        }
        internal int RowHeight { get { return (int)(Font.Height * 2.1f); } }
        protected override void OnMouseWheel(MouseEventArgs e)
        {
            // The wheel scrolls the page instead of changing the choice by accident.
            Theme.ScrollPage(this, e.Delta);
            base.OnMouseWheel(e);
        }
        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            if (drop != null && drop.Visible) { drop.Close(); return; }
            // A click on this box while the list is open closes the list first (it closes itself on any
            // click outside it); don't open it again straight away.
            if ((DateTime.Now - closedAt).TotalMilliseconds < 300) return;
            ShowDrop();
        }
        void ShowDrop()
        {
            if (items.Count == 0) return;
            ListPanel lp = new ListPanel(this);
            lp.Size = new Size(Width - 4, RowHeight * items.Count + 12);
            ToolStripControlHost host = new ToolStripControlHost(lp);
            host.Margin = Padding.Empty; host.Padding = Padding.Empty; host.AutoSize = false; host.Size = lp.Size;
            drop = new ToolStripDropDown();
            drop.Padding = Padding.Empty; drop.Margin = Padding.Empty; drop.BackColor = Theme.Card; drop.DropShadowEnabled = true;
            drop.Items.Add(host);
            drop.Closed += delegate { closedAt = DateTime.Now; Invalidate(); };
            drop.Show(this, new Point(2, Height - 3));
            using (GraphicsPath rp = Theme.Round(new RectangleF(0, 0, drop.Width, drop.Height), 8f))
                drop.Region = new Region(rp);
            Invalidate();
        }
        internal void Pick(int i)
        {
            if (drop != null) drop.Close();
            SelectedIndex = i;
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            RectangleF r = Face();
            bool open = drop != null && drop.Visible;
            if (!Down) Theme.Shadow(g, r, 6f, 2f, 3f, Theme.A(70, 0, 0, 0));
            // 180deg #343844 -> #272a33, border rgba(255,255,255,.15), inset top .14, inset bottom .34
            using (LinearGradientBrush b = Theme.Vertical(r, Hover ? Color.FromArgb(62, 66, 80) : Color.FromArgb(52, 56, 68),
                                                             Hover ? Color.FromArgb(46, 49, 60) : Color.FromArgb(39, 42, 51)))
                Theme.Raised(g, r, 6f, b, open ? Theme.A(117, 232, 93, 153) : Theme.A(Hover ? 61 : 38, 255, 255, 255), 1f, 36, 87, 2f);
            string t = index >= 0 ? items[index] : "";
            int pad = 12, chev = (int)(r.Height * 0.8f);
            TextRenderer.DrawText(g, t, Font, new Rectangle((int)r.X + pad, (int)r.Y, (int)r.Width - pad - chev, (int)r.Height), Theme.Text,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding);
            float cx = r.Right - chev / 2f - 2, cy = r.Y + r.Height / 2f, a = Math.Max(3.5f, r.Height * 0.11f);
            using (Pen p = new Pen(open ? Theme.Accent1 : Theme.Muted, 1.8f))
            {
                p.StartCap = LineCap.Round; p.EndCap = LineCap.Round; p.LineJoin = LineJoin.Round;
                if (open) g.DrawLines(p, new PointF[] { new PointF(cx - a, cy + a * 0.45f), new PointF(cx, cy - a * 0.55f), new PointF(cx + a, cy + a * 0.45f) });
                else g.DrawLines(p, new PointF[] { new PointF(cx - a, cy - a * 0.45f), new PointF(cx, cy + a * 0.55f), new PointF(cx + a, cy - a * 0.45f) });
            }
        }
    }

    internal class ListPanel : Control
    {
        PillSelect owner; int hot = -1;
        public ListPanel(PillSelect o)
        {
            owner = o;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            BackColor = Theme.Card; Font = o.Font; Cursor = Cursors.Hand;
        }
        int RowAt(int y)
        {
            int i = (y - 6) / owner.RowHeight;
            return (i >= 0 && i < owner.Items.Count) ? i : -1;
        }
        protected override void OnMouseMove(MouseEventArgs e) { int h = RowAt(e.Y); if (h != hot) { hot = h; Invalidate(); } base.OnMouseMove(e); }
        protected override void OnMouseLeave(EventArgs e) { hot = -1; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseUp(MouseEventArgs e) { int i = RowAt(e.Y); if (i >= 0) owner.Pick(i); base.OnMouseUp(e); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            g.Clear(Theme.Card);
            using (GraphicsPath bp = Theme.Round(new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f), 8f))
            using (Pen pen = new Pen(Theme.A(38, 255, 255, 255))) g.DrawPath(pen, bp);
            int rh = owner.RowHeight;
            for (int i = 0; i < owner.Items.Count; i++)
            {
                RectangleF r = new RectangleF(6, 6 + i * rh, Width - 12, rh - 2);
                bool sel = i == owner.SelectedIndex;
                if (sel)
                {
                    using (LinearGradientBrush b = Theme.Brand(r, false)) Theme.Raised(g, r, 5f, b, Theme.A(60, 255, 255, 255), 1f, 60, 50, 2f);
                }
                else if (i == hot)
                {
                    using (GraphicsPath hp = Theme.Round(r, 5f))
                    using (SolidBrush hb = new SolidBrush(Theme.A(18, 255, 255, 255))) g.FillPath(hb, hp);
                }
                TextRenderer.DrawText(g, owner.Items[i], Font, new Rectangle((int)r.X + 10, (int)r.Y, (int)r.Width - 20, (int)r.Height),
                    sel ? Color.White : Theme.Text, TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis | TextFormatFlags.NoPadding);
            }
        }
    }

    // ---------------------------------------------------------------- number stepper  [ - ]  value  [ + ]
    public class Stepper : FancyBase
    {
        decimal val, min = 0m, max = 100m, step = 1m;
        int dec, hot, repDir;
        Timer rep;
        public event EventHandler ValueChanged;
        public Stepper() { Size = new Size(180, 43); Cursor = Cursors.Hand; rep = new Timer(); rep.Tick += RepTick; }
        public decimal Minimum { get { return min; } set { min = value; if (val < min) Value = min; } }
        public decimal Maximum { get { return max; } set { max = value; if (val > max) Value = max; } }
        public decimal Increment { get { return step; } set { step = value; } }
        public int DecimalPlaces { get { return dec; } set { dec = value; Invalidate(); } }
        public decimal Value
        {
            get { return val; }
            set
            {
                decimal v = Math.Max(min, Math.Min(max, value));
                if (v == val) return;
                val = v; Invalidate();
                if (ValueChanged != null) ValueChanged(this, EventArgs.Empty);
            }
        }
        RectangleF Box() { return new RectangleF(2f, 2f, Width - 5f, Height - 7f); }        // no lift: only the +/- buttons move
        RectangleF Btn(int side)
        {
            RectangleF b = Box(); float s = b.Height - 8f;
            return side < 0 ? new RectangleF(b.X + 4, b.Y + 4, s, s) : new RectangleF(b.Right - 4 - s, b.Y + 4, s, s);
        }
        int Zone(Point p) { if (Btn(-1).Contains(p)) return -1; if (Btn(1).Contains(p)) return 1; return 0; }
        void Bump(int dir) { Value = val + step * dir; }
        void RepTick(object s, EventArgs e) { rep.Interval = 60; Bump(repDir); }
        protected override void OnMouseMove(MouseEventArgs e) { int z = Zone(e.Location); if (z != hot) { hot = z; Invalidate(); } base.OnMouseMove(e); }
        protected override void OnMouseLeave(EventArgs e) { hot = 0; rep.Stop(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            int z = Zone(e.Location);
            if (e.Button == MouseButtons.Left && z != 0) { repDir = z; Bump(z); rep.Interval = 400; rep.Start(); }
            base.OnMouseDown(e);
        }
        protected override void OnMouseUp(MouseEventArgs e) { rep.Stop(); base.OnMouseUp(e); }
        protected override void OnMouseWheel(MouseEventArgs e) { Theme.ScrollPage(this, e.Delta); base.OnMouseWheel(e); }   // use the buttons to change it
        protected override void Dispose(bool disposing) { if (disposing) rep.Dispose(); base.Dispose(disposing); }
        void Knob(Graphics g, int side)
        {
            RectangleF k = Btn(side); bool on = hot == side, pressed = on && Down;
            if (pressed) k.Offset(0, 1);
            using (LinearGradientBrush b = on ? Theme.Brand(k, false) : Theme.Vertical(k, Color.FromArgb(70, 75, 89), Color.FromArgb(51, 55, 68)))
                Theme.Raised(g, k, 4f, b, Theme.A(on ? 71 : 40, 255, 255, 255), 1f, pressed ? 0 : 38, 80, 1.5f);
            float cx = k.X + k.Width / 2f, cy = k.Y + k.Height / 2f, a = k.Height * 0.22f;
            using (Pen p = new Pen(Color.White, 1.8f))
            {
                p.StartCap = LineCap.Round; p.EndCap = LineCap.Round;
                g.DrawLine(p, cx - a, cy, cx + a, cy);
                if (side > 0) g.DrawLine(p, cx, cy - a, cx, cy + a);
            }
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            RectangleF r = Box();
            using (SolidBrush b = new SolidBrush(Theme.Input))         // input background
                Theme.Raised(g, r, 6f, b, Hover ? Theme.A(117, 232, 93, 153) : Theme.A(36, 255, 255, 255), 1f, 0, 0, 0f);
            Knob(g, -1); Knob(g, 1);
            TextRenderer.DrawText(g, val.ToString("F" + dec), Font, Rectangle.Round(r), Theme.Text,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        }
    }

    // ---------------------------------------------------------------- toggle switch (replaces tick boxes)
    public class ToggleSwitch : FancyBase
    {
        bool on; float knob; Timer anim;
        public event EventHandler CheckedChanged;
        public ToggleSwitch()
        {
            Cursor = Cursors.Hand; AutoSize = true; Font = new Font("Segoe UI", 10f);
            anim = new Timer(); anim.Interval = 15; anim.Tick += AnimTick;
        }
        public bool Checked
        {
            get { return on; }
            set
            {
                if (value == on) return;
                on = value;
                if (IsHandleCreated && Visible) anim.Start(); else { knob = on ? 1f : 0f; Invalidate(); }
                if (CheckedChanged != null) CheckedChanged(this, EventArgs.Empty);
            }
        }
        void AnimTick(object s, EventArgs e)
        {
            float target = on ? 1f : 0f;
            knob += (target - knob) * 0.35f;
            if (Math.Abs(target - knob) < 0.02f) { knob = target; anim.Stop(); }
            Invalidate();
        }
        protected override void Dispose(bool disposing) { if (disposing) anim.Dispose(); base.Dispose(disposing); }
        float TrackH { get { return Font.Height * 1.15f; } }
        public override Size GetPreferredSize(Size proposed)
        {
            Size t = TextRenderer.MeasureText(Text, Font, Size.Empty, TextFormatFlags.NoPadding);
            float h = TrackH;
            return new Size((int)(h * 1.85f) + 14 + t.Width + 6, (int)Math.Max(h + 8, t.Height + 8));
        }
        protected override void OnTextChanged(EventArgs e) { base.OnTextChanged(e); if (Parent != null) Parent.PerformLayout(); Invalidate(); }
        protected override void OnClick(EventArgs e) { Checked = !Checked; base.OnClick(e); }
        public static void DrawTrack(Graphics g, RectangleF t, float knob, bool hover)
        {
            using (GraphicsPath p = Theme.Round(t, t.Height / 2f))
            {
                using (SolidBrush off = new SolidBrush(Theme.Input)) g.FillPath(off, p);
                if (knob > 0.01f)
                    using (LinearGradientBrush vb = Theme.Brand(t, false))
                    using (SolidBrush fade = new SolidBrush(Color.FromArgb((int)(255 * (1 - knob)), Theme.Input)))
                    { g.FillPath(vb, p); g.FillPath(fade, p); }
                using (Pen pen = new Pen(knob > 0.5f ? Theme.A(71, 255, 255, 255) : (hover ? Theme.A(117, 232, 93, 153) : Theme.A(36, 255, 255, 255)), 1f))
                    g.DrawPath(pen, p);
            }
            float d = t.Height - 6, x = t.X + 3 + (t.Width - d - 6) * knob, y = t.Y + 3;
            using (SolidBrush sb = new SolidBrush(Theme.A(70, 0, 0, 0))) g.FillEllipse(sb, x, y + 1.5f, d, d);
            using (LinearGradientBrush kb = new LinearGradientBrush(new RectangleF(x, y - 1, d, d + 2), Color.White, Color.FromArgb(214, 218, 228), 90f))
                g.FillEllipse(kb, x, y, d, d);
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            float h = TrackH, w = h * 1.85f, y = (Height - h) / 2f;
            DrawTrack(g, new RectangleF(2, y, w, h), knob, Hover);
            TextRenderer.DrawText(g, Text, Font, new Rectangle((int)(w + 14), 0, Width - (int)(w + 14), Height), Enabled ? Theme.Text : Theme.Muted,
                TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
        }
    }

    // ---------------------------------------------------------------- text field (.rect-input)
    public class RoundTextBox : FancyBase
    {
        TextBox box; bool focus;
        public RoundTextBox()
        {
            box = new TextBox();
            box.BorderStyle = BorderStyle.None; box.BackColor = Theme.Input; box.ForeColor = Theme.Text;
            box.GotFocus += delegate { focus = true; Invalidate(); };
            box.LostFocus += delegate { focus = false; Invalidate(); };
            Controls.Add(box);
            Font = new Font("Segoe UI", 10f);
            Size = new Size(400, 38); Cursor = Cursors.IBeam;
        }
        public TextBox Box { get { return box; } }
        public override string Text
        {
            get { return box == null ? base.Text : box.Text; }
            set { if (box == null) base.Text = value; else box.Text = value; }
        }
        protected override void OnFontChanged(EventArgs e) { base.OnFontChanged(e); if (box != null) { box.Font = Font; Place(); } }
        protected override void OnResize(EventArgs e) { base.OnResize(e); Place(); }
        void Place()
        {
            if (box == null) return;
            int bh = box.PreferredHeight;
            box.Location = new Point(12, Math.Max(1, (Height - bh) / 2));
            box.Width = Math.Max(10, Width - 24);
        }
        protected override void OnClick(EventArgs e) { if (box != null) box.Focus(); base.OnClick(e); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; Theme.Prep(g);
            RectangleF r = new RectangleF(1, 1, Width - 3, Height - 3);
            using (SolidBrush b = new SolidBrush(Theme.Input))
                Theme.Raised(g, r, 6f, b, focus ? Theme.A(117, 232, 93, 153) : Theme.A(Hover ? 56 : 36, 255, 255, 255), 1f, 0, 0, 0f);
        }
    }

    // ---------------------------------------------------------------- card (raised panels)
    public class Card : Panel
    {
        public int Radius { get; set; }
        public Card()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint |
                     ControlStyles.ResizeRedraw | ControlStyles.SupportsTransparentBackColor, true);
            BackColor = Color.Transparent; Radius = 10; Padding = new Padding(20, 16, 20, 18);
        }
        protected override void OnPaintBackground(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.Clear(Parent != null && Parent.BackColor != Color.Transparent ? Parent.BackColor : Theme.Canvas);
            Theme.Prep(g);
            RectangleF r = new RectangleF(1, 1, Width - 3, Height - 5);
            Theme.Shadow(g, r, Radius, 2f, 3f, Theme.A(80, 0, 0, 0));
            using (LinearGradientBrush b = Theme.Vertical(r, Color.FromArgb(40, 42, 52), Theme.Card))
                Theme.Raised(g, r, Radius, b, Theme.A(22, 255, 255, 255), 1f, 14, 0, 0f);
        }
    }

    // ---------------------------------------------------------------- floating scroll bar (slim 6px bar)
    public class FloatScroll : Control
    {
        DataGridView grid; bool hover, drag; int dragOffset, alpha = 41; DateTime woke = DateTime.MinValue; Timer fade;
        public FloatScroll(DataGridView g)
        {
            grid = g;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            BackColor = g.DefaultCellStyle.BackColor; Width = 14;
            grid.ScrollBars = ScrollBars.None;
            grid.Controls.Add(this);
            grid.Resize += delegate { Place(); };
            grid.Scroll += delegate { Wake(); };
            grid.RowsAdded += delegate { Place(); };
            grid.RowsRemoved += delegate { Place(); };
            grid.ColumnHeadersHeightChanged += delegate { Place(); };
            grid.RowHeightChanged += delegate { Place(); };
            grid.MouseMove += delegate { Wake(); };
            grid.MouseWheel += GridWheel;
            fade = new Timer(); fade.Interval = 30; fade.Tick += FadeTick; fade.Start();
            Place();
        }
        int Total { get { return grid.Rows.GetRowCount(DataGridViewElementStates.Visible); } }
        int Shown { get { return grid.DisplayedRowCount(false); } }
        int MaxFirst { get { return Math.Max(0, Total - Shown); } }
        public void Place()
        {
            int top = grid.ColumnHeadersVisible ? grid.ColumnHeadersHeight : 0;
            Location = new Point(grid.ClientSize.Width - Width, top);
            Height = Math.Max(0, grid.ClientSize.Height - top);
            Visible = Total > 0 && Shown < Total;
            BringToFront(); Invalidate();
        }
        void Wake() { woke = DateTime.Now; }
        void FadeTick(object s, EventArgs e)
        {
            // rgba(255,255,255,.16) normally, .30 on hover; fades back when idle
            int target = (hover || drag) ? 77 : ((DateTime.Now - woke).TotalMilliseconds < 1200 ? 46 : 20);
            if (alpha != target)
            {
                alpha += Math.Sign(target - alpha) * Math.Min(Math.Abs(target - alpha), 6);
                Invalidate();
            }
        }
        void GridWheel(object s, MouseEventArgs e)
        {
            if (!Visible) return;
            ScrollTo(First() + (e.Delta > 0 ? -1 : 1));
            HandledMouseEventArgs h = e as HandledMouseEventArgs;
            if (h != null) h.Handled = true;
        }
        int First() { return Math.Max(0, grid.FirstDisplayedScrollingRowIndex); }
        void ScrollTo(int i)
        {
            i = Math.Max(0, Math.Min(MaxFirst, i));
            try { if (Total > 0) grid.FirstDisplayedScrollingRowIndex = i; } catch { }
            Wake(); Invalidate();
        }
        RectangleF Thumb()
        {
            float trackTop = 6, trackH = Height - 12;
            float th = Math.Max(36f, trackH * Shown / Math.Max(1, Total));
            float y = trackTop + (MaxFirst == 0 ? 0 : (trackH - th) * First() / MaxFirst);
            float w = (hover || drag) ? 8f : 6f;
            return new RectangleF((Width - w) / 2f, y, w, th);
        }
        protected override void OnMouseEnter(EventArgs e) { hover = true; Wake(); Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { hover = false; Wake(); Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            RectangleF t = Thumb();
            if (e.Y >= t.Y && e.Y <= t.Bottom) { drag = true; dragOffset = (int)(e.Y - t.Y); Capture = true; }
            else ScrollTo(First() + (e.Y < t.Y ? -Math.Max(1, Shown - 1) : Math.Max(1, Shown - 1)));
            base.OnMouseDown(e);
        }
        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (drag)
            {
                RectangleF t = Thumb(); float trackH = Height - 12 - t.Height;
                if (trackH > 0) ScrollTo((int)Math.Round((e.Y - dragOffset - 6) / trackH * MaxFirst));
            }
            base.OnMouseMove(e);
        }
        protected override void OnMouseUp(MouseEventArgs e) { drag = false; Capture = false; base.OnMouseUp(e); }
        protected override void Dispose(bool disposing) { if (disposing) fade.Dispose(); base.Dispose(disposing); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; g.Clear(BackColor); Theme.Prep(g);
            RectangleF t = Thumb();
            using (GraphicsPath p = Theme.Round(t, t.Width / 2f))
            using (SolidBrush b = new SolidBrush(Color.FromArgb(alpha, 255, 255, 255))) g.FillPath(b, p);
        }
    }


    // ---------------------------------------------------------------- floating scroll bar for a whole page
    // Moves the page's controls into an inner panel and scrolls that, with the same slim fading bar as the tables.
    public class PageScroll : Control
    {
        Panel page, content; int offset, maxOff, dragOffset, alpha = 41; bool hover, drag, busy;
        DateTime woke = DateTime.MinValue; Timer fade;
        public PageScroll(Panel p)
        {
            page = p;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
            BackColor = p.BackColor; Width = 14; Cursor = Cursors.Default;
            content = new Panel(); content.BackColor = p.BackColor; content.Margin = Padding.Empty; content.Padding = Padding.Empty;
            page.AutoScroll = false;
            Control[] kids = new Control[page.Controls.Count];
            page.Controls.CopyTo(kids, 0);
            page.SuspendLayout();
            page.Controls.Clear();
            content.Controls.AddRange(kids);           // same order, so docking stays the same
            page.Controls.Add(content);
            page.Controls.Add(this);
            page.ResumeLayout(false);
            page.Resize += delegate { Relayout(); };
            page.VisibleChanged += delegate { Relayout(); };
            content.Layout += delegate { if (!busy) BeginInvokeRelayout(); };
            foreach (Control k in kids) HookWheel(k);
            HookWheel(content); page.MouseWheel += Wheel;
            fade = new Timer(); fade.Interval = 30; fade.Tick += FadeTick; fade.Start();
            Relayout();
        }
        void BeginInvokeRelayout() { if (IsHandleCreated) BeginInvoke((MethodInvoker)Relayout); else Relayout(); }
        void HookWheel(Control c)
        {
            if (!(c is PillSelect) && !(c is Stepper)) c.MouseWheel += Wheel;   // those two scroll the page themselves
            c.MouseMove += delegate { Wake(); };
            foreach (Control k in c.Controls) HookWheel(k);
            c.ControlAdded += delegate(object s, ControlEventArgs e) { HookWheel(e.Control); };
        }
        void Wheel(object s, MouseEventArgs e)
        {
            ScrollBy(-e.Delta);
            HandledMouseEventArgs h = e as HandledMouseEventArgs;
            if (h != null) h.Handled = true;
        }
        public void ScrollBy(int dy) { ScrollTo(offset + dy); }
        void ScrollTo(int y)
        {
            y = Math.Max(0, Math.Min(maxOff, y));
            if (y == offset) return;
            offset = y; content.Top = page.Padding.Top - offset;
            // Moving the panel only shifts old pixels; repaint everything on it so see-through
            // labels and cards are drawn fresh instead of leaving smeared blocks behind.
            content.Invalidate(true); page.Invalidate(); content.Update();
            Wake(); Invalidate();
        }
        public void Relayout()
        {
            if (busy) return;
            busy = true;
            try
            {
                int w = Math.Max(50, page.ClientSize.Width - page.Padding.Horizontal);
                if (content.Width != w) content.Width = w;
                content.Left = page.Padding.Left;
                int h = 0;
                foreach (Control c in content.Controls) if (c.Visible) h = Math.Max(h, c.Bottom + c.Margin.Bottom);
                if (content.Height != h) content.Height = h;
                int view = page.ClientSize.Height - page.Padding.Vertical;
                maxOff = Math.Max(0, h - view);
                offset = Math.Max(0, Math.Min(maxOff, offset));
                int newTop = page.Padding.Top - offset;
                if (content.Top != newTop) { content.Top = newTop; content.Invalidate(true); }
                Location = new Point(page.ClientSize.Width - Width - 2, 2);
                Height = Math.Max(0, page.ClientSize.Height - 4);
                Visible = maxOff > 0;
                BringToFront(); Invalidate();
            }
            finally { busy = false; }
        }
        void Wake() { woke = DateTime.Now; }
        void FadeTick(object s, EventArgs e)
        {
            int target = (hover || drag) ? 77 : ((DateTime.Now - woke).TotalMilliseconds < 1200 ? 46 : 20);
            if (alpha != target)
            {
                alpha += Math.Sign(target - alpha) * Math.Min(Math.Abs(target - alpha), 6);
                Invalidate();
            }
        }
        RectangleF Thumb()
        {
            float trackTop = 6, trackH = Height - 12;
            float total = maxOff + Math.Max(1, trackH);
            float th = Math.Max(36f, trackH * trackH / Math.Max(1f, total));
            float y = trackTop + (maxOff == 0 ? 0 : (trackH - th) * offset / maxOff);
            float w = (hover || drag) ? 8f : 6f;
            return new RectangleF((Width - w) / 2f, y, w, th);
        }
        protected override void OnMouseEnter(EventArgs e) { hover = true; Wake(); Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { hover = false; Wake(); Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            RectangleF t = Thumb();
            int pageStep = Math.Max(40, page.ClientSize.Height - 80);
            if (e.Y >= t.Y && e.Y <= t.Bottom) { drag = true; dragOffset = (int)(e.Y - t.Y); Capture = true; }
            else ScrollTo(offset + (e.Y < t.Y ? -pageStep : pageStep));
            base.OnMouseDown(e);
        }
        protected override void OnMouseMove(MouseEventArgs e)
        {
            if (drag)
            {
                RectangleF t = Thumb(); float trackH = Height - 12 - t.Height;
                if (trackH > 0) ScrollTo((int)Math.Round((e.Y - dragOffset - 6) / trackH * maxOff));
            }
            base.OnMouseMove(e);
        }
        protected override void OnMouseUp(MouseEventArgs e) { drag = false; Capture = false; base.OnMouseUp(e); }
        protected override void OnMouseWheel(MouseEventArgs e) { ScrollBy(-e.Delta); base.OnMouseWheel(e); }
        protected override void Dispose(bool disposing) { if (disposing) fade.Dispose(); base.Dispose(disposing); }
        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics; g.Clear(BackColor); Theme.Prep(g);
            RectangleF t = Thumb();
            using (GraphicsPath p = Theme.Round(t, t.Width / 2f))
            using (SolidBrush b = new SolidBrush(Color.FromArgb(alpha, 255, 255, 255))) g.FillPath(b, p);
        }
    }

    // ---------------------------------------------------------------- table helpers
    public static class GridLook
    {
        // Draw a bool column as toggle switches (the cell still flips on click like a normal check box column).
        public static void ToggleColumn(DataGridView g, int col)
        {
            g.CellPainting += delegate(object s, DataGridViewCellPaintingEventArgs e)
            {
                if (e.ColumnIndex != col || e.RowIndex < 0) return;
                e.PaintBackground(e.CellBounds, true);
                bool on = e.Value is bool && (bool)e.Value;
                GraphicsState st = e.Graphics.Save();
                Theme.Prep(e.Graphics);
                float h = Math.Min(e.CellBounds.Height - 16f, 20f), w = h * 1.85f;
                RectangleF t = new RectangleF(e.CellBounds.X + (e.CellBounds.Width - w) / 2f, e.CellBounds.Y + (e.CellBounds.Height - h) / 2f, w, h);
                ToggleSwitch.DrawTrack(e.Graphics, t, on ? 1f : 0f, false);
                e.Graphics.Restore(st);
                e.Handled = true;
            };
        }

        // Turn on double buffering for any control (stops flicker when resizing).
        public static void Buffer(Control c)
        {
            System.Reflection.PropertyInfo pi = typeof(Control).GetProperty("DoubleBuffered",
                System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Instance);
            if (pi != null) pi.SetValue(c, true, null);
            foreach (Control ch in c.Controls) Buffer(ch);
        }
    }
}
