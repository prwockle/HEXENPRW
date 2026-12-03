// ============================================================================================================
// Shapeshifter: the form table. One ShapeFormDef per creature the player can become. To add a creature, add
// one AddForm(...) call in ShapeRegistry.OnRegister() below.
// ============================================================================================================

enum EShapeAttack
{
	SA_NONE = 0,
	SA_MELEE,       // sweep in front of you; optionally steals life
	SA_PROJ,        // one projectile
	SA_VOLLEY,      // `count` projectiles, one every `interval` tics, homing creatures keep their homing
	SA_SPREAD,      // `count` projectiles at once, `spread` degrees apart
	SA_LEAP,        // lunge forward and strike on landing
	SA_DASH,        // quick sideways/forward burst (a blur)
	SA_SHIELD,      // reflect projectiles and take much less damage for a moment
	SA_SHOT         // hitscan: `count` pellets, each wandering up to `spread` degrees off the aim
};

// Stat numbers used by Wrath of Cronos' "WOC Player Scale" (same as its STRENGTH, AGILITY ... constants)
enum EShapeStat
{
	SST_STR = 0, SST_AGI = 1, SST_CON = 2, SST_WIS = 3, SST_INT = 4, SST_CHA = 5
};

class ShapeAtk
{
	int kind;
	String proj;          // projectile class for SA_PROJ / SA_VOLLEY / SA_SPREAD
	int dmgMin, dmgMax;   // base damage; Wrath of Cronos' player scaling is applied on top
	int stat;             // which stat boosts it
	double range;         // melee range
	int count;            // missiles in a volley / spread
	double spread;        // degrees between missiles in a spread
	int interval;         // tics between volley shots
	int cooldown;         // tics the use takes (also the minimum time between uses)
	String snd;           // sound played when used (a melee blow plays hitSnd / missSnd instead)
	String hitSnd, missSnd;   // melee: what the original creature plays when its blow connects / misses ("" = use snd)
	bool mace;            // show the first-person mace swing while attacking
	bool lifesteal;       // melee heals you for the damage dealt
	double thrust;        // dash / leap speed
	int duration;         // shield length in tics
	int mana;             // what a use costs in: 0 nothing, 1 blue (Mana1), 2 green (Mana2), 3 yellow (MP, the Magick bar)
	int manaCost;
	String colorSrc;      // the projectile whose colour decides the mana colour (default: `proj`)
	bool locked;          // the numbers are final (read from a specific attack of the original): Tune() leaves them alone
	bool stuns;           // a blow of this attack that lands also stuns the creature it hits (the original's charge does: the Ettin's)
	double fan;           // melee: half the width of the sweep in degrees. A blow hits EVERY creature inside the fan (like the Cleric's mace), not just one. 0 = one target.
	Array<String> extraProj;   // further projectile classes fired in turn after `proj` (a creature that fires different spells at once)

	ShapeAtk Stun()
	{
		stuns = true;
		return self;
	}
	ShapeAtk Sweep(double halfAngle)
	{
		fan = halfAngle;
		return self;
	}
	ShapeAtk ColorOf(String s)
	{
		colorSrc = s;
		return self;
	}
	ShapeAtk Lock()
	{
		locked = true;
		return self;
	}
	ShapeAtk More(String csv)
	{
		Array<String> p;
		csv.Split(p, ",");
		for (int i = 0; i < p.Size(); i++) if (p[i].Length() > 0 && p[i] != proj) extraProj.Push(p[i]);
		return self;
	}
	// the projectile class for the i-th missile of this use
	String ProjAt(int i) const
	{
		if (extraProj.Size() == 0) return proj;
		int k = i % (extraProj.Size() + 1);
		return k == 0 ? proj : extraProj[k - 1];
	}

