// ============================================================================================================
// The merchant's shop. Wrath of Cronos' own shop is three keyboard scripts and a text overlay (WOC_SHOPSTART, "WOC SHOPMENU", "WOC SHOPMENUTEXT"): you walk the list with the move keys
// and buy with the use key. This replaces it with a window you run with the mouse (same stone-and-frame look as the character screen, WindowUI.zs).
//
// How it hooks in: using the merchant runs WoC's script 603, which gives the player the flag InShop, freezes them and starts the keyboard scripts. Those scripts only run while the player
// has InShop, so ShopHandler takes the flag away the moment it appears (the scripts then end before they draw anything), gives its own flag (WoCoDShopping) and tells the player's machine
// to open the window. The prices, the buying and the selling are WoC's (RPGSCRIP.acs, BuyItem / SellItem), carried out here as network events so every machine in co-op agrees.
// The data (what is sold, texts, prices) is generated from WoC's own tables: ShopDataGen.zs.
// ============================================================================================================

// "this player is at the merchant's window"
class WoCoDShopping : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		+Inventory.UNDROPPABLE;
		+Inventory.UNCLEARABLE;
	}
}

class ShopInfo
{
	enum EResult { RES_BOUGHT = 1, RES_TOOMUCH, RES_BROKE, RES_SOLD, RES_CANTSELL, RES_NONE };

	clearscope static ShopDataStore S() { return ShopDataStore(StaticEventHandler.Find("ShopDataStore")); }

	// what WoC charges: the list price, 2 gold less per point of Charisma (+20), never below half
	clearscope static int BuyPrice(Actor mo, int listPrice)
	{
		int c = listPrice - CharInfo.Has(mo, "Charisma") * 2 + 20;
		if (c < listPrice / 2) c = listPrice / 2;
		return c;
	}

	// what the merchant pays: a quarter of the list price plus Charisma (-10), never above half (WoC's formula, kept at 0 or more)
	clearscope static int SellPrice(Actor mo, int listPrice)
	{
		int c = listPrice / 4 + CharInfo.Has(mo, "Charisma") - 10;
		if (c > listPrice / 2) c = listPrice / 2;
		return max(c, 0);
	}

	// mana (it is a refill), the Map Scroll and the Scroll of Reversion are not bought back (the text of WoC's menu and its SellItem)
	clearscope static bool CanSell(int cat, int n)
	{
		if (cat == 0) return false;
		if (cat == 3 && (n == 14 || n == 15)) return false;
		return true;
	}
}

// ---- play side: opening, buying, selling, closing -----------------------------------------------------------------------
class ShopHandler : EventHandler
{
	Actor keeper[MAXPLAYERS];         // the merchant each player is talking to (when it dies the window closes, as WoC's own shop did)
	bool hadKeeper[MAXPLAYERS];
	Actor welcomeTrig[3];             // Merchant Cave (Cult of Despair MAP08): the sector triggers that run the map's three welcome scripts (ACS 7, 3, 10), in the order the voice list numbers them
	double welcomeX[3], welcomeY[3];  // ...where each one is (the merchants are put there by the map's own script a moment after the map loads, so he is looked for when the welcome goes off)
	Sector welcomeSector[3];          // ...and its sector: whoever is in it when the welcome goes off walked in
	bool welcomeArmed[3];             // that trigger was there when the map loaded and has not gone off yet

