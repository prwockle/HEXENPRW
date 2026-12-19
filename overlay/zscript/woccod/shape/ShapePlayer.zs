// ============================================================================================================
// Shapeshifter: the player class, the "ledger" that remembers which shapes you have earned, and the one
// weapon that does whatever the current shape's attacks are.
// ============================================================================================================

// Travels with the player (across maps and hubs) and remembers the unlocked shapes and the one being worn.
class ShapeLedger : Inventory
{
	Array<int> known;   // unlocked form ids. 0 (human) is always available and not listed.
	int current;        // form being worn (0 = human)
	int lastLevel;      // last character level seen, for the health-per-level bonus
	bool started;
	int reshapeCD;      // tics before a new shape can be taken (a shape that was torn from you by a deadly blow leaves you human for 30 seconds)
	int hpBonus;        // the health the Inner Strength skill has added to the maximum right now (it only counts in human form)
	int manaCarry;      // Shape Mastery: tenths of a point of mana still owed (so the cost shrinks smoothly, 10% a rank, even when a cost is only 1 or 2)
	int actForm;        // the shape the disguise skills (Method Acting, One Of Us) were rolled for: when the shape changes everything starts over
	Array<Actor> rolled, fooled, allied;   // creatures that have already had their roll / been talked out of attacking / been turned against the others (for this shape)

	Default
	{
		Inventory.MaxAmount 1;
		Inventory.InterHubAmount 1;
		+INVENTORY.UNDROPPABLE;
		+INVENTORY.UNTOSSABLE;
	}

	clearscope bool Knows(int id) const
	{
		if (id == 0) return true;
		for (int i = 0; i < known.Size(); i++) if (known[i] == id) return true;
		return false;
	}

	bool Learn(int id)
	{
		if (id <= 0 || Knows(id)) return false;
		known.Push(id);
		return true;
	}
}

class ShapeshifterPlayer : PlayerPawn
{
	const STUN_TICS = 105;     // how long a stunning blow holds its victim: 3 seconds (the game runs 35 tics a second)
	const SHAPE_COOLDOWN = 1050;   // a shape that is torn from you by a deadly blow: 30 seconds before you can take another shape
	const REVERT_HEALTH_PCT = 50;  // ... and you come out human with this share of your (shape) maximum health (plus Inner Strength's extra points)
	const REVERT_GRACE = 70;       // ... and nothing can hurt you for the first 2 seconds of it

	bool forcedBack;        // the next form change is the fall back to human: it does not need room
	int graceTics;          // invulnerable after being thrown out of a shape
	int lastRaw;           // the damage of the last attack before Shape Intensity multiplied it (what a life-stealing touch heals)
	int appliedForm;        // the form the body currently has (-1: none yet)
	int atkTics, atkTotal;  // attack animation
	int walkStep, walkTimer;
	int deathStep;
	int cd1, cd2;           // attack cooldowns (tics)
	int curAttack;          // 1 or 2: the attack the weapon is currently performing
	int painCD;
	String lastVoice;       // the last pain / death cry this pawn made
	bool criedDeath;        // the death cry was already made by Die (ShapeDeathBegin must not repeat it)
	int voiceCount;
	int shotsLeft, shotWait; ShapeAtk volleyAtk;
	int leapTimer; ShapeAtk leapAtk;
	int shieldTics, blurTics;
	int pendingFailMsg;
	ShapeFpWeapon fpReadyFor, fpFireW;   // the first-person weapon being shown / swung
	int fpIdx, fpTics;                   // which frame of its animation, and for how long it has been shown
	bool fpStruck;                       // the blow or shot of this attack has been dealt
	ShapeAtk activeAtk;     // the attack being performed (a ranged attack becomes the melee fallback when the mana is gone)
	int msgCD;
	int atkSeg;             // which swing of the creature's attack animation comes next (it alternates between its swings)
	int tintKey, tintStamp;  // what the body was last coloured with (-1: never)
	int tintCount;           // how many tint palettes this pawn has made

	Default
	{
		// What Wrath of Cronos' DECORATE "BasePlayerPawn" sets (a ZScript class cannot inherit from a DECORATE one).
		Species "Player";
		Radius 16; Height 64; PainChance 256; Speed 1;
		+NOSKIN; +THRUSPECIES; +NOICEDEATH; +DONTBLAST; -NODAMAGETHRUST; +DONTHARMSPECIES; +QUICKTORETALIATE;
		Player.JumpZ 9; Player.ViewHeight 48; Player.ForwardMove 1.0, 1.0; Player.SideMove 1.0, 1.0; Player.MaxHealth 99999;
		Player.AttackZOffset 12;
		RadiusDamageFactor 0.25;
		DamageFactor "AcolyteHealing", 0;
		DamageFactor "PhysicalPlayer", 0; DamageFactor "ArcanePlayer", 0; DamageFactor "FirePlayer", 0; DamageFactor "IcePlayer", 0;
		DamageFactor "LightningPlayer", 0; DamageFactor "PoisonPlayer", 0; DamageFactor "HolyPlayer", 0; DamageFactor "ShadowPlayer", 0;
		DamageFactor "Suicide", 1000; DamageFactor "Telefrag", 1000;

		Health 130;
		Player.DisplayName "Shapeshifter";
		Player.Portrait "P_SWALK1";
		Player.SoundClass "fighterWOC4";
		Player.StartItem "CurrentMaxHealth", 130;
		Player.StartItem "Level", 1;
		Player.StartItem "MP", 40;                         // yellow: Magick, the third bar of Wrath of Cronos' status bar
		Player.StartItem "Rolling", 6;
		Player.StartItem "Strength", 14;
		Player.StartItem "Agility", 10;
		Player.StartItem "Constitution", 14;
		Player.StartItem "Wisdom", 8;
		Player.StartItem "Intellect", 12;
		Player.StartItem "Charisma", 8;
		Player.StartItem "LvlUp", 1;
		Player.StartItem "SurvLifes", 4;
		Player.StartItem "DiscRepulsionGiver", 1;
		Player.StartItem "GetHeight", 1;
		Player.StartItem "GetRadius", 1;
		Player.StartItem "ShapeLedger", 1;
		Player.StartItem "Mana1", 50;                     // blue mana: Wrath of Cronos' own, refilled by its pickups
		Player.StartItem "Mana2", 50;                     // green mana
		Player.StartItem "ShapeFormWeapon", 1;
		Player.WeaponSlot 1, "ShapeFormWeapon";
	}

