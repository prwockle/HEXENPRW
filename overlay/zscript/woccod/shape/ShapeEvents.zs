// ============================================================================================================
// Shapeshifter: game events (earning shapes, changing shape) and the "choose your shape" menu.
// ============================================================================================================

// ---- play side: everything here runs identically on every machine in co-op ------------------------------
class ShapeHandler : EventHandler
{
	// A Shapeshifter who lands the killing blow on a creature earns that creature's shape.
	override void WorldThingDied(WorldEvent e)
	{
		if (!e.Thing) return;
		// Anything that dies can unlock a shape, but most things unlock nothing: find out first.
		let reg = ShapeRegistry.Get();
		if (!reg) return;
		int id = reg.FormForMonster(e.Thing);
		if (id <= 0) return;

		// Who landed the blow? Wrath of Cronos' own damage often arrives with no damage source at all (its puffs and scripted hits), so look at the source, then the
		// inflictor and its owner, then the creature's last attacker (its target), then a missile or minion of theirs.
		let killer = ShapeshifterPlayer(e.DamageSource);
		if (!killer) killer = ShapeshifterPlayer(e.Inflictor);
		if (!killer && e.Inflictor) killer = ShapeshifterPlayer(e.Inflictor.target);
		if (!killer && !e.DamageSource) killer = ShapeshifterPlayer(e.Thing.target);
		if (!killer && e.DamageSource && e.DamageSource.target) killer = ShapeshifterPlayer(e.DamageSource.target);
		if (!killer && !e.DamageSource && e.Thing.target && e.Thing.target.target) killer = ShapeshifterPlayer(e.Thing.target.target);
		if (!killer || !killer.player) return;

		let led = killer.Ledger();
		if (!led || !led.Learn(id)) return;

		let f = reg.Form(id);
		if (f) killer.A_Print(String.Format("New shape learned: %s", f.name), 4);
	}

