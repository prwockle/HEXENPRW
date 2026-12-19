// ============================================================================================================
// The character screen: key C (the original "Show RPG Menu" key) or the console command  event woccod_char.
// Tabs: Stats, Skills, Path, Alchemy, Equipment. Mouse first (every button and picture can be clicked), keyboard works too (arrows, Enter, Tab, Esc / the key again).
// Reads the character from its inventory items (see CharCore.zs) and sends network events for every change.
// ============================================================================================================

class CharUI : StaticEventHandler
{
	override void ConsoleProcess(ConsoleEvent e)
	{
		if (e.Name != "woccod_char") return;
		let mo = players[consoleplayer].mo;
		if (!mo || mo.health <= 0 || gamestate != GS_LEVEL) return;
		// the original menu (and a shop that has not been taken over yet) is closed with the original key: that is still Wrath of Cronos' script 600 (shops have their own window now: shop\Shop.zs)
		if (mo.CountInv("InShop") > 0 || mo.CountInv("ShowedMenu") > 0) { EventHandler.SendNetworkEvent("char_legacy"); return; }
		OpenCharMenu(0);
	}

	ui static void OpenCharMenu(int page)
	{
		let cur = Menu.GetCurrentMenu();
		if (cur is "WoCoDCharMenu") { WoCoDCharMenu(cur).SetPage(page); return; }
		let m = new("WoCoDCharMenu");
		m.Init(cur);
		m.SetPage(page);
		m.ActivateMenu();
	}
}

class WoCoDCharMenu : WoCoDWindow
{
	enum EPages { PG_STATS, PG_SKILLS, PG_PATH, PG_ALCHEMY, PG_EQUIP, PG_COUNT };
	enum EIds { ID_TAB = 1, ID_STAT = 10, ID_STAT1 = 11, ID_STAT5 = 12, ID_NODE = 20, ID_RANK = 21, ID_SLOT = 22, ID_PATH = 30, ID_PICK = 31, ID_FLASK = 40, ID_MIX = 41, ID_RECIPE = 42, ID_ARMOR = 50, ID_ACC = 51, ID_BAG = 52, ID_BAGSCROLL = 53, ID_CLOSE = 90 };

	const CW = 408.;                   // the width of everything inside the window
	const TOPY = 66.;                  // where a page starts
	const PAGEH = 140.;

	int page;
	int selStat;                       // the highlighted stat row
	int selNode;                       // the highlighted ability
	int selSlot;                       // the ability key slot waiting for an ability (0 = none)
	int selPath;
	int flaskA, flaskB;                // alchemy: the two chosen flasks (-1 none)
	int selFlask;                      // alchemy: the flask the keyboard / pad is on
	// derived numbers, refreshed a few times a second (they take a lot of item look-ups)
	int cacheTime;
	int cDamageTaken;
	double cHealthRegen, cMagickRegen;
	// the class' picture and the class tables
	int cls;                           // the Wrath of Cronos class (0-5), -1 for any other (the Shapeshifter)
	int skc;                           // the class whose skill tree is shown: cls, or 6 for the Shapeshifter (see CharInfo.SkillClassOf)
	int nodeRank[16];                  // skills page: rank of each ability, why it cannot be raised ("" = it can), what is on the four ability keys, and the keys' names
	String nodeBlock[16];
	int slotAb[4];
	String slotKey[4];
	int keyTime;

	override void Init(Menu parent)
	{
		Super.Init(parent);
		page = PG_STATS; selStat = 0; selNode = 0; selSlot = 0; selPath = -1; pendingPath = -1; flaskA = -1; flaskB = -1; selEq = 0; bagFirst = 0;
		cacheTime = -1000; treeCls = -2;
		DontDim = true;
		MenuSound("menu/activate");
	}

	void SetPage(int p)
	{
		page = clamp(p, 0, PG_COUNT - 1);
		tipTitle = ""; tipText = "";
	}

	// the game keeps running while the screen is open (a script menu normally stops a single-player game, and the changes this screen makes need the game to run)
	override void Ticker()
	{
		Super.Ticker();
		menuactive = Menu.OnNoPause;
		let mo = Me();
		if (gamestate != GS_LEVEL || !mo || mo.health <= 0) Close();
	}

	// ---- the character ----
	Actor Me() { return players[consoleplayer].mo; }

	// ---- clicks ----
	override void OnClick(int id, int arg)
	{
		let mo = Me();
		if (!mo) return;
		switch (id)
		{
		case ID_TAB:
			SetPage(arg);
			MenuSound("menu/choose");
			break;
		case ID_STAT:
			selStat = arg;
			MenuSound("menu/cursor");
			break;
		case ID_STAT1:
		case ID_STAT5:
			selStat = arg;
			if (mo.CountInv("LvlUpPoints") < 1) { Say("No attribute points to spend. You gain some with every level."); MenuSound("menu/invalid"); break; }
			EventHandler.SendNetworkEvent("char_stat", arg, id == ID_STAT5 ? 5 : 1);
			MenuSound("menu/choose");
			break;
		case ID_NODE:
			selNode = arg;
			MenuSound("menu/cursor");
			break;
		case ID_RANK:
		{
			String blk = CharInfo.RankBlock(mo, skc, arg);
			if (blk != "") { Say(blk); MenuSound("menu/invalid"); break; }
			EventHandler.SendNetworkEvent("char_abil", arg);
			MenuSound("menu/choose");
			break;
		}
		case ID_SLOT:
		{
			if (cls < 0) break;
			if (mo.CountInv(String.Format("SkillSlot%d", arg)) == selNode) { Say("That ability is already on this key."); break; }
			EventHandler.SendNetworkEvent("char_slot", arg, selNode);
			Say(String.Format("%s is now on ability key %d.", CharInfo.S().abName[cls * 16 + selNode], arg));
			MenuSound("menu/choose");
			break;
		}
		case ID_PATH:
			if (mo.CountInv("Level") < 15 || CharInfo.PathOf(mo, cls) >= 0) { MenuSound("menu/invalid"); break; }
			selPath = arg;
			if (pendingPath != arg || Menu.MenuTime() - pendingTime >= 140)
			{
				pendingPath = arg; pendingTime = Menu.MenuTime();
				Say("A path is for good. Click Choose again to confirm.");
				MenuSound("menu/cursor");
				break;
			}
			pendingPath = -1;
			EventHandler.SendNetworkEvent("char_path", arg);
			Say("You have chosen your path.");
			MenuSound("menu/choose");
			break;
		case ID_PICK:
			selPath = arg;
			break;
		case ID_FLASK:
			if (arg == flaskA && flaskB < 0) flaskA = -1;
			else if (flaskA < 0) flaskA = arg;
			else if (flaskB < 0) flaskB = arg;
			else { flaskA = arg; flaskB = -1; }
			MenuSound("menu/cursor");
			break;
		case ID_RECIPE:
			flaskA = arg / CharInfo.S().flCount; flaskB = arg % CharInfo.S().flCount;
			MenuSound("menu/cursor");
			break;
		case ID_MIX:
			if (flaskA >= 0 && flaskB >= 0) { EventHandler.SendNetworkEvent("char_mix", flaskA, flaskB); MenuSound("menu/choose"); }
			break;
		case ID_ARMOR:
		case ID_ACC:
		case ID_BAG:
			EquipClick(id, arg);
			break;
		case ID_BAGSCROLL:
			bagFirst = max(0, bagFirst + arg);
			MenuSound("menu/cursor");
			break;
		case ID_CLOSE:
			MenuSound("menu/backup");
			Close();
			break;
		}
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		switch (mkey)
		{
		case MKEY_Back:
			MenuSound("menu/backup");
			Close();
			return true;
		case MKEY_Left:
			SetPage((page + PG_COUNT - 1) % PG_COUNT); MenuSound("menu/cursor");
			return true;
		case MKEY_Right:
			SetPage((page + 1) % PG_COUNT); MenuSound("menu/cursor");
			return true;
		case MKEY_Up:
			if (page == PG_STATS) selStat = (selStat + 5) % 6;
			else if (page == PG_SKILLS) selNode = (selNode + max(1, SkillCount()) - 1) % max(1, SkillCount());
			else if (page == PG_EQUIP) selEq = (selEq + 9 + bagKind.Size()) % (10 + bagKind.Size());
			else if (page == PG_PATH) selPath = (max(selPath, 0) + 2) % 3;
			else if (page == PG_ALCHEMY) selFlask = (selFlask + CharInfo.S().flCount - 1) % CharInfo.S().flCount;
			MenuSound("menu/cursor");
			return true;
		case MKEY_Down:
			if (page == PG_STATS) selStat = (selStat + 1) % 6;
			else if (page == PG_SKILLS) selNode = (selNode + 1) % max(1, SkillCount());
			else if (page == PG_EQUIP) selEq = (selEq + 1) % (10 + bagKind.Size());
			else if (page == PG_PATH) selPath = (max(selPath, 0) + 1) % 3;
			else if (page == PG_ALCHEMY) selFlask = (selFlask + 1) % CharInfo.S().flCount;
			MenuSound("menu/cursor");
			return true;
		case MKEY_Enter:
			if (page == PG_STATS) OnClick(ID_STAT1, selStat);
			else if (page == PG_SKILLS) OnClick(ID_RANK, selNode);
			else if (page == PG_PATH) OnClick(ID_PATH, max(selPath, 0));
			else if (page == PG_ALCHEMY) { if (flaskA >= 0 && flaskB >= 0) OnClick(ID_MIX, 0); else OnClick(ID_FLASK, selFlask); }
			else if (page == PG_EQUIP) { if (selEq < 8) EquipClick(ID_ARMOR, selEq); else if (selEq < 10) EquipClick(ID_ACC, selEq - 7); else EquipClick(ID_BAG, selEq - 10); }
			return true;
		}
		return false;
	}