	override void WorldLoaded(WorldEvent e)
	{
		// a new map or a loaded game: nobody is at a window any more
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i]) CloseShop(i);
		FindWelcomes();
	}

	// The Merchant Cave's three merchants each welcome you with a message when you walk into their part of the cave: a SecActEnter (special 80, ACS script 7, 3 or 10 of map 8) per merchant. The map's message is in a compiled
	// script, so the voice is added here instead, at the same moment. The trigger goes off ONCE (the engine removes it when a player walks in; that is also why the message shows only once), so the moment is the trigger
	// disappearing. The merchant who stands there says it. Only in MAP08; elsewhere nothing is looked for. A welcome that already went off before a save was made finds no trigger and stays silent.
	void FindWelcomes()
	{
		for (int k = 0; k < 3; k++) { welcomeTrig[k] = null; welcomeArmed[k] = false; }
		if (!(level.MapName ~== "MAP08")) return;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.special != 80 || a.args[1] != 8 || a.GetClassName() != 'SecActEnter') continue;
			int k = (a.args[0] == 7) ? 0 : (a.args[0] == 3) ? 1 : (a.args[0] == 10) ? 2 : -1;
			if (k < 0) continue;
			welcomeTrig[k] = a;
			welcomeX[k] = a.pos.x; welcomeY[k] = a.pos.y;
			welcomeSector[k] = a.CurSector;
			welcomeArmed[k] = true;
		}
	}

	// The trigger is gone: the merchant of that stall says it. He is the nearest one that carries the shop script within 512 units of the trigger (they stand about 340 away).
	// Nothing recorded: the sound does not exist and nothing happens.
	void CheckWelcomes()
	{
		for (int k = 0; k < 3; k++)
		{
			if (!welcomeArmed[k] || welcomeTrig[k]) continue;           // not there at all, or still waiting for a player
			welcomeArmed[k] = false;                                   // gone: a player walked in
			Actor best = null;
			double bd = 512. * 512.;
			let it = ThinkerIterator.Create("Actor");
			Actor m;
			while (m = Actor(it.Next()))
			{
				if (m.health <= 0 || m.special != 226 || m.args[0] != 603) continue;
				double dx = m.pos.x - welcomeX[k], dy = m.pos.y - welcomeY[k];
				double d = dx * dx + dy * dy;
				if (d < bd) { bd = d; best = m; }
			}
			if (best && Hears(WhoWalkedIn(k))) best.A_StartSound(String.Format("vo/cave_welcome_%d", k + 1), CHAN_VOICE);
		}
	}

	// the player who set welcome k off: one standing in the trigger's sector, else the one nearest to it
	int WhoWalkedIn(int k)
	{
		int who = -1;
		double nearest = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let mo = players[i].mo;
			if (mo.CurSector == welcomeSector[k]) return i;
			double dx = mo.pos.x - welcomeX[k], dy = mo.pos.y - welcomeY[k];
			double d = dx * dx + dy * dy;
			if (who < 0 || d < nearest) { who = i; nearest = d; }
		}
		return who;
	}

	Actor talker[MAXPLAYERS];         // the person each player last talked to (see StopTalker)

	// A recorded conversation voice is played by the engine from the speaker, and nothing stops it when the window is closed: after "Bye" (or Escape) the person kept talking until the page's recording ended.
	// ShopUI notices that the conversation window has gone for good (no next page came up) and sends "woccod_convclose"; this stops the speaker's voice channel. The speaker is players[].ConversationNPC, which the engine
	// does NOT clear for the "Bye" option but does for Escape, so the last one seen while the world was running is kept as well. Sound only, nothing the game state reads.
	void StopTalker(int p)
	{
		Actor k = players[p].ConversationNPC;
		if (!k) k = talker[p];
		if (k && p == consoleplayer) k.A_StopSound(CHAN_VOICE);     // (only that player's machine was playing it)
		talker[p] = null;
	}

	// Does THIS machine play the voice of something player pn started? Only on that player's own machine (everybody hearing everybody else's dealings is noise), and only with
	// "NPC voice acting" (Options > Hexen Prwockle Options, each player's own choice) on. This only decides what is played: nothing here is read by the game state.
	static bool Hears(int pn)
	{
		if (pn != consoleplayer) return false;
		let c = CVar.GetCVar("WoCoD_NPCVoice", players[consoleplayer]);
		return !c || c.GetBool();
	}

	override void WorldTick()
	{
		CheckWelcomes();
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			if (players[i].ConversationNPC) talker[i] = players[i].ConversationNPC;
			// The engine starts a conversation page's recording itself, on every machine. Where it is not wanted it is cut off here, in the same tic (this runs after the players
			// have acted and before anything is heard), for as long as the person is in the conversation. The engine lets only one player at a time talk to somebody.
			if (players[i].ConversationNPC && players[i].ConversationNPC.bInConversation && !Hears(i)) players[i].ConversationNPC.A_StopSound(CHAN_VOICE);
			let mo = players[i].mo;
			if (!mo) continue;
			if (mo.CountInv("InShop") > 0) { OpenShop(i, mo); continue; }
			if (mo.CountInv("WoCoDShopping") > 0 && (mo.health <= 0 || (hadKeeper[i] && (!keeper[i] || keeper[i].health <= 0)))) CloseShop(i);
		}
	}

	void OpenShop(int i, Actor mo)
	{
		CharInfo.Take(mo, "InShop", mo.CountInv("InShop"));          // WoC's keyboard scripts and text end here
		if (mo.CountInv("WoCoDShopping") < 1) mo.GiveInventory("WoCoDShopping", 1);
		keeper[i] = null; hadKeeper[i] = false;
		// the merchant: whoever is near and carries the shop script (the special 226 with script 603) is the one the player used
		let it = BlockThingsIterator.Create(mo, 192);
		double best = 192. * 192.;
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a.health <= 0 || a.special != 226 || a.args[0] != 603) continue;
			double d = a.Vec3To(mo).LengthSquared();
			if (d < best) { best = d; keeper[i] = a; hadKeeper[i] = true; }
		}
		int kind = (hadKeeper[i] && keeper[i].GetClassName() == 'EttinMerchant') ? 1 : 0;
		Speak(keeper[i], "greet", i);
		EventHandler.SendInterfaceEvent(i, "woccod_shop_open", kind);
	}

	// The merchant's voice: a recording from the voice folder (street_* for WoC's merchant, ettin_* for Cult of Despair's). It is a sound of the merchant, played only for
	// the player they are dealing with (pn), and a new line replaces the one still playing. With no recording the sound does not exist and nothing happens.
	static void Speak(Actor k, String what, int pn)
	{
		if (!k || k.health <= 0 || !Hears(pn)) return;
		k.A_StartSound(String.Format("vo/%s_%s", k.GetClassName() == 'EttinMerchant' ? "ettin" : "street", what), CHAN_VOICE);
	}

	void CloseShop(int i)
	{
		Actor k = keeper[i];
		keeper[i] = null; hadKeeper[i] = false;
		let mo = players[i].mo;
		if (!mo || mo.CountInv("WoCoDShopping") < 1) return;
		mo.TakeInventory("WoCoDShopping", 1);
		players[i].cheats &= ~CF_TOTALLYFROZEN;                         // WoC's shop froze the player (SetPlayerProperty ... 4)
		if (mo.health > 0) Speak(k, "bye", i);                           // (not when the player died or the merchant is dead: Speak checks the merchant)
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		if (e.Name == "woccod_convclose") { StopTalker(e.Player); return; }
		let mo = players[e.Player].mo;
		if (!mo || mo.CountInv("WoCoDShopping") < 1) return;
		if (e.Name == "shop_close") { CloseShop(e.Player); return; }
		if (mo.health <= 0) return;
		let s = ShopInfo.S();
		if (!s) return;
		int cat = e.Args[0], n = e.Args[1];
		if (cat < 0 || cat >= s.catCount.Size() || n < 0 || n >= s.catCount[cat]) return;
		if (e.Name == "shop_buy") Buy(e.Player, mo, s, cat, n);
		else if (e.Name == "shop_sell") Sell(e.Player, mo, s, cat, n, e.Args[2] != 0);
	}

	// WoC's BuyItem: enough gold first; then the item is given and the price is only taken when something really arrived (mana: 15 points; the combined mana: either kind)
	void Buy(int pn, Actor mo, ShopDataStore s, int cat, int n)
	{
		int k = s.catStart[cat] + n;
		String it = s.item[k];
		int price = ShopInfo.BuyPrice(mo, s.cost[k]);
		if (CharInfo.Has(mo, "Money") < price) { Report(pn, mo, ShopInfo.RES_BROKE, 0, 0); return; }
		bool ok;
		int was = CharInfo.Has(mo, it);
		if (cat == 0 && n < 2) { CharInfo.Give(mo, it, 15); ok = CharInfo.Has(mo, it) != was; }
		else if (cat == 0)
		{
			int b1 = CharInfo.Has(mo, "Mana1"), b2 = CharInfo.Has(mo, "Mana2");
			CharInfo.Give(mo, it, 1);
			ok = (CharInfo.Has(mo, "Mana1") != b1 || CharInfo.Has(mo, "Mana2") != b2);
		}
		else if (cat == 1) { CharInfo.Give(mo, it, 1); ok = (CharInfo.Has(mo, it) != was || CharInfo.Has(mo, it) == 0); }
		else if (cat == 3 && n == 15) { CharInfo.Give(mo, it, 1); ok = true; }            // the Scroll of Reversion: always sold
		else { CharInfo.Give(mo, it, 1); ok = CharInfo.Has(mo, it) != was; }
		if (!ok) { Report(pn, mo, ShopInfo.RES_TOOMUCH, 0, 0); return; }
		CharInfo.Take(mo, "Money", price);
		Report(pn, mo, ShopInfo.RES_BOUGHT, price, 1);
	}

	// WoC's SellItem: one, or all you carry
	void Sell(int pn, Actor mo, ShopDataStore s, int cat, int n, bool all)
	{
		int k = s.catStart[cat] + n;
		String it = s.item[k];
		if (!ShopInfo.CanSell(cat, n)) { Report(pn, mo, ShopInfo.RES_CANTSELL, 0, 0); return; }
		int have = CharInfo.Has(mo, it);
		if (have < 1) { Report(pn, mo, ShopInfo.RES_NONE, 0, 0); return; }
		int qty = all ? have : 1;
		int gold = ShopInfo.SellPrice(mo, s.cost[k]) * qty;
		CharInfo.Take(mo, it, qty);
		CharInfo.Give(mo, "Money", gold);
		// an accessory that was worn and is gone must not stay in its slot
		if (cat == 4 && CharInfo.Has(mo, it) < 1)
		{
			if (CharInfo.Has(mo, "AccessoryTypesItem") == n + 1) CharInfo.SetInv(mo, "AccessoryTypesItem", 0);
			if (CharInfo.Has(mo, "AccessoryTypes2Item") == n + 1) CharInfo.SetInv(mo, "AccessoryTypes2Item", 0);
		}
		Report(pn, mo, ShopInfo.RES_SOLD, gold, qty);
	}

	// the merchant's sounds (WoC's), and the message for the window of the player who did it
	void Report(int pn, Actor mo, int code, int gold, int qty)
	{
		String snd = (code == ShopInfo.RES_BOUGHT) ? "shop/buy" : (code == ShopInfo.RES_SOLD ? "shop/sell" : "shop/fail");
		mo.A_StartSound(snd, CHAN_AUTO);
		switch (code)
		{
			case ShopInfo.RES_BOUGHT: Speak(keeper[pn], "bought", pn); break;
			case ShopInfo.RES_SOLD: Speak(keeper[pn], "sold", pn); break;
			case ShopInfo.RES_BROKE: Speak(keeper[pn], "broke", pn); break;
			case ShopInfo.RES_TOOMUCH: Speak(keeper[pn], "full", pn); break;
			case ShopInfo.RES_CANTSELL: Speak(keeper[pn], "wont", pn); break;
		}
		EventHandler.SendInterfaceEvent(pn, "woccod_shop_result", code, gold, qty);
	}
}