	// ---- the disguise skills ---------------------------------------------------------------------------------------------------------------------------------------------------
	// METHOD ACTING and ONE OF US: a creature of the very kind you are wearing the shape of, the first time it sets its eyes on you, may be taken in. Each such creature gets ONE roll
	// per shape (the list `rolled` in the ledger remembers who has had theirs): first One Of Us (10% a rank): it turns on the others and fights at your side; if not, Method Acting
	// (10% a rank): it simply does not attack you (it stands in its idle pose, like a statue, until something hurts it, then it is itself again). Changing shape ends it all
	// (the statues move again and the allies are enemies again) and every creature gets a new roll for the new shape. Bosses are never fooled. Everything here runs on every machine
	// in the same order with the shared random numbers, so a co-op game stays in step.
	// UNOBTRUSIVE (missiles): a creature that looses a missile at you throws it wide. The shot is turned by a random angle up to twice the angle that still hits, so at rank 10
	// half of them miss (a creature's blows and bites miss at the same rate: ShapeshifterPlayer.Dodges).
	Array<Actor> fresh;      // missiles spawned this tic or last: the shooter and the speed are only set after the spawn

	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.Thing;
		if (!t || !t.bMissile) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			let sp = playeringame[i] ? ShapeshifterPlayer(players[i].mo) : null;
			if (sp && sp.CountInv("Unobtrusive") > 0) { fresh.Push(t); return; }
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		fresh.Clear();
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			let sp = playeringame[i] ? ShapeshifterPlayer(players[i].mo) : null;
			let led = sp ? sp.Ledger() : null;
			if (led) { led.rolled.Clear(); led.fooled.Clear(); led.allied.Clear(); led.actForm = led.current; }
		}
	}

	// the creature has been hurt: a creature that was standing still because of Method Acting is itself again (and has had its roll)
	override void WorldThingDamaged(WorldEvent e)
	{
		let t = e.Thing;
		if (!t || t.player || !t.bIsMonster) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			let sp = playeringame[i] ? ShapeshifterPlayer(players[i].mo) : null;
			let led = sp ? sp.Ledger() : null;
			if (!led) continue;
			int k = led.fooled.Find(t);
			if (k < led.fooled.Size()) { led.fooled.Delete(k); if (t.tics == -1) t.tics = 1; }       // (a creature that does not flinch would otherwise stay frozen)
		}
	}

	// every creature this player has fooled or turned goes back to how it was (the shape changed, or the player is gone / dead)
	void EndDisguise(ShapeshifterPlayer sp, ShapeLedger led)
	{
		for (int i = 0; i < led.fooled.Size(); i++)
		{
			let m = led.fooled[i];
			if (m && m.health > 0 && !m.bKilled && m.tics == -1) m.tics = 1;     // wakes it: its idle frame runs out and the next one looks around again (and sees you, if you are still there)
		}
		for (int i = 0; i < led.allied.Size(); i++)
		{
			let m = led.allied[i];
			if (!m || m.health <= 0 || m.bKilled) continue;
			m.bFriendly = false;
			m.SetFriendPlayer(null);
			m.target = null;
		}
		led.fooled.Clear(); led.allied.Clear(); led.rolled.Clear();
	}

	void Disguise(ShapeshifterPlayer sp, ShapeLedger led)
	{
		let reg = ShapeRegistry.Get();
		if (!reg) return;
		// a creature that is "fooled" stays where it is, in its idle pose, and does not look at you
		for (int i = led.fooled.Size() - 1; i >= 0; i--)
		{
			let m = led.fooled[i];
			if (!m || m.health <= 0 || m.bKilled || !Actor.InStateSequence(m.CurState, m.SpawnState)) { led.fooled.Delete(i); continue; }      // gone, dead, or something else moved it: it is itself again
			if (m.target) m.target = null;
			m.tics = -1;
		}
		if (sp.health <= 0 || led.current == 0 || (level.time % 5) != (sp.PlayerNumber() % 5)) return;
		int act = sp.CountInv("MethodActing"), ous = sp.CountInv("OneOfUs");
		if (act <= 0 && ous <= 0) return;
		let it = ThinkerIterator.Create("Actor");
		Actor m;
		while (m = Actor(it.Next()))
		{
			if (!m.bIsMonster || m.health <= 0 || m.bKilled || m.bFriendly || m.bBoss || m.player || m.target != sp) continue;
			if (led.rolled.Find(m) != led.rolled.Size()) continue;
			led.rolled.Push(m);                                           // (everyone that has noticed you is written down, whatever its kind: the kind is only worked out once per shape)
			if (reg.FormForMonster(m) != led.current) continue;           // only a creature of your own kind is taken in
			if (random[ShapeAct](1, 100) <= ous * 10)
			{
				m.bFriendly = true;
				m.SetFriendPlayer(sp.player);
				m.target = null;
				led.allied.Push(m);
			}
			else if (random[ShapeAct](1, 100) <= act * 10)
			{
				m.target = null;
				m.SetState(m.SpawnState, true);
				m.tics = -1;
				led.fooled.Push(m);
			}
		}
	}

	override void WorldTick()
	{
		// missiles loosed at a Shapeshifter with Unobtrusive
		for (int i = fresh.Size() - 1; i >= 0; i--)
		{
			let t = fresh[i];
			fresh.Delete(i);
			if (!t || !t.bMissile || !t.target || !t.target.bIsMonster || t.Vel.xy.Length() < 0.1) continue;
			let sp = ShapeshifterPlayer(t.target.target);
			int r = sp ? sp.CountInv("Unobtrusive") : 0;
			if (r <= 0) continue;
			double halfW = atan2(sp.radius + t.radius + 2., max(1., t.Distance2D(sp)));      // how far off the aim a missile still hits (degrees)
			double err = frandom[ShapeAim](-1., 1.) * halfW / (1. - 0.05 * r);
			t.Vel.xy = Actor.RotateVector(t.Vel.xy, err);
			t.angle += err;
		}
		// the disguise
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			let sp = playeringame[i] ? ShapeshifterPlayer(players[i].mo) : null;
			let led = sp ? sp.Ledger() : null;
			if (!led) continue;
			if (led.actForm != led.current || sp.health <= 0) { EndDisguise(sp, led); led.actForm = led.current; }
			Disguise(sp, led);
		}
	}

	// requests from the menu and the shape key (they arrive on every machine, so every machine reacts the same way)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let mo = ShapeshifterPlayer(players[e.Player].mo);
		if (!mo || mo.health <= 0) return;
		let led = mo.Ledger();
		if (!led) return;

		if (e.Name == "shape_off")
		{
			led.current = 0;
		}
		else if (e.Name == "shape_set")
		{
			int id = e.Args[0];
			if (!led.Knows(id) || id == led.current) return;
			// a shape torn from you by a deadly blow leaves you human for 30 seconds: no new shape until then (going to human is always allowed)
			if (id != 0 && led.reshapeCD > 0)
			{
				mo.A_Print(String.Format("You cannot take a new shape for %d more seconds.", (led.reshapeCD + 34) / 35), 2);
				return;
			}
			led.current = id;
		}
		else if (e.Name == "shape_gainall" || e.Name == "shape_reset")
		{
			// debug commands (console: gainallshapes / resetshapes). The host can switch them off with WoCoD_DebugCommands 0.
			CVar dbg = CVar.FindCVar("WoCoD_DebugCommands");
			if (dbg && !dbg.GetBool())
			{
				if (e.Player == consoleplayer) Console.Printf("Shapeshifter debug commands are switched off (WoCoD_DebugCommands 0).");
				return;
			}
			let reg = ShapeRegistry.Get();
			if (!reg) return;
			if (e.Name == "shape_gainall")
			{
				int n = 0;
				for (int i = 0; i < reg.forms.Size(); i++) if (led.Learn(reg.forms[i].id)) n++;
				for (int c = 1; c <= 3; c++) mo.GiveInventory(ShapeshifterPlayer.ManaClass(c), 1000);     // and a full tank of every mana
				if (e.Player == consoleplayer) Console.Printf("Debug: %d new shapes learned, you now know %d of %d. Mana refilled.", n, led.known.Size(), reg.forms.Size() - 1);
			}
			else
			{
				led.known.Clear();
				led.Learn(1);
				led.current = 0;
				led.reshapeCD = 0;
				if (e.Player == consoleplayer) Console.Printf("Debug: shapes reset, you are human and know only the Ettin again.");
			}
		}
	}
}

