// Generated from Wrath of Cronos' own data. Do not edit by hand.
// The merchant's six categories (Mana, Armour, Potions, Artifacts, Accessories, Flasks) and every item: the inventory item, its name, its text and its list price.
class ShopDataStore : StaticEventHandler
{
	Array<String> catName, item, label, desc;
	Array<int> catStart, catCount, cost;                               // an item is  catStart[c] + n  in the lists

	override void OnRegister() { Fill(); }

	void Fill()
	{
		catName.Push("Mana"); catStart.Push(0); catCount.Push(3);
		item.Push("Mana1"); label.Push("Blue Mana"); cost.Push(25); desc.Push("Blue Mana: Restores blue mana.");
		item.Push("Mana2"); label.Push("Green Mana"); cost.Push(25); desc.Push("Green Mana: Restores green mana.");
		item.Push("Mana3"); label.Push("Combined Mana"); cost.Push(50); desc.Push("Combined Mana: Restores blue and green mana.");
		catName.Push("Armour"); catStart.Push(3); catCount.Push(8);
		item.Push("Armour1"); label.Push("Mesh Armor"); cost.Push(100); desc.Push("Mesh Armor\nFighter: Grants 25 armor.\nCleric: Grants 20 armor.\nMage: Grants 5 armor.\nHunter: Grants 15 armor.\nNecromancer: Grants 10 armor.\nAssassin: Grants 10 armor.");
		item.Push("Armour2"); label.Push("Falcon Shield"); cost.Push(100); desc.Push("Falcon Shield\nFighter: Grants 20 armor.\nCleric: Grants 25 armor.\nMage: Grants 10 armor.\nHunter: Grants 15 armor.\nNecromancer: Grants 5 armor.\nAssassin: Grants 5 armor.");
		item.Push("Armour3"); label.Push("Platinum Helmet"); cost.Push(100); desc.Push("Platinum Helmet\nFighter: Grants 25 armor.\nCleric: Grants 20 armor.\nMage: Grants 5 armor.\nHunter: Grants 10 armor.\nNecromancer: Grants 15 armor.\nAssassin: Grants 5 armor.");
		item.Push("Armour4"); label.Push("Amulet of Warding"); cost.Push(100); desc.Push("Amulet of Warding\nFighter: Grants 5 armor.\nCleric: Grants 15 armor.\nMage: Grants 25 armor.\nHunter: Grants 10 armor.\nNecromancer: Grants 20 armor.\nAssassin: Grants 10 armor.");
		item.Push("Armour5"); label.Push("Dragonskin Bracers"); cost.Push(100); desc.Push("Dragonskin Bracers\nFighter: Grants 25 armor.\nCleric: Grants 5 armor.\nMage: Grants 10 armor.\nHunter: Grants 20 armor.\nNecromancer: Grants 15 armor.\nAssassin: Grants 25 armor.");
		item.Push("Armour6"); label.Push("Elven Boots"); cost.Push(100); desc.Push("Elven Boots\nFighter: Grants 15 armor.\nCleric: Grants 10 armor.\nMage: Grants 20 armor.\nHunter: Grants 25 armor.\nNecromancer: Grants 5 armor.\nAssassin: Grants 20 armor.");
		item.Push("Armour7"); label.Push("Leather Greaves"); cost.Push(100); desc.Push("Leather Greaves\nFighter: Grants 15 armor.\nCleric: Grants 20 armor.\nMage: Grants 5 armor.\nHunter: Grants 25 armor.\nNecromancer: Grants 10 armor.\nAssassin: Grants 15 armor.");
		item.Push("Armour8"); label.Push("Ring of Protection"); cost.Push(100); desc.Push("Ring of Protection\nFighter: Grants 10 armor.\nCleric: Grants 15 armor.\nMage: Grants 20 armor.\nHunter: Grants 5 armor.\nNecromancer: Grants 25 armor.\nAssassin: Grants 10 armor.");
		catName.Push("Potions"); catStart.Push(11); catCount.Push(4);
		item.Push("PurplePotionVial"); label.Push("Minor Quartz Potion"); cost.Push(20); desc.Push("Minor Quartz Potion: Restores 10% of your health.");
		item.Push("PurplePotionPentagon"); label.Push("Quartz Potion"); cost.Push(30); desc.Push("Quartz Potion: Restores 25% of your health.");
		item.Push("PurplePotionHexagon"); label.Push("Major Quartz Potion"); cost.Push(50); desc.Push("Major Quartz Potion: Restores 33% of your health.");
		item.Push("PurplePotionRound"); label.Push("Supreme Quartz Potion"); cost.Push(75); desc.Push("Supreme Quartz Potion: Restores 50% of your health.");
		catName.Push("Artifacts"); catStart.Push(15); catCount.Push(16);
		item.Push("NewArtiSuperHealth"); label.Push("Mystic Urn"); cost.Push(100); desc.Push("Mystic Urn: Restores all of your health and provides a small percentage of life regeneration for 15 sec.");
		item.Push("NewArtiHealingRadius"); label.Push("Mystic Ambit Incant"); cost.Push(100); desc.Push("Mystic Ambit Incant\nFighter: Grants you and your allies 2 points of all armor types.\nCleric: Creates a shield of immunity to all direct damage for you and your allies for 2s. Duration stacks with consecutive uses.\nMage: Restores 10% of the total magick reserve and both types of mana for you and your allies.\nHunter: Grants you and your allies 50% poison time damage reduction and regenerates 1 + 1%MaxHP per second for 30 seconds.\nNecromancer: Enemy monsters become frightened by you and nearby allies for 30 seconds.\nAssassin: Grants invisibility to you and nearby allies for 30 seconds.");
		item.Push("NewArtiTeleport"); label.Push("Chaos Device"); cost.Push(100); desc.Push("Chaos Device: Teleports you to the start of the map.");
		item.Push("CurseScrollFrailty"); label.Push("Scroll of Curse of Frailty"); cost.Push(500); desc.Push("Scroll of Curse of Frailty: Curses the targeted enemy, so that it receives double damage for 40 seconds (10s on bosses).");
		item.Push("CurseScrollGloom"); label.Push("Scroll of Curse of Gloom"); cost.Push(500); desc.Push("Scroll of Curse of Gloom: Curses the targeted enemy, so that he loses life in time and is also silenced for 16 seconds (4s on bosses).");
		item.Push("NewArtiInvisibility"); label.Push("Shadowsphere"); cost.Push(100); desc.Push("Shadowsphere: Become invisible and immune to physical projectiles for one minute.");
		item.Push("NewArtiSpeedBoots"); label.Push("Boots of Speed"); cost.Push(100); desc.Push("Boots of Speed: Increase your movement speed by 50% for 45 seconds.");
		item.Push("ForceCube"); label.Push("Force Cube"); cost.Push(500); desc.Push("Force Cube: Summons a cube that fires lasers at nearby enemies for one minute.");
		item.Push("ArtiDarkServant2"); label.Push("Dark Servant"); cost.Push(1000); desc.Push("Dark Servant: Summons a friendly maulotaur for 60 seconds.");
		item.Push("NewArtiBlastRadius"); label.Push("Disc of Repulsion"); cost.Push(25); desc.Push("Disc of Repulsion: Deflects nearby projectiles and monsters away from you. It also inflicts arcane damage on any ghosts it affects.");
		item.Push("NewArtiBoostMana"); label.Push("Krater of Might"); cost.Push(500); desc.Push("Krater of Might: Restores all of your blue mana, green mana, and Magick.");
		item.Push("NewArtiInvulnerability2"); label.Push("Icon of Defender"); cost.Push(1500); desc.Push("Icon of Defender: Become invulnerable for 30 seconds.");
		item.Push("NewArtiTorch"); label.Push("Gecko Eye Elixir"); cost.Push(75); desc.Push("Gecko Eye Elixir: Grants perfect vision in complete darkness for two minutes.");
		item.Push("AntiRadiationBoots"); label.Push("Anti Radiation Boots"); cost.Push(100); desc.Push("Anti Radiation Boots: Become immune to radioactive floor damage for one minute.");
		item.Push("MapScroll"); label.Push("Map Scroll"); cost.Push(200); desc.Push("Map Scroll: Fully reveals the current map.");
		item.Push("ScrollOfReversion"); label.Push("Scroll of Reversion"); cost.Push(2000); desc.Push("Scroll of Reversion: Refunds all skill and stat points spent and unsets your path.");
		catName.Push("Accessories"); catStart.Push(31); catCount.Push(13);
		item.Push("QuickSilverTreadsItem"); label.Push("Quick Silver Treads"); cost.Push(5000); desc.Push("QuickSilver Treads: Increases your movement speed and jump height by 20%.");
		item.Push("LivingSteelAmuletItem"); label.Push("Living Steel Amulet"); cost.Push(5000); desc.Push("Living Steel Amulet: You regenerate a point of Armor every 10 seconds, up to 20 points.");
		item.Push("LichSkullItem"); label.Push("Lich Skull"); cost.Push(5000); desc.Push("Lich Skull: Every 50 seconds, if you take more than 20 damage and your health is below 70%, you send a skull that latches onto an enemy and damages them over time. If 10 seconds pass or it satisfies its hunger, it will return to its carrier and heal 25% of the damage dealt to enemies.");
		item.Push("MaskOfTerrorItem"); label.Push("Mask of the Judicator"); cost.Push(5000); desc.Push("Mask of the Judicator: Grants a 35% chance to reflect incoming damage back to the attacker, adding extra damage equal to 4 times the wearer's level. Additionally, the affected enemy will enter a state of fear for 10 seconds. This effect can only be applied to the same target once every 10 seconds.");
		item.Push("RingofManaAttractionItem"); label.Push("Ring of the Beggar Spirit"); cost.Push(5000); desc.Push("Ring of the Beggar Spirit: You regenerate 1% of your mana every 8 seconds, but only if your mana is below 33%.");
		item.Push("AmuletOfCleansingItem"); label.Push("Amulet Of Cleansing"); cost.Push(5000); desc.Push("Amulet Of Cleansing: You take 40% less damage from Poison and 60% less damage from Poisoning effect. In addition, you are immune to radioactive floor damage.");
		item.Push("CrusifixRosaryItem"); label.Push("Crucifix Rosary"); cost.Push(5000); desc.Push("Crucifix Rosary: Block a curse every 6 seconds.");
		item.Push("CharmOfSpiritItem"); label.Push("Charm of Spirit"); cost.Push(5000); desc.Push("Charm of Spirit: Increases your health and magick regeneration by 50%.");
		item.Push("BracersOfForceItem"); label.Push("Bracers of Force"); cost.Push(5000); desc.Push("Bracers of Force: Every 10s, your weapon fires an extra magical projectile.");
		item.Push("CloakOfShadowsItem"); label.Push("Cloak of Shadows"); cost.Push(5000); desc.Push("Cloak of Shadows: You become hard to detect and shadowy if you don't perform offensive actions every 10s.");
		item.Push("BloodAmuletItem"); label.Push("Blood Amulet"); cost.Push(5000); desc.Push("Blood Amulet: Increases your damage by 50% when below 50% health.");
		item.Push("PhilosopherStoneItem"); label.Push("Philosopher Stone"); cost.Push(5000); desc.Push("Philosopher's Stone: Increases success rate of alchemy, increases health gained from potions by 50%, and increases damage of flasks by 25%.");
		item.Push("OrbOfClarityItem"); label.Push("Orb of Clarity"); cost.Push(5000); desc.Push("Orb Of Clarity: Killing monsters grants you a chance to restore your mana.");
		catName.Push("Flasks"); catStart.Push(44); catCount.Push(13);
		item.Push("ArtiEmptyFlask"); label.Push("Empty Flask"); cost.Push(25); desc.Push("Empty Flask: Fill these up with reagents.");
		item.Push("ArtiGreenFlask"); label.Push("Green Flask"); cost.Push(50); desc.Push("Green Flask: Creates a lingering gas cloud.");
		item.Push("ArtiRedFlask"); label.Push("Red Flask"); cost.Push(50); desc.Push("Red Flask: Sets a bomb that detonates shortly after.");
		item.Push("ArtiYellowFlask"); label.Push("Yellow Flask"); cost.Push(50); desc.Push("Yellow Flask: Throws an explosive grenade.");
		item.Push("ArtiBlueFlask"); label.Push("Blue Flask"); cost.Push(50); desc.Push("Blue Flask: Creates a cloud that rains down ice shards.");
		item.Push("ArtiWhiteFlask"); label.Push("White Flask"); cost.Push(200); desc.Push("White Flask: Creates a cloud that shoots out holy shots all around it.");
		item.Push("ArtiBlackFlask"); label.Push("Black Flask"); cost.Push(200); desc.Push("Black Flask: Allows choosing between summoning through a cloud, an archer, a knight, or an apothecary.");
		item.Push("ArtiPurpleFlask"); label.Push("Purple Flask"); cost.Push(125); desc.Push("Purple Flask: Creates a cloud that shoots out magical shots all around it.");
		item.Push("ArtiAquaFlask"); label.Push("Aqua Flask"); cost.Push(300); desc.Push("Aqua Flask: Throws a grenade that explodes to create damaging water.");
		item.Push("ArtiMaroonFlask"); label.Push("Maroon Flask"); cost.Push(125); desc.Push("Maroon Flask: Throws a grenade that explodes and generates a disarming and physically damaging earthquake.");
		item.Push("ArtiTanFlask"); label.Push("Tan Flask"); cost.Push(50); desc.Push("Tan Flask: Throws a flask that shatters into several shards.");
		item.Push("ArtiOrangeFlask"); label.Push("Orange Flask"); cost.Push(125); desc.Push("Orange Flask: Throws a grenade that creates a ring of fireballs.");
		item.Push("ArtiSleepFlask"); label.Push("Indigo Flask"); cost.Push(100); desc.Push("Indigo Flask: Throws a grenade that creates a cloud of sleepy magic.");
	}
}