	static ShapeAtk MkMelee(int mn, int mx, int stat, double range, String snd, int cd, bool steal = false)
	{
		let a = new("ShapeAtk");
		a.kind = SA_MELEE; a.dmgMin = mn; a.dmgMax = mx; a.stat = stat; a.range = range; a.snd = snd; a.cooldown = cd;
		a.mace = true; a.lifesteal = steal;
		return a;
	}
	static ShapeAtk MkProj(String proj, int mn, int mx, int stat, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_PROJ; a.proj = proj; a.dmgMin = mn; a.dmgMax = mx; a.stat = stat; a.snd = snd; a.cooldown = cd;
		return a;
	}
	static ShapeAtk MkVolley(String proj, int count, int interval, int mn, int mx, int stat, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_VOLLEY; a.proj = proj; a.count = count; a.interval = interval; a.dmgMin = mn; a.dmgMax = mx;
		a.stat = stat; a.snd = snd; a.cooldown = cd;
		return a;
	}
	static ShapeAtk MkSpread(String proj, int count, double spread, int mn, int mx, int stat, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_SPREAD; a.proj = proj; a.count = count; a.spread = spread; a.dmgMin = mn; a.dmgMax = mx;
		a.stat = stat; a.snd = snd; a.cooldown = cd;
		return a;
	}
	static ShapeAtk MkLeap(int mn, int mx, int stat, double range, double thrust, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_LEAP; a.dmgMin = mn; a.dmgMax = mx; a.stat = stat; a.range = range; a.thrust = thrust; a.snd = snd;
		a.cooldown = cd; a.mace = true;
		return a;
	}
	static ShapeAtk MkDash(double thrust, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_DASH; a.thrust = thrust; a.snd = snd; a.cooldown = cd;
		return a;
	}
	static ShapeAtk MkShield(int duration, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_SHIELD; a.duration = duration; a.snd = snd; a.cooldown = cd;
		return a;
	}
	static ShapeAtk MkShot(int pellets, double spread, int mn, int mx, int stat, String snd, int cd)
	{
		let a = new("ShapeAtk");
		a.kind = SA_SHOT; a.count = pellets; a.spread = spread; a.dmgMin = mn; a.dmgMax = mx; a.stat = stat; a.snd = snd; a.cooldown = cd;
		return a;
	}
}

// one frame of a first-person weapon animation (see overlay\SHAPEFP.txt)
class ShapeFpFrame
{
	String spr;           // sprite prefix, e.g. "KNFG"
	int frame;            // frame letter as 0 = A
	int tics;
	double x, y;          // screen offset
	bool bright;          // fullbright
	bool strike;          // the blow lands / the shot leaves on this frame
}

class ShapeFpWeapon
{
	String name;
	bool melee;           // shown for melee blows and lunges; otherwise for shots and spells
	bool bright;          // the ready pose is fullbright
	Array<ShapeFpFrame> ready;
	Array<ShapeFpFrame> fire;
}

class ShapeFormDef
{
	int id;
	String name;
	String sprite;                       // 4-letter sprite prefix, e.g. "ETTN"
	String idle, walk, attack, pain, death;   // frame letters, in order
	int walkTics, attackTics, deathTics; // tics per frame
	String trans;                        // named palette swap from TRNSLATE ("" = none)
	double radius, height, speed, scale;
	bool flying;
	String sndPain, sndDeath;
	Array<Name> kills;                   // killing any monster that is (or descends from) one of these unlocks this form
	ShapeAtk a1, a2;                     // primary and alternate attack
	String sprAttack, sprPain, sprDeath; // a different sprite prefix for that phase ("" = the main one)
	ShapeFpWeapon fp;                    // the first-person weapon this shape holds (null = none); see SHAPEWEAPONS.txt and SHAPEFP.txt
	String fpShield;                     // first-person shield sprite prefix ("CSHL" = the Cleric's shield) shown while a shield attack is held
	ShapeAtk fallback;                   // what the shape does when it is out of mana: a plain melee swing
	String shieldPose;                   // frames shown while a shield is held up ("" = keep the normal animation)
	String sndActive;                    // the creature's own idle noise: the shape makes it when it jumps and when it lands hard (replaces the player's grunts)
	String hitSnd, missSnd;              // the original's melee hit / miss sounds (copied onto the melee attacks; the plain fallback swing uses them too)
	bool harmless;                       // an animal or a townsperson: no attacks at all
	bool noTint;                         // keep the creature's own colours (its art does not take the player-colour tint well)
	int hp;                             // the original creature's health (0 = unknown)
	double durability;                   // damage taken is multiplied by this: tougher creatures take less, frail ones more (see FinishStats)
	Array<Name> resType;                 // the original creature's damage factors: "Fire" 0.5 = takes half fire damage
	Array<double> resFactor;
}

// Holds the table. A StaticEventHandler so both the game code and the menu can reach it.
class ShapeRegistry : StaticEventHandler
{
	Array<ShapeFormDef> forms;
	Array<int> lookup;       // form id -> index into `forms` (-1: no such form)
	Array<ShapeFpWeapon> fpLib;   // the weapon library read from SHAPEFP.txt
	Array<String> manaProj;  // projectile class -> mana colour (1 blue, 2 green, 3 yellow), from the colour of its sprite
	Array<int> manaCol;
	Array<int> pal;          // the game's palette, r g b per entry, for the player-colour tint
	int stamp;               // changes every time the game is (re)started: a translation made in an earlier session is not valid

	static clearscope ShapeRegistry Get()
	{
		return ShapeRegistry(StaticEventHandler.Find("ShapeRegistry"));
	}