	// the original key closes the screen again
	override bool OnInputEvent(InputEvent ev)
	{
		if (ev.Type == InputEvent.Type_KeyDown)
		{
			int k1, k2;
			[k1, k2] = Bindings.GetKeysForCommand("viewStats");
			if ((k1 != 0 && ev.KeyScan == k1) || (k2 != 0 && ev.KeyScan == k2)) { MenuSound("menu/backup"); Close(); return true; }
			// the equipment key: closes the screen when it is already on that page, else goes there
			[k1, k2] = Bindings.GetKeysForCommand("woccod_equip");
			if ((k1 != 0 && ev.KeyScan == k1) || (k2 != 0 && ev.KeyScan == k2)) { if (page == PG_EQUIP) { MenuSound("menu/backup"); Close(); } else { SetPage(PG_EQUIP); MenuSound("menu/choose"); } return true; }
		}
		return Super.OnInputEvent(ev);
	}

	// the mouse wheel scrolls the bag
	override bool OnUIEvent(UIEvent ev)
	{
		if (page == PG_EQUIP && (ev.Type == UIEvent.Type_WheelDown || ev.Type == UIEvent.Type_WheelUp)) { bagFirst = max(0, bagFirst + (ev.Type == UIEvent.Type_WheelDown ? 1 : -1)); return true; }
		return Super.OnUIEvent(ev);
	}

	// ---- the numbers on the stats page ----
	void Refresh(Actor mo)
	{
		int t = Menu.MenuTime();
		if (t - cacheTime < 8) return;
		cacheTime = t;
		BuildBag(mo);
		cDamageTaken = CharInfo.DamageTakenPct(mo);
		RefreshSkills(mo);
		cHealthRegen = CharInfo.HealthRegen(mo);
		cMagickRegen = CharInfo.MagickRegen(mo);
		cls = CharInfo.ClassOf(mo);
	}

	// how many abilities the class has (16 for Wrath of Cronos' classes, 6 for the Shapeshifter)
	int SkillCount()
	{
		let s = CharInfo.S();
		return (s && skc >= 0) ? s.abCount[skc] : 0;
	}

	void RefreshSkills(Actor mo)
	{
		cls = CharInfo.ClassOf(mo);
		skc = CharInfo.SkillClassOf(mo);
		for (int i = 0; i < 4; i++) slotAb[i] = mo.CountInv(String.Format("SkillSlot%d", i + 1));
		if (skc < 0) return;
		let s = CharInfo.S();
		for (int a = 0; a < 16; a++)
		{
			bool real = a < s.abCount[skc];
			nodeRank[a] = real ? mo.CountInv(s.abItem[skc * 16 + a]) : 0;
			nodeBlock[a] = real ? CharInfo.RankBlock(mo, skc, a) : "";
		}
		if (cls >= 0 && (Menu.MenuTime() - keyTime > 70 || keyTime == 0))
		{
			keyTime = Menu.MenuTime();
			String names[] = { "abil1", "abil2", "abil3", "abil4" };
			String fall[] = { "1", "2", "3", "4" };
			for (int i = 0; i < 4; i++) slotKey[i] = Keyname(names[i], fall[i]);
		}
	}

