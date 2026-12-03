// WoCoD options: Infinite Lives, Monster Infighting and Randomize Enemies. All are "server" CVars (see CVARINFO.woccod),
// so in co-op everyone uses the host's value, and everything below is deterministic so all machines stay in sync.

// Marks a monster whose NOTARGET flag the Infighting option cleared (so switching the option off can restore it).
class WoCoDInfightMark : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE;
	}
}

class WoCoDHandler : EventHandler
{
	// Monsters that WoC's own spawners (SpotZs.zs) choose from. Randomize Enemies swaps map monsters for these.
	const POOL = "_Beast,_Bormereth,_BruiserDemon,_Centaur,_CentaurLeader,_ChainMailEttin,_ClinkHeretic,_DarkImp,_DarkPatriarch,_Demon1,_Demon2,_Demon5,_Ettin,_Firedemon,_FireDemonQueen,_Ghostie,_ImpWarlord,_IronLich,_MummyLeader,_MummyLeaderGhost,_Snake,_Sorcerer1,_Vampire,_Wraith,ApprenticeofDsparil,BlackKnight,BloodSatyr,CentaurWarchief,ChainmailEttin,CrimsonLich,CultZealot,DarkPatriarch,Demon3,Demon4,Demon5,Disciple,DreadKnight,EarthLich,FireDemonCommander,FireDemonLeader,FireDemonQueen,FireImp,Ghostie,GhostieBuried,GoldGolem,GunCrusader,Guru,Hierophant,IceGolem,IceImp,IceStalker,IceStalkerleader,ImpWarlord,IronGolem,KnightArcher,KnightArcherLord,KnightGhost,LavaGolem,Medusa,MysticDiabolist,NewBishop,NewCacodemon,NewCentaur,NewCentaurLeader,NewDemon,NewDemon1,NewDemon2,NewDoomImp2,NewEttin,NewFatso2,NewFireDemon,NewIceGuy,NewKnightGhost,NewMinotaurHeretic,NewSerpent,NewSerpentLeader,NewWizard,NewWraith,NewWraithBuried,PoisonImp,PoisonWraith,PoisonWraithBuried,Priest,PyroSuccubusfly,Roach,Satyr,ShadowBeast,ShadowHunter,ShadowWizard,SkullWizard,SludgeGolem,StoneGolem,Succubus,Vampire,Vore,Wicked";

	int randomizeCountdown;

	override void WorldLoaded(WorldEvent e)
	{
		// Only a fresh map load: not a savegame, not coming back to a hub map you already visited.
		randomizeCountdown = (e.IsSaveGame || e.IsReopen) ? 0 : 3;
	}

	override void WorldTick()
	{
		let lives = CVar.FindCVar('WoCoD_InfiniteLives');
		if (lives && lives.GetBool()) KeepLivesFull();

		// every 6th tic (cheap): keep monsters' NOTARGET flag in line with the Infighting option
		if (level.time % 6 == 0)
		{
			let inf = CVar.FindCVar('WoCoD_Infighting');
			if (inf) UpdateInfighting(inf.GetBool());
		}

		// The map's monsters only appear after the first tic or two (WoC and Cult of Despair create them through
		// spawners), so wait 3 tics; that is still before WoC's own random spawners act (tic 4).
		if (randomizeCountdown > 0 && --randomizeCountdown == 0)
		{
			let rnd = CVar.FindCVar('WoCoD_RandomizeEnemies');
			if (rnd && rnd.GetBool()) RandomizeEnemies();
		}
	}

