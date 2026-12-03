// HEXENPRW Launcher: one window for the four ways of playing. "Play Singleplayer" starts the game at once; the other three first show their questions in the window
// (classes, names, number of players, the host's address) and hand the answers to the scripts the .bat launchers use (tools\play.ps1 and tools\local4.ps1, with -Gui:
// they ask nothing and show a problem in a message box). The window closes when the game's first window appears.
// Built by tools\make-launcher.ps1 with the C# compiler that comes with Windows (C# 5).
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;
using System.Windows.Forms;

[assembly: AssemblyTitle("HEXENPRW Launcher")]
[assembly: AssemblyProduct("Hexen Prwockle")]

internal static class Program
{
    [DllImport("user32.dll")]
    private static extern bool SetProcessDPIAware();

    [STAThread]
    private static void Main()
    {
        try { SetProcessDPIAware(); } catch (EntryPointNotFoundException) { }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new LauncherForm());
    }
}

// Black and three shades of red.
internal static class Theme
{
    public static readonly Color Black = Color.FromArgb(0, 0, 0);
    public static readonly Color Dark = Color.FromArgb(42, 3, 6);          // shade 1: what a button or a box is filled with
    public static readonly Color Mid = Color.FromArgb(124, 13, 19);        // shade 2: borders, lines, a button under the mouse
    public static readonly Color Bright = Color.FromArgb(240, 62, 54);     // shade 3: everything written

    public static void Style(Button b)
    {
        b.FlatStyle = FlatStyle.Flat;
        b.BackColor = Dark;
        b.ForeColor = Bright;
        b.FlatAppearance.BorderColor = Mid;
        b.FlatAppearance.BorderSize = 1;
        b.FlatAppearance.MouseOverBackColor = Mid;
        b.FlatAppearance.MouseDownBackColor = Mid;
        b.UseVisualStyleBackColor = false;
        b.Cursor = Cursors.Hand;
        b.GotFocus += delegate { b.FlatAppearance.BorderColor = Bright; };
        b.LostFocus += delegate { b.FlatAppearance.BorderColor = Mid; };
    }
}

internal sealed class RedColors : ProfessionalColorTable
{
    public override Color ToolStripDropDownBackground { get { return Theme.Black; } }
    public override Color MenuBorder { get { return Theme.Mid; } }
    public override Color MenuItemBorder { get { return Theme.Bright; } }
    public override Color MenuItemSelected { get { return Theme.Dark; } }
    public override Color MenuItemSelectedGradientBegin { get { return Theme.Dark; } }
    public override Color MenuItemSelectedGradientEnd { get { return Theme.Dark; } }
    public override Color ImageMarginGradientBegin { get { return Theme.Black; } }
    public override Color ImageMarginGradientMiddle { get { return Theme.Black; } }
    public override Color ImageMarginGradientEnd { get { return Theme.Black; } }
}

internal sealed class RedRenderer : ToolStripProfessionalRenderer
{
    public RedRenderer() : base(new RedColors()) { RoundedEdges = false; }
    protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
    {
        e.TextColor = Theme.Bright;
        base.OnRenderItemText(e);
    }
}

// A drop-down list drawn in the launcher's colours (Windows' own combo box cannot be): a button showing the choice, with the list under it. Up and Down change it too.
internal sealed class DropDown : Button
{
    private readonly List<string> items = new List<string>();
    private readonly ContextMenuStrip menu = new ContextMenuStrip();
    private int index;
    public event EventHandler Changed;

    public DropDown(string[] choices)
    {
        items.AddRange(choices);
        Theme.Style(this);
        TextAlign = ContentAlignment.MiddleLeft;
        menu.Renderer = new RedRenderer();
        menu.ShowImageMargin = false;
        menu.BackColor = Theme.Black;
        for (int i = 0; i < items.Count; i++)
        {
            int pick = i;
            ToolStripMenuItem entry = new ToolStripMenuItem(items[i]);
            entry.ForeColor = Theme.Bright;
            entry.Padding = new Padding(0, 3, 0, 3);
            entry.Click += delegate { Index = pick; };
            menu.Items.Add(entry);
        }
        Text = items[0];
    }

    public int Index
    {
        get { return index; }
        set
        {
            int v = Math.Max(0, Math.Min(items.Count - 1, value));
            bool changed = v != index;
            index = v;
            Text = items[index];
            if (changed && Changed != null) Changed(this, EventArgs.Empty);
        }
    }