	States
	{
	Spawn:
		PLAY A 1 ShapeAnim(0);
		Loop;
	See:
		PLAY A 1 ShapeAnim(1);
		Loop;
	Melee:
	Missile:
		PLAY A 1 ShapeAnim(0);
		Goto Spawn;
	Pain:
		PLAY A 3 ShapePain();
		Goto Spawn;
	Death:
		PLAY A 1 ShapeDeathBegin();
	DeathLoop:
		PLAY A 1 ShapeDeathStep();
		Loop;
	Raise:
		PLAY A 1 ShapeRevive();
		Goto Spawn;
	}

	// ---- helpers ----------------------------------------------------------------------------------------
	clearscope ShapeLedger Ledger()
	{
		return ShapeLedger(FindInventory("ShapeLedger"));
	}

	clearscope ShapeFormDef CurForm()
	{
		let reg = ShapeRegistry.Get();
		if (!reg) return null;
		let led = Ledger();
		return reg.Form(led ? led.current : 0);
	}

	// the creature's attack frames are written "EFG|PQR" when it swings twice in one attack: one swing is played per use, alternating
	static String Segment(String frames, int idx)
	{
		if (frames.IndexOf("|") < 0) return frames;
		Array<String> parts;
		frames.Split(parts, "|");
		return parts[idx % parts.Size()];
	}

	static int FrameOf(String frames, int i)
	{
		if (frames.Length() == 0) return 0;
		i = clamp(i, 0, frames.Length() - 1);
		return frames.ByteAt(i) - 65;
	}

	void SetSpr(ShapeFormDef f, String phaseSprite = "")
	{
		sprite = GetSpriteIndex(phaseSprite != "" ? phaseSprite : f.sprite);
	}

	// ---- animation ----------------------------------------------------------------------------------------
	void ShapeAnim(int mode)
	{
		let f = CurForm();
		if (!f) return;
		SetSpr(f);
		if (shieldTics > 0 && f.shieldPose.Length() > 0)
		{
			frame = FrameOf(f.shieldPose, 0);          // guard pose while the shield is up
			return;
		}
		String swing = Segment(f.attack, atkSeg);
		if (atkTics > 0 && swing.Length() > 0)
		{
			SetSpr(f, f.sprAttack);
			int n = swing.Length();
			int idx = clamp((atkTotal - atkTics) * n / max(1, atkTotal), 0, n - 1);
			frame = FrameOf(swing, idx);
			atkTics--;
			if (atkTics <= 0) atkSeg++;                 // next attack uses the creature's next swing
		}
		else if (mode == 1)
		{
			if (++walkTimer >= f.walkTics) { walkTimer = 0; walkStep = (walkStep + 1) % max(1, f.walk.Length()); }
			frame = FrameOf(f.walk, walkStep);
		}
		else
		{
			walkTimer = 0;
			frame = FrameOf(f.idle, 0);
		}
	}

	void ShapePain()
	{
		let f = CurForm();
		if (!f) return;
		SetSpr(f, f.sprPain);
		frame = FrameOf(f.pain, 0);
	}

	// The shape's own cry when it is hurt: the sound the ORIGINAL creature makes when it is hit (an Ettin shape cries like an Ettin, not like the player).
	// It is made by the damage itself, so every real blow is voiced whatever state the pawn is in; the pain animation stays in ShapePain.
	void ShapeCry(bool death)
	{
		let f = CurForm();
		if (!f) return;
		String snd = death ? f.sndDeath : f.sndPain;
		if (snd == "") return;
		A_StartSound(snd, CHAN_VOICE);             // a new sound on the voice channel replaces any other voice there
		lastVoice = snd; voiceCount++;
	}

	void ShapeDeathBegin()
	{
		let f = CurForm();
		deathStep = 0;
		bFly = false; bNoGravity = false; bReflective = false;
		shotsLeft = 0; leapTimer = 0;
		// Wrath of Cronos: every death costs a life; with none left the run is over. (The WoCoD "Infinite Lives" option keeps them topped up.)
		if (CountInv("SurvLifes") < 1) A_Print("Game over: a Shapeshifter fell on their last life.");
		else TakeInventory("SurvLifes", 1);
		if (f)
		{
			SetSpr(f, f.sprDeath);
			if (!criedDeath) ShapeCry(true);
			criedDeath = false;
		}
	}

	void ShapeDeathStep()
	{
		let f = CurForm();
		if (!f) { A_SetTics(-1); return; }
		SetSpr(f, f.sprDeath);
		int n = f.death.Length();
		frame = FrameOf(f.death, deathStep);
		if (deathStep == 1) A_NoBlocking();
		if (deathStep >= n - 1) { A_SetTics(-1); return; }
		deathStep++;
		A_SetTics(f.deathTics);
	}

	void ShapeRevive()
	{
		deathStep = 0; atkTics = 0; cd1 = cd2 = 0;
		appliedForm = -1;       // re-apply the body
	}

	// ---- the player-colour tint -------------------------------------------------------------------------
	// Every shape is coloured toward the colour this player chose in Player Setup (the WoCoD option "Shape colour tint" sets how
	// strongly; Off keeps the creature's own colours). In co-op that is how you tell two shapeshifters apart.
	void ApplyTint()
	{
		let reg = ShapeRegistry.Get();
		if (!reg || !player) return;
		CVar cv = CVar.FindCVar("WoCoD_ShapeTint");
		int strength = clamp(cv ? cv.GetInt() : 2, 0, 3);
		let cf = CurForm();
		if (cf && cf.noTint) strength = 0;             // this creature keeps its own colours
		Color pc = player.GetDisplayColor();
		int key = (strength == 0) ? 0 : (((pc.r << 16) | (pc.g << 8) | pc.b) + (strength << 24));
		if (key == tintKey && tintStamp == reg.stamp) return;
		tintKey = key; tintStamp = reg.stamp;
		if (strength == 0 || reg.pal.Size() < 768) { Translation = 0; return; }
		Translation = reg.MakeTint(pc, strength);
		tintCount++;
	}

	// ---- applying a form ------------------------------------------------------------------------------
	bool TryApplyForm(int id, bool initial, bool force = false)
	{
		let reg = ShapeRegistry.Get();
		let f = reg ? reg.Form(id) : null;
		if (!f) return false;
		double oldR = radius, oldH = height;
		A_SetSize(f.radius, f.height);
		if (!initial && !force && !CheckPosition(pos.xy))
		{
			A_SetSize(oldR, oldH);     // not enough room to take this shape here
			return false;
		}
		ViewHeight = f.height * 0.82;
		player.viewheight = ViewHeight;             // the engine only moves the eye up to the new height after a jump or landing, so set it now
		player.deltaviewheight = 0;
		AttackZOffset = f.height * 0.4;
		Speed = f.speed;
		A_SetScale(f.scale);
		tintKey = -1;                      // colour the body in the player's own colour (see ApplyTint)
		ApplyTint();
		bFly = f.flying; bNoGravity = f.flying;
		if (!f.flying) bFloat = false;
		shieldTics = 0; bReflective = false; blurTics = 0;
		A_SetRenderStyle(1.0, STYLE_Normal);
		atkTics = 0; walkStep = 0; walkTimer = 0; shotsLeft = 0; leapTimer = 0; activeAtk = null;
		appliedForm = id;
		return true;
	}