	// ---- Infinite Lives ---------------------------------------------------------------------------------------
	// WoC takes one SurvLifes on every death and ends the run at zero. Topping everybody up every tic means the
	// count is back to full before the next death, so it never runs out. (SurvLifes is a Wrath of Cronos item.)
	void KeepLivesFull()
	{
		class<Inventory> lifeCls = "SurvLifes";
		int most = GetDefaultByType(lifeCls).MaxAmount;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let life = players[i].mo.FindInventory(lifeCls);
			if (!life || life.Amount < most) players[i].mo.A_SetInventory(lifeCls, most);
		}
	}

	// ---- Infighting ---------------------------------------------------------------------------------------------
	// Wrath of Cronos sets NOTARGET on its monsters when they spawn. A monster that was hurt by an actor with NOTARGET
	// never turns on it, so monsters hit by each other's attacks just ignore it: no infighting. (Plain Hexen monsters
	// do fight back.) With the option on, NOTARGET is cleared on ordinary
	// hostile monsters, so they retaliate against whoever hurt them, as in Doom. WoC's own "don't harm your own species"
	// rule is separate and stays, so a pack still won't shoot itself. Bosses (NOTARGET + NOPAIN) are left alone.
	// Monsters we changed carry a marker so that switching the option off puts NOTARGET back on exactly those monsters.
	void UpdateInfighting(bool on)
	{
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor a;
		while ((a = Actor(it.Next())))
		{
			if (!a.bIsMonster || a.player) continue;
			if (on)
			{
				// WoC gives its bosses NOTARGET *and* NOPAIN together, so "no pain" doubles as the boss test
				if (!a.bNoTarget || a.bFriendly || a.bBoss || a.bNoPain) continue;
				a.bNoTarget = false;
				a.GiveInventory("WoCoDInfightMark", 1);
			}
			else
			{
				let mark = a.FindInventory("WoCoDInfightMark");
				if (!mark) continue;
				a.bNoTarget = true;
				mark.Destroy();
			}
		}
	}

	// ---- Randomize Enemies --------------------------------------------------------------------------------------
	void RandomizeEnemies()
	{
		Array<String> names;
		String csv = POOL;
		csv.Split(names, ",");
		Array<class<Actor> > pool;
		for (int i = 0; i < names.Size(); i++)
		{
			class<Actor> c = (class<Actor>)(names[i]);
			if (!c) continue;
			let d = GetDefaultByType(c);
			if (d.bIsMonster && !d.bBoss && !d.bFriendly) pool.Push(c);
		}
		if (pool.Size() == 0) return;

		Array<Actor> victims;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor a;
		while ((a = Actor(it.Next())))
		{
			if (CanRandomize(a)) victims.Push(a);
		}
		int swapped = 0;
		for (int i = 0; i < victims.Size(); i++)
		{
			if (SwapMonster(victims[i], pool)) swapped++;
		}
		Console.Printf("Hexen Prwockle: randomized %d of %d enemies", swapped, victims.Size());
	}

	// WoC gives every monster the shared TID 500 as it spawns, so that one does not mean "a map script cares".
	const WOC_MONSTER_TID = 500;

	// Ordinary hostile monsters only. Anything scripted is left alone: bosses and boss-sized monsters (1000+ health),
	// friendly/dormant monsters, anything with its own TID or a death special (map scripts may be waiting on it), and
	// critters that do not count as kills.
	bool CanRandomize(Actor a)
	{
		if (a.player || !a.bIsMonster || a.bFriendly || a.bBoss || a.bDormant || !a.bCountKill) return false;
		if (a.health <= 0 || a.special != 0) return false;
		if (a.tid != 0 && a.tid != WOC_MONSTER_TID) return false;
		if (GetDefaultByType(a.GetClass()).health >= 1000) return false;
		if (a is "BaseSpotZ") return false;
		return true;
	}

	// Replaces one monster with a random one of comparable toughness (default health within 0.4x-2.5x) that is not
	// bigger than the original (so it cannot end up stuck in a wall). If nothing qualifies the monster is left alone.
	bool SwapMonster(Actor a, Array<class<Actor> > pool)
	{
		let src = GetDefaultByType(a.GetClass());
		double wantHp = max(1, src.health);
		double maxRadius = max(src.radius, 16) * 1.4;
		double maxHeight = max(src.height, 32) * 1.4;
		Array<class<Actor> > fits;
		for (int i = 0; i < pool.Size(); i++)
		{
			let d = GetDefaultByType(pool[i]);
			double ratio = d.health / wantHp;
			if (ratio < 0.4 || ratio > 2.5) continue;
			if (d.radius > maxRadius || d.height > maxHeight) continue;
			fits.Push(pool[i]);
		}
		if (fits.Size() == 0) return false;

		class<Actor> pick = fits[Random[WoCoDRand](0, fits.Size() - 1)];
		Actor n = Actor.Spawn(pick, a.pos, ALLOW_REPLACE);
		if (!n) return false;
		n.angle = a.angle;
		n.pitch = a.pitch;
		n.roll = a.roll;
		n.bAmbush = a.bAmbush;
		a.Destroy();
		return true;
	}
}
