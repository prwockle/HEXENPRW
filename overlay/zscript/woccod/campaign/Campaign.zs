// ============================================================================================================
// Campaign chain: when a campaign's last fight (or last level) is over, the HOST is asked whether to continue into the next
// campaign (a fan map pack), and if yes everybody moves on with their character.
//
//   link 1  Cult of Despair  ->  A New World          asked when the last of the three Dark Patriarchs (the boss of Greyrock Prison, MAP27) dies
//   link 2  A New World      ->  Shadows of Cronos    asked when one of A New World's two ending cut scenes (map ANW09) is over
//   link 3  Shadows          ->  Realms of Cronos     asked when the "end game" line of Shadows' last map (SOC04) is used; the line is held back and can be used again
//
// Why a question instead of a portal: nothing in the campaigns' own maps has to be edited, and a wrong answer costs nothing: "Not yet"
// leaves everything as it is and the question can be asked again from the WoCoD menu (controller: left stick click) or the key
// "Continue to the next campaign".
//
// Co-op: only the host (Net_Arbitrator) is asked and only the host's answer counts. Everything that changes the game goes through a
// network event, so every machine changes level together.
//
// A campaign that is not installed is passed over: the link offers the next one that is (without Shadows of Cronos, the end of A New
// World leads into Realms of Cronos); with none left, nothing is asked.
//
// The progress is kept as an item on every player: WoCoDChainToken amount 2n-1 = link n has been reached (can be offered),
// 2n = link n has been taken.
// ============================================================================================================

class WoCoDChainToken : Inventory
{
	Default
	{
		Inventory.MaxAmount 16;
		Inventory.InterHubAmount 16;
		+INVENTORY.UNDROPPABLE;
	}
}

class WoCoDChain
{
	// the first map of the campaign that link n leads INTO
	clearscope static String Target(int link)
	{
		switch (link)
		{
		case 1: return "ANW01";
		case 2: return "SOC01";
		case 3: return "ROC01";
		}
		return "";
	}

	clearscope static String NextName(int link)
	{
		switch (link)
		{
		case 1: return "A New World";
		case 2: return "Shadows of Cronos";
		case 3: return "Realms of Cronos";
		}
		return "";
	}

	// the first sentence of the question: what the player has just done
	clearscope static String Intro(int link)
	{
		switch (link)
		{
		case 1: return "You've vanquished Cult of Despair's mightiest foe.";
		case 2: return "You've seen the end of A New World.";
		case 3: return "You've seen the end of Shadows of Cronos.";
		}
		return "";
	}

	// the campaign link n really leads into, as a link number: its own, or the next one that is installed (0 = none). The engine can only say what is installed from the play side.
	play static int Destination(int link)
	{
		for (int d = link; d >= 1 && d <= 3; d++) if (LevelInfo.MapExists(Target(d))) return d;
		return 0;
	}

	play static bool Installed(int link)
	{
		return Destination(link) != 0;
	}
}

class WoCoDChainHandler : EventHandler
{
	int askAt, askLink;
	bool endHandled;

	override void WorldThingDied(WorldEvent e)
	{
		let t = e.Thing;
		if (!t) return;
		// link 1: the Dark Patriarchs of Greyrock Prison. The map's script spawns three of them (three spots) with the new tid 504;
		// the question comes when the last one is dead.
		if (level.MapName ~== "MAP27" && t.tid == 504 && t is "DarkPatriarch")
		{
			let it = ThinkerIterator.Create("DarkPatriarch");
			Actor a;
			while (a = Actor(it.Next())) { if (a != t && a.tid == 504 && !a.bKilled && a.health > 0) return; }
			Reached(1);
		}
	}