	// ---- per-tic upkeep -------------------------------------------------------------------------------
	override void Tick()
	{
		Super.Tick();
		// CLIENT-SIDE PREDICTION runs this Tick again, for the local player's pawn only, a few tics ahead of the real game, and then puts the pawn back as it was.
		// Everything below touches more than the pawn (it fires missiles, strikes, gives and takes items, plays sounds), and none of that is put back: it would stay behind on
		// that one machine and put a co-op game out of sync. Predicted tics do nothing here.
		if (player && (player.cheats & CF_PREDICTING)) return;
		if (!player || health <= 0) return;

		let led = Ledger();
		if (!led) { GiveInventory("ShapeLedger", 1); led = Ledger(); }
		if (led && !led.started)
		{
			// You begin as a human; the Ettin is the one shape you already know (take it from the shape menu).
			led.started = true; led.Learn(1); led.current = 0; led.lastLevel = CountInv("Level");
		}
		if (led && appliedForm != led.current)
		{
			int want = led.current;
			bool initial = (appliedForm < 0);
			bool thrown = forcedBack;          // thrown out of a shape by a deadly blow: there is no refusing that, wherever you stand
			forcedBack = false;
			if (TryApplyForm(want, initial, thrown))
			{
				if (!initial) { A_StartSound("METAM2", CHAN_BODY, CHANF_OVERLAP); }
			}
			else
			{
				led.current = (appliedForm >= 0) ? appliedForm : 0;
				if (appliedForm >= 0) A_Print("Not enough room to change shape here.");
				else appliedForm = 0;
			}
		}

		// Wrath of Cronos adds max health per level through its class scripts, which do not know this class. Same +6 as the Fighter.
		if (led)
		{
			int lv = CountInv("Level");
			if (lv > led.lastLevel)
			{
				int gain = (lv - led.lastLevel) * 6;
				GiveInventory("CurrentMaxHealth", gain);
				A_SetHealth(health + gain);
				led.lastLevel = lv;
			}
		}

		// Skill points ("LvlUp": one per level, handed out by Wrath of Cronos) are spent on the character screen in the Shapeshifter's three skill trees (shape\ShapeSkills.zs).
		if (led)
		{
			if (led.reshapeCD > 0) led.reshapeCD--;
			// Inner Strength: the human body is tougher, +5 maximum health a rank, and only in human form. The points come with the form and go with it: wanting them and having
			// them are compared every tic, so ranking the skill up while human, shifting, and being thrown back all keep the books straight (never less than 1 health).
			int wantBonus = (appliedForm == 0) ? 5 * CountInv("InnerStrength") : 0;
			if (wantBonus != led.hpBonus)
			{
				int d = wantBonus - led.hpBonus;
				if (d > 0) { GiveInventory("CurrentMaxHealth", d); A_SetHealth(health + d); }
				else { TakeInventory("CurrentMaxHealth", -d); A_SetHealth(max(1, health + d)); }
				led.hpBonus = wantBonus;
			}
		}
		if (graceTics > 0) graceTics--;

		if ((level.time & 15) == 0) ApplyTint();       // the player may change colour (or the option) at any time
		if (cd1 > 0) cd1--;
		if (cd2 > 0) cd2--;
		if (msgCD > 0) msgCD--;
		if ((level.time & 31) == 0) { ApplyManaCaps(); ApplyArmorCaps(); }
		if ((level.time & 15) == 7) DropForeignWeapons();
		if (painCD > 0) painCD--;

		// missile volleys (Bishop)
		if (shotsLeft > 0 && volleyAtk)
		{
			if (shotWait > 0) shotWait--;
			else { FireOne(volleyAtk, frandom[ShapeAim](-3, 3), volleyAtk.count - shotsLeft); shotsLeft--; shotWait = volleyAtk.interval; }
		}
		// leap: strike when the lunge ends
		if (leapTimer > 0 && --leapTimer == 0 && leapAtk) DoMelee(leapAtk);
		// shield
		if (shieldTics > 0 && --shieldTics == 0) bReflective = false;
		// blur
		if (blurTics > 0 && --blurTics == 0) A_SetRenderStyle(1.0, STYLE_Normal);
	}

	// Unobtrusive: a creature's blow or bite can miss you, 5% a rank (up to half of them). A creature's MISSILES are thrown wide when they are loosed instead (ShapeHandler,
	// shape\ShapeEvents.zs), which is the same skill: "enemies aim worse at you". Poison, fire and the like (damage over time) and explosions do not miss.
	bool Dodges(Actor inflictor, Actor source, Name mod, int flags)
	{
		int r = CountInv("Unobtrusive");
		if (r <= 0 || !source || !source.bIsMonster || source.player || (flags & DMG_FORCED)) return false;
		if (inflictor && inflictor.bMissile) return false;
		String ms = mod;
		if (ms.Length() > 4 && ms.Mid(ms.Length() - 4).MakeLower() == "time") return false;
		return random[ShapeDodge](1, 100) <= r * 5;
	}