    public string Value { get { return items[index]; } }

    // choose the entry with this text, if there is one
    public void Choose(string value)
    {
        for (int i = 0; i < items.Count; i++) if (string.Equals(items[i], value, StringComparison.OrdinalIgnoreCase)) { Index = i; return; }
    }

    protected override void OnClick(EventArgs e)
    {
        base.OnClick(e);
        menu.Font = Font;
        menu.MinimumSize = new Size(Width, 0);        // the list is as wide as its box
        menu.Show(this, new Point(0, Height));
    }

    protected override bool IsInputKey(Keys keyData)
    {
        return keyData == Keys.Up || keyData == Keys.Down || base.IsInputKey(keyData);
    }

    protected override void OnKeyDown(KeyEventArgs e)
    {
        if (e.KeyCode == Keys.Down) { Index = index + 1; e.Handled = true; }
        else if (e.KeyCode == Keys.Up) { Index = index - 1; e.Handled = true; }
        base.OnKeyDown(e);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        int x = Width - Height / 2 - 4, y = Height / 2, a = Math.Max(4, Height / 6);
        using (SolidBrush brush = new SolidBrush(Theme.Bright))
            e.Graphics.FillPolygon(brush, new[] { new Point(x - a, y - a / 2), new Point(x + a, y - a / 2), new Point(x, y + a / 2 + 1) });
    }
}

// A line to type in, with a red border.
internal sealed class Field : Panel
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, string lParam);

    public readonly TextBox Box = new TextBox();
    private readonly Panel inside = new Panel();
    private readonly string hint;

    public Field(string name, int longest, string emptyHint)
    {
        hint = emptyHint;
        BackColor = Theme.Mid;
        inside.BackColor = Theme.Black;
        Box.Name = name;
        Box.BorderStyle = BorderStyle.None;
        Box.BackColor = Theme.Black;
        Box.ForeColor = Theme.Bright;
        Box.MaxLength = longest;
        inside.Controls.Add(Box);
        Controls.Add(inside);
        Box.GotFocus += delegate { BackColor = Theme.Bright; };
        Box.LostFocus += delegate { BackColor = Theme.Mid; };
        Box.HandleCreated += delegate { if (hint.Length > 0) SendMessage(Box.Handle, 0x1501, (IntPtr)1, hint); };    // the grey hint shown while it is empty
        inside.Click += delegate { Box.Focus(); };
    }

    protected override void OnLayout(LayoutEventArgs e)
    {
        base.OnLayout(e);
        inside.SetBounds(1, 1, Width - 2, Height - 2);
        Box.SetBounds(6, Math.Max(0, (inside.Height - Box.PreferredHeight) / 2), inside.Width - 12, Box.PreferredHeight);
    }
}

internal sealed class LauncherForm : Form
{
    [DllImport("dwmapi.dll")]
    private static extern int DwmSetWindowAttribute(IntPtr window, int attribute, ref int value, int size);

    private const int WideAt96 = 440, HeaderAt96 = 100, Row = 38, NameLength = 15;
    private static readonly string[] Classes = { "Fighter", "Cleric", "Mage", "Hunter", "Necromancer", "Assassin", "Shapeshifter" };
    private const string InGame = "Choose in game";

    private readonly string root = Path.GetDirectoryName(Application.ExecutablePath);
    private readonly float scale = 1F;
    private readonly Font labelFont = new Font("Segoe UI", 9.5F, FontStyle.Bold);
    private readonly Font boxFont = new Font("Segoe UI", 10.5F);
    private readonly Font bigFont = new Font("Segoe UI", 13F, FontStyle.Bold);
    private readonly Font noteFont = new Font("Segoe UI", 9F);

    private Panel mainPage, splitPage, hostPage, joinPage, shown;
    private Label mainStatus, splitStatus, hostStatus, joinStatus;

    private DropDown splitCount;
    private readonly DropDown[] splitClass = new DropDown[4];
    private readonly Field[] splitName = new Field[4];
    private readonly Label[] splitClassLabel = new Label[4];
    private readonly Label[] splitNameLabel = new Label[4];
    private readonly Panel[] splitLine = new Panel[4];
    private Label splitNote;
    private Button splitBack, splitStart;

    private DropDown hostCount, hostClass, joinClass;
    private Field hostName, joinName, joinAddress;

