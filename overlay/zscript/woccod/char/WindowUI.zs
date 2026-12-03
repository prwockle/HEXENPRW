// ============================================================================================================
// A small toolkit for the character screen and the equipment screen: everything is laid out in "virtual units" (the screen is 240 units high, as wide as its shape needs)
// and drawn in real pixels, so rectangles, pictures, text and the mouse all agree at any resolution.
//
// Looks: the screen is covered with Hexen's own stone (the flat of the frame you see when you shrink the view with - and =), panels are darker stone with a bevel, the frames
// are the Hexen border pieces (BORDT, BORDL ...), buttons are riveted metal. Pictures are the mod's own: ability icons, portraits, flasks, accessories.
// Mouse: Drawer() registers a "hit" rectangle for everything clickable (Hit) and MouseEvent() looks them up, so the picture and the click area can never drift apart.
// ============================================================================================================

class WoCoDWindow : GenericMenu
{
	double vw, vh;                    // the virtual screen
	double px;                        // real pixels per virtual unit
	double oy;                        // the 240-high layout is centred in a taller screen: this is the space above it
	double mx, my;                    // the pointer, in virtual units
	int hovered;                      // index of the hit rectangle under the pointer (-1 none), found in the last frame
	Array<double> hX, hY, hW, hH;
	Array<int> hId, hArg;
	TextureID tStone, tStoneDark, tMetal, tGold, tWood, tLight;
	TextureID tBT, tBB, tBL, tBR, tCTL, tCTR, tCBL, tCBR;
	bool ready;
	String tipTitle, tipText;         // what the footer says this frame (a page sets them while it draws the thing under the pointer)
	String note;                      // a short message from the last click
	int noteTime;
	const WID_CLOSE = 90;             // the footer's Close button

	// ---- setup ----
	void LoadTextures()
	{
		if (ready) return;
		ready = true;
		tStone = TexMan.CheckForTexture("F_022", TexMan.Type_Any);        // the Hexen frame stone
		tStoneDark = TexMan.CheckForTexture("F_057", TexMan.Type_Any);
		tMetal = TexMan.CheckForTexture("F_066", TexMan.Type_Any);        // riveted metal
		tGold = TexMan.CheckForTexture("F_077", TexMan.Type_Any);         // the golden ornament
		tWood = TexMan.CheckForTexture("F_055", TexMan.Type_Any);
		tLight = TexMan.CheckForTexture("F_010", TexMan.Type_Any);
		tBT = TexMan.CheckForTexture("BORDT", TexMan.Type_Any); tBB = TexMan.CheckForTexture("BORDB", TexMan.Type_Any);
		tBL = TexMan.CheckForTexture("BORDL", TexMan.Type_Any); tBR = TexMan.CheckForTexture("BORDR", TexMan.Type_Any);
		tCTL = TexMan.CheckForTexture("BORDTL", TexMan.Type_Any); tCTR = TexMan.CheckForTexture("BORDTR", TexMan.Type_Any);
		tCBL = TexMan.CheckForTexture("BORDBL", TexMan.Type_Any); tCBR = TexMan.CheckForTexture("BORDBR", TexMan.Type_Any);
	}

	// call first thing in Drawer()
	void BeginFrame()
	{
		LoadTextures();
		// the layout is 240 high and 420 wide at the least: a narrower screen (4:3, 5:4) gets a taller virtual screen, and the layout sits in the middle of it
		double aspect = double(Screen.GetWidth()) / Screen.GetHeight();
		vh = max(240., 420. / aspect);
		px = Screen.GetHeight() / vh;
		vw = Screen.GetWidth() / px;
		oy = (vh - 240.) / 2.;
		hX.Clear(); hY.Clear(); hW.Clear(); hH.Clear(); hId.Clear(); hArg.Clear();
	}

	// ---- hit rectangles ----
	void Hit(double x, double y, double w, double h, int id, int arg = 0)
	{
		hX.Push(x); hY.Push(y); hW.Push(w); hH.Push(h); hId.Push(id); hArg.Push(arg);
	}

	int HitAt(double x, double y)
	{
		for (int i = hX.Size() - 1; i >= 0; i--)         // later rectangles are drawn on top
			if (x >= hX[i] && x < hX[i] + hW[i] && y >= hY[i] && y < hY[i] + hH[i]) return i;
		return -1;
	}

	// is the pointer over the rectangle just registered by Hit() ?
	bool Over(double x, double y, double w, double h) { return mx >= x && mx < x + w && my >= y && my < y + h; }