	// the link's trigger happened: remember it on every player and ask the host a moment later
	void Reached(int link, int delay = 105, bool reask = false)
	{
		if (!WoCoDChain.Installed(link)) return;
		int code = 2 * link - 1;
		let host = (Net_Arbitrator >= 0 && Net_Arbitrator < MAXPLAYERS && playeringame[Net_Arbitrator]) ? players[Net_Arbitrator].mo : null;
		int have = host ? host.CountInv("WoCoDChainToken") : 0;
		if (have > code) return;                         // already taken
		if (have == code && !reask) return;              // already offered: does not ask again by itself (a held-back line asks every time it is used)
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (playeringame[i] && players[i].mo && players[i].mo.CountInv("WoCoDChainToken") < code) players[i].mo.A_SetInventory("WoCoDChainToken", code);
		}
		askAt = level.time + delay;          // 3 seconds after a fight (so the player sees it end), or when a cut scene is over
		askLink = link;
	}

	// link 3: the "end game" line of Shadows of Cronos' last map. It would end the game: hold it back and ask instead.
	override void WorldLinePreActivated(WorldEvent e)
	{
		if (e.ActivatedLine && e.ActivatedLine.special == 75 && level.MapName ~== "SOC04" && WoCoDChain.Installed(3))
		{
			e.ShouldActivate = false;
			Reached(3, 35, true);
		}
	}

	override void WorldTick()
	{
		// link 2: A New World's two endings (its last map, ANW09). Its scripts are compiled (nothing to hook into), but both cut scenes point everybody's camera at a
		// camera spot: tid 64 = the good ending (232 seconds of dialogue), tid 79 = the bad ending (50 seconds). The question comes when the cut scene is over.
		if (!endHandled && level.MapName ~== "ANW09")
		{
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i]) continue;
				let cam = players[i].camera;
				if (!cam || cam == players[i].mo) continue;
				if (cam.tid == 64) { endHandled = true; Reached(2, 35 * 232 + 70); break; }
				if (cam.tid == 79) { endHandled = true; Reached(2, 35 * 50 + 70); break; }
			}
		}
		if (askAt > 0 && level.time >= askAt)
		{
			askAt = 0;
			int dest = WoCoDChain.Destination(askLink);
			EventHandler.SendInterfaceEvent(Net_Arbitrator, "woccod_chain_ask", askLink, dest);
			if (consoleplayer != Net_Arbitrator) Console.Printf("The host is choosing whether to continue to %s.", WoCoDChain.NextName(dest));
		}
	}

	// ---- the host said yes (or asked to be asked again) ----
	override void NetworkProcess(ConsoleEvent e)
	{
		bool again = e.Name == "woccod_chain_again";
		if (!again && e.Name != "woccod_chain_go") return;
		if (e.Player != Net_Arbitrator) return;
		int link = e.Args[0];
		if (link < 1 || link > 3) return;
		int dest = WoCoDChain.Destination(link);
		if (dest == 0) return;
		let host = players[e.Player].mo;
		if (!host || host.CountInv("WoCoDChainToken") < 2 * link - 1) return;      // not reached yet
		if (again) { EventHandler.SendInterfaceEvent(e.Player, "woccod_chain_ask", link, dest); return; }
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (playeringame[i] && players[i].mo) players[i].mo.A_SetInventory("WoCoDChainToken", 2 * link);
		}
		Console.Printf("Continuing to %s...", WoCoDChain.NextName(dest));
		level.ChangeLevel(WoCoDChain.Target(dest), 0, CHANGELEVEL_NOINTERMISSION, -1);
	}

	// ---- the question (UI side, on the host's machine) ----
	override void InterfaceProcess(ConsoleEvent e)
	{
		if (e.Name == "woccod_chain_ask") OpenAsk(e.Args[0], e.Args[1]);
	}

	// "Continue to the next campaign" (menu / key): asks again for the link that was reached but not taken
	override void ConsoleProcess(ConsoleEvent e)
	{
		if (e.Name != "chain_prompt") return;
		let mo = players[consoleplayer].mo;
		if (!mo || gamestate != GS_LEVEL) return;
		int have = mo.CountInv("WoCoDChainToken");
		if (have % 2 == 0) { Console.Printf("There is nothing to continue to yet: finish this campaign first."); return; }
		if (consoleplayer != Net_Arbitrator) { Console.Printf("Only the host can choose to continue."); return; }
		EventHandler.SendNetworkEvent("woccod_chain_again", (have + 1) / 2);      // (the play side knows which campaigns are installed)
	}

	// dest = the campaign the answer leads into (0 = the link's own)
	ui static void OpenAsk(int link, int dest = 0)
	{
		let m = new("WoCoDChainMenu");
		m.Init(Menu.GetCurrentMenu());
		m.link = link;
		m.dest = dest ? dest : link;
		m.ActivateMenu();
	}
}