// ---- UI side: the shape key ----------------------------------------------------------------------------
class ShapeUI : StaticEventHandler
{
	// "event shape_key" / "event shape_menu" (both open the menu) come from the key bindings in KEYCONF
	override void ConsoleProcess(ConsoleEvent e)
	{
		if (e.Name == "shape_gainall" || e.Name == "shape_reset") { EventHandler.SendNetworkEvent(e.Name); return; }
		if (e.Name != "shape_key" && e.Name != "shape_menu") return;
		let mo = ShapeshifterPlayer(players[consoleplayer].mo);
		if (!mo || mo.health <= 0) return;
		// The key only OPENS the menu, whatever shape you wear: Human is the first entry of the list.
		OpenShapeMenu();
	}

	ui static void OpenShapeMenu()
	{
		let m = new("WoCoDShapeMenu");
		m.Init(Menu.GetCurrentMenu());
		m.ActivateMenu();
	}
}

// ---- the menu --------------------------------------------------------------------------------------------------
// Lists every shape you know, alphabetically. Up/Down move, PgUp/PgDn jump a page, Home/End go to the ends, and typing a letter
// jumps to the next shape that starts with it.
class WoCoDShapeMenu : GenericMenu
{
	Array<int> ids;      // form ids, sorted by name
	int sel;
	int pvFor;               // the form the picture is made for
	int pvAnim;              // tics the picture has been shown (the walk animation)
	TextureID pvIdle;        // the standing picture
	Array<TextureID> pvWalk; // the picture of each frame of the walk, in order
	bool pvHold;             // the animation stands still