	// Human form is fragile; the Centaur's raised shield is not.
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		// thrown out of a shape a moment ago: nothing can touch you (a kill command and a telefrag still can)
		if (graceTics > 0 && !(flags & DMG_FORCED) && mod != 'Suicide' && mod != 'Telefrag') return 0;
		if (damage > 0 && Dodges(inflictor, source, mod, flags)) return 0;
		int rawDamage = damage;
		if (appliedForm == 0) damage = damage * 3 / 2;
		else
		{
			// the shape takes damage the way the original creature did: its toughness, then its resistances to this kind of damage
			let f = CurForm();
			if (f && damage > 0)
			{
				double m = f.durability;
				Name t = (mod == 'None') ? Name('Normal') : mod;
				for (int i = 0; i < f.resType.Size(); i++) if (f.resType[i] == t) m *= f.resFactor[i];
				damage = (m > 0) ? max(1, int(damage * m)) : 0;
			}
			if (shieldTics > 0) damage = damage / 5;
		}
		bool dbg = NetDbg();
		Vector3 vBefore = Vel;
		int dealt = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (dbg)
		{
			String inf = "-", src = "-";
			if (inflictor) inf = inflictor.GetClassName();
			if (source) src = source.GetClassName();
			Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY, "L4 DMG t=%d player %d takes raw %d scaled %d dealt %d flags %d type %s inflictor %s source %s (player %d, at %.2f,%.2f) mass %d vel %.2f,%.2f -> %.2f,%.2f", level.time, PlayerNumber(), rawDamage, damage, dealt, flags, mod, inf, src, source ? source.PlayerNumber() : -1, source ? source.pos.x : 0., source ? source.pos.y : 0., mass, vBefore.x, vBefore.y, Vel.x, Vel.y);
		}
		// a real blow hurts: cry like the creature this shape is. Not for damage over time (WoC's poisontime, firetime...: damage types ending in "time"),
		// and at most one cry every 12 tics. (A blow the shape's toughness shrinks to 1 point still hurts: the size of the cry follows the blow before scaling.)
		String ms = mod;
		bool overTime = (ms.Length() > 4 && ms.Mid(ms.Length() - 4).MakeLower() == "time");
		if (rawDamage >= 3 && dealt >= 1 && health > 0 && painCD <= 0 && !overTime && !(flags & DMG_NO_PAIN)) { ShapeCry(false); painCD = 12; }
		return dealt;
	}

	// ---- the grunts of jumping and landing ------------------------------------------------------------------------
	// The engine plays the player's own "*jump" and "*grunt" (the Fighter's voice for this class). A shape makes its creature's noise instead (the human form keeps the player's voice).
	// Landing: the hard-landing grunt only; a soft landing makes no voice sound.
	override void PlayerLandedMakeGruntSound(Actor onmobj)
	{
		let f = CurForm();
		if (!f || appliedForm == 0) { Super.PlayerLandedMakeGruntSound(onmobj); return; }
		if (player && (player.cheats & CF_PREDICTING)) return;
		if (health > 0 && f.sndActive != "" && Vel.Z < -player.mo.GruntSpeed) A_StartSound(f.sndActive, CHAN_VOICE, CHANF_NORUMBLE);
	}

	// Jumping: let the engine do the jump, and when it did, swap its "*jump" for the creature's noise (only the shape that is really jumping, never during prediction).
	override void CheckJump()
	{
		let f = CurForm();
		int before = player.jumpTics;
		Super.CheckJump();
		if (!f || appliedForm == 0 || (player.cheats & CF_PREDICTING)) return;
		// a creature with no noise of its own (a bunny, a crab) jumps silently rather than with the Fighter's voice
		if (before != -1 && player.jumpTics == -1) { A_StopSound(CHAN_BODY); if (f.sndActive != "") A_StartSound(f.sndActive, CHAN_BODY); }
	}

	// A SHAPE CANNOT DIE. When a blow would kill you while you wear one, the shape is torn from you instead: you stand there human, hurt (half your health) and untouchable for
	// two seconds, and you cannot take another shape for 30 seconds. Only a human dies for real. (The engine calls Die at the moment of the killing blow, with the health already
	// gone, so a Die that does not call Super is a death that did not happen. Nothing was dropped, no life is spent, and the kill is not counted.)
	bool ShapeTorn()
	{
		let led = Ledger();
		if (!led || !player || appliedForm <= 0 || led.current == 0) return false;
		ShapeCry(true);                                   // the creature's own death cry: it is the shape that dies
		painCD = 35;                                      // (so no human grunt cuts it off)
		led.current = 0;
		led.reshapeCD = SHAPE_COOLDOWN;
		forcedBack = true;
		graceTics = REVERT_GRACE;
		shotsLeft = 0; leapTimer = 0; shieldTics = 0; bReflective = false;
		A_SetHealth(max(1, CountInv("CurrentMaxHealth") * REVERT_HEALTH_PCT / 100));
		A_Print("Your shape is torn from you! You are human again and cannot take another shape for 30 seconds.", 4);
		return true;
	}

	// Dying: the creature's death cry at once, replacing anything else on the voice channel
	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		if (ShapeTorn()) return;
		// a real death (a human's) ends the wait for a new shape: the ledger outlives death in co-op, so the time that was left would be there after the respawn
		let led = Ledger();
		if (led) led.reshapeCD = 0;
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
		if (!criedDeath) { ShapeCry(true); criedDeath = true; }
	}

	// ---- no weapons -----------------------------------------------------------------------------------------------
	// A Shapeshifter fights with the shape's own attacks and never carries a weapon. Wrath of Cronos' weapon pickups (WoCSlotPickup and its drops, which replace every weapon of
	// Hexen, Heretic, Doom and Strife) hand out "the weapon of your class" through a script that does not know this class: it counted the player as class -1 and gave whatever
	// lay in memory before its table, and that weapon could not be put away again. So everything that is a weapon is refused here, whoever offers it (a pickup on the floor stays
	// there for the others; a script's gift is turned down).
	bool wpnLooked;
	class<Actor> wpnBase;      // Wrath of Cronos' DECORATE weapon pickup (looked up by name: it is not known when this file is compiled)
	int nextWpnMsg;

	bool IsForeignWeapon(Inventory item)
	{
		if (!item || item is "ShapeFormWeapon") return false;
		if (item is "Weapon" || item is "WeaponPiece") return true;
		if (!wpnLooked)
		{
			wpnLooked = true;
			String nm = "WoCSlotPickup";
			wpnBase = (class<Actor>)(nm);
		}
		return wpnBase && item is wpnBase;
	}

	override bool CanReceive(Inventory item)
	{
		if (IsForeignWeapon(item))
		{
			if (player && !(player.cheats & CF_PREDICTING) && level.time >= nextWpnMsg)
			{
				A_Print("A Shapeshifter fights with its shape, not with weapons.", 2);
				nextWpnMsg = level.time + 105;
			}
			return false;
		}
		return Super.CanReceive(item);
	}

	// ... and a weapon that got in some other way (a character carried over from another class) is put away at once
	void DropForeignWeapons()
	{
		// a Shapeshifter body that is only standing in for the class the player picked (the engine's wrong respawn, see ClassPick.zs) is about to be changed: what it carries is not its own
		int pick = CountInv("WoCoDClassChoice") - 1;
		if (pick >= 0 && pick < PlayerClasses.Size() && PlayerClasses[pick].Type && PlayerClasses[pick].Type.GetClassName() != GetClassName()) return;
		Array<Inventory> gone;
		for (Inventory it = Inv; it; it = it.Inv) if (IsForeignWeapon(it)) gone.Push(it);
		if (gone.Size() == 0) return;
		for (int i = 0; i < gone.Size(); i++) { RemoveInventory(gone[i]); gone[i].Destroy(); }
		let ws = FindInventory("ShapeFormWeapon");
		if (ws && player) player.PendingWeapon = Weapon(ws);
	}

	// ---- armour ---------------------------------------------------------------------------------------------------
	// Wrath of Cronos fills a worn armour piece (Armour1Count..8Count) from inside its compiled scripts, per class, and its list of classes does not
	// include this one: using an armour item did nothing. So a Shapeshifter wears armour here. Each piece holds the average of the six classes' caps.
	static int ArmorCap(int n)
	{
		int caps[] = { 14, 13, 13, 14, 17, 16, 17, 14 };
		return caps[clamp(n, 1, 8) - 1];
	}

	// putting on armour piece n (1-8) from the bag: the piece is used up and its counter is filled to the cap
	bool WearArmor(int n)
	{
		String itemName = String.Format("Armour%d", n);
		String countName = String.Format("Armour%dCount", n);
		if (CountInv(itemName) < 1) return false;
		int cap = ArmorCap(n);
		let c = FindInventory(countName);
		if (c && c.Amount >= cap) return false;                 // already as good as it gets
		TakeInventory(itemName, 1);
		if (!c) { GiveInventory(countName, 1); c = FindInventory(countName); }
		if (c) { c.MaxAmount = cap; c.Amount = cap; }
		A_StartSound("pickup/armor", CHAN_ITEM);
		return true;
	}

	// the Silver Shield (Armour10: 15 points) and Enchanted Shield (Armour11: 30 points) spread armour points over the pieces, as WoC does for its classes
	bool WearBonusArmor(int n)
	{
		String itemName = String.Format("Armour%d", n);
		if (CountInv(itemName) < 1) return false;
		int room = 0;
		for (int i = 1; i <= 8; i++)
		{
			let c = FindInventory(String.Format("Armour%dCount", i));
			room += ArmorCap(i) - (c ? c.Amount : 0);
		}
		if (room <= 0) return false;
		TakeInventory(itemName, 1);
		int give = (n == 11) ? 30 : 15;
		for (int tries = 0; give > 0 && room > 0 && tries < 600; tries++)
		{
			int i = random[ShapeArmor](1, 8);
			String countName = String.Format("Armour%dCount", i);
			let c = FindInventory(countName);
			int have = c ? c.Amount : 0;
			if (have >= ArmorCap(i)) continue;
			if (!c) { GiveInventory(countName, 1); c = FindInventory(countName); if (c) c.MaxAmount = ArmorCap(i); }
			else c.Amount = have + 1;
			give--; room--;
		}
		A_StartSound("pickup/armor", CHAN_ITEM);
		return true;
	}

	void ApplyArmorCaps()
	{
		for (int n = 1; n <= 8; n++)
		{
			let c = FindInventory(String.Format("Armour%dCount", n));
			if (c) c.MaxAmount = ArmorCap(n);
		}
	}

	// The Scroll of Reversion (used twice within a second) refunds a character's skill and stat points through Wrath of Cronos' own respec script, which only knows its six
	// classes: for a Shapeshifter it does nothing, so the refund is done here: every skill rank goes back into skill points, and the stats go back to the starting ones
	// (the points go back into stat points).
	void RefundSkills()
	{
		static const String skills[] = { "ShapeMastery", "ShapeIntensity", "MethodActing", "OneOfUs", "InnerStrength", "Unobtrusive" };
		static const String stats[] = { "Strength", "Agility", "Constitution", "Wisdom", "Intellect", "Charisma" };
		static const int start[] = { 14, 10, 14, 8, 12, 8 };
		int pts = 0, spent = 0;
		for (int i = 0; i < skills.Size(); i++) { pts += CharInfo.Has(self, skills[i]); CharInfo.SetInv(self, skills[i], 0); }
		for (int i = 0; i < stats.Size(); i++)
		{
			int extra = CharInfo.Has(self, stats[i]) - start[i];
			if (extra > 0) { spent += extra; CharInfo.SetInv(self, stats[i], start[i]); }
		}
		CharInfo.Take(self, "SkillPoint", pts);
		CharInfo.Give(self, "LvlUp", pts);
		CharInfo.Give(self, "LvlUpPoints", spent);
	}

	override bool UseInventory(Inventory item)
	{
		bool reversion = false;
		if (item)
		{
			String cn = item.GetClassName();
			for (int n = 1; n <= 8; n++) if (cn == String.Format("Armour%d", n)) return WearArmor(n);
			if (cn == "Armour10") return WearBonusArmor(10);
			if (cn == "Armour11") return WearBonusArmor(11);
			reversion = (cn == "ScrollOfReversion");
		}
		bool used = Super.UseInventory(item);
		if (used && reversion) RefundSkills();        // (the first use only warns and keeps the scroll: used is false then)
		return used;
	}

	// ---- mana ---------------------------------------------------------------------------------------------
	// Hexen's own system: blue = Mana1, green = Mana2, yellow = MP (Magick, the third bar of the status bar). Their pickups refill them.
	static class<Inventory> ManaClass(int col)
	{
		if (col == 1) return "Mana1";
		if (col == 2) return "Mana2";
		return "MP";
	}

	static String ManaName(int col)
	{
		return col == 1 ? "blue" : (col == 2 ? "green" : "yellow");
	}

	// Wrath of Cronos sets how much mana and magick a player can hold from their class (its scripts do not know this class), so do the same
	// here, with the Hunter's numbers: mana = 50 + 4 x Intellect + 4 x level, magick = 10 + 4 x Wisdom + 4 x level.
	void ApplyManaCaps()
	{
		int lvl = CountInv("Level");
		int manaCap = 50 + 4 * CountInv("Intellect") + 4 * lvl;
		int magickCap = 10 + 4 * CountInv("Wisdom") + 4 * lvl;
		for (int c = 1; c <= 3; c++)
		{
			let inv = FindInventory(ManaClass(c));
			int cap = (c == 3) ? magickCap : manaCap;
			if (inv && inv.MaxAmount != cap) { inv.MaxAmount = cap; if (inv.Amount > cap) inv.Amount = cap; }
		}
	}
	// ---- attacks ----------------------------------------------------------------------------------------
	// Called by the weapon when the fire button is pressed. 0 = can't, 1 = show the mace swing, 2 = no first-person animation.
	int BeginAttack(int which)
	{
		let f = CurForm();
		if (!f || health <= 0) return 0;
		ShapeAtk a = (which == 1) ? f.a1 : f.a2;
		if (!a) return 0;
		if ((which == 1 ? cd1 : cd2) > 0) return 0;
		if (a.mana > 0 && a.manaCost > 0)
		{
			// a ranged or magic attack costs mana of its colour; with none left the shape can only melee.
			// Shape Mastery: 10% less a rank, none at rank 10. The share that is not a whole point is carried to the next attack, so the average cost is exact.
			class<Inventory> mc = ManaClass(a.mana);
			let mled = Ledger();
			int owed = (mled ? mled.manaCarry : 0) + a.manaCost * (10 - clamp(CountInv("ShapeMastery"), 0, 10));    // in tenths of a point
			int pay = owed / 10;
			if (CountInv(mc) >= pay)
			{
				if (pay > 0) TakeInventory(mc, pay);
				if (mled) mled.manaCarry = owed % 10;
			}
			else
			{
				if (msgCD <= 0) { A_Print(String.Format("Out of %s mana: melee only", ManaName(a.mana)), 2); msgCD = 35; }
				if (!f.fallback) return 0;
				a = f.fallback;
			}
		}
		activeAtk = a;
		curAttack = which;
		if (which == 1) cd1 = a.cooldown; else cd2 = a.cooldown;
		if (a.kind == SA_SHIELD) return 3;        // a shield is held up for as long as the button is
		if (WeaponShows(f, a)) { fpFireW = f.fp; return 1; }
		return 2;
	}

	// a melee weapon is shown for blows and lunges, a ranged weapon for shots and spells; every other attack shows no weapon
	bool WeaponShows(ShapeFormDef f, ShapeAtk a)
	{
		if (!f || !f.fp || !a) return false;
		bool melee = (a.kind == SA_MELEE || a.kind == SA_LEAP);
		bool ranged = (a.kind == SA_PROJ || a.kind == SA_VOLLEY || a.kind == SA_SPREAD || a.kind == SA_SHOT);
		return f.fp.melee ? melee : ranged;
	}

	int CooldownLeft(int which)
	{
		return which == 1 ? cd1 : cd2;
	}

	// The damage of one blow or missile: the attack's own range, scaled by the character's stats (Wrath of Cronos' formula), then multiplied by Shape Intensity (+40% a rank: 5x at rank 10).
	// lastRaw keeps the number before that multiplier.
	int Scaled(ShapeAtk a)
	{
		int base = Random[ShapeDmg](a.dmgMin, a.dmgMax);
		int r = ACS_NamedExecuteWithResult("WOC Player Scale", base, a.stat, 0, 0);
		if (r <= 0) r = base;
		lastRaw = r;
		return r * (10 + 4 * clamp(CountInv("ShapeIntensity"), 0, 10)) / 10;
	}

	// a held shield: while the button stays down the shield is kept up (reflecting missiles, taking a fifth of the damage)
	void HoldShield()
	{
		shieldTics = max(shieldTics, 3);
		bReflective = true;
	}

	void DropShield()
	{
		shieldTics = 0;
		bReflective = false;
		cd2 = 12;
	}

	void DoStrike(int which)
	{
		let f = CurForm();
		if (!f) return;
		ShapeAtk a = activeAtk ? activeAtk : ((which == 1) ? f.a1 : f.a2);
		if (!a) return;
		if (a.snd != "" && a.kind != SA_MELEE) A_StartSound(a.snd, CHAN_WEAPON);      // a melee blow makes its sound when it lands or misses (DoMelee)
		atkTotal = max(8, a.cooldown * 3 / 4);
		if (f.attack.IndexOf("|") >= 0) atkTotal = max(8, Segment(f.attack, atkSeg).Length() * max(2, f.attackTics) + 4);   // one swing at the creature's own pace
		atkTics = atkTotal;
		switch (a.kind)
		{
		case SA_MELEE:
			DoMelee(a);
			break;
		case SA_PROJ:
			FireOne(a, 0);
			break;
		case SA_SPREAD:
			{
				double start = -a.spread * (a.count - 1) / 2.;
				for (int i = 0; i < a.count; i++) FireOne(a, start + i * a.spread, i);
			}
			break;
		case SA_VOLLEY:
			volleyAtk = a; shotsLeft = a.count; shotWait = 0;
			break;
		case SA_LEAP:
			Thrust(a.thrust, angle);
			if (!bFly) Vel.Z = max(Vel.Z, 5.);
			leapAtk = a; leapTimer = 12;
			break;
		case SA_DASH:
			Thrust(a.thrust, angle);
			blurTics = 14;
			A_SetRenderStyle(0.45, STYLE_Translucent);
			break;
		case SA_SHIELD:
			shieldTics = a.duration;
			bReflective = true;
			break;
		case SA_SHOT:
			for (int i = 0; i < max(1, a.count); i++)
			{
				double yaw = a.spread > 0 ? frandom[ShapeAim](-a.spread, a.spread) : 0.;
				double slope = AimLineAttack(angle, 8192., null, 0., ALF_CHECK3D);
				LineAttack(angle + yaw, 8192., slope, Scaled(a), 'Physical', "PunchPuff");
			}
			break;
		}
	}

	// the sound of a melee blow: what the original creature plays when it connects or misses
	void MeleeSound(ShapeAtk a, bool hit)
	{
		String s = hit ? a.hitSnd : a.missSnd;
		if (s == "") s = a.snd;
		if (s != "") A_StartSound(s, CHAN_WEAPON);
	}

	// Optional logging: WoCoD_NetDebug 1 (set on the host, or +set WoCoD_NetDebug 1 on every window) logs every blow this class takes and strikes ("L4 DMG" / "L4 HIT").
	// Reads only (no effect on the game).
	bool NetDbg()
	{
		CVar c = CVar.FindCVar("WoCoD_NetDebug");
		return c && c.GetBool();
	}

	// The stun of a blow that stuns (the Ettin's charge). Wrath of Cronos' own stunning melee puff does it for the Fighter's blows and the monsters' charges: a puff made on the
	// victim and sent to its "Explode" state, which checks the victim's shield and guard, then runs the stun on the puff's tracer, so the stun is the game's own (same
	// length, same effect, same immunities). Friends (a team mate, a friendly monster) are not stunned. Only ever called from the playsim, never while predicting.
	void StunVictim(Actor v)
	{
		if (!v || v.health <= 0 || v.IsFriend(self) || !(v.bIsMonster || v.player)) return;       // creatures only (not a shootable corpse or a prop)
		if (NetDbg()) Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY, "L4 STUN t=%d player %d stuns %s at %.2f,%.2f", level.time, PlayerNumber(), v.GetClassName(), v.pos.x, v.pos.y);
		let p = Spawn("MeleePuffStunFriendly", v.pos);
		if (!p) return;
		p.target = self;
		p.tracer = v;
		p.SetStateLabel("Explode");
		// The puff's stun is 17 tics (half a second) and its stun script counts the victim's own "StunDuration" item down: a charge that lands is worth about three seconds, so when
		// the stun took hold (and not for a boss or a guard that blocked it) the counter is raised to that.
		if (v.CountInv("StunDebuff") > 0)
		{
			static const String durNames[] = { "StunDurationP", "StunDurationM", "StunDurationT" };
			for (int i = 0; i < durNames.Size(); i++) if (v.CountInv(durNames[i]) > 0) v.A_SetInventory(durNames[i], STUN_TICS);
		}
	}

	// A sweeping blow (the Ettin's mace: ShapeAtk.Sweep): it hits EVERY creature inside the fan, once each, the way the Cleric's mace does. Wrath of Cronos' own sweep
	// (BarridoMace) looks for creatures around a ball that swings through the arc, takes the ones within 60 degrees of where the player looks and in sight, and hurts each directly
	// ("DamageMobj" from the player), at full strength within 25 degrees of the aim and at 30% beyond that. This does the same with the swing's reach: every living, shootable
	// creature whose centre is inside the fan, whose body is within reach and whose height overlaps yours, that you can see; teammates and friendly creatures are skipped (and do not shield anyone).
	// Returns whether anything was hit. Only ever called from the playsim (never while predicting).
	bool DoSweep(ShapeAtk a, int dmg)
	{
		Array<Actor> victims;
		let it = BlockThingsIterator.Create(self, a.range + 48.);
		while (it.Next())
		{
			Actor v = it.thing;
			if (!v || v == self || !v.bShootable || v.health <= 0 || v.bCorpse || v.bGhost || v.IsFriend(self) || victims.Find(v) != victims.Size()) continue;
			double dist = Distance2D(v);
			if (dist - v.radius > a.range) continue;                                                       // out of reach
			if (v.pos.z > pos.z + height + 24. || v.pos.z + v.height < pos.z - 24.) continue;                // above or below you
			double off = abs(DeltaAngle(angle, AngleTo(v)));
			if (off > a.fan) continue;                                                                       // outside the fan (the creature's centre decides, as in the Cleric's sweep)
			if (!CheckSight(v, SF_IGNOREVISIBILITY)) continue;
			victims.Push(v);
		}
		for (int i = 0; i < victims.Size(); i++)
		{
			Actor v = victims[i];
			if (!v) continue;
			int d = dmg;
			if (abs(DeltaAngle(angle, AngleTo(v))) > 25.) d = max(1, dmg * 3 / 10);                          // the edge of the swing hits softer
			Vector2 toMe = (pos.xy - v.pos.xy);
			if (toMe.Length() > 0.01) toMe = toMe.Unit() * v.radius;
			v.SpawnBlood((v.pos.x + toMe.x, v.pos.y + toMe.y, v.pos.z + v.height * 0.66), AngleTo(v), d);
			v.DamageMobj(self, self, d, 'Physical');
			if (a.lifesteal) GiveBody(lastRaw * d / max(1, dmg), CountInv("CurrentMaxHealth"));
			if (a.stuns) StunVictim(v);
		}
		if (victims.Size() == 0) return false;
		MeleeSound(a, true);
		return true;
	}

	bool DoMelee(ShapeAtk a)
	{
		FTranslatedLineTarget t;
		int dmg = Scaled(a);
		if (NetDbg()) Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY, "L4 HIT t=%d player %d swings: damage %d (range %.1f, predicting %d) at angle %.2f from %.2f,%.2f", level.time, PlayerNumber(), dmg, a.range, (player.cheats & CF_PREDICTING) ? 1 : 0, angle, pos.x, pos.y);
		if (a.fan > 0. && DoSweep(a, dmg)) return true;
		for (int i = 0; i < 12 && a.fan <= 0.; i++)
		{
			for (int j = 1; j >= -1; j -= 2)
			{
				double ang = angle + j * i * (40. / 12);
				double slope = AimLineAttack(ang, a.range, t, 0., ALF_CHECK3D);
				if (t.linetarget)
				{
					LineAttack(ang, a.range, slope, dmg, 'Physical', "ShapeMeleePuff", true, t);
					if (t.linetarget)
					{
						if (a.lifesteal) GiveBody(lastRaw, CountInv("CurrentMaxHealth"));      // heals the blow's own damage, not Shape Intensity's multiple of it
						if (a.stuns) StunVictim(t.linetarget);
						MeleeSound(a, true);
						return true;
					}
				}
			}
		}
		// nothing living in reach: strike whatever is in front of you
		double slope2 = AimLineAttack(angle, a.range * 0.6, null, 0., ALF_CHECK3D);
		LineAttack(angle, a.range * 0.6, slope2, dmg, 'Physical', "ShapeMeleePuff");
		MeleeSound(a, false);
		return false;
	}

	void FireOne(ShapeAtk a, double yaw, int idx = 0)
	{
		class<Actor> pc = (class<Actor>)(a.ProjAt(idx));
		if (!pc) return;
		FTranslatedLineTarget t;
		if (NetDbg()) Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY, "L4 FIRE t=%d player %d fires %s (predicting %d)", level.time, PlayerNumber(), pc.GetClassName(), (player && (player.cheats & CF_PREDICTING)) ? 1 : 0);
		Actor m = SpawnPlayerMissile(pc, angle + yaw);
		if (!m) return;
		// a Hexen projectile hits for Damage x (1 to 8, average 4.5), so ask for 2/9 of the wanted damage to get that on average
		m.SetDamage(max(1, (Scaled(a) * 2 + 4) / 9));
		AimLineAttack(angle, 1024, t, 0., ALF_CHECK3D);
		if (t.linetarget) m.tracer = t.linetarget;   // homing missiles need something to home on
	}
}