    private Timer watch;
    private Process script;
    private readonly List<int> oldGames = new List<int>();
    private DateTime startedAt;

    public LauncherForm()
    {
        using (Graphics g = CreateGraphics()) scale = g.DpiX / 96F;
        SuspendLayout();
        AutoScaleMode = AutoScaleMode.None;
        Text = "HEXENPRW Launcher";
        BackColor = Theme.Black;
        ForeColor = Theme.Bright;
        Font = boxFont;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        try
        {
            string ico = Path.Combine(root, "hex.ico");
            Icon = File.Exists(ico) ? new Icon(ico) : Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        }
        catch (Exception) { }

        Controls.Add(Words("HEXEN PRWOCKLE", new Font("Georgia", 20F, FontStyle.Bold), 0, 14, WideAt96, 40, ContentAlignment.MiddleCenter));
        Controls.Add(Words("Wrath of Cronos  +  Cult of Despair", new Font("Georgia", 10F, FontStyle.Italic), 0, 56, WideAt96, 22, ContentAlignment.MiddleCenter));
        Controls.Add(Line(60, 88, WideAt96 - 120));

        BuildMain();
        BuildSplit();
        BuildHost();
        BuildJoin();
        Remember();
        LaySplit();
        ResumeLayout(false);
        Show(mainPage);
    }

