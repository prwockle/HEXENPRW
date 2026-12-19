// ============================================================================================================
// Class picker: a co-op player chooses a class after the game has opened.
//
// A network game has no class screen: everybody starts as the class their launcher passed (+playerclass), or the engine's default (the Fighter). The menu
// "WoCoDClassPick" (MENUDEF.woccod) fixes that. It pops up by itself for a player who answered 0 in the launcher (the "user" CVar woccod_classpick, so every machine
// knows about it), and anybody can open it from Options > Hexen Prwockle Options while their character is still new. Until such a player has picked a class (or left
// the menu, which keeps the class they have) the others see a glowing bolt of the Serpent Staff in their place.
//
// How a pick works: the menu sends the network event "woccod_pickclass" (every machine runs it), the player's class is set and the player is put into the
// "just entered the game" state, so the engine builds the new character exactly as it does for a joining player (start items, Wrath of Cronos' own start scripts).
// Keys and puzzle items come along. The body left behind is made invisible and untouchable and then LEFT in the map (it goes when the map does): Wrath of Cronos'
// per-player scripts that were running on it take one more turn before they notice it is no longer a player, and they must find an actor there. (Removing it at
// once would leave the main script counting level-ups for ever: "Runaway script 500".)
//
// The engine forgets a class changed like this in one case: a player who is dead when the level changes is respawned as the class the game was STARTED with (with
// everything they carried). The pick is therefore remembered in an item (WoCoDClassChoice), and such a player is respawned once more as the picked class; that second
// respawn is the engine's ordinary co-op one, so they keep their things.
// ============================================================================================================

// The picked class: Amount = its place in the engine's class list + 1. It travels with the character (levels, respawns, saved games).
class WoCoDClassChoice : Inventory
{
	Default
	{
		Inventory.MaxAmount 64;
		+INVENTORY.UNDROPPABLE;
		+INVENTORY.UNTOSSABLE;
	}
}

// What is seen of somebody who is still choosing: the Serpent Staff's green bolt, glowing where they stand.
class WoCoDClassOrb : Actor
{
	Default
	{
		+NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP
		RenderStyle "Add";
		Scale 1.5;
	}
	States
	{
	Spawn:
		CSSF DDEE 2 Bright;
		Loop;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight('woccodorb', DynamicLight.PulseLight, "30 e0 50", 48, 72, 0, (0, 0, 0), 1.0);
	}
}

class WoCoDClassPickHandler : EventHandler
{
	PlayerPawn leftover[MAXPLAYERS];     // the body a player is leaving, until the new one is there
	bool rejoin[MAXPLAYERS];             // ...and it is being left by a pick (a new character), not by a co-op respawn
	Actor orb[MAXPLAYERS];               // the glow that stands in for a player who is choosing
	PlayerPawn hidden[MAXPLAYERS];       // ...and the body that was made invisible for it
	Array<int> carryPlayer;              // keys and puzzle items on their way to a new body
	Array<class<Inventory> > carryType;
	Array<int> carryAmount;
	Array<Name> markName;                // what marks a class: its start weapons, Wrath of Cronos' class marker, the Shapeshifter's ledger...
	Array<int> markOwner;                // ...and the place in the class list of the class it belongs to
	bool marksBuilt;

	// does class cls hand out item nm when a character of it is built?
	static bool GivesAtStart(class<PlayerPawn> cls, Name nm)
	{
		for (DropItem di = GetDefaultByType(cls).GetDropItems(); di; di = di.Next) if (di.Name == nm) return true;
		return false;
	}

	void BuildMarks()
	{
		marksBuilt = true;
		for (int c = 0; c < PlayerClasses.Size(); c++)
		{
			class<PlayerPawn> pc = (class<PlayerPawn>)(PlayerClasses[c].Type);
			if (!pc) continue;
			for (DropItem di = GetDefaultByType(pc).GetDropItems(); di; di = di.Next)
			{
				Name nm = di.Name;
				class<Inventory> ic = (class<Inventory>)(nm);
				if (!ic) continue;
				if ((class<Weapon>)(ic) != null || nm == 'ShapeLedger' || nm == 'ImAFighter' || nm == 'ImACleric' || nm == 'ImAMage' || nm == 'ImAHunter' || nm == 'ImAWarlock' || nm == 'ImAnAssassin') { markName.Push(nm); markOwner.Push(c); }
			}
		}
	}