// A melee blow leaves no puff of its own and no sound: the creature's own hit and miss sounds are played by DoMelee.
class ShapeMeleePuff : Actor
{
	Default
	{
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOTIMEFREEZE;
		Radius 1;
		Height 1;
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
}

// ---- the weapon ------------------------------------------------------------------------------------------------
// Draws the first-person weapon of the shape you wear: a weapon from the library in SHAPEFP.txt, frame by frame (the real frames and
// offsets of Wrath of Cronos' own weapons). A shape with no weapon shows nothing in front of you.
class ShapeFormWeapon : Weapon
{
	Default
	{
		Weapon.SelectionOrder 100;
		Weapon.KickBack 100;
		+WEAPON.MELEEWEAPON;
		+WEAPON.NOALERT;
		+INVENTORY.UNDROPPABLE;
		+INVENTORY.UNTOSSABLE;
		Tag "Shape";
	}

	// put one library frame on the weapon layer
	action void A_ShapeFpDraw(ShapeFpFrame fr)
	{
		if (!fr || !player) return;
		let psp = player.GetPSprite(PSP_WEAPON);
		if (!psp) return;
		int si = GetSpriteIndex(fr.spr);
		if (si >= 0) psp.sprite = si;
		psp.frame = fr.frame;
		psp.x = fr.x;
		psp.y = fr.y;
	}

