// ============================================================================================================
// Character screen, core: what the character IS (read from inventory items, as Wrath of Cronos stores it), and the requests the screen can make.
//
// Wrath of Cronos keeps the whole RPG in inventory items: Level, XP, LvlUpPoints (stat points), LvlUp (skill points), SkillPoint (skill points spent), the six stats
// (Strength ... Charisma), one rank item per ability (MightyBlow ...), SkillSlot1-4 (which ability the four ability keys use), SpecChosen / IsDestroyer ... (the path), and the
// class marker ImAFighter ... Its own menu is a script that reads the keyboard ("WOC MAINMENU"). This screen replaces it and does the same
// changes itself, with the same numbers, as network events (every machine runs the same request, so co-op stays in step).
// A class Wrath of Cronos does not know (the Shapeshifter) has none of the markers: its stats count, but they change nothing but the number (as in the original).
// ============================================================================================================

class CharInfo
{
	// item names are looked up when the screen runs, not when the mod is compiled: a name this build does not have then simply counts as 0 (an item a path or a power may not define)
	clearscope static int Has(Actor mo, String n) { return mo.CountInv(n); }
	play static void Give(Actor mo, String n, int a) { mo.GiveInventory(n, a); }
	play static void Take(Actor mo, String n, int a) { mo.TakeInventory(n, a); }
	play static void SetInv(Actor mo, String n, int a) { mo.A_SetInventory(n, a); }

	clearscope static CharDataStore S() { return CharDataStore(StaticEventHandler.Find("CharDataStore")); }

	// 0 Fighter, 1 Cleric, 2 Mage, 3 Hunter, 4 Necromancer, 5 Assassin, -1 = a class WoC does not know
	clearscope static int ClassOf(Actor mo)
	{
		let s = S();
		if (!s || !mo) return -1;
		for (int i = 0; i < 6; i++) if (Has(mo, s.clsMarker[i]) > 0) return i;
		return -1;
	}

	// The class whose SKILL TREE a character has: the six Wrath of Cronos classes, and the Shapeshifter (class 6: three trees of two skills, shape\ShapeSkills.zs). The other
	// numbers of a class (health and magick formulas, the paths) are Wrath of Cronos' own and only exist for ClassOf() >= 0.
	const SHAPE_CLS = 6;
	clearscope static int SkillClassOf(Actor mo)
	{
		int c = ClassOf(mo);
		if (c >= 0) return c;
		return (mo && mo is "ShapeshifterPlayer") ? SHAPE_CLS : -1;
	}

	clearscope static String StatName(int i)
	{
		String s[] = { "Strength", "Agility", "Constitution", "Wisdom", "Intellect", "Charisma" };
		return s[clamp(i, 0, 5)];
	}

	// ---- the per-class numbers of WoC's SetMaximumHealth / SetMagickCapacity / SetManaCapacity (all six classes in the order above) ----
	clearscope static int HpBase(int c)   { int v[] = { 130, 100, 55, 85, 70, 75 }; return v[clamp(c, 0, 5)]; }
	clearscope static int HpSub(int c)    { int v[] = { 16, 14, 8, 11, 9, 11 }; return v[clamp(c, 0, 5)]; }
	clearscope static int HpPer(int c)    { int v[] = { 6, 5, 2, 4, 3, 4 }; return v[clamp(c, 0, 5)]; }        // maximum health per point of Constitution / per level
	clearscope static int MagPer(int c)   { int v[] = { 2, 3, 6, 4, 5, 4 }; return v[clamp(c, 0, 5)]; }        // magick (and mana) per point of Wisdom (Intellect) / per level

	// ---- abilities ----
	// the display name of the ability whose rank item is "item" (for "needs X")
	clearscope static String AbilityByItem(int cls, String item)
	{
		let s = S();
		for (int a = 0; a < 16; a++) if (s.abItem[cls * 16 + a] ~== item) return s.abName[cls * 16 + a];
		return item;
	}

	// "" when ability a can be ranked up now, else the reason
	clearscope static String RankBlock(Actor mo, int cls, int a)
	{
		let s = S();
		if (cls < 0) return "This class has no abilities.";
		if (a < 0 || a >= s.abCount[cls]) return "There is no such ability.";
		int k = cls * 16 + a;
		if (Has(mo, s.abItem[k]) >= 10) return "Already at the highest rank.";
		if (Has(mo, "LvlUp") < 1) return "No skill points to spend. You gain one with every level.";
		if (s.abPts[k] > 0 && Has(mo, "SkillPoint") < s.abPts[k]) return String.Format("Needs %d skill points spent (you have spent %d).", s.abPts[k], Has(mo, "SkillPoint"));
		// a skill may need its parent at a rank above 1 (abPreRank: the Shapeshifter's second skills need the first at the highest rank, 10)
		int need = s.abPreRank[k];
		if (s.abPre1[k] != "" && !PreMet(mo, s.abPre1[k], need)) return need > 1 ? String.Format("Needs %s at rank %d first.", PreNames(cls, s.abPre1[k]), need) : String.Format("Needs %s learned first.", PreNames(cls, s.abPre1[k]));
		if (s.abPre2[k] != "" && !PreMet(mo, s.abPre2[k], need)) return need > 1 ? String.Format("Needs %s at rank %d first.", PreNames(cls, s.abPre2[k]), need) : String.Format("Needs %s learned first.", PreNames(cls, s.abPre2[k]));
		return "";
	}