	clearscope ShapeFormDef Form(int id)
	{
		if (id >= 0 && id < lookup.Size() && lookup[id] >= 0) return forms[lookup[id]];
		return null;
	}

	// The picture of one frame (a letter, "A"..) of a creature's sprite, seen from the front, for the shape menu. A sprite lump is named PREFIX + frame letter + angle digit
	// ("ETTNA1", "ETTNA0" for a picture that serves every angle), and one lump may serve two frames or two angles ("ETTNA2A8", "KNGTA1D1": frame A and frame D look the same),
	// so every spelling is tried: the front view first, then the all-angle picture, then the shared ones, then the slightly turned ones. Invalid when the creature has none.
	static clearscope bool TryTex(String name, out TextureID t)
	{
		t = TexMan.CheckForTexture(name, TexMan.Type_Any);
		return t.IsValid();
	}
	static clearscope TextureID FrameTex(String spr, String fl)
	{
		TextureID t;
		if (spr.Length() == 0 || fl.Length() != 1) return t;
		String p = spr .. fl;
		if (TryTex(p .. "1", t) || TryTex(p .. "0", t) || TryTex(p .. "1" .. fl .. "5", t)) return t;
		for (int c = 65; c <= 93; c++)         // the frames a lump can be shared with: A to Z and [ \ ]
		{
			String o = String.Format("%c", c);
			if (o == fl) continue;
			// "CULTA1C1": the picture of frame A and of frame C from the front. This frame is the first name in the lump (p + 1 + other) or the second (other + 1 + this)
			if (TryTex(p .. "1" .. o .. "1", t) || TryTex(spr .. o .. "1" .. fl .. "1", t)) return t;
			if (TryTex(p .. "0" .. o .. "0", t) || TryTex(spr .. o .. "0" .. fl .. "0", t)) return t;
		}
		// no front view at all: the nearest turned ones (a picture and its mirror are written "A2A8")
		if (TryTex(p .. "2" .. fl .. "8", t) || TryTex(p .. "2", t) || TryTex(p .. "8", t)) return t;
		if (TryTex(p .. "3" .. fl .. "7", t) || TryTex(p .. "3", t) || TryTex(p .. "7", t)) return t;
		if (TryTex(p .. "4" .. fl .. "6", t) || TryTex(p .. "4", t) || TryTex(p .. "6", t) || TryTex(p .. "5", t)) return t;
		TextureID none;
		return none;
	}

	// add more creatures to an existing form's "killing these unlocks it" list
	void AddKills(int id, String killNames)
	{
		let f = Form(id);
		if (!f) return;
		Array<String> parts;
		killNames.Split(parts, ",");
		for (int i = 0; i < parts.Size(); i++) if (parts[i].Length() > 0) f.kills.Push(parts[i]);
	}

	// same as AddForm, for the generated table (ShapeFormsGen.zs): no palette swap, and a different sprite prefix is allowed per phase
	ShapeFormDef Gen(int id, String name, String sprite, String idle, String walk, int walkTics, String attack, int attackTics,
		String pain, String death, int deathTics, double radius, double height, double speed, double scale, bool flying,
		String sndPain, String sndDeath, String sprAttack, String sprPain, String sprDeath, String killNames, ShapeAtk a1, ShapeAtk a2)
	{
		let f = AddForm(id, name, sprite, idle, walk, walkTics, attack, attackTics, pain, death, deathTics, "",
			radius, height, speed, scale, flying, sndPain, sndDeath, killNames, a1, a2);
		f.sprAttack = sprAttack; f.sprPain = sprPain; f.sprDeath = sprDeath;
		return f;
	}

	// Reads SHAPEWEAPONS.txt: "Shape name = SPRT" lines naming each shape's first-person melee weapon sprites.
	static String Trim(String s)
	{
		int a = 0, b = s.Length();
		while (a < b && s.ByteAt(a) <= 32) a++;
		while (b > a && s.ByteAt(b - 1) <= 32) b--;
		return s.Mid(a, b - a);
	}

	// frames: "KNFG F 1 S; KNFG G 1 40/50 B" -> SPRT, letter, tics, then any of x/y, B (bright), S (strike)
	void ParseFpFrames(String s, Array<ShapeFpFrame> outList)
	{
		Array<String> toks;
		s.Split(toks, ";");
		for (int i = 0; i < toks.Size(); i++)
		{
			Array<String> raw;
			Trim(toks[i]).Split(raw, " ");
			Array<String> parts;
			for (int k = 0; k < raw.Size(); k++) if (raw[k].Length() > 0) parts.Push(raw[k]);
			if (parts.Size() < 3) continue;
			let fr = new("ShapeFpFrame");
			fr.spr = parts[0].MakeUpper();
			fr.frame = parts[1].MakeUpper().ByteAt(0) - 65;
			fr.tics = max(1, parts[2].ToInt());
			fr.x = 0; fr.y = 32;
			for (int k = 3; k < parts.Size(); k++)
			{
				if (parts[k] == "B") fr.bright = true;
				else if (parts[k] == "S") fr.strike = true;
				else
				{
					int sl = parts[k].IndexOf("/");
					if (sl > 0) { fr.x = parts[k].Left(sl).ToDouble(); fr.y = parts[k].Mid(sl + 1).ToDouble(); }
				}
			}
			outList.Push(fr);
		}
	}