	// The shield held up in first person. CSHL, the Cleric's shield, is the default; "Centaur shield = ABCD" in SHAPEWEAPONS.txt changes it.
	action void A_ShapeShieldSpr()
	{
		let p = ShapeshifterPlayer(self);
		let f = p ? p.CurForm() : null;
		if (!f || !player || f.fpShield == "CSHL") return;
		let psp = player.GetPSprite(PSP_WEAPON);
		int si = GetSpriteIndex(f.fpShield);
		if (psp && si >= 0) psp.sprite = si;
	}

	action void A_ShapeShieldStart()
	{
		A_ShapeShieldSpr();
		let p = ShapeshifterPlayer(self);
		if (p) p.DoStrike(p.curAttack);
	}

	action state A_ShapeShieldHold()
	{
		let p = ShapeshifterPlayer(self);
		A_ShapeShieldSpr();
		if (p && player && (player.cmd.buttons & BT_ALTATTACK)) { p.HoldShield(); return null; }
		return ResolveState("ShieldDown");
	}

	action void A_ShapeShieldEnd()
	{
		let p = ShapeshifterPlayer(self);
		if (p) p.DropShield();
	}

	// which ready state fits the shape you wear now
	action state A_ShapeReadyJump()
	{
		let p = ShapeshifterPlayer(self);
		let f = p ? p.CurForm() : null;
		if (!f || !f.fp || f.fp.ready.Size() == 0) return ResolveState("ReadyNone");
		p.fpReadyFor = f.fp; p.fpIdx = 0; p.fpTics = 0;
		if (f.fp.bright) return ResolveState("ReadyFpB");
		return ResolveState("ReadyFp");
	}

