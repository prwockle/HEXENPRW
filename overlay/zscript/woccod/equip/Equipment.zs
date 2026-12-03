// ============================================================================================================
// Equipment: the paperdoll of your character with the armour you wear, the two accessories and the bag. It is the last page of the character window (CharMenu.zs):
// the "Equipment window" key (I by default) or the console command  event equip_menu opens it there.
//
// How Wrath of Cronos stores equipment (all of it is inventory items, so this window only READS them and sends net events):
//   * 8 armour pieces. The item in your bag is  Armour1..Armour8 ; wearing one (using it) fills the matching counter  Armour1Count..Armour8Count
//     up to a per-class cap, and damage eats the counters.  WoC's own compiled scripts do the filling for its six classes; for the
//     Shapeshifter (a class they do not know) ShapeshifterPlayer does it (see ShapePlayer.zs).
//   * 2 accessory slots: the items  AccessoryTypesItem / AccessoryTypes2Item hold the NUMBER (1-13) of the accessory in that slot;
//     the accessory itself is an item you must own (e.g. QuickSilverTreadsItem). WoC's scripts apply the effects.
// Everything that changes something goes through a network event, so every machine in co-op agrees.
// ============================================================================================================

class EquipInfo
{
	static String ArmorName(int n)
	{
		String s[] = { "Mesh Armor", "Falcon Shield", "Platinum Helmet", "Amulet of Warding", "Dragonskin Bracers", "Elven Boots", "Leather Greaves", "Ring of Protection" };
		if (n == 10) return "Silver Shield";
		if (n == 11) return "Enchanted Shield";
		return s[clamp(n, 1, 8) - 1];
	}

	static String ArmorSlot(int n)
	{
		String s[] = { "Body", "Shield", "Head", "Neck", "Arms", "Feet", "Legs", "Ring" };
		return s[clamp(n, 1, 8) - 1];
	}

	// accessories 1..13 (0 = none): the names, descriptions and item class names WoC itself uses
	static String AccName(int i)
	{
		String s[] = { "None", "QuickSilver Treads", "Living Steel Amulet", "Lich Skull", "Mask of Terror", "Ring of Mana Attraction", "Amulet of Cleansing", "Ring of Focus", "Charm of Spirit", "Bracers of Force", "Cloak of Shadows", "Blood Amulet", "Philosopher's Stone", "Orb of Clarity" };
		return s[clamp(i, 0, 13)];
	}

	static String AccDesc(int i)
	{
		String s[] = {
			"Empty. Click to wear an accessory you carry.",
			"Increases your movement speed and jump height by 20%.",
			"You regenerate a point of Armor every 10 seconds, up to 20 points.",
			"Your attacks have a chance to restore health equal to 50% of the damage dealt.",
			"You cause monsters to run away from you in fear in random intervals.",
			"You regenerate 2% of your mana every 5 seconds, but you take 50% more arcane damage.",
			"You take 25% less damage from Poison and no longer take damage over time from them. You are immune to radioactive floor damage.",
			"Reduces the delay between spells by 10 tics.",
			"Increases your health and magick regeneration by 50%.",
			"Every 10 seconds, your weapon fires an extra magical projectile.",
			"You become invisible and ghostlike in low light areas.",
			"Increases your damage by 50% when below 50% health.",
			"Increases success rate of alchemy, increases health gained from potions by 50%, and increases damage of flasks by 25%.",
			"Killing monsters grants you a chance to restore your mana." };
		return s[clamp(i, 0, 13)];
	}

	static String AccItem(int i)
	{
		String s[] = { "", "QuickSilverTreadsItem", "LivingSteelAmuletItem", "LichSkullItem", "MaskOfTerrorItem", "RingofManaAttractionItem", "AmuletOfCleansingItem", "RingOfFocusItem", "CharmOfSpiritItem", "BracersOfForceItem", "CloakOfShadowsItem", "BloodAmuletItem", "PhilosopherStoneItem", "OrbOfClarityItem" };
		return s[clamp(i, 0, 13)];
	}

	static String AccImage(int i, bool owned)
	{
		if (i <= 0) return "";
		return String.Format(owned ? "ACCESS%02d" : "ACCGSS%02d", i);
	}

	// the accessory number held in slot 1 or 2
	clearscope static int AccIn(Actor mo, int slot)
	{
		return mo.CountInv(slot == 2 ? "AccessoryTypes2Item" : "AccessoryTypesItem");
	}
}

// ---- play side: the requests from the window ----------------------------------------------------------------------
class EquipHandler : EventHandler
{
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let mo = players[e.Player].mo;
		if (!mo || mo.health <= 0) return;
		bool mine = (e.Player == consoleplayer);

		if (e.Name == "equip_armor")
		{
			// wear the armour piece number Args[0] (1-8) from your bag
			int n = e.Args[0];
			if (!((n >= 1 && n <= 8) || n == 10 || n == 11)) return;
			String item = String.Format("Armour%d", n);
			if (mo.CountInv(item) < 1) { if (mine) Console.Printf("You do not carry a %s.", EquipInfo.ArmorName(n)); return; }
			let it = mo.FindInventory(item);
			if (!it || !mo.UseInventory(it)) { if (mine) Console.Printf("Your %s cannot be improved any further right now.", EquipInfo.ArmorName(n)); }
		}
		else if (e.Name == "equip_acc")
		{
			// put accessory number Args[1] (0 = take it off) into slot Args[0] (1 or 2)
			int slot = e.Args[0];
			int acc = e.Args[1];
			if ((slot != 1 && slot != 2) || acc < 0 || acc > 13) return;
			if (acc > 0 && mo.CountInv(EquipInfo.AccItem(acc)) < 1) { if (mine) Console.Printf("You do not carry the %s.", EquipInfo.AccName(acc)); return; }
			String mine1 = (slot == 2) ? "AccessoryTypes2Item" : "AccessoryTypesItem";
			String other = (slot == 2) ? "AccessoryTypesItem" : "AccessoryTypes2Item";
			// the same accessory cannot be worn twice: wearing it here takes it off the other slot
			if (acc > 0 && mo.CountInv(other) == acc) mo.A_SetInventory(other, 0);
			mo.A_SetInventory(mine1, acc);
			if (mine) Console.Printf("%s: %s.", slot == 1 ? "Accessory one" : "Accessory two", EquipInfo.AccName(acc));
		}
	}
}

// ---- UI side: the key ---------------------------------------------------------------------------------------------
class EquipUI : StaticEventHandler
{
	override void ConsoleProcess(ConsoleEvent e)
	{
		if (e.Name != "equip_menu") return;
		let mo = players[consoleplayer].mo;
		if (!mo || mo.health <= 0 || gamestate != GS_LEVEL) return;
		OpenEquipMenu();
	}

	ui static void OpenEquipMenu()
	{
		CharUI.OpenCharMenu(4);                      // the equipment page of the character window (see CharMenu.zs)
	}
}