	// the weapon library: overlay\SHAPEFP.txt
	void LoadFpLibrary()
	{
		fpLib.Clear();
		int lump = Wads.CheckNumForFullName("SHAPEFP.txt");
		if (lump < 0) return;
		String txt = Wads.ReadLump(lump);
		txt.Replace("\r", "");
		Array<String> rows;
		txt.Split(rows, "\n");
		ShapeFpWeapon cur = null;
		for (int i = 0; i < rows.Size(); i++)
		{
			String row = rows[i];
			int hash = row.IndexOf("#");
			if (hash >= 0) row = row.Left(hash);
			int eq = row.IndexOf("=");
			if (eq < 0) continue;
			String key = Trim(row.Left(eq)).MakeLower();
			String val = Trim(row.Mid(eq + 1));
			if (key == "weapon") { cur = new("ShapeFpWeapon"); cur.name = val; fpLib.Push(cur); }
			else if (cur)
			{
				if (key == "kind") cur.melee = (val.MakeLower() == "melee");
				else if (key == "ready") ParseFpFrames(val, cur.ready);
				else if (key == "fire") ParseFpFrames(val, cur.fire);
			}
		}
		for (int i = 0; i < fpLib.Size(); i++) if (fpLib[i].ready.Size() > 0 && fpLib[i].ready[0].bright) fpLib[i].bright = true;
	}

	ShapeFpWeapon FpByName(String n)
	{
		String l = n.MakeLower();
		for (int i = 0; i < fpLib.Size(); i++) if (fpLib[i].name.MakeLower() == l) return fpLib[i];
		return null;
	}

	// Reads SHAPEWEAPONS.txt: "Shape name = Weapon name" (a weapon from SHAPEFP.txt, or none) and "Shape name shield = SPRT".
	void LoadWeapons()
	{
		LoadFpLibrary();
		int lump = Wads.CheckNumForFullName("SHAPEWEAPONS.txt");
		if (lump < 0) return;
		String txt = Wads.ReadLump(lump);
		txt.Replace("\r", "");
		Array<String> rows;
		txt.Split(rows, "\n");
		for (int i = 0; i < rows.Size(); i++)
		{
			String row = rows[i];
			int hash = row.IndexOf("#");
			if (hash >= 0) row = row.Left(hash);
			int eq = row.IndexOf("=");
			if (eq < 0) continue;
			String nm = Trim(row.Left(eq)).MakeLower();
			String val = Trim(row.Mid(eq + 1));
			if (nm.Length() == 0) continue;
			bool isShield = nm.Length() > 7 && nm.Mid(nm.Length() - 7) == " shield";     // "Centaur shield = CSHL"
			if (isShield) nm = nm.Left(nm.Length() - 7);
			for (int k = 0; k < forms.Size(); k++)
			{
				if (forms[k].name.MakeLower() != nm) continue;
				if (isShield) { if (val.Length() == 4) forms[k].fpShield = val.MakeUpper(); }
				else forms[k].fp = FpByName(val);      // "none" (or an unknown name) = no weapon
			}
		}
	}

	// a shape's body: exactly the original creature's radius, height and sprite scale
	void Size(int id, double radius, double height, double scale)
	{
		let f = Form(id);
		if (!f) return;
		f.radius = radius; f.height = height; f.scale = scale;
	}

	// how far the shape's melee attacks and lunges reach (the original's radius + its melee range)
	void Reach(int id, double range)
	{
		let f = Form(id);
		if (!f) return;
		for (int w = 0; w < 2; w++)
		{
			ShapeAtk a = (w == 0) ? f.a1 : f.a2;
			if (a && (a.kind == SA_MELEE || a.kind == SA_LEAP)) a.range = range;
		}
	}

	// the creature's own noise (jump and hard-landing grunt)
	void Voice(int id, String active)
	{
		let f = Form(id);
		if (f) f.sndActive = active;
	}