// ---- UI side: opens and watches the window ---------------------------------------------------------------------------
class ShopUI : StaticEventHandler
{
	ui bool wasOpen;

	ui static WoCoDShopMenu FindWindow()
	{
		for (Menu m = Menu.GetCurrentMenu(); m; m = m.mParentMenu) { let w = WoCoDShopMenu(m); if (w) return w; }
		return null;
	}

	override void InterfaceProcess(ConsoleEvent e)
	{
		if (e.Name == "woccod_shop_open")
		{
			if (FindWindow()) return;
			let m = new("WoCoDShopMenu");
			m.Init(Menu.GetCurrentMenu());
			m.kind = e.Args[0];
			m.ActivateMenu();
			wasOpen = true;
		}
		else if (e.Name == "woccod_shop_result")
		{
			let w = FindWindow();
			if (w) w.Result(e.Args[0], e.Args[1], e.Args[2]);
		}
	}

	ui bool convOpen;                 // a conversation window was on the screen at the last tick
	ui int convGone;                  // ticks since it left the screen

	// the window is gone (closed, or something else took the screen): the player is let go
	override void UiTick()
	{
		// a conversation window that has been gone for more than a few ticks without a next page coming up (answering closes the window and the engine opens the next page's a tick or two later) is a closed
		// conversation (Bye, Escape, or an answer that ends it): its voice is stopped (ShopHandler.StopTalker)
		if (Menu.GetCurrentMenu() is "ConversationMenu") { convOpen = true; convGone = 0; }
		else if (convOpen && ++convGone > 8) { convOpen = false; convGone = 0; EventHandler.SendNetworkEvent("woccod_convclose"); }
		if (!wasOpen) return;
		if (FindWindow()) return;
		wasOpen = false;
		EventHandler.SendNetworkEvent("shop_close");
	}
}