	override bool MouseEvent(int type, int x, int y)
	{
		if (px <= 0) return true;
		mx = x / px; my = y / px - oy;
		hovered = HitAt(mx, my);
		if (type == MOUSE_Click)
		{
			if (hovered >= 0) OnClick(hId[hovered], hArg[hovered]);
			return true;
		}
		return true;
	}

	virtual void OnClick(int id, int arg) {}

	// ---- drawing in virtual units ----
	void Rect(Color col, double alpha, double x, double y, double w, double h)
	{
		Screen.Dim(col, alpha, int(x * px + 0.5), int((y + oy) * px + 0.5), max(1, int(w * px + 0.5)), max(1, int(h * px + 0.5)));
	}

	void Box(Color col, double alpha, double x, double y, double w, double h, double t = 1.)
	{
		Rect(col, alpha, x, y, w, t);
		Rect(col, alpha, x, y + h - t, w, t);
		Rect(col, alpha, x, y, t, h);
		Rect(col, alpha, x + w - t, y, t, h);
	}

	// a texture repeated over a rectangle (cell = the size of one repeat, in virtual units)
	void Tile(TextureID t, double x, double y, double w, double h, double cell = 24.)
	{
		if (!t.IsValid()) return;
		int x0 = int(x * px + 0.5), y0 = int((y + oy) * px + 0.5), x1 = int((x + w) * px + 0.5), y1 = int((y + h + oy) * px + 0.5);
		int c = max(8, int(cell * px));
		Screen.SetClipRect(x0, y0, x1 - x0, y1 - y0);
		for (int ty = y0; ty < y1; ty += c)
			for (int tx = x0; tx < x1; tx += c)
				Screen.DrawTexture(t, false, tx, ty, DTA_DestWidth, c, DTA_DestHeight, c, DTA_LeftOffset, 0, DTA_TopOffset, 0);
		Screen.ClearClipRect();
	}

	// stone under a rectangle, shaded: 0 = as it is, towards 1 = black
	void Stone(TextureID t, double x, double y, double w, double h, double shade = 0.3, double cell = 24.)
	{
		Tile(t, x, y, w, h, cell);
		if (shade > 0) Rect(0x000000, shade, x, y, w, h);
	}

	// the Hexen frame: border pieces round the inside of the rectangle (th = their thickness in virtual units)
	void Frame(double x, double y, double w, double h, double th = 4.)
	{
		if (!tBT.IsValid()) { Box(0x806030, 1.0, x, y, w, h, 2.); return; }
		Vector2 s = TexMan.GetScaledSize(tBT);                 // a piece is long and thin: length s.x, thickness s.y
		double k = th / max(1., s.y);                          // virtual units per source pixel
		double len = s.x * k;
		Tile1(tBT, x + th, y, w - 2 * th, th, len, th);
		Tile1(tBB, x + th, y + h - th, w - 2 * th, th, len, th);
		Tile1(tBL, x, y + th, th, h - 2 * th, th, len);
		Tile1(tBR, x + w - th, y + th, th, h - 2 * th, th, len);
		Piece(tCTL, x, y, th, th); Piece(tCTR, x + w - th, y, th, th); Piece(tCBL, x, y + h - th, th, th); Piece(tCBR, x + w - th, y + h - th, th, th);
	}