	// A body carries the marks of its own class only. The engine breaks that in one case (see the top of this file): a player who is dead when the level changes is built again as
	// the class the game was started with and handed that class's start items (and a body of the Shapeshifter class puts its ledger back by itself); when that character is then
	// changed to the class they picked, the things stay: a Cleric with the Shapeshifter's menu, a Shapeshifter that Wrath of Cronos takes for a Fighter. Anything that marks
	// another class and that this one does not hand out itself is taken away (it can only be a left-over: weapons are of one class each).
	void Scrub(int p)
	{
		let mo = players[p].mo;
		// (not while morphed: the body is then a pig or a chicken with the character's things on it, and they must come back with the character)
		if (!mo || !players[p].cls || players[p].morphtics != 0 || mo.Alternative) return;
		if (!marksBuilt) BuildMarks();
		class<Actor> mine = players[p].cls;
		Array<Inventory> gone;
		for (Inventory it = mo.Inv; it; it = it.Inv)
		{
			Name nm = it.GetClassName();
			for (int i = 0; i < markName.Size(); i++)
			{
				if (markName[i] != nm) continue;
				class<PlayerPawn> owner = (class<PlayerPawn>)(PlayerClasses[markOwner[i]].Type);
				if (owner != mine && !GivesAtStart((class<PlayerPawn>)(mine), nm)) gone.Push(it);
				break;
			}
		}
		for (int i = 0; i < gone.Size(); i++) mo.TakeInventory(gone[i].GetClass(), 0x7FFFFFFF);
	}

	// a character that may still change class: level 1 (or the lowest level the host's WoC_MinLevel allows)
	clearscope static bool Fresh(Actor mo)
	{
		int level0 = 1;
		let least = CVar.FindCVar("WoC_MinLevel");
		if (least) level0 = max(1, least.GetInt());
		return mo.CountInv("Level") <= level0;
	}

	// still choosing: asked for the menu, has neither picked nor kept a class yet, and still may
	clearscope static bool Choosing(int p)
	{
		if (!multiplayer) return false;
		let want = CVar.GetCVar("woccod_classpick", players[p]);
		if (!want || !want.GetBool()) return false;
		let mo = players[p].mo;
		return mo && mo.health > 0 && mo.CountInv("WoCoDClassChoice") == 0 && Fresh(mo);
	}

	// "" when player p may pick a class now, else why not
	static String Refusal(int p)
	{
		if (!multiplayer) return "The class menu is for co-op games. In single player you choose your class when you start a New Game.";
		let mo = players[p].mo;
		if (!mo || players[p].playerstate != PST_LIVE || mo.health <= 0) return "You can choose a class while you are alive.";
		if (players[p].morphtics != 0 || mo.Alternative) return "Not while you are morphed.";
		if (!Fresh(mo)) return String.Format("Your character is already level %d: the class can only be changed while it is new.", mo.CountInv("Level"));
		return "";
	}