	// the sounds the original creature's melee blow makes when it hits and when it misses
	void HitSounds(int id, String hit, String miss)
	{
		let f = Form(id);
		if (!f) return;
		f.hitSnd = hit; f.missSnd = miss;
		for (int w = 0; w < 2; w++)
		{
			ShapeAtk a = (w == 0) ? f.a1 : f.a2;
			if (a && (a.kind == SA_MELEE || a.kind == SA_LEAP)) { a.hitSnd = hit; a.missSnd = miss; }
		}
	}

	// the animation frames shown while a shield is held up ("" = keep the normal animation)
	void ShieldPose(int id, String pose)
	{
		let f = Form(id);
		if (f) f.shieldPose = pose;
	}

	// a creature with no attacks (an animal, a townsperson): the shape just walks about
	void Harmless(int id)
	{
		let f = Form(id);
		if (f) f.harmless = true;
	}

	// keep the creature's own colours: the shape is not tinted with the player colour
	void NoTint(int id)
	{
		let f = Form(id);
		if (f) f.noTint = true;
	}

	// Sets a shape's numbers from the original creature (the generated values are in ShapeFormsGen.zs): its damage ranges,
	// attack cooldowns, health and resistances. A 0 means "not known, keep what the form already has".
	// "res" is a list like "fire=0.5,ice=1.5,physical=0.75".
	void Tune(int id, int hp, int mMin, int mMax, int pMin, int pMax, int sMin, int sMax, int mCd, int pCd, String res)
	{
		let f = Form(id);
		if (!f) return;
		f.hp = hp;
		for (int w = 0; w < 2; w++)
		{
			ShapeAtk a = (w == 0) ? f.a1 : f.a2;
			if (!a || a.locked) continue;
			switch (a.kind)
			{
			case SA_MELEE:
				if (mMin > 0) { a.dmgMin = mMin; a.dmgMax = max(mMin, mMax); }
				if (mCd > 0) a.cooldown = mCd;
				break;
			case SA_LEAP:      // a lunge that ends in a blow: a little harder than the plain swing
				if (mMin > 0) { a.dmgMin = max(1, mMin * 5 / 4); a.dmgMax = max(a.dmgMin, mMax * 5 / 4); }
				break;
			case SA_PROJ:
			case SA_VOLLEY:
			case SA_SPREAD:
				if (pMin > 0) { a.dmgMin = pMin; a.dmgMax = max(pMin, pMax); }
				if (pCd > 0 && a.kind == SA_PROJ) a.cooldown = pCd;
				break;
			case SA_SHOT:
				if (sMin > 0) { a.dmgMin = sMin; a.dmgMax = max(sMin, sMax); }
				break;
			}
		}
		f.resType.Clear();
		f.resFactor.Clear();
		Array<String> parts;
		res.Split(parts, ",");
		for (int i = 0; i < parts.Size(); i++)
		{
			Array<String> kv;
			parts[i].Split(kv, "=");
			if (kv.Size() == 2) { f.resType.Push(Name(kv[0])); f.resFactor.Push(kv[1].ToDouble()); }
		}
	}

	// Frail creatures take more damage than tough ones. The Ettin, the shape you start as, is the yardstick (1.0); the rest follow the
	// 0.35 power of the health ratio, so an Imp takes about twice the damage an Ettin does and a boss about half.
	void ManaColor(String proj, int col)
	{
		manaProj.Push(proj);
		manaCol.Push(col);
	}

	int ManaOf(String proj, int def)
	{
		for (int i = 0; i < manaProj.Size(); i++) if (manaProj[i] == proj) return manaCol[i];
		return def;
	}

	// every ranged attack gets a mana colour (the colour of its projectile) and a cost (about one point per 10 of damage, 1 to 3 a missile)
	// and every shape gets the plain melee swing it falls back on when the mana is gone
	void AssignMana()
	{
		for (int i = 0; i < forms.Size(); i++)
		{
			let f = forms[i];
			if (f.id == 0) continue;
			for (int w = 0; w < 2; w++)
			{
				ShapeAtk a = (w == 0) ? f.a1 : f.a2;
				if (!a) continue;
				if (a.kind != SA_PROJ && a.kind != SA_VOLLEY && a.kind != SA_SPREAD && a.kind != SA_SHOT) continue;
				String src = a.colorSrc.Length() > 0 ? a.colorSrc : a.proj;
				a.mana = ManaOf(src, a.kind == SA_SHOT ? 3 : 1);
				int cnt = (a.kind == SA_PROJ) ? 1 : max(1, a.count);
				int per = clamp(int((a.dmgMin + a.dmgMax) / 20. + 0.5), 1, 3);
				a.manaCost = per * cnt;
			}
			// fallback: the creature's own melee if it has one, else a plain swing by health class
			ShapeAtk fb = null;
			for (int w = 0; w < 2 && !fb; w++)
			{
				ShapeAtk a = (w == 0) ? f.a1 : f.a2;
				if (a && a.kind == SA_MELEE) fb = a;
			}
			if (!fb)
			{
				int mn = 6, mx = 12;
				if (f.hp > 0 && f.hp < 200) { mn = 4; mx = 9; }
				else if (f.hp >= 600 && f.hp < 1500) { mn = 8; mx = 14; }
				else if (f.hp >= 1500 && f.hp < 4000) { mn = 9; mx = 16; }
				else if (f.hp >= 4000) { mn = 10; mx = 18; }
				String sn = f.a1 ? f.a1.snd : "";
				fb = ShapeAtk.MkMelee(mn, mx, SST_STR, 80, sn, 20).Lock();
				fb.hitSnd = f.hitSnd; fb.missSnd = f.missSnd;
			}
			f.fallback = fb;
		}
	}