	// Finds the sprite pictures of a creature for the picture area: its standing frame and every frame of its walk (see ShapeRegistry.FrameTex).
	// A walk frame whose picture is not found is shown as the standing one.
	void BuildPreview(ShapeFormDef f)
	{
		pvFor = f.id;
		pvAnim = 0;
		pvWalk.Clear();
		pvIdle = ShapeRegistry.FrameTex(f.sprite, f.idle.Length() > 0 ? f.idle.Left(1) : "A");
		if (!pvIdle.IsValid()) pvIdle = ShapeRegistry.FrameTex(f.sprite, "A");
		for (int k = 0; k < f.walk.Length(); k++)
		{
			TextureID t = ShapeRegistry.FrameTex(f.sprite, f.walk.Mid(k, 1));
			pvWalk.Push(t.IsValid() ? t : pvIdle);
		}
	}

	override void Ticker()
	{
		Super.Ticker();
		if (!pvHold) pvAnim++;
	}

	override void Init(Menu parent)
	{
		Super.Init(parent);
		ids.Clear();
		sel = 0;
		pvFor = -1;
		let mo = ShapeshifterPlayer(players[consoleplayer].mo);
		let reg = ShapeRegistry.Get();
		let led = mo ? mo.Ledger() : null;
		if (!reg || !led) return;
		ids.Push(0);                      // Human is always the first entry: the form you begin as and the way back
		for (int i = 0; i < reg.forms.Size(); i++)
		{
			int id = reg.forms[i].id;
			if (id <= 0 || !led.Knows(id)) continue;
			// insertion sort by lower-case name (after Human)
			String nm = reg.forms[i].name.MakeLower();
			int at = ids.Size();
			while (at > 1 && reg.Form(ids[at - 1]).name.MakeLower() > nm) at--;
			ids.Insert(at, id);
		}
		for (int i = 0; i < ids.Size(); i++) if (ids[i] == led.current) sel = i;
	}