// ---- the window --------------------------------------------------------------------------------------------------------
class WoCoDShopMenu : WoCoDWindow
{
	enum EIds { ID_CAT = 1, ID_ITEM = 10, ID_BUY = 11, ID_SELL = 12, ID_SELLALL = 13 };      // 90 = the footer's Close button (WindowUI.zs)

	const CW = 408.;
	const TOPY = 66.;
	const PAGEH = 140.;
	const LISTW = 276.;
	const ROWH = 15.;

	int cat, sel;
	int born, lastAct;
	int gold, cls;
	int kind;                          // which merchant: 0 the street merchant, 1 the Ettin merchant
	String title;
	bool built;
	Array<TextureID> icon;             // one per item of the shop
	Array<String> fitName;             // the item names cut to their place (kept: cutting text takes some work), and what they were cut for
	Array<int> fitKey;
	TextureID coin, face;

	override void Init(Menu parent)
	{
		Super.Init(parent);
		cat = 0; sel = 0; lastAct = -100;
		born = Menu.MenuTime();
		DontDim = true;
		MenuSound("menu/activate");
	}

	// the game keeps running while the window is open (as it did with WoC's text shop), also in single player
	override void Ticker()
	{
		Super.Ticker();
		menuactive = Menu.OnNoPause;
		let mo = Me();
		if (gamestate != GS_LEVEL || !mo || mo.health <= 0 || CharInfo.Has(mo, "WoCoDShopping") < 1) Close();
	}