	void FinishStats()
	{
		let e = Form(1);
		double ref = (e && e.hp > 0) ? e.hp : 1000.;
		for (int i = 0; i < forms.Size(); i++)
		{
			let f = forms[i];
			f.durability = (f.hp > 0) ? clamp(exp(0.35 * log(ref / f.hp)), 0.45, 2.0) : 1.0;
		}
		AssignMana();
	}

	void LoadPalette()
	{
		stamp = MSTime() | 1;
		pal.Clear();
		int lump = Wads.CheckNumForName("PLAYPAL", Wads.GlobalNamespace);
		if (lump < 0) return;
		String d = Wads.ReadLump(lump);
		if (d.Length() < 768) return;
		for (int i = 0; i < 768; i++) pal.Push(d.ByteAt(i));
	}

	// A palette that colours every entry of the game palette toward the player's own colour. strength 1..3 = light, medium, strong.
	// Brightness is kept (the tint is the player colour at the original pixel's luminance, blended in), so the creature keeps all its detail.
	// All three channels of the player colour count, not just the brightest one.
	TranslationID MakeTint(Color pc, int strength)
	{
		Translation t;
		double k = (strength <= 1) ? 0.35 : ((strength == 2) ? 0.6 : 0.85);
		double pr = pc.r, pg = pc.g, pb = pc.b;
		double m = max(pr, max(pg, pb));
		if (m < 1) { pr = pg = pb = 255.; m = 255.; }
		pr /= m; pg /= m; pb /= m;
		double lumOfTint = 0.299 * pr + 0.587 * pg + 0.114 * pb;      // so the tinted pixel has the original's brightness
		for (int i = 0; i < 256; i++)
		{
			double r = 0, g = 0, b = 0;
			if (pal.Size() >= 768) { r = pal[i * 3]; g = pal[i * 3 + 1]; b = pal[i * 3 + 2]; }
			double lum = 0.299 * r + 0.587 * g + 0.114 * b;
			double f = lum / lumOfTint;
			double tr = clamp(pr * f, 0., 255.), tg = clamp(pg * f, 0., 255.), tb = clamp(pb * f, 0., 255.);
			t.colors[i] = Color(255, int(r + (tr - r) * k), int(g + (tg - g) * k), int(b + (tb - b) * k));
		}
		t.colors[0] = Color(0, 0, 0, 0);      // palette entry 0 is the transparent "no pixel": keep it transparent (an opaque one draws a black box around the sprite)
		return t.AddTranslation();
	}

	void BuildLookup()
	{
		int top = 0;
		for (int i = 0; i < forms.Size(); i++) top = max(top, forms[i].id);
		lookup.Clear();
		for (int i = 0; i <= top; i++) lookup.Push(-1);
		for (int i = 0; i < forms.Size(); i++) lookup[forms[i].id] = i;
	}

	// which form does killing this monster unlock? -1 = none
	clearscope int FormForMonster(Actor victim)
	{
		for (Class<Object> c = victim.GetClass(); c; c = c.GetParentClass())
		{
			Name cn = c.GetClassName();
			for (int i = 0; i < forms.Size(); i++)
				for (int k = 0; k < forms[i].kills.Size(); k++)
					if (forms[i].kills[k] == cn) return forms[i].id;
		}
		return -1;
	}

	ShapeFormDef AddForm(int id, String name, String sprite, String idle, String walk, int walkTics, String attack, int attackTics,
		String pain, String death, int deathTics, String trans, double radius, double height, double speed, double scale, bool flying,
		String sndPain, String sndDeath, String killNames, ShapeAtk a1, ShapeAtk a2)
	{
		let f = new("ShapeFormDef");
		f.id = id; f.name = name; f.sprite = sprite; f.idle = idle; f.walk = walk; f.walkTics = walkTics;
		f.attack = attack; f.attackTics = attackTics; f.pain = pain; f.death = death; f.deathTics = deathTics;
		f.trans = trans; f.radius = radius; f.height = height; f.speed = speed; f.scale = scale; f.flying = flying;
		f.sndPain = sndPain; f.sndDeath = sndDeath; f.a1 = a1; f.a2 = a2;
		f.fpShield = "CSHL";
		f.durability = 1.0;
		Array<String> parts;
		killNames.Split(parts, ",");
		for (int i = 0; i < parts.Size(); i++) if (parts[i].Length() > 0) f.kills.Push(parts[i]);
		forms.Push(f);
		return f;
	}