	// tics until a new shape can be taken (0 = now)
	int Cooldown()
	{
		let mo = ShapeshifterPlayer(players[consoleplayer].mo);
		let led = mo ? mo.Ledger() : null;
		return led ? led.reshapeCD : 0;
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		int n = ids.Size();
		int rows = 11;
		switch (mkey)
		{
		case MKEY_Up:
			if (n > 0) sel = (sel + n - 1) % n;
			MenuSound("menu/cursor");
			return true;
		case MKEY_Down:
			if (n > 0) sel = (sel + 1) % n;
			MenuSound("menu/cursor");
			return true;
		case MKEY_PageUp:
			if (n > 0) sel = max(0, sel - rows);
			MenuSound("menu/cursor");
			return true;
		case MKEY_PageDown:
			if (n > 0) sel = min(n - 1, sel + rows);
			MenuSound("menu/cursor");
			return true;
		case MKEY_Home:
			sel = 0;
			MenuSound("menu/cursor");
			return true;
		case MKEY_End:
			if (n > 0) sel = n - 1;
			MenuSound("menu/cursor");
			return true;
		case MKEY_Enter:
			if (n > 0)
			{
				// no new shape while the shape torn from you is still being grown back (Human is always allowed)
				if (ids[sel] != 0 && Cooldown() > 0) { MenuSound("menu/invalid"); return true; }
				EventHandler.SendNetworkEvent("shape_set", ids[sel]);
			}
			MenuSound("menu/choose");
			Close();
			return true;
		case MKEY_Back:
			MenuSound("menu/backup");
			Close();
			return true;
		}
		return false;
	}

	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_KeyDown && ev.KeyChar > 32 && ids.Size() > 0)
		{
			String typed = String.Format("%c", ev.KeyChar).MakeLower();
			let reg = ShapeRegistry.Get();
			if (reg)
			{
				for (int k = 1; k <= ids.Size(); k++)
				{
					int j = (sel + k) % ids.Size();
					let f = reg.Form(ids[j]);
					if (f && f.name.Left(1).MakeLower() == typed)
					{
						sel = j;
						MenuSound("menu/cursor");
						return true;
					}
				}
			}
		}
		return Super.OnUIEvent(ev);
	}

	override void Drawer()
	{
		let reg = ShapeRegistry.Get();
		let mo = ShapeshifterPlayer(players[consoleplayer].mo);
		let led = mo ? mo.Ledger() : null;
		int rows = 11;

		Screen.Dim(0x000000, 0.65, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		int total = ids.Size();
		int locked = Cooldown();
		String title = String.Format("Choose your shape  (%d of %d known)", max(0, total - 1), reg ? reg.forms.Size() - 1 : 0);
		Screen.DrawText(BigFont, Font.CR_GOLD, 160 - BigFont.StringWidth(title) / 2. * 0.5, 14, title, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200, DTA_ScaleX, 0.5, DTA_ScaleY, 0.5);

		if (!reg || total == 0)
		{
			Screen.DrawText(SmallFont, Font.CR_GRAY, 90, 90, "No shapes to choose from yet.", DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
			return;
		}
		// the list scrolls: at most `rows` rows are shown and the highlighted one is always among them
		int top = clamp(sel - rows / 2, 0, max(0, total - rows));
		int y = 40;
		if (top > 0) Screen.DrawText(SmallFont, Font.CR_GRAY, 82, y - 9, "...", DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
		for (int i = top; i < min(total, top + rows); i++)
		{
			let f = reg.Form(ids[i]);
			if (!f) continue;
			String label = f.name;
			if (led && led.current == f.id) label = label .. "  (current)";
			int tint = (i == sel) ? Font.CR_YELLOW : Font.CR_WHITE;
			if (locked > 0 && f.id != 0 && i != sel) tint = Font.CR_DARKGRAY;      // no new shape yet: only Human can be taken
			if (i == sel) Screen.DrawText(SmallFont, Font.CR_YELLOW, 70, y, ">", DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
			Screen.DrawText(SmallFont, tint, 82, y, label, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
			y += 11;
		}
		if (top + rows < total) Screen.DrawText(SmallFont, Font.CR_GRAY, 82, y, "...", DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);

		// a picture of the highlighted creature, walking in place (the frames and the pace of its walk in the game)
		let cur = reg.Form(ids[sel]);
		if (cur)
		{
			if (cur.id != pvFor) BuildPreview(cur);
			TextureID tex = pvIdle;
			if (pvWalk.Size() > 1) tex = pvWalk[(pvAnim / max(1, cur.walkTics)) % pvWalk.Size()];
			else if (!tex.IsValid() && pvWalk.Size() == 1) tex = pvWalk[0];
			if (tex.IsValid())
			{
				// a big creature is shrunk to fit the picture area (about 110 wide, 100 high); a small one (a crab, a chicken) is blown up to be seen, up to 3 times
				Vector2 sz = TexMan.GetScaledSize(tex);
				double s = 3.;
				if (sz.y > 0) s = min(s, 100. / sz.y);
				if (sz.x > 0) s = min(s, 110. / sz.x);
				Screen.DrawTexture(tex, false, 250, 140, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200, DTA_CenterBottomOffset, true, DTA_ScaleX, s, DTA_ScaleY, s);
			}
			else Screen.DrawText(SmallFont, Font.CR_DARKGRAY, 250 - SmallFont.StringWidth("(no picture)") / 2., 100, "(no picture)", DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
		}
		// (the lines are centred and short: the screen is only 320 units wide)
		if (locked > 0)
		{
			String w1 = String.Format("Your shape was torn from you: no new shape for %d s", (locked + 34) / 35);
			Screen.DrawText(SmallFont, Font.CR_RED, 160 - SmallFont.StringWidth(w1) / 2., 170, w1, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
		}
		String h1 = "Up/Down, PgUp/PgDn, or type a letter to move", h2 = "Enter: take the shape     Esc: cancel";
		Screen.DrawText(SmallFont, Font.CR_GRAY, 160 - SmallFont.StringWidth(h1) / 2., 179, h1, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
		Screen.DrawText(SmallFont, Font.CR_GRAY, 160 - SmallFont.StringWidth(h2) / 2., 188, h2, DTA_VirtualWidth, 320, DTA_VirtualHeight, 200);
	}
}