	// only the player it is about sees the message
	static void Tell(int p, String what)
	{
		if (p == consoleplayer) Console.Printf("\cfHexen Prwockle: %s", what);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		bool keep = e.Name == "woccod_keepclass";
		if (!keep && e.Name != "woccod_pickclass") return;
		int p = e.Player;
		if (p < 0 || p >= MAXPLAYERS || !playeringame[p] || leftover[p]) return;
		let mo = players[p].mo;
		if (keep)
		{
			// the menu was left without picking: the class they have is the one they play (nothing to do when a pick came first)
			if (mo && mo.CountInv("WoCoDClassChoice") == 0 && Fresh(mo))
			{
				mo.A_SetInventory("WoCoDClassChoice", players[p].CurrentPlayerClass + 1);
				Tell(p, String.Format("You stay the %s. (Options > Hexen Prwockle Options > Choose your class, while your character is new.)", PlayerPawn.GetPrintableDisplayName(players[p].cls)));
			}
			return;
		}
		int n = e.Args[0];
		if (n < 0 || n >= PlayerClasses.Size()) return;
		String why = Refusal(p);
		if (why != "") { Tell(p, why); return; }
		class<PlayerPawn> want = (class<PlayerPawn>)(PlayerClasses[n].Type);
		if (!want) return;
		if (players[p].cls == want)
		{
			mo.A_SetInventory("WoCoDClassChoice", n + 1);
			Tell(p, String.Format("You stay the %s.", PlayerPawn.GetPrintableDisplayName(want)));
			return;
		}
		// what comes along: keys and puzzle items, and the two markers Wrath of Cronos puts on a player who enters a level (the health bar over their head, damage numbers):
		// it does that on events this change does not raise, so the new body would be without them until the next level
		for (Inventory it = mo.Inv; it; it = it.Inv)
		{
			Name kind = it.GetClassName();
			if (!(it is "Key") && !(it is "PuzzleItem") && kind != 'Z_MyTopHP' && kind != 'DamNumTracker') continue;
			carryPlayer.Push(p); carryType.Push(it.GetClass()); carryAmount.Push(it.Amount);
		}
		Swap(p, want, n, PST_ENTER);
	}

	// Leave the old body and ask the engine for a new one of class "want": PST_ENTER builds a new character, PST_REBORN is a co-op respawn that keeps what the old body carried.
	void Swap(int p, class<PlayerPawn> want, int n, int state)
	{
		let mo = players[p].mo;
		// the old body stays for one tic: it must not block the new one (the engine telefrags what stands on a start spot), be hit or be seen
		mo.bSolid = false;
		mo.bShootable = false;
		mo.bInvisible = true;
		mo.bNoGravity = true;
		mo.bNoInteraction = true;
		mo.Vel = (0, 0, 0);
		mo.A_ChangeLinkFlags(true);
		hidden[p] = null;                      // it stays unseen
		leftover[p] = mo;
		rejoin[p] = state == PST_ENTER;
		players[p].cls = want;
		players[p].CurrentPlayerClass = n;
		players[p].playerstate = state;
	}

	// The engine has built the new body (this runs inside that, before any script gets its next turn).
	override void PlayerSpawned(PlayerEvent e)
	{
		Settle(e.PlayerNumber);
	}

	override void PlayerRespawned(PlayerEvent e)
	{
		Settle(e.PlayerNumber);
	}

	void Settle(int p)
	{
		if (p < 0 || p >= MAXPLAYERS || !leftover[p] || !players[p].mo || players[p].mo == leftover[p]) return;
		let old = leftover[p];
		leftover[p] = null;
		if (rejoin[p])
		{
			// the old body's scripts run once more (see the top of this file): it has just been emptied by the engine, so Wrath of Cronos' level-up loop is told there is nothing to count
			let top = CVar.FindCVar("Woc_MaxLevel");
			old.A_SetInventory("Level", top ? top.GetInt() : 100);
			old.GiveInventory("XP", 1);
		}
		else old.Destroy();                      // a co-op respawn: the engine has moved the scripts to the new body already
		Arrived(p, players[p].mo);
	}

	// Show a player who is choosing as the glow, and as themselves again afterwards.
	void Glow(int p)
	{
		let mo = players[p].mo;
		if (playeringame[p] && mo && players[p].playerstate == PST_LIVE && !leftover[p] && Choosing(p))
		{
			Vector3 at = mo.pos + (0, 0, mo.height * 0.6);
			if (!orb[p]) orb[p] = Actor.Spawn("WoCoDClassOrb", at);
			else orb[p].SetOrigin(at, true);
			// nobody should have a ball of light in their own face: it is not drawn on its owner's machine (a decoration nothing else looks at)
			if (orb[p]) orb[p].bInvisible = p == consoleplayer;
			mo.bInvisible = true;
			hidden[p] = mo;
			return;
		}
		if (hidden[p]) { hidden[p].bInvisible = false; hidden[p] = null; }
		if (orb[p]) orb[p].Destroy();
	}