	override void OnRegister()
	{
		// id 0: the "human" form. Small, unarmed and vulnerable (see ShapeshifterPlayer): a generic villager from the first town.
		AddForm(0, "Human", "PEAS", "A", "ABCD", 5, "EF", 5, "O", "GHIJKLMN", 4, "",
			12, 44, 1.0, 1.0, false, "streetmer/pain", "streetmer/death", "", null, null);

		// id 1: Ettin. The first shape every Shapeshifter knows (you begin as a human and take it from the shape menu). Mace swing on screen, the Ettin's own swing sound and reach.
		// The mace sweeps like the Cleric's: every creature within 60 degrees of where you look is hit (see ShapeshifterPlayer.DoMelee).
		AddForm(1, "Ettin", "ETTN", "A", "ABCD", 5, "EFG", 6, "H", "IJKLMNOPQ", 4, "ShapeEttin",
			22, 58, 0.85, 0.85, false, "EttinPain", "EttinDeath", "Ettin",
			ShapeAtk.MkMelee(7, 12, SST_STR, 84, "EttinSwing", 20).Sweep(60),
			ShapeAtk.MkLeap(8, 13, SST_STR, 84, 14, "EttinSwing", 40).Stun());     // the Ettin's charge stuns whoever it hits, here as in the original

		// id 2: Centaur. Quick sword work, and a shield that reflects projectiles.
		AddForm(2, "Centaur", "CENT", "A", "ABCD", 4, "HIJ", 5, "G", "KLMNOPQRST", 4, "ShapeCentaur",
			20, 62, 1.1, 0.9, false, "CentaurPain", "CentaurDeath", "Centaur",
			ShapeAtk.MkMelee(6, 11, SST_STR, 80, "CentaurAttack", 16),
			ShapeAtk.MkShield(55, "CentaurPain", 90));

		// id 3: Afrit (fire demon). Flies. Fireballs, or three at once.
		AddForm(3, "Afrit", "FDMN", "A", "ABC", 5, "K", 4, "D", "DL", 8, "ShapeAfrit",
			20, 60, 1.0, 0.85, true, "FireDemonPain", "FireDemonDeath", "FireDemon,NewFireDemon,_FireDemon",
			ShapeAtk.MkProj("FireDemonMissile", 8, 14, SST_INT, "FireDemonAttack", 14),
			ShapeAtk.MkSpread("FireDemonMissile", 3, 12, 6, 10, SST_INT, "FireDemonAttack", 30));

		// id 4: Wraith. Floats. Magic bolts, and a touch that steals life.
		AddForm(4, "Wraith", "WRTH", "A", "ABCD", 4, "EFG", 5, "H", "IJKLMNOPQ", 4, "ShapeWraith",
			20, 55, 0.95, 0.85, true, "WraithPain", "WraithDeath", "Wraith,NewWraith,_Wraith",
			ShapeAtk.MkProj("WraithFX1", 10, 16, SST_INT, "WraithAttack", 18),
			ShapeAtk.MkMelee(6, 12, SST_STR, 70, "WraithAttack", 18, true));

		// id 5: Bishop. Flies. Volleys of homing missiles, and a quick blur.
		AddForm(5, "Bishop", "BISH", "A", "AB", 6, "DEF", 4, "C", "GHIJKLMNOP", 4, "ShapeBishop",
			22, 62, 0.9, 0.8, true, "BishopPain", "BishopDeath", "Bishop,NewBishop",
			ShapeAtk.MkVolley("BishopFX", 6, 3, 5, 9, SST_INT, "BishopAttack", 30),
			ShapeAtk.MkDash(11, "BishopBlur", 25));

		// ---- batch 2: the Heretic creatures and the Chaos Serpents -------------------------------------------------

		// id 6: Gargoyle (Heretic imp). Flies. Claws up close, hurls fireballs.
		AddForm(6, "Gargoyle", "IMPX", "A", "ABCB", 5, "DEF", 6, "G", "GHIJKL", 5, "ShapeGargoyle",
			16, 40, 1.0, 1.0, true, "himp/pain", "himp/death", "HereticImp,NewHereticImp",
			ShapeAtk.MkMelee(5, 12, SST_STR, 70, "himp/attack", 16),
			ShapeAtk.MkProj("HereticImpBall", 5, 12, SST_INT, "himp/leaderattack", 22));

		// id 7: Golem (Heretic mummy). Slow and heavy; the alternate throws a homing flying head.
		AddForm(7, "Golem", "MUMM", "A", "ABCD", 4, "EFG", 6, "H", "IJKLMNOP", 5, "ShapeGolem",
			22, 62, 0.9, 1.0, false, "mummy/pain", "mummy/death", "Mummy,NewMummy",
			ShapeAtk.MkMelee(2, 16, SST_STR, 80, "mummy/attack1", 22),
			ShapeAtk.MkProj("MummyFX1", 6, 12, SST_INT, "mummy/attack2", 40));

		// id 8: Undead Warrior (Heretic knight). Axe swing, and a thrown axe.
		AddForm(8, "Undead Warrior", "KNIG", "A", "ABCD", 4, "EFG", 8, "H", "IJKLMNO", 6, "ShapeKnight",
			24, 70, 0.95, 0.95, false, "hknight/pain", "hknight/death", "Knight,NewKnight",
			ShapeAtk.MkMelee(8, 18, SST_STR, 92, "hknight/swing", 26),
			ShapeAtk.MkProj("KnightAxe", 6, 12, SST_STR, "hknight/axewhoosh", 32));

		// id 9: Sabreclaw (Heretic clink). Fast and quick-handed; the alternate is a lunge that strikes on landing.
		AddForm(9, "Sabreclaw", "CLNK", "A", "ABCD", 3, "EFG", 4, "H", "IJKLMNO", 5, "ShapeSabre",
			20, 60, 1.2, 0.95, false, "clink/pain", "clink/death", "Clink,NewClinkHeretic,_ClinkHeretic",
			ShapeAtk.MkMelee(5, 11, SST_STR, 76, "clink/attack", 12),
			ShapeAtk.MkLeap(8, 16, SST_STR, 82, 15, "Clink/swing", 36));

		// id 10: Disciple of D'Sparil (Heretic wizard). Flies. Magic bolts, or three at once.
		AddForm(10, "Disciple", "WZRD", "A", "AB", 7, "CD", 6, "E", "FGHIJKLM", 6, "ShapeWizard",
			16, 60, 1.0, 0.9, true, "wizard/pain", "wizard/death", "Wizard,NewWizard",
			ShapeAtk.MkProj("WizardFX1", 6, 11, SST_INT, "wizard/attack", 12),
			ShapeAtk.MkSpread("WizardFX1", 3, 12, 5, 9, SST_INT, "wizard/attack", 30));

		// id 11: Weredragon (Heretic beast). Fireballs at range, a bite up close.
		AddForm(11, "Weredragon", "BEAS", "A", "ABCDEF", 3, "HI", 10, "G", "RSTUVWXYZ", 6, "ShapeBeast",
			28, 70, 1.0, 0.9, false, "beast/pain", "beast/death", "Beast,NewBeast",
			ShapeAtk.MkProj("BeastBall", 10, 16, SST_INT, "beast/attack", 18),
			ShapeAtk.MkMelee(12, 22, SST_STR, 92, "beast/attack", 22));

		// id 12: Chaos Serpent (green). Claws, and fireballs.
		AddForm(12, "Chaos Serpent", "DEMN", "A", "ABCD", 4, "EFG", 6, "E", "HIJKLMNOP", 6, "ShapeDemon",
			28, 64, 1.0, 0.95, false, "DemonPain", "DemonDeath", "Demon1,NewDemon1,_Demon1",
			ShapeAtk.MkMelee(6, 14, SST_STR, 84, "DemonAttack", 18),
			ShapeAtk.MkProj("Demon1FX1", 10, 16, SST_INT, "DemonMissileFire", 22));

		// id 13: Brown Chaos Serpent. Same moves in its own colours. (Killing a brown one unlocks this, not the green one.)
		AddForm(13, "Brown Chaos Serpent", "DEM2", "A", "ABCD", 4, "EFG", 6, "E", "HIJKLMNOP", 6, "",
			28, 64, 1.0, 0.95, false, "DemonPain", "DemonDeath", "Demon2,NewDemon2,_Demon2",
			ShapeAtk.MkMelee(6, 14, SST_STR, 84, "DemonAttack", 18),
			ShapeAtk.MkProj("Demon2FX1", 10, 16, SST_INT, "DemonMissileFire", 22));

		// ---- batch 3: every other creature with a sprite of its own (generated) ------------------
		BuildLookup();          // the hand-made forms must be findable before the generated table extends them
		ShapeGen.Fill(self);
		BuildLookup();
		LoadWeapons();
		LoadPalette();
	}
}