	Actor Me() { return players[consoleplayer].mo; }

	override String IdleHint() { return "Click a price to buy.  Backspace sells one.  Esc leaves."; }

	// ---- pictures: nothing is typed in; each item's own icon, or its sprite ----
	TextureID SpriteOf(readonly<Actor> def)
	{
		TextureID tex;
		if (!def) return tex;
		State st = def.SpawnState;
		bool fl; Vector2 sc;
		if (st) [tex, fl, sc] = st.GetSpriteTexture(0);
		return tex;
	}

	TextureID IconOf(String cn, int c, int n)
	{
		TextureID t;
		if (c == 1) t = Tex(String.Format("ARTIAMR%d", n + 1));                    // the armour pieces: the same pictures as the equipment page
		else if (c == 4) t = Tex(EquipInfo.AccImage(n + 1, true));
		if (t.IsValid()) return t;
		class<Inventory> ic = (class<Inventory>)(cn);
		if (!ic) return t;
		let d = GetDefaultByType(ic);
		if (d.Icon.IsValid()) return d.Icon;
		return SpriteOf(d);
	}

	void Build(ShopDataStore s)
	{
		built = true;
		icon.Clear(); fitName.Clear(); fitKey.Clear();
		for (int c = 0; c < s.catCount.Size(); c++)
			for (int n = 0; n < s.catCount[c]; n++) { icon.Push(IconOf(s.item[s.catStart[c] + n], c, n)); fitName.Push(""); fitKey.Push(-1); }
		String mn = (kind == 1) ? "EttinMerchant" : "StreetMerchant", gn = "Money";
		title = "Merchant";
		class<Actor> mc = (class<Actor>)(mn);
		if (mc) { let md = GetDefaultByType(mc); face = SpriteOf(md); title = md.GetTag(); }
		class<Actor> gc = (class<Actor>)(gn);
		if (gc) coin = SpriteOf(GetDefaultByType(gc));
	}

	// ---- doing things ----
	void SetCat(int c)
	{
		cat = clamp(c, 0, 5);
		sel = 0;
		tipTitle = ""; tipText = "";
	}

	void Move(int d)
	{
		let s = ShopInfo.S();
		if (!s) return;
		int n = s.catCount[cat];
		sel = (clamp(sel, 0, n - 1) + d + n) % n;
	}

	// the keyboard has a short pause between two actions and none right after the window opens: the key that used the merchant must not buy anything
	bool Gate()
	{
		int t = Menu.MenuTime();
		if (t - born < 10 || t - lastAct < 4) return false;
		lastAct = t;
		return true;
	}

	void Buy(int n)
	{
		EventHandler.SendNetworkEvent("shop_buy", cat, n);
	}

	void Sell(int n, bool all)
	{
		EventHandler.SendNetworkEvent("shop_sell", cat, n, all ? 1 : 0);
	}

	// the answer from the play side (ShopHandler.Report): what happened
	void Result(int code, int g, int qty)
	{
		switch (code)
		{
		case ShopInfo.RES_BOUGHT: Say(String.Format("Purchased!  (%d gold)", g)); break;
		case ShopInfo.RES_TOOMUCH: Say("You cannot carry any more of that."); MenuSound("menu/invalid"); break;
		case ShopInfo.RES_BROKE: Say("Not enough gold!"); MenuSound("menu/invalid"); break;
		case ShopInfo.RES_SOLD: Say(qty > 1 ? String.Format("Sold %d for %d gold.", qty, g) : String.Format("Sold for %d gold.", g)); break;
		case ShopInfo.RES_CANTSELL: Say("The merchant will not buy that."); MenuSound("menu/invalid"); break;
		case ShopInfo.RES_NONE: Say("You do not carry that."); MenuSound("menu/invalid"); break;
		}
	}

	override void OnClick(int id, int arg)
	{
		switch (id)
		{
		case ID_CAT:
			SetCat(arg);
			MenuSound("menu/choose");
			break;
		case ID_ITEM:
			sel = arg;
			MenuSound("menu/cursor");
			break;
		case ID_BUY:
			sel = arg;
			Buy(arg);
			break;
		case ID_SELL:
		case ID_SELLALL:
			sel = arg;
			Sell(arg, id == ID_SELLALL);
			break;
		case WID_CLOSE:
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
			SetCat((cat + 5) % 6); MenuSound("menu/cursor");
			return true;
		case MKEY_Right:
			SetCat((cat + 1) % 6); MenuSound("menu/cursor");
			return true;
		case MKEY_Up:
			Move(-1); MenuSound("menu/cursor");
			return true;
		case MKEY_Down:
			Move(1); MenuSound("menu/cursor");
			return true;
		case MKEY_Enter:
			if (Gate()) Buy(sel);
			return true;
		case MKEY_Clear:
			if (Gate()) Sell(sel, false);
			return true;
		}
		return false;
	}

