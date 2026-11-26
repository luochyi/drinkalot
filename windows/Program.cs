using System.Drawing.Drawing2D;
using System.Reflection;
using System.Text.Json;
using System.Windows.Forms;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        using var mutex = new Mutex(true, "Local\\HeLeMaWaterTracker", out bool created);
        if (!created) { MessageBox.Show("喝了吗已经在系统托盘中运行。", "喝了吗"); return; }
        ApplicationConfiguration.Initialize();
        Application.Run(new TrayApplication());
    }
}

internal sealed class TrayApplication : ApplicationContext
{
    private readonly NotifyIcon tray;
    private readonly WaterWindow window;
    public TrayApplication()
    {
        var stream = Resource("icon.ico");
        var icon = new Icon(stream);
        window = new WaterWindow();
        tray = new NotifyIcon { Icon = icon, Text = "喝了吗", Visible = true };
        var menu = new ContextMenuStrip();
        menu.Items.Add("打开喝了吗", null, (_, _) => ShowWindow());
        menu.Items.Add("退出", null, (_, _) => ExitThread());
        tray.ContextMenuStrip = menu;
        tray.MouseUp += (_, e) => { if (e.Button == MouseButtons.Left) { if (window.Visible) window.Hide(); else ShowWindow(); } };
        window.StateChanged += (_, _) => tray.Text = $"喝了吗  {window.State.Total}/{window.State.Goal} ml";
        window.RefreshState();
    }
    private void ShowWindow()
    {
        window.RefreshState();
        var cursor = Cursor.Position;
        var area = Screen.FromPoint(cursor).WorkingArea;
        int x = Math.Clamp(cursor.X - window.Width / 2, area.Left, Math.Max(area.Left, area.Right - window.Width));
        int y = cursor.Y > area.Top + area.Height / 2 ? area.Bottom - window.Height : area.Top;
        window.Location = new Point(x, Math.Clamp(y, area.Top, Math.Max(area.Top, area.Bottom - window.Height)));
        window.Show(); window.Activate();
    }
    protected override void ExitThreadCore() { tray.Visible = false; tray.Dispose(); window.Dispose(); base.ExitThreadCore(); }
    internal static Stream Resource(string name) => Assembly.GetExecutingAssembly().GetManifestResourceNames()
        .Where(n => n.EndsWith("." + name, StringComparison.OrdinalIgnoreCase))
        .Select(n => Assembly.GetExecutingAssembly().GetManifestResourceStream(n)!).First();
}