// ---- the question ---------------------------------------------------------------------------------------------------
class WoCoDChainMenu : GenericMenu
{
	int link, dest;             // which link was reached, and the campaign "Continue" leads into
	int sel;                    // 0 = continue, 1 = not yet (starts on "not yet": a mashed button must not leave the campaign)
	int born;
	int bx[2], by[2], bw[2], bh[2];       // the two buttons in screen pixels (set when drawn, used by the mouse)

	override void Init(Menu parent)
	{
		Super.Init(parent);
		sel = 1;
		born = MenuTime();
		MenuSound("menu/activate");
	}

	void Choose(int which)
	{
		if (MenuTime() - born < 25) return;          // ignore the first moments: a button still being pressed when the question appears
		if (which == 0) EventHandler.SendNetworkEvent("woccod_chain_go", link);
		MenuSound(which == 0 ? "menu/choose" : "menu/backup");
		Close();
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		switch (mkey)
		{
		case MKEY_Up:
		case MKEY_Down:
		case MKEY_Left:
		case MKEY_Right:
			sel = 1 - sel;
			MenuSound("menu/cursor");
			return true;
		case MKEY_Enter:
			Choose(sel);
			return true;
		case MKEY_Back:
			MenuSound("menu/backup");
			Close();
			return true;
		}
		return false;
	}

	override bool MouseEvent(int type, int x, int y)
	{
		int hit = -1;
		for (int i = 0; i < 2; i++) if (x >= bx[i] && x < bx[i] + bw[i] && y >= by[i] && y < by[i] + bh[i]) hit = i;
		if (hit < 0) return Super.MouseEvent(type, x, y);
		if (type == MOUSE_Move) sel = hit;
		else if (type == MOUSE_Click) Choose(hit);
		return true;
	}

	void Line(Font f, int color, double y, String s, double scale)
	{
		double sx = Screen.GetWidth() / 320., sy = Screen.GetHeight() / 200.;
		int w = int(f.StringWidth(s) * scale * sx);
		Screen.DrawText(f, color, (Screen.GetWidth() - w) / 2, int(y * sy), s, DTA_ScaleX, scale * sx, DTA_ScaleY, scale * sy);
	}

	void Button(int i, double y, String s, bool on)
	{
		double sx = Screen.GetWidth() / 320., sy = Screen.GetHeight() / 200.;
		bw[i] = int(210 * sx); bh[i] = int(17 * sy);
		bx[i] = (Screen.GetWidth() - bw[i]) / 2; by[i] = int(y * sy);
		Screen.Dim(on ? 0xC8A040 : 0x303030, on ? 0.55 : 0.6, bx[i], by[i], bw[i], bh[i]);
		Line(SmallFont, on ? Font.CR_WHITE : Font.CR_GRAY, y + 4.5, s, 1.1);
	}

	override void Drawer()
	{
		Screen.Dim(0x000000, 0.78, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		String next = WoCoDChain.NextName(dest);
		Line(BigFont, Font.CR_GOLD, 30, "The road goes on", 0.8);
		Line(SmallFont, Font.CR_WHITE, 62, WoCoDChain.Intro(link), 1.2);
		Line(SmallFont, Font.CR_WHITE, 76, String.Format("Do you wish to continue to %s?", next), 1.2);
		Line(SmallFont, Font.CR_RED, 92, "You cannot return here once you've chosen.", 1.1);
		Line(SmallFont, Font.CR_GRAY, 106, "Your character, equipment and levels come with you.", 1.0);
		Button(0, 125, String.Format("Continue to %s", next), sel == 0);
		Button(1, 148, "Not yet", sel == 1);
		Line(SmallFont, Font.CR_DARKGRAY, 174, "You can ask again later: Hexen Prwockle menu > Continue to the next campaign", 0.9);
	}

}