	// a requirement is one skill ("HookShot") or several of which any one will do ("Enfeeble|SummonShadow|Blight", the Necromancer's Darkness)
	clearscope static bool PreMet(Actor mo, String spec, int need)
	{
		Array<String> opts;
		spec.Split(opts, "|");
		for (int i = 0; i < opts.Size(); i++) if (Has(mo, opts[i]) >= need) return true;
		return false;
	}
	clearscope static String PreNames(int cls, String spec)
	{
		Array<String> opts;
		spec.Split(opts, "|");
		String r = "";
		for (int i = 0; i < opts.Size(); i++) r = r .. (i == 0 ? "" : (i == opts.Size() - 1 ? " or " : ", ")) .. AbilityByItem(cls, opts[i]);
		return r;
	}

	// ---- the path (specialisation): -1 none, else 0-2 ----
	clearscope static int PathOf(Actor mo, int cls)
	{
		let s = S();
		if (cls < 0) return -1;
		for (int p = 0; p < 3; p++) if (Has(mo, s.spItem[cls * 3 + p]) > 0) return p;
		return -1;
	}

	// ---- the numbers the stats page shows (the formulas of WoC's own stat screen) ----
	// the share of damage you take, in percent (100 = all of it)
	clearscope static int DamageTakenPct(Actor mo)
	{
		double r = mo.DamageFactor;
		for (int i = 1; i <= 8; i++) r *= 1.0 - Has(mo, String.Format("Armour%dCount", i)) * 0.01;
		double prot[] = { 0.85, 0.833, 0.81634, 0.80001, 0.78401, 0.76833, 0.75297, 0.73791, 0.72315, 0.70869 };
		double defl[] = { 0.7, 0.672, 0.64512, 0.61932, 0.59454, 0.57076, 0.54793, 0.52601, 0.50497, 0.48477 };
		double curse[] = { 1.9, 1.8, 1.7, 1.6, 1.5, 1.4, 1.3, 1.2, 1.1, 1.0 };
		for (int j = 1; j <= 10; j++)
		{
			if (Has(mo, String.Format("PowerProtect%d", j)) > 0) r *= prot[j - 1] + 0.01;
			if (Has(mo, String.Format("PowerDeflectionDefense%d", j)) > 0) r *= defl[j - 1] + 0.01;
			if (Has(mo, String.Format("PowerBeserkCurse%d", j)) > 0) r *= curse[j - 1] + 0.01;
		}
		if (Has(mo, "Temperance") > 0) r *= 1.0 - 0.06 * Has(mo, "Temperance");
		if (Has(mo, "PowerRallyDefense") > 0) r *= 0.86;
		if (Has(mo, "PowerProtectInquisitor") > 0) r *= 0.91;
		if (Has(mo, "BruiserWeapon") > 0) r *= 0.51;
		if (Has(mo, "RingofManaAttractionTracker") > 0) r *= 0.91;
		if (Has(mo, "PowerIcebornArmor") > 0) r *= 0.91;
		if (Has(mo, "PowerGhoulProtection") > 0) r *= 0.86;
		if (Has(mo, "PowerInterventionProtect") > 0) r *= 0.51;
		if (Has(mo, "PowerVanguardLastStand") > 0) r *= 0.51;
		return int(r * 100.);
	}

	clearscope static double MaxMP(Actor mo) { let it = mo.FindInventory("MP"); return it ? it.MaxAmount : 0; }

	clearscope static double HealthRegen(Actor mo)
	{
		double mh = Has(mo, "CurrentMaxHealth");
		double r = mh * 0.02 + Has(mo, "CharmOfSpiritTracker") * mh * 0.01;
		if (Has(mo, "IsVanguard") > 0 && mh > 0) r += r * (mh - mo.health) / (mh / 2.);
		return r;
	}

	clearscope static double MagickRegen(Actor mo)
	{
		return MaxMP(mo) * 0.02 + Has(mo, "CharmOfSpiritTracker") * MaxMP(mo) * 0.01;
	}
}

// ---- play side: the requests from the screen (network events, run on every machine) --------------------------------------------------------
class CharHandler : EventHandler
{
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let mo = players[e.Player].mo;
		if (!mo || mo.health <= 0) return;
		let s = CharInfo.S();
		if (!s) return;