	void Piece(TextureID t, double x, double y, double w, double h)
	{
		if (!t.IsValid()) return;
		Screen.DrawTexture(t, false, int(x * px + 0.5), int((y + oy) * px + 0.5), DTA_DestWidth, max(1, int(w * px + 0.5)), DTA_DestHeight, max(1, int(h * px + 0.5)), DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	// a thin picture repeated along a rectangle: each repeat is cw wide and ch high (virtual units)
	void Tile1(TextureID t, double x, double y, double w, double h, double cw, double ch)
	{
		if (!t.IsValid() || w <= 0 || h <= 0) return;
		int x0 = int(x * px + 0.5), y0 = int((y + oy) * px + 0.5), x1 = int((x + w) * px + 0.5), y1 = int((y + h + oy) * px + 0.5);
		int pw = max(2, int(cw * px + 0.5)), ph = max(2, int(ch * px + 0.5));
		Screen.SetClipRect(x0, y0, x1 - x0, y1 - y0);
		for (int ty = y0; ty < y1; ty += ph)
			for (int tx = x0; tx < x1; tx += pw)
				Screen.DrawTexture(t, false, tx, ty, DTA_DestWidth, pw, DTA_DestHeight, ph, DTA_LeftOffset, 0, DTA_TopOffset, 0);
		Screen.ClearClipRect();
	}

	// a raised (or sunken) edge: light on two sides, dark on the other two
	void Bevel(double x, double y, double w, double h, bool raised = true, double t = 1.)
	{
		Color hi = 0xe8d8a8, lo = 0x1a1208;
		Rect(raised ? hi : lo, 0.55, x, y, w, t);
		Rect(raised ? hi : lo, 0.55, x, y, t, h);
		Rect(raised ? lo : hi, 0.7, x, y + h - t, w, t);
		Rect(raised ? lo : hi, 0.7, x + w - t, y, t, h);
	}

	// a panel: dark stone, shaded, with a sunken edge and a thin gold line
	void Panel(double x, double y, double w, double h, double shade = 0.42)
	{
		Stone(tStoneDark, x, y, w, h, shade);
		Bevel(x, y, w, h, false, 1.);
		Box(0x8a6a2c, 0.8, x + 1, y + 1, w - 2, h - 2, 0.5);
	}

	// a button: riveted metal, brighter and gold-edged under the pointer; id/arg come back in OnClick
	// returns true when the pointer is over it
	bool Button(double x, double y, double w, double h, String label, int id, int arg = 0, bool enabled = true, int color = Font.CR_WHITE, double scale = 0.75)
	{
		bool over = enabled && Over(x, y, w, h);
		Stone(tMetal, x, y, w, h, enabled ? (over ? 0.05 : 0.30) : 0.62, 16.);
		Bevel(x, y, w, h, !over, 1.);
		if (over) Box(0xfff0a0, 0.9, x, y, w, h, 0.7);
		Font f = SmallFont;
		double tw = TWidth(f, label, scale);
		Text(f, enabled ? color : Font.CR_DARKGRAY, x + (w - tw) / 2., y + (h - f.GetHeight() * TSc(scale)) / 2. + 0.2, label, scale, true);
		if (enabled) Hit(x, y, w, h, id, arg);
		return over;
	}

	// ---- text and pictures ----
	// text is drawn at a whole number of screen pixels per font pixel (a fraction smears the little pixel font); TSc() is the virtual scale that really results,
	// and every measuring helper below uses it, so what is measured is what is drawn
	double TSc(double scale)
	{
		double ps = max(Screen.GetHeight() >= 600 ? 2. : 1., floor(scale * px + 0.35));      // never smaller than 2 screen pixels per font pixel on a normal-sized screen
		return ps / px;
	}

	void Text(Font f, int color, double x, double y, String s, double scale = 1.0, bool shadow = false)
	{
		double ps = TSc(scale) * px;
		if (shadow) Screen.DrawText(f, color, int(x * px + 0.5), int((y + oy) * px + 0.5), s, DTA_ScaleX, ps, DTA_ScaleY, ps, DTA_Shadow, true);
		else Screen.DrawText(f, color, int(x * px + 0.5), int((y + oy) * px + 0.5), s, DTA_ScaleX, ps, DTA_ScaleY, ps);
	}

	double TWidth(Font f, String s, double scale) { return f.StringWidth(s) * TSc(scale); }

	void TextC(Font f, int color, double cx, double y, String s, double scale = 1.0, bool shadow = true)
	{
		Text(f, color, cx - TWidth(f, s, scale) / 2., y, s, scale, shadow);
	}

	void TextR(Font f, int color, double rx, double y, String s, double scale = 1.0, bool shadow = true)
	{
		Text(f, color, rx - TWidth(f, s, scale), y, s, scale, shadow);
	}

	// wrapped text: returns the number of lines drawn (at most maxLines). "lead" is the line distance meant for the designed scale; it follows the real scale.
	int Para(Font f, int color, double x, double y, double w, String s, double scale = 0.7, int maxLines = 99, double lead = 0.)
	{
		double sc = TSc(scale);
		BrokenLines bl = f.BreakLines(s, int(w / sc));
		lead = lead > 0 ? lead * sc / scale : f.GetHeight() * sc + 1.;
		int n = min(bl.Count(), maxLines);
		for (int i = 0; i < n; i++) Text(f, color, x, y + i * lead, bl.StringAt(i), scale, true);
		return n;
	}
	TextureID Tex(String name) { return TexMan.CheckForTexture(name, TexMan.Type_Any); }

	// a picture fitted into a box and centred
	void Pic(TextureID t, double cx, double cy, double maxW, double maxH, double alpha = 1.0)
	{
		if (!t.IsValid()) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		if (sz.x <= 0 || sz.y <= 0) return;
		double sc = min(maxW / sz.x, maxH / sz.y);
		Screen.DrawTexture(t, false, int((cx - sz.x * sc / 2.) * px + 0.5), int((cy + oy - sz.y * sc / 2.) * px + 0.5), DTA_DestWidth, max(1, int(sz.x * sc * px)), DTA_DestHeight, max(1, int(sz.y * sc * px)), DTA_Alpha, alpha, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	// the top part of a picture (head and shoulders of a standing sprite) fitted into a box
	void Portrait(TextureID t, double cx, double cy, double maxW, double maxH)
	{
		if (!t.IsValid()) return;
		int tw, th;
		[tw, th] = TexMan.GetSize(t);
		if (tw <= 0 || th <= 0) return;
		double part = 0.44;
		int sh = max(1, int(th * part));
		Vector2 sz = TexMan.GetScaledSize(t);
		double k = min(maxW / sz.x, maxH / (sz.y * part));
		Screen.DrawTexture(t, false, int((cx - sz.x * k / 2.) * px + 0.5), int((cy + oy - sz.y * part * k / 2.) * px + 0.5), DTA_DestWidth, max(1, int(sz.x * k * px)), DTA_DestHeight, max(1, int(sz.y * part * k * px)),
			DTA_SrcX, 0, DTA_SrcY, 0, DTA_SrcWidth, tw, DTA_SrcHeight, sh, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	// the same, but grey (not owned / not learned)
	void PicGrey(TextureID t, double cx, double cy, double maxW, double maxH, double alpha = 0.6)
	{
		if (!t.IsValid()) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		if (sz.x <= 0 || sz.y <= 0) return;
		double sc = min(maxW / sz.x, maxH / sz.y);
		Screen.DrawTexture(t, false, int((cx - sz.x * sc / 2.) * px + 0.5), int((cy + oy - sz.y * sc / 2.) * px + 0.5), DTA_DestWidth, max(1, int(sz.x * sc * px)), DTA_DestHeight, max(1, int(sz.y * sc * px)), DTA_Alpha, alpha, DTA_Desaturate, 255, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}

	// a bar: the dark trough, the fill (a colour), the edge
	void Bar(double x, double y, double w, double h, double frac, Color fill)
	{
		frac = clamp(frac, 0., 1.);
		Rect(0x000000, 0.75, x, y, w, h);
		if (frac > 0) { Rect(fill, 1.0, x + 0.5, y + 0.5, (w - 1.) * frac, h - 1.); Rect(0xffffff, 0.18, x + 0.5, y + 0.5, (w - 1.) * frac, (h - 1.) * 0.4); }
		Bevel(x, y, w, h, false, 0.5);
	}

	// the thin brass line used between sections
	void Rule(double x, double y, double w) { Rect(0x000000, 0.6, x, y + 1, w, 1.); Rect(0xb08a3c, 0.9, x, y, w, 1.); }

	// ---- the footer: what the thing under the pointer is, or the last message, and the Close button ----
	void Say(String s) { note = s; noteTime = Menu.MenuTime(); }

	virtual String IdleHint() { return "Click a tab, or use the arrow keys."; }

	void DrawFooter(double x, double y, double w = 408.)
	{
		Stone(tStoneDark, x, y, w, 26, 0.5);
		Bevel(x, y, w, 26, false);
		Box(0x8a6a2c, 0.7, x + 1, y + 1, w - 2, 24, 0.5);
		bool showNote = (note != "" && Menu.MenuTime() - noteTime < 90);
		if (showNote) { Text(SmallFont, Font.CR_YELLOW, x + 6, y + 8, note, 0.75, true); }
		else if (tipTitle != "" || tipText != "")
		{
			Text(SmallFont, Font.CR_GOLD, x + 6, y + 2, tipTitle, 0.7, true);
			Para(SmallFont, Font.CR_WHITE, x + 6, y + 10, w - 70, tipText, 0.58, 2, 7.);
		}
		else Text(SmallFont, Font.CR_DARKGRAY, x + 6, y + 8, IdleHint(), 0.6, true);
		Button(x + w - 58, y + 5, 54, 16, "Close", WID_CLOSE, 0, true, Font.CR_WHITE, 0.75);
	}
}