	TextureID PortraitFor(Actor mo)
	{
		String names[] = { "FITEFACE", "CLERFACE", "MAGEFACE", "HUNTFACE", "NECRFACE", "ASSNFACE" };
		if (cls >= 0) return Tex(names[cls]);
		let sm = ShapeshifterPlayer(mo);
		if (sm)
		{
			let f = sm.CurForm();
			if (f)
			{
				String idle = f.idle.Length() > 0 ? f.idle.Left(1) : "A";
				TextureID t = Tex(f.sprite .. idle .. "1");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "2A8");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "0");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "1D1");
				if (t.IsValid()) return t;
			}
		}
		TextureID tex; bool fl; Vector2 sc;
		State st = mo.SpawnState;
		if (st) [tex, fl, sc] = st.GetSpriteTexture(0);
		return tex;
	}

	// ---- drawing ----
	override void Drawer()
	{
		BeginFrame();
		let mo = Me();
		// the stone: the whole screen, shaded at the edges by the frame of the window
		Stone(tStone, 0, -oy, vw, vh, 0.45, 32.);
		if (!mo) return;
		Refresh(mo);
		tipTitle = ""; tipText = "";
		double x0 = (vw - CW) / 2.;
		// the window
		Panel(x0 - 5, 3, CW + 10, 234, 0.55);
		Frame(x0 - 6, 2, CW + 12, 236, 4.);
		DrawHeader(mo, x0, 8);
		DrawTabs(mo, x0, 47);
		switch (page)
		{
		case PG_STATS: DrawStats(mo, x0, TOPY); break;
		case PG_SKILLS: DrawSkills(mo, x0, TOPY); break;
		case PG_PATH: DrawPath(mo, x0, TOPY); break;
		case PG_ALCHEMY: DrawAlchemy(mo, x0, TOPY); break;
		case PG_EQUIP: DrawEquip(mo, x0, TOPY); break;
		}
		DrawFooter(x0, 209);
	}

	// ---- the header: portrait, name, level and the vitals ----
	void DrawHeader(Actor mo, double x, double y)
	{
		let s = CharInfo.S();
		// portrait in a little frame
		Stone(tMetal, x + 2, y, 34, 34, 0.25, 16.);
		Bevel(x + 2, y, 34, 34, false);
		Rect(0x000000, 0.55, x + 5, y + 3, 28, 28);
		Portrait(DollTexture(mo), x + 19, y + 17, 27, 27);
		Box(0xb08a3c, 1.0, x + 4, y + 2, 30, 30, 0.7);
		// name line
		String who = PlayerPawn.GetPrintableDisplayName(mo.GetClass());
		let sm = ShapeshifterPlayer(mo);
		String clsLine = cls >= 0 ? s.clsColor[cls] .. s.clsName[cls] : who;
		Text(SmallFont, Font.CR_WHITE, x + 42, y + 0.5, String.Format("Level %d  %s", mo.CountInv("Level"), clsLine), 0.95, true);
		// path
		String pathLine = "";
		int p = CharInfo.PathOf(mo, cls);
		if (p >= 0) pathLine = "Path of the " .. s.spName[cls * 3 + p];
		else if (cls >= 0 && mo.CountInv("Level") >= 15 && mo.CountInv("SpecChosen") < 1) pathLine = "\cfA path is available!";
		else if (cls >= 0) pathLine = String.Format("Path chosen at level 15");
		else if (sm && sm.CurForm()) pathLine = String.Format("In the shape of the %s", sm.CurForm().name);
		Text(SmallFont, Font.CR_GOLD, x + 42, y + 13, pathLine, 0.7, true);
		// experience
		let xp = mo.FindInventory("XP");
		double xpMax = xp ? xp.MaxAmount : 1;
		double xpNow = mo.CountInv("XP");
		Bar(x + 42, y + 23, 190, 10, xpNow / max(1., xpMax), 0x3a68b8);
		Text(SmallFont, Font.CR_WHITE, x + 46, y + 24.5, String.Format("Experience %d / %d", int(xpNow), int(xpMax)), 0.6, true);
		// the vitals, to the right: health, magick, the two manas
		double bx = x + CW - 158, by = y;
		VitalBar(bx, by, "Health", mo.health, mo.CountInv("CurrentMaxHealth") > 0 ? mo.CountInv("CurrentMaxHealth") : mo.GetMaxHealth(), 0xc03020);
		let mp = mo.FindInventory("MP");
		VitalBar(bx, by + 9, "Magick", mo.CountInv("MP"), mp ? mp.MaxAmount : 0, 0xd0b030);
		let m1 = mo.FindInventory("Mana1"); let m2 = mo.FindInventory("Mana2");
		VitalBar(bx, by + 18, "Blue", mo.CountInv("Mana1"), m1 ? m1.MaxAmount : 0, 0x3050d0);
		VitalBar(bx, by + 27, "Green", mo.CountInv("Mana2"), m2 ? m2.MaxAmount : 0, 0x30a040);
		Rule(x, y + 38, CW);
	}

	void VitalBar(double x, double y, String label, double now, double max, Color col)
	{
		Text(SmallFont, Font.CR_GRAY, x, y, label, 0.65, true);
		Bar(x + 38, y + 0.5, 76, 7, now / max(1., max), col);
		TextR(SmallFont, Font.CR_WHITE, x + 158, y, String.Format("%d/%d", int(now), int(max)), 0.65);
	}

	// ---- the tabs ----
	void DrawTabs(Actor mo, double x, double y)
	{
		String names[] = { "Stats", "Skills", "Path", "Alchemy", "Equipment" };
		double w = CW / PG_COUNT;
		for (int i = 0; i < PG_COUNT; i++)
		{
			double tx = x + i * w;
			bool on = (page == i);
			bool over = Over(tx, y, w - 2, 16);
			Stone(on ? tGold : tMetal, tx, y, w - 2, 16, on ? 0.35 : (over ? 0.12 : 0.45), 16.);
			Bevel(tx, y, w - 2, 16, on || over);
			if (on) Box(0xfff0a0, 0.9, tx, y, w - 2, 16, 0.7);
			String label = names[i];
			int badge = 0;
			if (i == PG_STATS) badge = mo.CountInv("LvlUpPoints");
			else if (i == PG_SKILLS && skc >= 0) badge = mo.CountInv("LvlUp");
			else if (i == PG_PATH && cls >= 0 && mo.CountInv("Level") >= 15 && mo.CountInv("SpecChosen") < 1) badge = 1;
			TextC(SmallFont, on ? Font.CR_YELLOW : Font.CR_WHITE, tx + (w - 2) / 2. - (badge > 0 ? 5 : 0), y + 4, label, 0.8);
			if (badge > 0)
			{
				double bw = 9 + (badge > 9 ? 4 : 0);
				double bxx = tx + w - 2 - bw - 3;
				Rect(0xa01010, 1.0, bxx, y + 3, bw, 10);
				Bevel(bxx, y + 3, bw, 10, true);
				TextC(SmallFont, Font.CR_WHITE, bxx + bw / 2., y + 4.2, i == PG_PATH ? "!" : String.Format("%d", badge), 0.6);
			}
			Hit(tx, y, w - 2, 16, ID_TAB, i);
		}
	}

	// (the footer is the toolkit's: WindowUI.zs)

	// ============================================================ the stats page ============================================================
	String StatHint(int i)
	{
		switch (i)
		{
		case 0: return "Melee damage, carry";
		case 1: return "Speed, jump, ranged";
		case 2: return cls >= 0 ? String.Format("+%d health per point", CharInfo.HpPer(cls)) : "Maximum health";
		case 3: return cls >= 0 ? String.Format("+%d magick per point", CharInfo.MagPer(cls)) : "Magick, alchemy, xp";
		case 4: return "Mana, magic damage";
		}
		return "Pets, shop prices";
	}

	void DrawStats(Actor mo, double x, double y)
	{
		let s = CharInfo.S();
		int pts = mo.CountInv("LvlUpPoints");
		double lw = 252;
		Panel(x, y, lw, PAGEH);
		// header strip of the list
		Text(SmallFont, Font.CR_GOLD, x + 8, y + 4, "Attributes", 0.9, true);
		String pl = pts > 0 ? String.Format("%d point%s left", pts, pts == 1 ? "" : "s") : "no points left";
		Rect(pts > 0 ? 0x6a5010 : 0x202020, 0.8, x + lw - 112, y + 3, 106, 12);
		Box(pts > 0 ? 0xe0c050 : 0x504030, 0.9, x + lw - 112, y + 3, 106, 12, 0.6);
		TextC(SmallFont, pts > 0 ? Font.CR_YELLOW : Font.CR_DARKGRAY, x + lw - 59, y + 4.5, pl, 0.65);
		Rule(x + 4, y + 17, lw - 8);
		String icons[] = { "ARTIMB", "ARTISPRT", "ARTISHLD", "ARTIVISI", "ARTIDFBA", "ARTISERV" };
		for (int i = 0; i < 6; i++)
		{
			double ry = y + 20 + i * 20;
			bool sel = (selStat == i);
			bool over = Over(x + 3, ry, lw - 6, 19);
			Stone(tStoneDark, x + 3, ry, lw - 6, 19, sel ? 0.1 : (over ? 0.25 : 0.5), 16.);
			Bevel(x + 3, ry, lw - 6, 19, sel || over);
			if (sel) Box(0xe0c050, 0.9, x + 3, ry, lw - 6, 19, 0.7);
			Pic(Tex(icons[i]), x + 15, ry + 9.5, 16, 16);
			String nm = CharInfo.StatName(i);
			Text(SmallFont, sel ? Font.CR_YELLOW : Font.CR_WHITE, x + 28, ry + 1, nm, 0.8, true);
			Text(SmallFont, Font.CR_GRAY, x + 28, ry + 10.5, StatHint(i), 0.65, true);
			// the value, right-aligned before the buttons
			TextR(SmallFont, Font.CR_YELLOW, x + 164, ry + 4.5, String.Format("%d", mo.CountInv(nm)), 1.0);
			bool can = pts > 0;
			Button(x + 169, ry + 2, 36, 15, "+1", ID_STAT1, i, can, Font.CR_GREEN, 0.8);
			Button(x + 208, ry + 2, 36, 15, can ? String.Format("+%d", min(5, pts)) : "+5", ID_STAT5, i, can, Font.CR_GREEN, 0.8);
			Hit(x + 3, ry, 168, 19, ID_STAT, i);
			if (over || (sel && tipTitle == ""))
			{
				String d = s.statDesc[i];
				int nl = d.IndexOf("\n");
				tipTitle = nm;
				tipText = nl >= 0 ? d.Mid(nl + 1) : d;
			}
		}
		// the right side: what the numbers add up to
		double rx = x + lw + 6, rw = CW - lw - 6;
		Panel(rx, y, rw, PAGEH);
		Text(SmallFont, Font.CR_GOLD, rx + 8, y + 4, "Combat", 0.9, true);
		Rule(rx + 4, y + 17, rw - 8);
		double ly = y + 21;
		StatLine(rx, ly, rw, "ARTIPROT", "Damage reduction", String.Format("%d%%", 100 - cDamageTaken), 0); ly += 20;
		StatLine(rx, ly, rw, "", "Health regen.", String.Format("%.1f/5s", cHealthRegen), 1); ly += 15;
		StatLine(rx, ly, rw, "", "Magick regen.", String.Format("%.1f/5s", cMagickRegen), 1); ly += 15;
		StatLine(rx, ly, rw, "", "Move speed", String.Format("%.2f", mo.Speed), 1); ly += 15;
		double jz = 0; let pp = PlayerPawn(mo); if (pp) jz = pp.JumpZ;
		StatLine(rx, ly, rw, "", "Jump height", String.Format("%.1f", jz), 1); ly += 15;
		StatLine(rx, ly, rw, "", "Armour class", String.Format("%d", mo.CountInv("ArmourCount")), 1);
	}

	// ============================================================ the skills page ============================================================
	// The tree: columns = how many abilities must be learned before it (its depth), rows = which branch. Built from the abilities' own requirements.
	int treeCls;
	int treeDepth[16], treeRow[16], treePre1[16], treePre2[16];
	int treeCols, treeRows;

	void BuildTree(int c)
	{
		let s = CharInfo.S();
		treeCls = c;
		int n = s.abCount[c];
		for (int a = 0; a < 16; a++)
		{
			treeDepth[a] = 0; treeRow[a] = 0; treePre1[a] = -1; treePre2[a] = -1;
			if (a >= n) continue;
			// (a requirement of the form "A|B|C", any one of several, is drawn as a root: the skill's own text asks only for skill points)
			String p1 = s.abPre1[c * 16 + a], p2 = s.abPre2[c * 16 + a];
			for (int b = 0; b < n; b++)
			{
				if (p1 != "" && s.abItem[c * 16 + b] ~== p1) treePre1[a] = b;
				if (p2 != "" && s.abItem[c * 16 + b] ~== p2) treePre2[a] = b;
			}
		}
		for (int pass = 0; pass < 16; pass++)
			for (int a = 0; a < n; a++)
			{
				if (treePre1[a] >= 0) treeDepth[a] = max(treeDepth[a], treeDepth[treePre1[a]] + 1);
				if (treePre2[a] >= 0) treeDepth[a] = max(treeDepth[a], treeDepth[treePre2[a]] + 1);
			}
		treeCols = 1;
		for (int a = 0; a < n; a++) treeCols = max(treeCols, treeDepth[a] + 1);
		int taken[160];
		for (int i = 0; i < 160; i++) taken[i] = 0;
		treeRows = 1;
		for (int d = 0; d < treeCols; d++)
			for (int a = 0; a < n; a++)
			{
				if (treeDepth[a] != d) continue;
				int want = treePre1[a] >= 0 ? treeRow[treePre1[a]] : 0;
				while (want < 9 && taken[d * 10 + want] != 0) want++;
				taken[d * 10 + want] = 1;
				treeRow[a] = want;
				treeRows = max(treeRows, want + 1);
			}
	}

	String Keyname(String cmd, String fallback)
	{
		int k1, k2;
		[k1, k2] = Bindings.GetKeysForCommand(cmd);
		if (k1 == 0) return fallback;
		return KeyBindings.NameKeys(k1, 0, false);
	}

	// the text of an ability without its first line (that line is its name)
	String AbilityText(String d)
	{
		int nl = d.IndexOf("\n");
		return nl >= 0 ? d.Mid(nl + 1) : d;
	}

	// an ability's text taken apart: what it costs (or "Passive"), what it needs, and what it does
	void SplitDesc(String d, out String cost, out String reqs, out String body)
	{
		cost = ""; reqs = ""; body = "";
		Array<String> ln;
		d.Split(ln, "\n");
		for (int i = 1; i < ln.Size(); i++)
		{
			String l = ln[i];
			l.StripRight();
			if (l.Left(11) ~== "Magick Cost" || l ~== "Passive") cost = l;
			else if (l.Left(8) ~== "Requires") reqs = l;
			else if (l != "") body = body == "" ? l : body .. " " .. l;
		}
	}

	void DrawSkills(Actor mo, double x, double y)
	{
		let s = CharInfo.S();
		if (skc < 0)
		{
			Panel(x, y, CW, PAGEH);
			TextC(SmallFont, Font.CR_GOLD, x + CW / 2., y + 50, "No abilities for this class", 1.0);
			Para(SmallFont, Font.CR_GRAY, x + 40, y + 72, CW - 80, "This character has no skill trees.", 0.65, 4);
			return;
		}
		if (treeCls != skc) BuildTree(skc);
		int nAb = s.abCount[skc];
		bool passives = (skc == CharInfo.SHAPE_CLS);        // the Shapeshifter's skills all work by themselves: there is nothing to put on an ability key
		selNode = clamp(selNode, 0, nAb - 1);
		int skillPts = mo.CountInv("LvlUp");
		double lw = 212;
		Panel(x, y, lw, PAGEH);
		Text(SmallFont, Font.CR_GOLD, x + 8, y + 4, "Abilities", 0.9, true);
		String pl = skillPts > 0 ? String.Format("%d point%s", skillPts, skillPts == 1 ? "" : "s") : "no points";
		TextR(SmallFont, skillPts > 0 ? Font.CR_YELLOW : Font.CR_DARKGRAY, x + lw - 8, y + 5, pl, 0.7);
		Rule(x + 4, y + 17, lw - 8);
		// the tree
		double tx0 = x + 4, ty0 = y + 20, tw = lw - 8, th = PAGEH - 24;
		double colW = tw / treeCols, rowH = th / treeRows;
		double ns = min(24., min(rowH - 3., colW - 12.));
		for (int a = 0; a < nAb; a++)
		{
			double nx = tx0 + colW * (treeDepth[a] + 0.5), ny = ty0 + rowH * (treeRow[a] + 0.5);
			for (int q = 0; q < 2; q++)
			{
				int pre = q == 0 ? treePre1[a] : treePre2[a];
				if (pre < 0) continue;
				double px0 = tx0 + colW * (treeDepth[pre] + 0.5), py0 = ty0 + rowH * (treeRow[pre] + 0.5);
				bool met = mo.CountInv(s.abItem[skc * 16 + pre]) >= s.abPreRank[skc * 16 + a];
				Screen.DrawThickLine((px0 + ns / 2.) * px, (py0 + oy) * px, (nx - ns / 2.) * px, (ny + oy) * px, max(1., 1.3 * px / 4.5), met ? 0xe0c050 : 0x6a5a40, met ? 255 : 170);
			}
		}
		for (int a = 0; a < nAb; a++)
		{
			int k = skc * 16 + a;
			double nx = tx0 + colW * (treeDepth[a] + 0.5), ny = ty0 + rowH * (treeRow[a] + 0.5);
			int rank = nodeRank[a];
			bool can = nodeBlock[a] == "";
			bool over = Over(nx - ns / 2., ny - ns / 2., ns, ns);
			bool sel = (selNode == a);
			Rect(0x000000, 0.7, nx - ns / 2. - 1, ny - ns / 2. - 1, ns + 2, ns + 2);
			TextureID ic = Tex(s.abIcon[k]);
			if (rank > 0 || can) Pic(ic, nx, ny, ns, ns); else PicGrey(ic, nx, ny, ns, ns, 0.55);
			Box(sel ? 0xfff0a0 : (rank > 0 ? 0xb08a3c : 0x4a3c28), 1.0, nx - ns / 2. - 1, ny - ns / 2. - 1, ns + 2, ns + 2, sel ? 1.2 : 0.8);
			if (over) Box(0xffffff, 0.7, nx - ns / 2., ny - ns / 2., ns, ns, 0.6);
			// the rank in the corner, a small green plus when it can be raised now, the ability key it is on
			// (a badge sized to its own text, inside the frame's lower right corner: the text width is measured, so it is the same at every screen size)
			if (rank > 0)
			{
				String rs = String.Format("%d", rank);
				double rw2 = TWidth(SmallFont, rs, 0.7) + 2.6, rh2 = SmallFont.GetHeight() * TSc(0.7) + 1.6;
				double bx = nx + ns / 2. - rw2, by = ny + ns / 2. - rh2;
				Rect(0x000000, 0.85, bx, by, rw2, rh2);
				Box(0xb08a3c, 0.9, bx, by, rw2, rh2, 0.4);
				Text(SmallFont, rank >= 10 ? Font.CR_GREEN : Font.CR_YELLOW, bx + 1.3, by + 0.8, rs, 0.7, false);
			}
			if (can) TextR(SmallFont, Font.CR_GREEN, nx + ns / 2. + 1.5, ny - ns / 2. - 2.5, "+", 0.9);
			for (int i = 0; i < 4 && !passives; i++) if (slotAb[i] == a) { Rect(0x205080, 0.9, nx - ns / 2. - 1, ny - ns / 2. - 1, 8, 8); TextC(SmallFont, Font.CR_WHITE, nx - ns / 2. + 3, ny - ns / 2. - 1, String.Format("%d", i + 1), 0.5, false); break; }
			Hit(nx - ns / 2., ny - ns / 2., ns, ns, ID_NODE, a);
			if (over) { tipTitle = String.Format("%s  -  rank %d of 10", s.abName[k], rank); tipText = AbilityText(s.abDesc[k]); }
		}
		// the detail panel: the chosen ability
		double rx = x + lw + 6, rw = CW - lw - 6;
		int k = skc * 16 + selNode;
		Panel(rx, y, rw, PAGEH);
		int rank = nodeRank[selNode];
		Rect(0x000000, 0.6, rx + 5, y + 5, 34, 34);
		Pic(Tex(s.abIcon[k]), rx + 22, y + 22, 32, 32);
		Box(0xb08a3c, 1.0, rx + 5, y + 5, 34, 34, 0.8);
		Text(SmallFont, Font.CR_GOLD, rx + 44, y + 5, s.abName[k], 0.8, true);
		Text(SmallFont, rank >= 10 ? Font.CR_GREEN : (rank > 0 ? Font.CR_YELLOW : Font.CR_GRAY), rx + 44, y + 15.5, rank > 0 ? String.Format("Rank %d of 10", rank) : "Not learned yet", 0.65, true);
		for (int r = 0; r < 10; r++) { Rect(r < rank ? 0xe0c050 : 0x302818, 1.0, rx + 44 + r * 8.6, y + 28, 7.5, 5); Bevel(rx + 44 + r * 8.6, y + 28, 7.5, 5, false, 0.4); }
		Rule(rx + 4, y + 41, rw - 8);
		String cost, reqs, body;
		SplitDesc(s.abDesc[k], cost, reqs, body);
		double ty = y + 44;
		if (cost != "") { int n = Para(SmallFont, Font.CR_GOLD, rx + 6, ty, rw - 12, cost, 0.65, 2, 7.); ty += n * 7. + 0.4; }
		if (reqs != "")
		{
			int need = s.abPreRank[k];
			bool ok = (s.abPts[k] <= mo.CountInv("SkillPoint")) && (s.abPre1[k] == "" || CharInfo.PreMet(mo, s.abPre1[k], need)) && (s.abPre2[k] == "" || CharInfo.PreMet(mo, s.abPre2[k], need));
			int n = Para(SmallFont, ok ? Font.CR_GREEN : Font.CR_RED, rx + 6, ty, rw - 12, reqs, 0.65, 2, 7.);
			ty += n * 7. + 1.;
		}
		Para(SmallFont, Font.CR_WHITE, rx + 6, ty, rw - 12, body, 0.65, 8, 7.);
		String blk = nodeBlock[selNode];
		bool can2 = blk == "";
		if (blk != "" && blk.Left(5) != "Needs") Para(SmallFont, Font.CR_ORANGE, rx + 6, y + PAGEH - 29, rw - 12, blk, 0.6, 1, 7.);
		Button(rx + 5, y + PAGEH - 18, 74, 14, can2 ? "Rank up" : (rank >= 10 ? "Maxed" : "Locked"), ID_RANK, selNode, can2, Font.CR_GREEN, 0.8);
		// the four ability keys: click one to put the chosen ability on it (the Shapeshifter's skills are all passive: nothing to put on a key)
		if (passives) Text(SmallFont, Font.CR_GRAY, rx + 83, y + PAGEH - 14.5, "Passive: always at work", 0.6, true);
		for (int i = 0; i < 4 && !passives; i++)
		{
			double sx = rx + 83 + i * 26, sy = y + PAGEH - 18;
			int ab = slotAb[i];
			bool over = Over(sx, sy, 24, 14);
			Stone(tMetal, sx, sy, 24, 14, over ? 0.08 : 0.4, 16.);
			Bevel(sx, sy, 24, 14, over);
			if (ab == selNode) Box(0xe0c050, 0.9, sx, sy, 24, 14, 0.7);
			Text(SmallFont, Font.CR_GOLD, sx + 2.5, sy + 3, slotKey[i], 0.55, true);
			Pic(Tex(s.abIcon[cls * 16 + clamp(ab, 0, 15)]), sx + 16.5, sy + 7, 11, 11);
			Hit(sx, sy, 24, 14, ID_SLOT, i + 1);
			if (over) { tipTitle = String.Format("Ability key %d: %s", i + 1, s.abName[cls * 16 + clamp(ab, 0, 15)]); tipText = String.Format("Click to put %s on this key (the key that casts it in the game).", s.abName[cls * 16 + selNode]); }
		}
	}

	// ============================================================ the path page ============================================================
	// three cards (name, the three perk pictures, a button) and one detail panel for the path under the pointer or selected
	int pendingPath;
	int pendingTime;

	void DrawPath(Actor mo, double x, double y)
	{
		let s = CharInfo.S();
		if (cls < 0)
		{
			Panel(x, y, CW, PAGEH);
			TextC(SmallFont, Font.CR_GOLD, x + CW / 2., y + 50, "No paths for this class", 1.0);
			Para(SmallFont, Font.CR_GRAY, x + 40, y + 72, CW - 80, "The three paths (specialisations) belong to Wrath of Cronos' six classes.", 0.65, 3);
			return;
		}
		int chosen = CharInfo.PathOf(mo, cls);
		bool open = chosen < 0 && mo.CountInv("Level") >= 15;
		if (selPath < 0 || selPath > 2) selPath = max(0, chosen);
		if (chosen >= 0 && selPath != chosen) selPath = chosen;
		double cardW = (CW - 8) / 3., cardH = 44;
		int shown = selPath;
		for (int p = 0; p < 3; p++)
		{
			double cx = x + p * (cardW + 4);
			int pi = cls * 3 + p;
			bool mine = (chosen == p);
			bool over = Over(cx, y, cardW, cardH);
			if (over) shown = p;
			Panel(cx, y, cardW, cardH, mine ? 0.22 : (chosen >= 0 ? 0.62 : (over || selPath == p ? 0.3 : 0.45)));
			if (mine) Box(0xfff0a0, 1.0, cx, y, cardW, cardH, 1.0);
			else if ((over || selPath == p) && chosen < 0) Box(0xe0c050, 0.8, cx, y, cardW, cardH, 0.8);
			TextC(SmallFont, Font.CR_WHITE, cx + cardW / 2., y + 3, s.spName[pi], 0.9);
			for (int k = 0; k < 3; k++) Pic(Tex(s.pkIcon[pi * 3 + k]), cx + cardW / 2. + (k - 1) * 24, y + 19.5, 17, 17);
			String lab = mine ? "Your path" : (chosen >= 0 ? "" : (open ? (pendingPath == p && Menu.MenuTime() - pendingTime < 140 ? "Click to confirm" : "Choose") : "Level 15"));
			bool can = open && !mine;
			if (lab != "") Button(cx + 14, y + 30, cardW - 28, 12, lab, ID_PATH, p, can, mine ? Font.CR_GOLD : Font.CR_GREEN, 0.7);
			Hit(cx, y, cardW, cardH - 14, ID_PICK, p);
		}
		// the detail panel
		int pi = cls * 3 + shown;
		double dy = y + cardH + 4, dh = PAGEH - cardH - 4;
		Panel(x, dy, CW, dh);
		Text(SmallFont, Font.CR_WHITE, x + 8, dy + 3, s.spName[pi], 0.9, true);
		Para(SmallFont, Font.CR_GRAY, x + 100, dy + 3.5, CW - 108, s.spDesc[pi * 4], 0.6, 2, 6.6);
		Rule(x + 4, dy + 20, CW - 8);
		for (int k = 0; k < 3; k++)
		{
			double py = dy + 22 + k * 21;
			Rect(0x000000, 0.45, x + 6, py, 22, 22);
			Pic(Tex(s.pkIcon[pi * 3 + k]), x + 17, py + 11, 20, 20);
			Box(0xb08a3c, 0.8, x + 6, py, 22, 22, 0.6);
			Text(SmallFont, Font.CR_GOLD, x + 33, py, s.pkName[pi * 3 + k], 0.7, true);
			Para(SmallFont, Font.CR_WHITE, x + 33, py + 7.5, CW - 42, AbilityText(s.spDesc[pi * 4 + 1 + k]), 0.6, 2, 6.6);
		}
	}

	// ============================================================ the alchemy page ============================================================
	void DrawAlchemy(Actor mo, double x, double y)
	{
		let s = CharInfo.S();
		Panel(x, y, CW, PAGEH);
		Text(SmallFont, Font.CR_GOLD, x + 8, y + 4, "Alchemy", 0.9, true);
		TextR(SmallFont, Font.CR_GRAY, x + CW - 8, y + 5.5, "Click two flasks, then mix them.  Wisdom raises the chance.", 0.6);
		Rule(x + 4, y + 17, CW - 8);
		// the flasks (as many as the data has: 12 in Wrath of Cronos 7.1.0)
		int nf = s.flCount;
		double fw = min(35., (CW - 8) / nf);
		double fx0 = x + (CW - fw * nf) / 2.;
		for (int f = 0; f < nf; f++)
		{
			double fx = fx0 + f * fw;
			int have = mo.CountInv(s.flItem[f]);
			bool over = Over(fx, y + 20, fw - 2, 36);
			bool sel = (f == flaskA || f == flaskB);
			Stone(tStoneDark, fx, y + 20, fw - 2, 36, sel ? 0.1 : (over || f == selFlask ? 0.28 : 0.5), 16.);
			if (f == selFlask && !over) Box(0x909090, 0.8, fx + 1, y + 21, fw - 4, 34, 0.5);
			Bevel(fx, y + 20, fw - 2, 36, sel || over);
			if (sel) Box(0xe0c050, 1.0, fx, y + 20, fw - 2, 36, 0.9);
			TextureID ft = Tex(s.flIcon[f]);
			if (have > 0) Pic(ft, fx + (fw - 2) / 2., y + 32, 15, 22); else PicGrey(ft, fx + (fw - 2) / 2., y + 32, 15, 22, 0.35);
			TextC(SmallFont, have > 0 ? Font.CR_WHITE : Font.CR_DARKGRAY, fx + (fw - 2) / 2., y + 45, String.Format("%d", have), 0.65);
			if (f == flaskA) Text(SmallFont, Font.CR_YELLOW, fx + 2, y + 20.5, "A", 0.6, true);
			if (f == flaskB) Text(SmallFont, Font.CR_YELLOW, fx + 2, y + 20.5, "B", 0.6, true);
			Hit(fx, y + 20, fw - 2, 36, ID_FLASK, f);
			if (over) { tipTitle = s.flName[f] .. " flask"; tipText = have > 0 ? String.Format("You carry %d. Click to use it as the first (then the second) flask of a mix.", have) : "You do not carry one of these."; }
		}
		// the mix
		double my0 = y + 60;
		Rect(0x000000, 0.35, x + 6, my0, CW - 12, 26);
		String na = flaskA >= 0 ? s.flName[flaskA] : "?", nb = flaskB >= 0 ? s.flName[flaskB] : "?";
		Text(SmallFont, Font.CR_WHITE, x + 12, my0 + 2, na .. " + " .. nb, 0.75, true);
		int chance = 0, res = -1;
		if (flaskA >= 0 && flaskB >= 0) { chance = s.flChance[flaskA * nf + flaskB]; res = s.flMix[flaskA * nf + flaskB]; }
		bool enough = flaskA >= 0 && flaskB >= 0 && mo.CountInv(s.flItem[flaskA]) >= (flaskA == flaskB ? 2 : 1) && mo.CountInv(s.flItem[flaskB]) >= 1;
		String outTxt = "";
		if (flaskA >= 0 && flaskB >= 0)
		{
			if (chance > 0) outTxt = String.Format("makes a %s flask, %d%% chance", s.flName[res], chance);
			else outTxt = "these two do not mix";
		}
		else outTxt = "choose two flasks";
		Text(SmallFont, chance > 0 ? Font.CR_GREEN : Font.CR_GRAY, x + 12, my0 + 13, outTxt, 0.65, true);
		if (res >= 0 && chance > 0) Pic(Tex(s.flIcon[res]), x + CW - 118, my0 + 13, 12, 20);
		Button(x + CW - 100, my0 + 4, 88, 17, enough && chance > 0 ? "Mix" : (flaskA >= 0 && flaskB >= 0 && !enough ? "Not enough" : "Mix"), ID_MIX, 0, enough && chance > 0, Font.CR_GREEN, 0.8);
		// the recipes that work, as little pictures: flask + flask = flask, and the chance
		double ry0 = y + 90;
		Text(SmallFont, Font.CR_GOLD, x + 8, ry0 - 1, "Recipes", 0.65, true);
		double cellW = 56, cellH = 11.4;
		int n = 0;
		for (int a = 0; a < nf; a++)
			for (int b = a; b < nf; b++)
			{
				int c = s.flChance[a * nf + b];
				if (c <= 0) continue;
				int col = n % 7, row = n / 7;
				if (row > 3) continue;
				double rx = x + 8 + col * cellW, ry = ry0 + 7 + row * cellH;
				bool pickRow = (a == flaskA && b == flaskB) || (a == flaskB && b == flaskA);
				bool over = Over(rx - 1, ry - 0.5, cellW - 1, cellH);
				if (pickRow) Rect(0xe0c050, 0.3, rx - 1, ry - 0.5, cellW - 1, cellH);
				else if (over) Rect(0xffffff, 0.12, rx - 1, ry - 0.5, cellW - 1, cellH);
				Pic(Tex(s.flIcon[a]), rx + 3.5, ry + 5, 7, 10.5);
				Text(SmallFont, Font.CR_GRAY, rx + 8.5, ry + 1.5, "+", 0.5);
				Pic(Tex(s.flIcon[b]), rx + 17, ry + 5, 7, 10.5);
				Text(SmallFont, Font.CR_GRAY, rx + 22, ry + 1.5, "=", 0.5);
				Pic(Tex(s.flIcon[s.flMix[a * nf + b]]), rx + 31, ry + 5, 7, 10.5);
				Text(SmallFont, c >= 50 ? Font.CR_GREEN : (c >= 25 ? Font.CR_YELLOW : Font.CR_ORANGE), rx + 37, ry + 1.5, String.Format("%d%%", c), 0.5);
				Hit(rx - 1, ry - 0.5, cellW - 1, cellH, ID_RECIPE, a * nf + b);
				if (over) { tipTitle = String.Format("%s + %s", s.flName[a], s.flName[b]); tipText = String.Format("Makes a %s flask, %d%% chance (Wisdom helps). Click to pick these two.", s.flName[s.flMix[a * nf + b]], c); }
				n++;
			}
	}

	// ============================================================ the equipment page ============================================================
	// What the character wears (8 armour pieces, 2 accessories) and carries. Everything is inventory items (see Equipment.zs); changes are network events.
	// Places: 0-7 armour boxes, 8-9 the accessory boxes, 10 and up the bag.
	Array<int> bagKind, bagArg, bagCount;          // kind: 1 armour piece, 2 accessory, 3 something else
	Array<String> bagName;
	Array<TextureID> bagIcon;
	int bagFirst;                                  // the first row of the bag that is shown
	int selEq;                                     // the place the keyboard has selected
	const SLOT = 26.;

	// armour numbers in display order: 0-3 the left column (head, body, arms, legs), 4-7 the right one (neck, shield, ring, feet)
	int ArmorAt(int c)
	{
		int order[] = { 3, 1, 5, 7, 4, 2, 8, 6 };
		return order[c];
	}

	// the character's front-facing picture: the class' standing sprite, or the current shape of a Shapeshifter
	TextureID DollTexture(Actor mo)
	{
		let sm = ShapeshifterPlayer(mo);
		if (sm)
		{
			let f = sm.CurForm();
			if (f)
			{
				String idle = f.idle.Length() > 0 ? f.idle.Left(1) : "A";
				TextureID t = Tex(f.sprite .. idle .. "1");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "2A8");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "0");
				if (!t.IsValid()) t = Tex(f.sprite .. idle .. "1D1");
				if (t.IsValid()) return t;
			}
		}
		TextureID tex; bool fl; Vector2 sc;
		State st = mo.SpawnState;
		if (st) [tex, fl, sc] = st.GetSpriteTexture(0);
		return tex;
	}

	// what the bag holds: the armour pieces, the accessories, then everything else that sits on the item bar (rebuilt a few times a second)
	void BuildBag(Actor mo)
	{
		bagKind.Clear(); bagArg.Clear(); bagName.Clear(); bagIcon.Clear(); bagCount.Clear();
		for (int n = 1; n <= 11; n++)
		{
			if (n == 9) continue;
			String cn = String.Format("Armour%d", n);
			int have = mo.CountInv(cn);
			if (have < 1) continue;
			let it = mo.FindInventory(cn);
			TextureID ic = it ? it.Icon : Tex(n == 10 ? "ARTISHL1" : (n == 11 ? "ARTISHD2" : String.Format("ARTIAMR%d", n)));
			bagKind.Push(1); bagArg.Push(n); bagName.Push(EquipInfo.ArmorName(n)); bagIcon.Push(ic); bagCount.Push(have);
		}
		for (int a = 1; a <= 13; a++)
		{
			if (mo.CountInv(EquipInfo.AccItem(a)) < 1) continue;
			bagKind.Push(2); bagArg.Push(a); bagName.Push(EquipInfo.AccName(a)); bagIcon.Push(Tex(EquipInfo.AccImage(a, true))); bagCount.Push(1);
		}
		for (Inventory i = mo.Inv; i; i = i.Inv)
		{
			if (!i.bInvBar || !i.Icon.IsValid()) continue;
			String cn = i.GetClassName();
			bool isArmor = (cn == "Armour10" || cn == "Armour11");
			for (int n = 1; n <= 8; n++) if (cn == String.Format("Armour%d", n)) isArmor = true;
			if (isArmor) continue;
			bagKind.Push(3); bagArg.Push(0); bagName.Push(i.GetTag()); bagIcon.Push(i.Icon); bagCount.Push(i.Amount);
		}
	}

	// doing things: requests to the play side
	void EquipClick(int id, int arg)
	{
		let mo = Me();
		if (!mo) return;
		if (id == ID_ARMOR)
		{
			int n = ArmorAt(arg);
			if (mo.CountInv(String.Format("Armour%d", n)) < 1) { Say(String.Format("You do not carry a %s.", EquipInfo.ArmorName(n))); MenuSound("menu/invalid"); return; }
			EventHandler.SendNetworkEvent("equip_armor", n);
			MenuSound("menu/choose");
		}
		else if (id == ID_ACC)
		{
			// an accessory box: step through the accessories you carry (and "none")
			int slot = arg;
			int curAcc = EquipInfo.AccIn(mo, slot), other = EquipInfo.AccIn(mo, 3 - slot);
			int next = curAcc;
			for (int k = 1; k <= 14; k++)
			{
				int cand = (curAcc + k) % 14;
				if (cand == 0 || (mo.CountInv(EquipInfo.AccItem(cand)) > 0 && cand != other)) { next = cand; break; }
			}
			EventHandler.SendNetworkEvent("equip_acc", slot, next);
			MenuSound("menu/choose");
		}
		else if (id == ID_BAG)
		{
			if (arg < 0 || arg >= bagKind.Size()) return;
			if (bagKind[arg] == 1) { EventHandler.SendNetworkEvent("equip_armor", bagArg[arg]); MenuSound("menu/choose"); }
			else if (bagKind[arg] == 2)
			{
				int a = bagArg[arg];
				int s1 = EquipInfo.AccIn(mo, 1), s2 = EquipInfo.AccIn(mo, 2);
				if (s1 == a) EventHandler.SendNetworkEvent("equip_acc", 1, 0);
				else if (s2 == a) EventHandler.SendNetworkEvent("equip_acc", 2, 0);
				else if (s1 == 0) EventHandler.SendNetworkEvent("equip_acc", 1, a);
				else if (s2 == 0) EventHandler.SendNetworkEvent("equip_acc", 2, a);
				else EventHandler.SendNetworkEvent("equip_acc", 1, a);
				MenuSound("menu/choose");
			}
			else { Say("Use this item from the item bar as usual."); MenuSound("menu/invalid"); }
		}
	}

	// an armour box (c 0-7) at its place
	void ArmorBox(Actor mo, int c, double bx, double by)
	{
		int an = ArmorAt(c);
		int cnt = mo.CountInv(String.Format("Armour%dCount", an));
		let capi = mo.FindInventory(String.Format("Armour%dCount", an));
		int cap = capi ? capi.MaxAmount : 0;
		int have = mo.CountInv(String.Format("Armour%d", an));
		bool worn = cnt > 0;
		bool over = Over(bx, by, SLOT, SLOT);
		bool sel = over || (selEq == c);
		Stone(tStoneDark, bx, by, SLOT, SLOT, sel ? 0.15 : 0.5, 16.);
		Bevel(bx, by, SLOT, SLOT, false);
		Box(worn ? 0xb08a3c : 0x4a3c28, 1.0, bx, by, SLOT, SLOT, 0.8);
		if (sel) Box(0xfff0a0, 1.0, bx - 0.5, by - 0.5, SLOT + 1, SLOT + 1, 0.8);
		TextureID icon = Tex(String.Format("ARTIAMR%d", an));
		if (worn) Pic(icon, bx + SLOT / 2., by + SLOT / 2. - 1.5, SLOT - 6, SLOT - 9);
		else Pic(icon, bx + SLOT / 2., by + SLOT / 2. - 1.5, SLOT - 6, SLOT - 9, have > 0 ? 0.6 : 0.16);
		if (worn && cap > 0)
		{
			// the piece's points as a little bar along the bottom of its box
			Rect(0x000000, 0.8, bx + 2, by + SLOT - 4.5, SLOT - 4, 3);
			Rect(cnt * 3 >= cap ? 0x40c040 : 0xd04030, 1.0, bx + 2, by + SLOT - 4.5, (SLOT - 4) * min(1., cnt / double(cap)), 3);
		}
		if (have > 0) { Rect(0x000000, 0.7, bx + SLOT - 9, by + 1, 8, 7); TextR(SmallFont, Font.CR_GREEN, bx + SLOT - 1.5, by + 0.5, String.Format("%d", have), 0.5, false); }
		Hit(bx, by, SLOT, SLOT, ID_ARMOR, c);
		if (over || selEq == c)
		{
			tipTitle = String.Format("%s (%s)", EquipInfo.ArmorName(an), EquipInfo.ArmorSlot(an));
			tipText = String.Format("Worn: %d of %d points. In your bag: %d. %s", cnt, cap, have, have > 0 ? "Click to wear it (it refills this piece)." : "");
		}
	}

	void DrawEquip(Actor mo, double x, double y)
	{
		// ---- the armour panel: the doll between two columns of boxes ----
		double lw = 168;
		Panel(x, y, lw, PAGEH);
		Text(SmallFont, Font.CR_GOLD, x + 8, y + 4, "Armour", 0.9, true);
		TextR(SmallFont, Font.CR_YELLOW, x + lw - 8, y + 5, String.Format("%d", mo.CountInv("ArmourCount")), 0.8);
		Rule(x + 4, y + 17, lw - 8);
		double cx = x + lw / 2.;
		Rect(0x000000, 0.35, cx - 31, y + 20, 62, 114);
		Box(0x4a3c28, 0.8, cx - 31, y + 20, 62, 114, 0.7);
		TextureID dt = DollTexture(mo);
		double dollH = 104;
		if (dt.IsValid())
		{
			Vector2 sz = TexMan.GetScaledSize(dt);
			double sc = min(dollH / max(1., sz.y), 56. / max(1., sz.x));
			Screen.DrawTexture(dt, false, int((cx - sz.x * sc / 2.) * px + 0.5), int((y + 130 - sz.y * sc) * px + 0.5), DTA_DestWidth, int(sz.x * sc * px), DTA_DestHeight, int(sz.y * sc * px), DTA_LeftOffset, 0, DTA_TopOffset, 0);
		}
		Rect(0x000000, 0.5, cx - 28, y + 131, 56, 3);
		for (int c = 0; c < 8; c++)
		{
			double bx = c < 4 ? x + 6 : x + lw - 6 - SLOT;
			double by = y + 20 + (c % 4) * 30;
			ArmorBox(mo, c, bx, by);
			// the worn piece, little, on the doll where it is worn
			int an = ArmorAt(c);
			if (mo.CountInv(String.Format("Armour%dCount", an)) > 0)
			{
				double dx = cx, dy = y + 80;
				switch (an)
				{
				case 3: dy = y + 34; break;
				case 4: dy = y + 48; break;
				case 1: dy = y + 68; break;
				case 5: dx = cx - 24; dy = y + 80; break;
				case 2: dx = cx + 25; dy = y + 80; break;
				case 8: dx = cx - 25; dy = y + 98; break;
				case 7: dy = y + 104; break;
				case 6: dy = y + 124; break;
				}
				Pic(Tex(String.Format("ARTIAMR%d", an)), dx, dy, 16, 16, 0.9);
			}
		}
		// ---- accessories and the bag ----
		double rx = x + lw + 6, rw = CW - lw - 6;
		Panel(rx, y, rw, PAGEH);
		Text(SmallFont, Font.CR_GOLD, rx + 8, y + 4, "Accessories", 0.9, true);
		Rule(rx + 4, y + 17, rw - 8);
		for (int s = 1; s <= 2; s++)
		{
			double ax = rx + 8 + (s - 1) * (rw / 2. - 4), ay = y + 20;
			int acc = EquipInfo.AccIn(mo, s);
			bool over = Over(ax, ay, SLOT, SLOT);
			bool sel = over || selEq == 7 + s;
			Stone(tStoneDark, ax, ay, SLOT, SLOT, sel ? 0.15 : 0.5, 16.);
			Bevel(ax, ay, SLOT, SLOT, false);
			Box(acc > 0 ? 0xb08a3c : 0x4a3c28, 1.0, ax, ay, SLOT, SLOT, 0.8);
			if (sel) Box(0xfff0a0, 1.0, ax - 0.5, ay - 0.5, SLOT + 1, SLOT + 1, 0.8);
			if (acc > 0) Pic(Tex(EquipInfo.AccImage(acc, mo.CountInv(EquipInfo.AccItem(acc)) > 0)), ax + SLOT / 2., ay + SLOT / 2., SLOT - 6, SLOT - 6);
			else Text(SmallFont, Font.CR_DARKGRAY, ax + 6, ay + 8.5, String.Format("%d", s), 0.8);
			Para(SmallFont, acc > 0 ? Font.CR_WHITE : Font.CR_DARKGRAY, ax + SLOT + 3, ay + 1, rw / 2. - SLOT - 12, acc > 0 ? EquipInfo.AccName(acc) : "empty", 0.55, 3, 6.);
			Hit(ax, ay, SLOT, SLOT, ID_ACC, s);
			if (sel) { tipTitle = String.Format("%s: %s", s == 1 ? "Accessory one" : "Accessory two", EquipInfo.AccName(acc)); tipText = EquipInfo.AccDesc(acc) .. (acc > 0 ? "  Click: next accessory." : ""); }
		}
		Rule(rx + 4, y + 51, rw - 8);
		Text(SmallFont, Font.CR_GOLD, rx + 8, y + 54, "Bag", 0.9, true);
		// the bag: a grid of icons that scrolls by rows
		int cols = int((rw - 16) / 28.);
		int rowsShown = 2;
		int rowsAll = max(1, (bagKind.Size() + cols - 1) / cols);
		bagFirst = clamp(bagFirst, 0, max(0, rowsAll - rowsShown));
		if (bagKind.Size() == 0) Text(SmallFont, Font.CR_DARKGRAY, rx + 10, y + 78, "Nothing in your bag.", 0.7, true);
		for (int r = 0; r < rowsShown; r++)
			for (int cc = 0; cc < cols; cc++)
			{
				int e = (bagFirst + r) * cols + cc;
				if (e >= bagKind.Size()) break;
				double bx = rx + 8 + cc * 28, by = y + 66 + r * 36;
				bool over = Over(bx, by, 26, 26);
				bool sel = over || selEq == 10 + e;
				Stone(tStoneDark, bx, by, 26, 26, sel ? 0.15 : 0.5, 16.);
				Bevel(bx, by, 26, 26, false);
				Box(sel ? 0xfff0a0 : 0x4a3c28, 1.0, bx, by, 26, 26, sel ? 0.9 : 0.7);
				Pic(bagIcon[e], bx + 13, by + 13, 20, 20);
				if (bagKind[e] != 2 && bagCount[e] > 1) { Rect(0x000000, 0.75, bx + 14, by + 17, 11, 8); TextR(SmallFont, Font.CR_WHITE, bx + 25.5, by + 16.5, String.Format("%d", bagCount[e]), 0.5, false); }
				if (bagKind[e] == 2 && (EquipInfo.AccIn(mo, 1) == bagArg[e] || EquipInfo.AccIn(mo, 2) == bagArg[e])) { Rect(0x108020, 0.9, bx + 1, by + 1, 9, 8); TextC(SmallFont, Font.CR_WHITE, bx + 5.5, by + 0.5, "W", 0.5, false); }
				Hit(bx, by, 26, 26, ID_BAG, e);
				if (sel)
				{
					tipTitle = bagName[e] .. ((bagKind[e] == 3 || bagKind[e] == 1) ? String.Format("  x%d", bagCount[e]) : "");
					tipText = bagKind[e] == 1 ? (bagArg[e] >= 10 ? String.Format("Click to spread %d armour points over your pieces.", bagArg[e] == 11 ? 30 : 15) : "Click to wear it.") : (bagKind[e] == 2 ? EquipInfo.AccDesc(bagArg[e]) .. "  Click: wear / take off." : "Use it from the item bar as usual.");
				}
			}
		if (bagFirst > 0) Button(rx + rw - 22, y + 53, 16, 11, "<", ID_BAGSCROLL, -1, true, Font.CR_WHITE, 0.6);
		if (bagFirst + rowsShown < rowsAll) Button(rx + rw - 22, y + 128, 16, 11, ">", ID_BAGSCROLL, 1, true, Font.CR_WHITE, 0.6);
	}

	// one line of the combat panel (big = with a picture)
	void StatLine(double x, double y, double w, String icon, String label, String value, int small)
	{
		if (small == 0)
		{
			Rect(0x000000, 0.35, x + 4, y - 1, w - 8, 19);
			Pic(Tex(icon), x + 14, y + 8.5, 15, 15);
			Text(SmallFont, Font.CR_GRAY, x + 26, y + 0.5, label, 0.65, true);
			Text(SmallFont, Font.CR_YELLOW, x + 26, y + 9, value, 0.9, true);
		}
		else
		{
			Text(SmallFont, Font.CR_GRAY, x + 8, y + 2, label, 0.65, true);
			TextR(SmallFont, Font.CR_WHITE, x + w - 8, y + 2, value, 0.7);
		}
	}
}
