// ============================================================================================================
// Hidden secrets. Each needs its own game file built in (tools\import-packs.ps1); without it nothing happens.
// ============================================================================================================

class WoCoDDogPat : Inventory
{
	Default
	{
		Inventory.MaxAmount 16;
		Inventory.InterHubAmount 16;
		+INVENTORY.UNDROPPABLE;
	}
}

class WoCoDEggHandler : EventHandler
{
	const PATS = 10;
	const CRITTER_WARP = 105;            // tics from the last critter's death to the warp to Doom 2 (3 s)
	Array<int> lowering;                 // Hell's Maw: the sectors being lowered
	Array<double> lowerTo;
	int critterWarp;                     // countdown to the warp to Doom 2 (0 = not running)

	override void WorldTick()
	{
		if (level.MapName ~== "MAP10") { CheckPats(); TickCritters(); }
		else if (level.MapName ~== "HER08") MoveFloors();
	}

	// ---- the critters ----
	// Everything alive and small in the village that a player can kill. (Cult of Despair places them with the map's opening script: _FriendlyChicken / _FriendlyPig, Crow1 / Crow2,
	// Firefly. NiceDog / NiceDog2 are decorations that cannot be hurt, so they are not critters.)
	static bool IsCritter(Actor a)
	{
		return a is "_FriendlyChicken" || a is "_FriendlyPig" || a is "_FriendlyBunny" || a is "Crow1" || a is "Crow2" || a is "Firefly" || a is "SmallSpiderHanging";
	}

	// Cult of Despair makes some of these creatures FRIENDLY, and Wrath of Cronos' melee weapons skip friendly monsters, so they lose the flag as they spawn.
	// A hurt one fights back, like any monster. They still do not count as kills.
	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.Thing;
		if (t && t.bFriendly && !t.player && level.MapName ~== "MAP10" && IsCritter(t)) t.bFriendly = false;
	}

	// the critters still alive, not counting "except" (the one that is just dying)
	int CrittersLeft(Actor except)
	{
		int n = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) { if (a != except && IsCritter(a) && a.health > 0 && !a.bKilled) n++; }
		return n;
	}

	void CritterDied(Actor t)
	{
		if (critterWarp > 0 || CrittersLeft(t) > 0 || !LevelInfo.MapExists("D2M01")) return;
		critterWarp = CRITTER_WARP;
		Console.Printf("The last creature in the village falls. The wind stops. Everything is quiet...");
	}

	void TickCritters()
	{
		if (critterWarp <= 0) return;
		critterWarp--;
		if (critterWarp > 0) return;
		Console.Printf("The sky above Everwinter tears open. Something is waiting on the other side...");
		level.ChangeLevel("D2M01", 0, CHANGELEVEL_NOINTERMISSION, -1);
	}

	// "netevent critters": what is left (only the asker sees the list)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "critters") || !(level.MapName ~== "MAP10") || e.Player != consoleplayer) return;
		int n = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!IsCritter(a) || a.health <= 0 || a.bKilled) continue;
			n++;
			if (n <= 6) Console.Printf("  %s at %d, %d (height %d)", a.GetClassName(), int(a.pos.x), int(a.pos.y), int(a.pos.z));
		}
		Console.Printf("%d critter%s left in the village.", n, n == 1 ? "" : "s");
	}

	// ---- the dog ----
	// "Use" in this engine is a flat ray along the floor plan (not at eye height: the dogs are lower than the player's eyes), 64 units long: a dog is patted when its
	// circle is crossed by that ray in front of the player, on about the same floor and in sight.
	void CheckPats()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let pl = players[i];
			let mo = pl.mo;
			if (!mo || mo.health <= 0) continue;
			if (!(pl.cmd.buttons & BT_USE) || (pl.oldbuttons & BT_USE)) continue;           // only the moment the button goes down
			let it = ThinkerIterator.Create("Actor");
			Actor a;
			while (a = Actor(it.Next()))
			{
				if (!(a is "NiceDog2")) continue;                          // the house dog only (the one by the fire, NiceDog, does not count)
				Vector2 to = a.pos.xy - mo.pos.xy;
				Vector2 fwd = (cos(mo.angle), sin(mo.angle));
				double along = to dot fwd;
				double side = abs(to.x * fwd.y - to.y * fwd.x);
				if (along <= 0. || along > 64. + a.radius || side > a.radius + 4.) continue;
				if (abs(a.pos.z - mo.pos.z) > 48.) continue;
				if (!mo.CheckSight(a)) continue;
				Pat(a);
				break;
			}
		}
	}
	void Pat(Actor dog)
	{
		// the dog barks (its own use already does; this makes sure of it, on the same sound channel so the two are one bark)
		if (dog) dog.A_StartSound("DogBarking", CHAN_BODY);
		if (!LevelInfo.MapExists("HER01")) return;
		int most = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			players[i].mo.GiveInventory("WoCoDDogPat", 1);
			most = max(most, players[i].mo.CountInv("WoCoDDogPat"));
		}
		if (most < PATS) return;
		for (int i = 0; i < MAXPLAYERS; i++) { if (playeringame[i] && players[i].mo) players[i].mo.A_SetInventory("WoCoDDogPat", 0); }
		Console.Printf("The dog's eyes flash. The air around you tears open...");
		level.ChangeLevel("HER01", 0, CHANGELEVEL_NOINTERMISSION, -1);
	}

	// ---- Hell's Maw ----
	override void WorldThingDied(WorldEvent e)
	{
		let t = e.Thing;
		if (t && level.MapName ~== "MAP10" && IsCritter(t)) { CritterDied(t); return; }
		if (!t || !(level.MapName ~== "HER08") || !(t is "Ironlich")) return;
		let it = ThinkerIterator.Create("Ironlich");
		Actor a;
		while (a = Actor(it.Next())) { if (a != t && !a.bKilled && a.health > 0) return; }
		// the last Iron Lich is dead: open the way
		let st = level.CreateSectorTagIterator(666);
		int idx;
		while ((idx = st.Next()) >= 0)
		{
			let sec = level.sectors[idx];
			double hz; Vertex v;
			[hz, v] = sec.FindHighestFloorSurrounding();
			if (hz < sec.floorplane.ZAtPoint(sec.centerspot)) { lowering.Push(idx); lowerTo.Push(hz); }
		}
		Console.Printf("The way is open.");
	}

	void MoveFloors()
	{
		for (int k = lowering.Size() - 1; k >= 0; k--)
		{
			let sec = level.sectors[lowering[k]];
			int res = sec.MoveFloor(4., lowerTo[k], 0, -1, false);
			if (res == 2) { lowering.Delete(k); lowerTo.Delete(k); }            // past the destination: done
		}
	}
}