	// a player must not carry the invisibility into the next level, where this handler is a new one
	override void WorldUnloaded(WorldEvent e)
	{
		for (int p = 0; p < MAXPLAYERS; p++) if (hidden[p]) { hidden[p].bInvisible = false; hidden[p] = null; }
	}

	override void WorldTick()
	{
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			Glow(p);
			if (!playeringame[p]) continue;
			let mo = players[p].mo;
			if (!mo || players[p].playerstate != PST_LIVE) continue;
			if (leftover[p]) { Settle(p); continue; }           // (nothing to do until the new body has arrived)
			// has the engine put a picked player back into the starting class? (see the top of this file)
			int n = mo.CountInv("WoCoDClassChoice") - 1;
			class<PlayerPawn> want = (n >= 0 && n < PlayerClasses.Size()) ? (class<PlayerPawn>)(PlayerClasses[n].Type) : null;
			if (want && players[p].cls != want)
			{
				if (mo.health > 0 && players[p].morphtics == 0 && !mo.Alternative) Swap(p, want, n, PST_REBORN);
				continue;
			}
			// (only once the body is of the class it is meant to be: until then what it carries is not its own either)
			if (mo.health > 0 && players[p].morphtics == 0 && !mo.Alternative && ((level.time + p) & 3) == 0) Scrub(p);
		}
	}

	void Arrived(int p, PlayerPawn mo)
	{
		for (int i = carryPlayer.Size() - 1; i >= 0; i--)
		{
			if (carryPlayer[i] != p) continue;
			if (mo.CountInv(carryType[i]) < carryAmount[i]) mo.A_SetInventory(carryType[i], carryAmount[i]);
			carryPlayer.Delete(i); carryType.Delete(i); carryAmount.Delete(i);
		}
		bool picked = mo.CountInv("WoCoDClassChoice") == 0;          // a new character (the second respawn of a picked player brings the item along)
		mo.A_SetInventory("WoCoDClassChoice", players[p].CurrentPlayerClass + 1);
		if (picked) Tell(p, String.Format("You are now the %s.", PlayerPawn.GetPrintableDisplayName(mo.GetClass())));
	}
}

// Opens the menu by itself, once per game, for the player of this machine if they are choosing, and notices when they leave it.
class WoCoDClassPickUI : StaticEventHandler
{
	ui bool offered;
	ui bool watching;    // the menu was opened by this handler and has not gone yet
	ui bool seen;        // ...and it has been on the screen
	ui int lastTime;

	override void UiTick()
	{
		if (gamestate != GS_LEVEL) return;
		if (level.totaltime < lastTime) { offered = false; watching = false; }      // another game was started (or an earlier save loaded)
		lastTime = level.totaltime;
		if (watching)
		{
			if (Menu.GetCurrentMenu()) { seen = true; return; }
			if (!seen) return;
			// gone: if nothing was picked in it, they keep the class they have (a pick is sent before the menu closes, so it counts first)
			watching = false;
			EventHandler.SendNetworkEvent("woccod_keepclass");
			return;
		}
		if (offered || level.maptime < 35 || Menu.GetCurrentMenu() || !WoCoDClassPickHandler.Choosing(consoleplayer)) return;
		offered = true;
		watching = true;
		seen = false;
		Menu.SetMenu("WoCoDClassPick");
	}
}

// One line of the class menu (MENUDEF: WoCoDClassItem "name", place in the class list)
class OptionMenuItemWoCoDClassItem : OptionMenuItemSubmenu
{
	int mClassNum;

	OptionMenuItemWoCoDClassItem Init(String label, int classNum)
	{
		Super.Init(label, 'None');
		mClassNum = classNum;
		return self;
	}

	override bool Activate()
	{
		Menu.MenuSound("menu/choose");
		EventHandler.SendNetworkEvent("woccod_pickclass", mClassNum);
		// back to the game, also when the menu was opened through Options
		for (int i = 0; i < 8 && Menu.GetCurrentMenu(); i++) Menu.GetCurrentMenu().Close();
		return true;
	}
}