    // a black title bar with red writing (Windows 11; Windows 10 gets its dark title bar)
    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        try
        {
            Dwm(20, 1);                                    // dark title bar
            Dwm(35, ColorTranslator.ToWin32(Theme.Black));  // its colour
            Dwm(36, ColorTranslator.ToWin32(Theme.Bright)); // its writing
            Dwm(34, ColorTranslator.ToWin32(Theme.Mid));    // the window's border
        }
        catch (DllNotFoundException) { }
        catch (EntryPointNotFoundException) { }
    }

    private void Dwm(int attribute, int value) { DwmSetWindowAttribute(Handle, attribute, ref value, 4); }

    // ---- building blocks (all places and sizes are given for 96 dots per inch and scaled) ----------------------------------
    private int S(int v) { return (int)Math.Round(v * scale); }

    private void Place(Control c, int x, int y, int w, int h) { c.SetBounds(S(x), S(y), S(w), S(h)); }

    private Label Words(string text, Font font, int x, int y, int w, int h, ContentAlignment align)
    {
        Label l = new Label();
        l.Text = text;
        l.Font = font;
        l.ForeColor = Theme.Bright;
        l.BackColor = Theme.Black;
        l.TextAlign = align;
        Place(l, x, y, w, h);
        return l;
    }

    private Panel Line(int x, int y, int w)
    {
        Panel p = new Panel();
        p.BackColor = Theme.Mid;
        Place(p, x, y, w, 1);
        return p;
    }

    private Panel Page(string name, string title)
    {
        Panel p = new Panel();
        p.Name = name;
        p.BackColor = Theme.Black;
        p.Visible = false;
        Place(p, 0, HeaderAt96, WideAt96, 300);
        if (title.Length > 0) p.Controls.Add(Words(title, new Font("Segoe UI", 13F, FontStyle.Bold), 0, 0, WideAt96, 30, ContentAlignment.MiddleCenter));
        Controls.Add(p);
        return p;
    }

    private Button Push(Panel page, string name, string text, int x, int y, int w, int h, EventHandler click)
    {
        Button b = new Button();
        b.Name = name;
        b.Text = text;
        b.Font = bigFont;
        Theme.Style(b);
        Place(b, x, y, w, h);
        b.TabIndex = page.Controls.Count;
        b.Click += click;
        page.Controls.Add(b);
        return b;
    }

    private Label Caption(Panel page, string text, int y)
    {
        Label l = Words(text, labelFont, 28, y, 190, 30, ContentAlignment.MiddleLeft);
        page.Controls.Add(l);
        return l;
    }

    private DropDown List(Panel page, string name, string[] choices, int y)
    {
        DropDown d = new DropDown(choices);
        d.Name = name;
        d.Font = boxFont;
        Place(d, 224, y, 188, 30);
        d.TabIndex = page.Controls.Count;
        page.Controls.Add(d);
        return d;
    }

    private Field Entry(Panel page, string name, int longest, string hint, int y)
    {
        Field f = new Field(name, longest, hint);
        f.Box.Font = boxFont;
        Place(f, 224, y, 188, 30);
        f.TabIndex = page.Controls.Count;
        page.Controls.Add(f);
        if (longest == NameLength)      // a name box only takes what the game can be handed
        {
            f.Box.TextChanged += delegate
            {
                string ok = Allowed(f.Box.Text);
                if (ok == f.Box.Text) return;
                int at = Math.Max(0, f.Box.SelectionStart - (f.Box.Text.Length - ok.Length));
                f.Box.Text = ok;
                f.Box.SelectionStart = Math.Min(at, ok.Length);
            };
        }
        return f;
    }

    private static string[] ClassChoices()
    {
        List<string> c = new List<string>(Classes);
        c.Add(InGame);
        return c.ToArray();
    }

    // ---- the pages ---------------------------------------------------------------------------------------------------------
    private void BuildMain()
    {
        mainPage = Page("main", "");
        Push(mainPage, "main_single", "Play Singleplayer", 70, 8, 300, 50, delegate { StartSingle(); });
        Push(mainPage, "main_split", "Play Split-Screen", 70, 70, 300, 50, delegate { Show(splitPage); });
        Push(mainPage, "main_host", "Host Online Co-Op", 70, 132, 300, 50, delegate { Show(hostPage); });
        Push(mainPage, "main_join", "Join Online Co-Op", 70, 194, 300, 50, delegate { Show(joinPage); });
        mainStatus = Words("", noteFont, 20, 250, 400, 40, ContentAlignment.MiddleCenter);
        mainStatus.Name = "main_status";
        mainPage.Controls.Add(mainStatus);
        Place(mainPage, 0, HeaderAt96, WideAt96, 296);
    }

    private void BuildSplit()
    {
        splitPage = Page("split", "PLAY SPLIT-SCREEN");
        Caption(splitPage, "PLAYERS ON THIS PC", 40);
        splitCount = List(splitPage, "split_count", new[] { "2", "3", "4" }, 40);
        splitCount.Changed += delegate { LaySplit(); Show(splitPage); };
        for (int i = 0; i < 4; i++)
        {
            splitLine[i] = Line(28, 0, 384);
            splitPage.Controls.Add(splitLine[i]);
            splitClassLabel[i] = Caption(splitPage, "PLAYER " + (i + 1) + " CLASS", 0);
            splitClass[i] = List(splitPage, "split_class" + (i + 1), ClassChoices(), 0);
            splitNameLabel[i] = Caption(splitPage, "PLAYER " + (i + 1) + " NAME", 0);
            splitName[i] = Entry(splitPage, "split_name" + (i + 1), NameLength, "the game's own", 0);
            splitClass[i].Index = i;             // Fighter, Cleric, Mage, Hunter until something else is remembered
        }
        splitNote = Words("Player 1 uses the keyboard and mouse. Players 2 to 4 use game controllers.", noteFont, 28, 0, 384, 36, ContentAlignment.MiddleCenter);
        splitPage.Controls.Add(splitNote);
        splitBack = Push(splitPage, "split_back", "Back", 28, 0, 120, 42, delegate { Show(mainPage); });
        splitStart = Push(splitPage, "split_start", "Start Game", 212, 0, 200, 42, delegate { StartSplit(); });
        splitStatus = Words("", noteFont, 20, 0, 400, 40, ContentAlignment.MiddleCenter);
        splitStatus.Name = "split_status";
        splitPage.Controls.Add(splitStatus);
    }

    // only as many player blocks as there are players
    private void LaySplit()
    {
        int players = splitCount.Index + 2, y = 40 + Row;
        for (int i = 0; i < 4; i++)
        {
            bool on = i < players;
            splitLine[i].Visible = splitClassLabel[i].Visible = splitClass[i].Visible = splitNameLabel[i].Visible = splitName[i].Visible = on;
            if (!on) continue;
            Place(splitLine[i], 28, y + 3, 384, 1);
            y += 10;
            Place(splitClassLabel[i], 28, y, 190, 30);
            Place(splitClass[i], 224, y, 188, 30);
            y += Row;
            Place(splitNameLabel[i], 28, y, 190, 30);
            Place(splitName[i], 224, y, 188, 30);
            y += Row;
        }
        Place(splitNote, 28, y, 384, 36);
        y += 42;
        Place(splitBack, 28, y, 120, 42);
        Place(splitStart, 212, y, 200, 42);
        y += 46;
        Place(splitStatus, 20, y, 400, 40);
        Place(splitPage, 0, HeaderAt96, WideAt96, y + 44);
    }

    private void BuildHost()
    {
        hostPage = Page("host", "HOST ONLINE CO-OP");
        int y = 40;
        Caption(hostPage, "NUMBER OF PLAYERS", y);
        hostCount = List(hostPage, "host_count", new[] { "2", "3", "4", "5", "6", "7", "8" }, y); y += Row;
        Caption(hostPage, "YOUR CHARACTER CLASS", y);
        hostClass = List(hostPage, "host_class", ClassChoices(), y); y += Row;
        Caption(hostPage, "YOUR CHARACTER NAME", y);
        hostName = Entry(hostPage, "host_name", NameLength, "the game's own", y); y += Row;
        Caption(hostPage, "YOUR ADDRESS", y);
        TextBox mine = new TextBox();                     // can be selected and copied
        mine.Name = "host_address";
        mine.ReadOnly = true;
        mine.Multiline = true;
        mine.BorderStyle = BorderStyle.None;
        mine.BackColor = Theme.Black;
        mine.ForeColor = Theme.Bright;
        mine.Font = boxFont;
        List<string> addresses = Addresses();
        mine.Text = addresses.Count > 0 ? string.Join("\r\n", addresses.ToArray()) : "(run ipconfig to see it)";
        int lines = Math.Max(1, addresses.Count);
        Place(mine, 230, y + 5, 182, 21 * lines);
        hostPage.Controls.Add(mine);
        y += Math.Max(Row, 21 * lines + 12);
        hostPage.Controls.Add(Words("The others choose \"Join Online Co-Op\" and type your address (UDP port 5029: allow the game through the firewall). A small lobby window opens first; the game starts when everyone has joined.",
            noteFont, 28, y, 384, 56, ContentAlignment.MiddleCenter));
        y += 62;
        Push(hostPage, "host_back", "Back", 28, y, 120, 42, delegate { Show(mainPage); });
        Push(hostPage, "host_start", "Start Game", 212, y, 200, 42, delegate { StartHost(); });
        y += 46;
        hostStatus = Words("", noteFont, 20, y, 400, 40, ContentAlignment.MiddleCenter);
        hostStatus.Name = "host_status";
        hostPage.Controls.Add(hostStatus);
        Place(hostPage, 0, HeaderAt96, WideAt96, y + 44);
    }

    private void BuildJoin()
    {
        joinPage = Page("join", "JOIN ONLINE CO-OP");
        int y = 40;
        Caption(joinPage, "HOST ADDRESS", y);
        joinAddress = Entry(joinPage, "join_address", 64, "for example 192.168.1.20", y); y += Row;
        joinAddress.Box.TextChanged += delegate { if (joinStatus != null) joinStatus.Text = ""; };
        Caption(joinPage, "YOUR CHARACTER CLASS", y);
        joinClass = List(joinPage, "join_class", ClassChoices(), y); y += Row;
        Caption(joinPage, "YOUR CHARACTER NAME", y);
        joinName = Entry(joinPage, "join_name", NameLength, "the game's own", y); y += Row;
        joinPage.Controls.Add(Words("The host needs the same version of the game as you. A small lobby window opens first; the game starts when everyone has joined.", noteFont, 28, y, 384, 44, ContentAlignment.MiddleCenter));
        y += 50;
        Push(joinPage, "join_back", "Back", 28, y, 120, 42, delegate { Show(mainPage); });
        Push(joinPage, "join_start", "Start Game", 212, y, 200, 42, delegate { StartJoin(); });
        y += 46;
        joinStatus = Words("", noteFont, 20, y, 400, 40, ContentAlignment.MiddleCenter);
        joinStatus.Name = "join_status";
        joinPage.Controls.Add(joinStatus);
        Place(joinPage, 0, HeaderAt96, WideAt96, y + 44);
    }

    private void Show(Panel page)
    {
        bool turned = shown != page;
        foreach (Panel p in new[] { mainPage, splitPage, hostPage, joinPage }) if (p != page) p.Visible = false;
        ClientSize = new Size(S(WideAt96), page.Bottom);
        page.Visible = true;
        shown = page;
        // keep the whole window on the screen when it grows
        if (IsHandleCreated)
        {
            Rectangle area = Screen.FromControl(this).WorkingArea;
            if (Bottom > area.Bottom) Top = Math.Max(area.Top, area.Bottom - Height);
        }
        // Enter starts, Escape goes back
        AcceptButton = null;
        CancelButton = null;
        if (page != mainPage)
        {
            string name = page.Name;
            AcceptButton = (Button)page.Controls[name + "_start"];
            CancelButton = (Button)page.Controls[name + "_back"];
            if (turned) { Label s = (Label)page.Controls[name + "_status"]; s.Text = ""; }
        }
        if (turned) page.SelectNextControl(null, true, true, false, false);
    }

    // ---- what was chosen last time (the scripts keep it, in play-last.txt and local4\last.txt) ------------------------------
    private static Dictionary<string, object> ReadJson(string path)
    {
        try { if (File.Exists(path)) return new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(File.ReadAllText(path, Encoding.UTF8)) ?? new Dictionary<string, object>(); }
        catch (Exception) { }
        return new Dictionary<string, object>();
    }

    private static string Text_(Dictionary<string, object> d, string key)
    {
        object v;
        return d.TryGetValue(key, out v) && v != null ? Convert.ToString(v) : null;
    }

    private static List<string> Texts(Dictionary<string, object> d, string key)
    {
        List<string> o = new List<string>();
        object v;
        if (d.TryGetValue(key, out v) && v is IEnumerable && !(v is string)) foreach (object x in (IEnumerable)v) o.Add(Convert.ToString(x));
        return o;
    }

    private void Remember()
    {
        hostClass.Choose("Fighter");
        joinClass.Choose("Cleric");
        Dictionary<string, object> one = ReadJson(Path.Combine(root, "play-last.txt"));
        string cls = Text_(one, "class");
        if (cls != null) { hostClass.Choose(cls.Length == 0 ? InGame : cls); joinClass.Choose(cls.Length == 0 ? InGame : cls); }
        string name = Text_(one, "name");
        if (name != null) { hostName.Box.Text = name; joinName.Box.Text = name; }
        string host = Text_(one, "host");
        if (host != null) joinAddress.Box.Text = host;
        string players = Text_(one, "players");
        if (players != null) hostCount.Choose(players);

        Dictionary<string, object> split = ReadJson(Path.Combine(Path.Combine(root, "local4"), "last.txt"));
        string n = Text_(split, "players");
        if (n != null) splitCount.Choose(n);
        List<string> classes = Texts(split, "classes"), names = Texts(split, "names");
        for (int i = 0; i < 4; i++)
        {
            if (i < classes.Count) splitClass[i].Choose(string.IsNullOrEmpty(classes[i]) ? InGame : classes[i]);
            if (i < names.Count) splitName[i].Box.Text = names[i];
        }
    }

    private static List<string> Addresses()
    {
        List<string> found = new List<string>();
        try
        {
            foreach (NetworkInterface net in NetworkInterface.GetAllNetworkInterfaces())
            {
                if (net.OperationalStatus != OperationalStatus.Up || net.NetworkInterfaceType == NetworkInterfaceType.Loopback) continue;
                foreach (UnicastIPAddressInformation a in net.GetIPProperties().UnicastAddresses)
                {
                    if (a.Address.AddressFamily != AddressFamily.InterNetwork) continue;
                    string s = a.Address.ToString();
                    if (!s.StartsWith("127.") && !s.StartsWith("169.254.") && !found.Contains(s) && found.Count < 4) found.Add(s);
                }
            }
        }
        catch (Exception) { }
        return found;
    }

    // ---- starting ------------------------------------------------------------------------------------------------------------
    // a class as the scripts take it (0 = choose after the game opens)
    private static string ClassWord(DropDown d) { return d.Value == InGame ? "0" : d.Value; }

    // the characters a name may have (nothing that would break a command line)
    private static string Allowed(string name) { return Regex.Replace(name, @"[^\p{L}\p{Nd} _.\-]", ""); }

    // a name as the scripts take it
    private static string CleanName(string name)
    {
        string n = Allowed(name).Trim().TrimStart('-', ' ');
        return n.Length > NameLength ? n.Substring(0, NameLength).Trim() : n;
    }

    private static void Add(List<string> args, string key, string value)
    {
        if (value.Length == 0) return;          // (an empty argument does not survive the trip to PowerShell)
        args.Add(key);
        args.Add(value);
    }

    private void StartSingle()
    {
        Run("play.ps1", new List<string> { "-Mode", "Single", "-Gui" }, mainStatus);
    }

    private void StartSplit()
    {
        int players = splitCount.Index + 2;
        List<string> classes = new List<string>(), names = new List<string>();
        for (int i = 0; i < players; i++) { classes.Add(ClassWord(splitClass[i])); names.Add(CleanName(splitName[i].Box.Text)); }
        List<string> args = new List<string> { "-Gui", "-Players", players.ToString() };
        Add(args, "-Class", string.Join(",", classes.ToArray()));
        Add(args, "-Name", string.Join(",", names.ToArray()));
        Run("local4.ps1", args, splitStatus);
    }

    private void StartHost()
    {
        List<string> args = new List<string> { "-Mode", "Host", "-Gui" };
        Add(args, "-PlayerCount", hostCount.Value);
        Add(args, "-Class", ClassWord(hostClass));
        Add(args, "-PlayerName", CleanName(hostName.Box.Text));
        Run("play.ps1", args, hostStatus);
    }

    private void StartJoin()
    {
        string host = joinAddress.Box.Text.Trim();
        if (!Regex.IsMatch(host, @"^[A-Za-z0-9\[][A-Za-z0-9.\-:\[\]]*$"))
        {
            joinStatus.Text = "Type the host's address first (for example 192.168.1.20).";
            joinAddress.Box.Focus();
            return;
        }
        List<string> args = new List<string> { "-Mode", "Join", "-Gui" };
        Add(args, "-HostAddress", host);
        Add(args, "-Class", ClassWord(joinClass));
        Add(args, "-PlayerName", CleanName(joinName.Box.Text));
        Run("play.ps1", args, joinStatus);
    }

    private static string Quote(string s) { return "\"" + s.Replace("\"", "") + "\""; }

    private void Run(string file, List<string> args, Label status)
    {
        string path = Path.Combine(Path.Combine(root, "tools"), file);
        if (!File.Exists(path))
        {
            status.Text = "Missing: tools\\" + file + ". Keep the launcher in the game's own folder.";
            return;
        }
        StringBuilder line = new StringBuilder("-NoProfile -ExecutionPolicy Bypass -File " + Quote(path));
        foreach (string a in args) line.Append(' ').Append(a.StartsWith("-") ? a : Quote(a));
        try
        {
            oldGames.Clear();
            foreach (Process p in Process.GetProcessesByName("uzdoom")) oldGames.Add(p.Id);
            ProcessStartInfo start = new ProcessStartInfo("powershell.exe", line.ToString());
            start.UseShellExecute = false;
            start.CreateNoWindow = true;
            start.WorkingDirectory = root;
            script = Process.Start(start);
        }
        catch (Exception ex)
        {
            status.Text = "The game could not be started: " + ex.Message;
            return;
        }
        shown.Enabled = false;
        status.Text = "";
        // the message must stay readable while the page is switched off
        Label wait = Words("Starting the game. Its first window takes about half a minute: please wait.", noteFont, 0, 0, 400, 40, ContentAlignment.MiddleCenter);
        wait.Name = "starting";
        wait.Bounds = new Rectangle(shown.Left + status.Left, shown.Top + status.Top, status.Width, status.Height);
        Controls.Add(wait);
        wait.BringToFront();
        startedAt = DateTime.UtcNow;
        watch = new Timer();
        watch.Interval = 400;
        watch.Tick += delegate { Watch(wait, status); };
        watch.Start();
    }

    // close when a game window has appeared (or the script is done, or after a long while); come back if the script gave up
    private void Watch(Label wait, Label status)
    {
        bool game = false;
        foreach (Process p in Process.GetProcessesByName("uzdoom"))
        {
            try { if (!oldGames.Contains(p.Id) && p.MainWindowHandle != IntPtr.Zero) game = true; }
            catch (InvalidOperationException) { }
        }
        bool ended = script.HasExited;
        if (game || (ended && script.ExitCode == 0) || (DateTime.UtcNow - startedAt).TotalSeconds > 150)
        {
            watch.Stop();
            Close();
            return;
        }
        if (ended)
        {
            watch.Stop();
            Controls.Remove(wait);
            shown.Enabled = true;
            status.Text = "The game did not start.";
        }
    }
}