	action state A_ShapeReadyNone()
	{
		A_WeaponReady();
		let p = ShapeshifterPlayer(self);
		let f = p ? p.CurForm() : null;
		if (f && f.fp && f.fp.ready.Size() > 0) return ResolveState("Ready");     // the new shape holds a weapon
		return null;
	}

	action state A_ShapeReadyFp()
	{
		A_WeaponReady();
		let p = ShapeshifterPlayer(self);
		let f = p ? p.CurForm() : null;
		if (!f || !p || f.fp != p.fpReadyFor) return ResolveState("Ready");       // the weapon changed with the shape
		int n = f.fp.ready.Size();
		if (p.fpIdx >= n) p.fpIdx = 0;
		let fr = f.fp.ready[p.fpIdx];
		A_ShapeFpDraw(fr);
		if (++p.fpTics >= fr.tics) { p.fpTics = 0; p.fpIdx = (p.fpIdx + 1) % n; }
		return null;
	}

	// code: 0 can't, 1 the weapon's own animation, 2 no animation, 3 a held shield
	action state A_ShapeBegin(int which)
	{
		let p = ShapeshifterPlayer(self);
		if (!p) return ResolveState("Ready");
		int code = p.BeginAttack(which);
		if (code == 1) return ResolveState("FireFp");
		if (code == 2) return ResolveState("FireNone");
		if (code == 3) return ResolveState("FireShield");
		return ResolveState("Ready");
	}