	// the original key (C) leaves the shop, as it did
	override bool OnInputEvent(InputEvent ev)
	{
		if (ev.Type == InputEvent.Type_KeyDown)
		{
			int k1, k2;
			[k1, k2] = Bindings.GetKeysForCommand("viewStats");
			if ((k1 != 0 && ev.KeyScan == k1) || (k2 != 0 && ev.KeyScan == k2)) { MenuSound("menu/backup"); Close(); return true; }
		}
		return Super.OnInputEvent(ev);
	}

	override bool OnUIEvent(UIEvent ev)
	{
		if (ev.Type == UIEvent.Type_WheelDown) { Move(1); return true; }
		if (ev.Type == UIEvent.Type_WheelUp) { Move(-1); return true; }
		return Super.OnUIEvent(ev);
	}

	// ---- drawing ----
	override void Drawer()
	{
		BeginFrame();
		let mo = Me();
		Stone(tStone, 0, -oy, vw, vh, 0.45, 32.);
		let s = ShopInfo.S();
		if (!mo || !s) return;
		if (!built) Build(s);
		gold = CharInfo.Has(mo, "Money");
		cls = CharInfo.ClassOf(mo);
		sel = clamp(sel, 0, s.catCount[cat] - 1);
		tipTitle = ""; tipText = "";
		double x0 = (vw - CW) / 2.;
		Panel(x0 - 5, 3, CW + 10, 234, 0.55);
		Frame(x0 - 6, 2, CW + 12, 236, 4.);
		DrawHeader(mo, x0, 8);
		DrawTabs(s, x0, 47);
		DrawList(s, mo, x0, TOPY);
		DrawDetail(s, mo, x0 + LISTW + 6, TOPY, CW - LISTW - 6);
		DrawFooter(x0, 209);
	}

	// the y that centres one line of text in a band
	double MidY(double y, double h, double scale) { return y + (h - SmallFont.GetHeight() * TSc(scale)) / 2. + 0.2; }

	// a name cut to a width, with ".." (kept until the screen or the layout changes)
	String Fit(int k, String str, double w, double scale, int key)
	{
		if (fitKey[k] == key) return fitName[k];
		String r = str;
		if (TWidth(SmallFont, r, scale) > w)
		{
			while (r.Length() > 1 && TWidth(SmallFont, r .. "..", scale) > w) r = r.Left(r.Length() - 1);
			r = r .. "..";
		}
		fitName[k] = r; fitKey[k] = key;
		return r;
	}

	void DrawHeader(Actor mo, double x, double y)
	{
		Stone(tMetal, x + 2, y, 34, 34, 0.25, 16.);
		Bevel(x + 2, y, 34, 34, false);
		Rect(0x000000, 0.55, x + 5, y + 3, 28, 28);
		if (kind == 1) Pic(face, x + 19, y + 17, 27, 27); else Portrait(face, x + 19, y + 17, 27, 27);       // the street merchant: head and shoulders; the Ettin's picture is whole
		Box(0xb08a3c, 1.0, x + 4, y + 2, 30, 30, 0.7);
		Text(SmallFont, Font.CR_GOLD, x + 42, y + 1, "The " .. title, 1.0, true);
		int cha = CharInfo.Has(mo, "Charisma");
		Text(SmallFont, Font.CR_GRAY, x + 42, y + 15, cha > 0 ? String.Format("Your Charisma of %d lowers the prices.", cha) : "A higher Charisma lowers the prices.", 0.6, true);
		Text(SmallFont, Font.CR_DARKGRAY, x + 42, y + 25, "Select something to sell it.", 0.6, true);
		// the gold
		double gx = x + CW - 128;
		Stone(tStoneDark, gx, y, 126, 34, 0.35);
		Bevel(gx, y, 126, 34, false);
		Box(0x8a6a2c, 0.7, gx + 1, y + 1, 124, 32, 0.5);
		Pic(coin, gx + 14, y + 17, 18, 18);
		Text(SmallFont, Font.CR_GRAY, gx + 28, y + 3, "Gold", 0.65, true);
		Text(SmallFont, Font.CR_YELLOW, gx + 28, y + 13, String.Format("%d", gold), 1.2, true);
		Rule(x, y + 38, CW);
	}