internal sealed class WaterWindow : Form
{
    private readonly Image home = Image.FromStream(TrayApplication.Resource("home.png"));
    private readonly Image settingsImage = Image.FromStream(TrayApplication.Resource("settings.png"));
    private readonly System.Windows.Forms.Timer timer = new() { Interval = 1000 };
    private readonly string file = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "HeLeMa", "state.json");
    private readonly Color ink = Color.FromArgb(23, 36, 75);
    private readonly Color cream = Color.FromArgb(251, 247, 243);
    private bool settings;
    private int amount = 100;
    private int draftGoal;
    public WaterState State { get; private set; }
    public event EventHandler? StateChanged;
    public WaterWindow()
    {
        State = LoadState();
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false; StartPosition = FormStartPosition.Manual;
        AutoScaleMode = AutoScaleMode.None;
        ClientSize = new Size(330, 379);
        DoubleBuffered = true;
        Deactivate += (_, _) => Hide();
        timer.Tick += (_, _) => RefreshState();
        timer.Start();
    }
    private WaterState LoadState()
    {
        try {
            var saved = JsonSerializer.Deserialize<WaterState>(File.ReadAllText(file));
            if (saved is not null && saved.Goal >= 100 && saved.Total >= 0) return saved;
        } catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or JsonException) { }
        return new WaterState();
    }
    private void Save()
    {
        try { Directory.CreateDirectory(Path.GetDirectoryName(file)!); File.WriteAllText(file, JsonSerializer.Serialize(State)); }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException) { MessageBox.Show("无法保存饮水记录：" + ex.Message, "喝了吗"); }
    }
    public void RefreshState()
    {
        if (State.Refresh(DateTime.Now)) Save();
        StateChanged?.Invoke(this, EventArgs.Empty); Invalidate();
    }
    private static void TextAt(Graphics g, string text, float x, float y, float w, float h, float size, Color color)
    {
        using var font = new Font("Microsoft YaHei UI", size, FontStyle.Bold, GraphicsUnit.Pixel);
        using var brush = new SolidBrush(color);
        using var format = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center, FormatFlags = StringFormatFlags.NoWrap };
        g.DrawString(text, font, brush, new RectangleF(x, y, w, h), format);
    }
    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        var g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        if (!settings)
        {
            g.ScaleTransform(ClientSize.Width / 661f, ClientSize.Height / 759f);
            g.DrawImage(home, 0, 0, 661, 759);
            using var background = new SolidBrush(cream);
            using var fill = new SolidBrush(Color.FromArgb(80, 173, 242));
            g.FillRectangle(background, 55, 314, 477, 36);
            float progress = Math.Clamp((float)State.Total / State.Goal, 0, 1);
            if (progress > 0) g.FillRectangle(fill, 55, 316, 477 * progress, 32);
            g.FillRectangle(background, 562, 310, 80, 50);
            TextAt(g, $"{(int)(100.0 * State.Total / State.Goal)}%", 562, 310, 80, 50, 31, ink);
            g.FillRectangle(background, 102, 375, 465, 68);
            TextAt(g, $"{State.Total} / {State.Goal} ml", 102, 375, 465, 68, 49, ink);
            using var white = new SolidBrush(Color.White);
            g.FillRectangle(white, 190, 478, 290, 60);
            TextAt(g, $"{amount} ml", 190, 478, 290, 60, 49, ink);
        }
        else
        {
            g.ScaleTransform(ClientSize.Width / 554f, ClientSize.Height / 677f);
            g.DrawImage(settingsImage, 0, 0, 554, 677);
            using var white = new SolidBrush(Color.White);
            g.FillRectangle(white, 142, 254, 270, 80);
            TextAt(g, $"{draftGoal} ml", 142, 254, 270, 80, 48, ink);
        }
    }
    private static bool Hit(PointF p, float x, float y, float width, float height) => new RectangleF(x, y, width, height).Contains(p);
    protected override void OnMouseUp(MouseEventArgs e)
    {
        base.OnMouseUp(e);
        if (e.Button != MouseButtons.Left) return;
        if (!settings)
        {
            var p = new PointF(e.X * 661f / ClientSize.Width, e.Y * 759f / ClientSize.Height);
            if (Hit(p, 68, 470, 110, 75)) amount = WaterState.Adjust(amount, -100);
            else if (Hit(p, 485, 470, 110, 75)) amount = WaterState.Adjust(amount, 100);
            else if (Hit(p, 86, 605, 490, 85)) { State.Drink(amount, DateTime.Now); Save(); StateChanged?.Invoke(this, EventArgs.Empty); }
            else if (Hit(p, 520, 695, 140, 64)) { draftGoal = State.Goal; settings = true; }
        }
        else
        {
            var p = new PointF(e.X * 554f / ClientSize.Width, e.Y * 677f / ClientSize.Height);
            if (Hit(p, 20, 20, 90, 75)) settings = false;
            else if (Hit(p, 50, 248, 88, 90)) draftGoal = WaterState.Adjust(draftGoal, -100);
            else if (Hit(p, 418, 248, 88, 90)) draftGoal = WaterState.Adjust(draftGoal, 100);
            else if (Hit(p, 137, 570, 280, 75)) { State.Goal = draftGoal; Save(); settings = false; StateChanged?.Invoke(this, EventArgs.Empty); }
        }
        Invalidate();
    }
    protected override void Dispose(bool disposing) { if (disposing) { timer.Dispose(); home.Dispose(); settingsImage.Dispose(); } base.Dispose(disposing); }
}