	action void A_ShapeFpBegin()
	{
		let p = ShapeshifterPlayer(self);
		if (!p) return;
		p.fpIdx = 0; p.fpTics = 0; p.fpStruck = false;
	}

	// Plays the weapon's attack frames, one tic at a time; the blow or shot happens on its S frame.
	// A state that returns a state jumps at once (it does not wait out its own tic), so a frame is only handed over to the other
	// loop (FireFpLoop / FireFpLoopB: the same thing, bright or not) when its brightness differs; nothing is advanced on that hand-over.
	action state A_ShapeFpFire(bool inBright)
	{
		let p = ShapeshifterPlayer(self);
		if (!p) return ResolveState("FireWait");
		let w = p.fpFireW;
		if (!w || p.fpIdx >= w.fire.Size())
		{
			if (!p.fpStruck) { p.fpStruck = true; p.DoStrike(p.curAttack); }
			return ResolveState("FireWait");
		}
		let fr = w.fire[p.fpIdx];
		if (fr.bright != inBright)
		{
			if (fr.bright) return ResolveState("FireFpLoopB");
			return ResolveState("FireFpLoop");
		}
		A_ShapeFpDraw(fr);
		if (fr.strike && !p.fpStruck) { p.fpStruck = true; p.DoStrike(p.curAttack); }
		if (++p.fpTics >= fr.tics) { p.fpTics = 0; p.fpIdx++; }
		return null;
	}

	// an attack that shows no weapon: it just happens
	action void A_ShapeStrike()
	{
		let p = ShapeshifterPlayer(self);
		if (p) p.DoStrike(p.curAttack);
	}

	// the rest of the cooldown: the weapon's ready pose is held (a shape with no weapon shows nothing)
	action state A_ShapeWait()
	{
		let p = ShapeshifterPlayer(self);
		let f = p ? p.CurForm() : null;
		if (f && f.fp && f.fp.ready.Size() > 0) A_ShapeFpDraw(f.fp.ready[0]);
		if (!p || p.CooldownLeft(p.curAttack) <= 0) return ResolveState("Ready");
		return null;
	}

	States
	{
	Select:
		TNT1 A 1 A_Raise;
		Loop;
	Deselect:
		TNT1 A 1 A_Lower;
		Loop;
	Ready:
		TNT1 A 0 A_ShapeReadyJump;
	ReadyNone:
		TNT1 A 1 A_ShapeReadyNone;
		Loop;
	ReadyFp:
		TNT1 A 1 A_ShapeReadyFp;
		Loop;
	ReadyFpB:
		TNT1 A 1 Bright A_ShapeReadyFp;
		Loop;
	Fire:
		TNT1 A 0 A_ShapeBegin(1);
		Goto Ready;
	AltFire:
		TNT1 A 0 A_ShapeBegin(2);
		Goto Ready;
	FireNone:
		TNT1 A 1 A_ShapeStrike;
	FireWait:
		TNT1 A 1 A_ShapeWait;
		Loop;
	FireFp:
		TNT1 A 0 A_ShapeFpBegin;
	FireFpLoop:
		TNT1 A 1 A_ShapeFpFire(false);
		Loop;
	FireFpLoopB:
		TNT1 A 1 Bright A_ShapeFpFire(true);
		Loop;
	FireShield:
		CSHL A 1 Offset (120, 90) A_ShapeShieldStart;
		CSHL A 1 Offset (80, 70) A_ShapeShieldSpr;
		CSHL A 1 Offset (30, 50) A_ShapeShieldSpr;
	ShieldHold:
		CSHL A 1 Offset (10, 30) A_ShapeShieldHold;
		Loop;
	ShieldDown:
		CSHL A 1 Offset (30, 50) A_ShapeShieldSpr;
		CSHL A 1 Offset (80, 70) A_ShapeShieldSpr;
		CSHL A 1 Offset (120, 90) A_ShapeShieldSpr;
		TNT1 A 0 A_ShapeShieldEnd;
		Goto FireWait;
	}
}