	void DrawTabs(ShopDataStore s, double x, double y)
	{
		// each tab is as wide as its name needs (plus the picture); what is left over is shared out evenly
		double need[6];
		double sum = 0;
		for (int i = 0; i < 6; i++) { need[i] = TWidth(SmallFont, s.catName[i], 0.7) + 22.; sum += need[i]; }
		double extra = (CW - sum) / 6.;
		double tx = x;
		for (int i = 0; i < 6; i++)
		{
			double w = need[i] + extra;
			bool on = (cat == i);
			bool over = Over(tx, y, w - 2, 16);
			Stone(on ? tGold : tMetal, tx, y, w - 2, 16, on ? 0.35 : (over ? 0.12 : 0.45), 16.);
			Bevel(tx, y, w - 2, 16, on || over);
			if (on) Box(0xfff0a0, 0.9, tx, y, w - 2, 16, 0.7);
			Pic(icon[s.catStart[i]], tx + 9, y + 8, 11, 11, on || over ? 1.0 : 0.8);
			TextC(SmallFont, on ? Font.CR_YELLOW : Font.CR_WHITE, tx + 15 + (w - 17) / 2., MidY(y, 16, 0.7), s.catName[i], 0.7);
			Hit(tx, y, w - 2, 16, ID_CAT, i);
			tx += w;
		}
	}

	// ---- the list of the category: two columns of eight; the price on the right is the buy button ----
	void DrawList(ShopDataStore s, Actor mo, double x, double y)
	{
		Panel(x, y, LISTW, PAGEH);
		Text(SmallFont, Font.CR_GOLD, x + 8, y + 4, s.catName[cat], 0.9, true);
		TextR(SmallFont, Font.CR_GRAY, x + LISTW - 8, y + 5.5, "price = buy one", 0.6);
		Rule(x + 4, y + 17, LISTW - 8);
		int n = s.catCount[cat];
		bool two = n > 8;
		bool tall = n <= 4;                                           // a short list gets big rows
		double rh = tall ? 27. : ROWH;
		double colW = two ? (LISTW - 12) / 2. : LISTW - 8;
		double chipW = two ? 30 : (tall ? 46 : 38);
		double ns = tall ? 0.85 : 0.6;                                // the scale of the names
		double ic = tall ? 22. : 13.;
		for (int i = 0; i < n; i++)
		{
			int col = two ? i / 8 : 0, row = two ? i % 8 : i;
			double rx = x + 4 + col * (colW + 4), ry = y + 19 + row * rh;
			int k = s.catStart[cat] + i;
			int price = ShopInfo.BuyPrice(mo, s.cost[k]);
			int have = CharInfo.Has(mo, s.item[k]);
			bool afford = gold >= price;
			bool over = Over(rx, ry, colW, rh - 1);
			bool isSel = (i == sel);
			Rect(0x000000, (row % 2 == 0) ? 0.24 : 0.12, rx, ry, colW, rh - 1);
			if (isSel) { Rect(0xe0c050, 0.22, rx, ry, colW, rh - 1); Box(0xe0c050, 0.9, rx, ry, colW, rh - 1, 0.7); }
			else if (over) Rect(0xffffff, 0.12, rx, ry, colW, rh - 1);
			Pic(icon[k], rx + 2 + ic / 2., ry + (rh - 1) / 2., ic, ic, afford || have > 0 ? 1.0 : 0.55);
			double nameW = colW - ic - 8 - chipW - 5;
			String nm = Fit(k, s.label[k], nameW, ns, int(px * 10) * 4 + (tall ? 2 : 0));
			Text(SmallFont, afford ? Font.CR_WHITE : Font.CR_GRAY, rx + ic + 6, MidY(ry, rh - 1, ns), nm, ns, true);
			if (have > 0)
			{
				// how many you carry: a little number on the corner of the picture
				String hs = String.Format("%d", have);
				double bw = TWidth(SmallFont, hs, 0.5) + 2, bh = SmallFont.GetHeight() * TSc(0.5) + 1;
				double bx = rx + 2 + ic - bw + 1, by = ry + (rh - 1) / 2. + ic / 2. - bh + 1;
				Rect(0x000000, 0.8, bx, by, bw, bh);
				Text(SmallFont, Font.CR_GREEN, bx + 1, by + 0.5, hs, 0.5, false);
			}
			Hit(rx, ry, colW, rh - 1, ID_ITEM, i);
			double chipH = min(rh - 3.5, 16.);
			Button(rx + colW - chipW - 1, ry + (rh - 1 - chipH) / 2., chipW, chipH, String.Format("%d", price), ID_BUY, i, true, afford ? Font.CR_GREEN : Font.CR_RED, tall ? 0.7 : 0.55);
			if (over || (isSel && tipTitle == ""))
			{
				tipTitle = s.label[k] .. String.Format("   %d gold", price);
				tipText = DescFor(s, k, i);
			}
		}
	}