		if (e.Name == "char_stat") RaiseStat(mo, e.Args[0], e.Args[1]);
		else if (e.Name == "char_abil") RankUp(mo, e.Args[0]);
		else if (e.Name == "char_slot")
		{
			// ability key slot Args[0] (1-4) now uses ability Args[1] (0-15)
			int slot = e.Args[0], a = e.Args[1];
			if (slot < 1 || slot > 4 || a < 0 || a > 15 || CharInfo.ClassOf(mo) < 0) return;
			CharInfo.SetInv(mo, String.Format("SkillSlot%d", slot), a);
		}
		else if (e.Name == "char_path") ChoosePath(mo, e.Args[0]);
		else if (e.Name == "char_mix")
		{
			int a = e.Args[0], b = e.Args[1];
			int nf = CharInfo.S().flCount;
			if (a < 0 || a >= nf || b < 0 || b >= nf) return;
			mo.A_CallSpecial(226, 612, 0, a, b);                    // Wrath of Cronos' own mixing script: checks the flasks, rolls the chance, makes the flask
		}
		else if (e.Name == "char_legacy")
		{
			mo.A_CallSpecial(226, 600, 0);                           // the original menu key (also what closes a shop)
		}
	}

	// Strength / Agility / Constitution / Wisdom / Intellect / Charisma: Args = which (0-5), how many (1 or 5). WoC's menu: each point costs one of the level-up points.
	void RaiseStat(Actor mo, int stat, int n)
	{
		if (stat < 0 || stat > 5 || n < 1) return;
		n = min(n, 5);
		int pts = CharInfo.Has(mo, "LvlUpPoints");
		if (pts < 1) return;
		n = min(n, pts);
		CharInfo.Give(mo, CharInfo.StatName(stat), n);
		int c = CharInfo.ClassOf(mo);
		if (c >= 0)
		{
			int lvl = CharInfo.Has(mo, "Level");
			if (stat == 2)
			{
				// Constitution: the new maximum health, and the same number of points more health right now
				int mh = CharInfo.HpBase(c) + (lvl + CharInfo.Has(mo, "Constitution") - CharInfo.HpSub(c)) * CharInfo.HpPer(c);
				CharInfo.SetInv(mo, "CurrentMaxHealth", mh);
				let pp = PlayerPawn(mo);
				if (pp) pp.MaxHealth = CharInfo.Has(mo, "CurrentMaxHealth");
				mo.health += CharInfo.HpPer(c) * n;
				if (mo.player) mo.player.health = mo.health;
			}
			else if (stat == 3)
			{
				// Wisdom: more magick room, and the same number of points of magick right now
				let mp = mo.FindInventory("MP");
				if (mp) mp.MaxAmount = (10 + CharInfo.Has(mo, "Wisdom") * CharInfo.MagPer(c)) + lvl * CharInfo.MagPer(c);
				CharInfo.Give(mo, "MP", CharInfo.MagPer(c) * n);
			}
			else if (stat == 4)
			{
				// Intellect: more room for both manas
				int cap = (50 + CharInfo.MagPer(c) * CharInfo.Has(mo, "Intellect")) + lvl * CharInfo.MagPer(c);
				let m1 = mo.FindInventory("Mana1"); if (m1) m1.MaxAmount = cap;
				let m2 = mo.FindInventory("Mana2"); if (m2) m2.MaxAmount = cap;
			}
		}
		CharInfo.Take(mo, "LvlUpPoints", n);
	}

	// one more rank of ability a (WoC's UpgradeSkill: needs a skill point, rank under 10, and the ability's own requirements)
	void RankUp(Actor mo, int a)
	{
		int c = CharInfo.SkillClassOf(mo);
		if (c < 0 || a < 0 || a > 15) return;
		if (CharInfo.RankBlock(mo, c, a) != "") return;
		let s = CharInfo.S();
		CharInfo.Give(mo, s.abItem[c * 16 + a], 1);
		CharInfo.Take(mo, "LvlUp", 1);
		CharInfo.Give(mo, "SkillPoint", 1);
	}

	// the path (specialisation): level 15, once
	void ChoosePath(Actor mo, int p)
	{
		int c = CharInfo.ClassOf(mo);
		if (c < 0 || p < 0 || p > 2) return;
		if (CharInfo.Has(mo, "Level") < 15 || CharInfo.Has(mo, "SpecChosen") > 0) return;
		let s = CharInfo.S();
		CharInfo.Give(mo, "SpecChosen", 1);
		CharInfo.Give(mo, s.spItem[c * 3 + p], 1);
		// WoC's SetSpec: the Mage paths bring their own damage and armour powers; the other two are switched off
		if (CharInfo.Has(mo, "IsPyro") > 0) { CharInfo.Give(mo, "PyroDamage", 1); CharInfo.Give(mo, "PyroArmor", 1); } else { CharInfo.Take(mo, "PowerPyroDamage", 1); CharInfo.Take(mo, "PowerPyroArmor", 1); }
		if (CharInfo.Has(mo, "IsIceborn") > 0) { CharInfo.Give(mo, "IcebornDamage", 1); CharInfo.Give(mo, "IcebornArmor", 1); } else { CharInfo.Take(mo, "PowerIcebornDamage", 1); CharInfo.Take(mo, "PowerIcebornArmor", 1); }
		if (CharInfo.Has(mo, "IsArchon") > 0) { CharInfo.Give(mo, "ArchonDamage", 1); CharInfo.Give(mo, "ArchonArmor", 1); } else { CharInfo.Take(mo, "PowerArchonDamage", 1); CharInfo.Take(mo, "PowerArchonArmor", 1); }
	}
}
