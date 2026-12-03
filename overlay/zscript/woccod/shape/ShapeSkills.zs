// ============================================================================================================
// Shapeshifter: the skill trees. Three trees of two skills each, ranked up on the character screen's Skills page with the skill points ("LvlUp", one per level) like the skills of
// Wrath of Cronos' own six classes: up to rank 10 each, and a second skill needs the first at rank 10. The numbers are all "so much a rank, so much at rank 10":
//
//   Tree 1  Shape Mastery   (ranged attacks cost 10% less mana a rank, none at rank 10)   ->  Shape Intensity  (+40% damage a rank: 5x at rank 10)
//   Tree 2  Method Acting   (a creature of your shape's kind leaves you alone, 10% a rank)  ->  One Of Us       (it fights your enemies instead, 10% a rank)
//   Tree 3  Inner Strength  (+5 health a rank in human form: +50 at rank 10)               ->  Unobtrusive     (enemies miss you 5% a rank: half at rank 10)
//
// Where each one works:   Shape Mastery: ShapeshifterPlayer.BeginAttack      Shape Intensity: ShapeshifterPlayer.Scaled      Inner Strength: ShapeshifterPlayer.Tick
//                         Unobtrusive: ShapeshifterPlayer.Dodges (blows) and ShapeHandler.WorldTick (missiles)      Method Acting / One Of Us: ShapeHandler.Disguise
// Respec: the Scroll of Reversion refunds them (ShapeshifterPlayer.UseInventory), as it does for the other classes.
// ============================================================================================================

// One rank item per skill, as Wrath of Cronos keeps its own abilities (the item's amount is the rank).
class ShapeSkillRank : Inventory
{
	Default
	{
		Inventory.MaxAmount 10;
		Inventory.InterHubAmount 10;
		+INVENTORY.UNDROPPABLE;
		+INVENTORY.UNTOSSABLE;
	}
}
class ShapeMastery : ShapeSkillRank {}
class ShapeIntensity : ShapeSkillRank {}
class MethodActing : ShapeSkillRank {}
class OneOfUs : ShapeSkillRank {}
class InnerStrength : ShapeSkillRank {}
class Unobtrusive : ShapeSkillRank {}

// The skills' texts and layout, added to the character screen's tables (char\CharDataGen.zs calls Add last: class 6 = the Shapeshifter). The pictures are borrowed from the
// closest abilities of the other classes.
class ShapeSkillData play
{
	static void Skill(CharDataStore s, String name, String icon, String item, String pre, String desc)
	{
		s.abName.Push(name); s.abIcon.Push(icon); s.abItem.Push(item); s.abPre1.Push(pre); s.abPre2.Push(""); s.abPts.Push(0); s.abPreRank.Push(pre == "" ? 1 : 10); s.abDesc.Push(desc);
	}

	static void Add(CharDataStore s)
	{
		s.clsMarker.Push(""); s.clsName.Push("Shapeshifter"); s.clsColor.Push("\cd");
		// Tree 1: Mana Charge's picture (mana), Berserk's (more damage)
		Skill(s, "Shape Mastery", "ARTIMCHA", "ShapeMastery", "",
			"Shape Mastery \nPassive\nWhile shifted, your ranged attacks cost less mana: 10% less for every rank, nothing at all at rank 10.\nUpgrading lowers the mana cost of every ranged attack of your shapes.");
		Skill(s, "Shape Intensity", "ARTIBESE", "ShapeIntensity", "ShapeMastery",
			"Shape Intensity \nPassive\nRequires: Shape Mastery at rank 10\nIncreases the damage of all your attacks while shifted: 40% more for every rank, five times as much at rank 10.\nUpgrading increases the damage of every attack of your shapes.");
		// Tree 2: Camouflage's picture (not noticed), Chaos's (monsters turn on each other)
		Skill(s, "Method Acting", "ARTICAMO", "MethodActing", "",
			"Method Acting \nPassive\nA creature of the very kind you are shaped as may take you for one of its own the first time it notices you: 10% chance for every rank, certain at rank 10, that it does not attack you. It stands still until something hurts it. Bosses are never fooled. The effect ends when you change shape.\nUpgrading increases the chance.");
		Skill(s, "One Of Us", "ARTICHAO", "OneOfUs", "MethodActing",
			"One Of Us \nPassive\nRequires: Method Acting at rank 10\nA creature of the kind you are shaped as that notices you may turn on the other monsters and fight at your side instead: 10% chance for every rank, certain at rank 10. The effect ends when you change shape.\nUpgrading increases the chance.");
		// Tree 3: Vigor's picture (health), Fade's (hard to hit)
		Skill(s, "Inner Strength", "ARTIVIGR", "InnerStrength", "",
			"Inner Strength \nPassive\nYour human form is tougher: 5 more health for every rank, 50 more at rank 10. It only counts while you are human.\nUpgrading increases your health in human form.");
		Skill(s, "Unobtrusive", "ARTIRIFW", "Unobtrusive", "InnerStrength",
			"Unobtrusive \nPassive\nRequires: Inner Strength at rank 10\nEnemies aim worse at you: 5% harder to hit for every rank, half of their blows and missiles at rank 10. Fire, poison and explosions are not affected.\nUpgrading makes you harder to hit.");
		// the other ten slots of the class stay empty (the screen asks abCount how many there are)
		for (int i = 6; i < 16; i++)
		{
			s.abName.Push(""); s.abIcon.Push(""); s.abItem.Push(""); s.abPre1.Push(""); s.abPre2.Push(""); s.abPts.Push(0); s.abPreRank.Push(1); s.abDesc.Push("");
		}
		s.abCount.Push(6);
	}
}