	// ---- the selected item: picture, text, prices and the three buttons ----
	void DrawDetail(ShopDataStore s, Actor mo, double x, double y, double w)
	{
		Panel(x, y, w, PAGEH);
		int i = clamp(sel, 0, s.catCount[cat] - 1);
		int k = s.catStart[cat] + i;
		int price = ShopInfo.BuyPrice(mo, s.cost[k]);
		int sellp = ShopInfo.SellPrice(mo, s.cost[k]);
		bool canSell = ShopInfo.CanSell(cat, i);
		int have = CharInfo.Has(mo, s.item[k]);
		bool afford = gold >= price;
		// the picture
		Stone(tMetal, x + 4, y + 4, 34, 34, 0.25, 16.);
		Bevel(x + 4, y + 4, 34, 34, false);
		Rect(0x000000, 0.55, x + 7, y + 7, 28, 28);
		Pic(icon[k], x + 21, y + 21, 24, 24);
		Box(0xb08a3c, 1.0, x + 6, y + 6, 30, 30, 0.7);
		Para(SmallFont, Font.CR_GOLD, x + 42, y + 4, w - 46, s.label[k], 0.75, 2, 8.);
		Text(SmallFont, have > 0 ? Font.CR_GREEN : Font.CR_GRAY, x + 42, y + 28, have > 0 ? String.Format("You carry %d", have) : "You carry none", 0.6, true);
		Rule(x + 4, y + 41, w - 8);
		// the text: as many lines as fit above the prices
		double lineH = 7. * TSc(0.55) / 0.55;
		int lines = clamp(int(52. / lineH), 1, 9);
		Para(SmallFont, Font.CR_WHITE, x + 6, y + 44, w - 12, DescFor(s, k, i), 0.55, lines, 7.);
		// the prices
		double py = y + 98;
		Rule(x + 4, py - 2, w - 8);
		Text(SmallFont, Font.CR_GRAY, x + 6, MidY(py, 10, 0.6), "Buy for", 0.6, true);
		DrawPrice(x + w - 6, py, 10, String.Format("%d", price), afford ? Font.CR_GREEN : Font.CR_RED);
		Text(SmallFont, Font.CR_GRAY, x + 6, MidY(py + 10.5, 10, 0.6), "Sell for", 0.6, true);
		if (canSell) DrawPrice(x + w - 6, py + 10.5, 10, String.Format("%d", sellp), Font.CR_YELLOW);
		else TextR(SmallFont, Font.CR_DARKGRAY, x + w - 6, MidY(py + 10.5, 10, 0.6), "not bought", 0.6);
		// the buttons
		double by = y + PAGEH - 19, w1 = 32., w2 = 36., w3 = w - 8 - 6 - w1 - w2;
		Button(x + 4, by, w1, 16, "Buy", ID_BUY, i, true, afford ? Font.CR_GREEN : Font.CR_RED, 0.7);
		Button(x + 7 + w1, by, w2, 16, "Sell", ID_SELL, i, canSell && have > 0, Font.CR_YELLOW, 0.7);
		Button(x + 10 + w1 + w2, by, w3, 16, "Sell all", ID_SELLALL, i, canSell && have > 1, Font.CR_YELLOW, 0.7);
	}

	// a number and the coin, right-aligned
	void DrawPrice(double rx, double y, double h, String num, int color)
	{
		Pic(coin, rx - 4, y + h / 2., 8, 8);
		TextR(SmallFont, color, rx - 10, MidY(y, h, 0.7), num, 0.7);
	}

	// what the item does. WoC's text for armour and the Mystic Ambit Incant lists all six classes: only yours is shown.
	String DescFor(ShopDataStore s, int k, int n)
	{
		String d = s.desc[k];
		Array<String> ln;
		d.Split(ln, "\n");
		if (ln.Size() >= 7 && ln[1].IndexOf(": ") > 0)
		{
			if (cls >= 0) return ln[1 + cls].Mid(ln[1 + cls].IndexOf(": ") + 2);
			if (cat == 1) { int caps[] = { 14, 13, 13, 14, 17, 16, 17, 14 }; return String.Format("Grants %d armor.", caps[clamp(n, 0, 7)]); }
			String all = "";
			for (int j = 1; j < ln.Size(); j++) all = all .. (j > 1 ? "  " : "") .. ln[j];
			return all;
		}
		int c = d.IndexOf(": ");
		if (c > 0 && c < 32 && d.IndexOf("\n") < 0) return d.Mid(c + 2);
		return d;
	}
}
