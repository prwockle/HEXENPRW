// ============================================================================================================
// GENERATED from the creatures' own data: do not edit by hand.
// 62 shapes. Hand-made shapes (ids 0-13) live in ShapeForms.zs.
// ============================================================================================================
class ShapeGen play
{
	static void Part1(ShapeRegistry r)
	{
		// Dread Visage  [_DRD]  projectile DreadVisageShot (single shot) + melee swing | melee est.  proj 4-8  hp 400  (1 classes)
		r.Gen(14, "Dread Visage", "_DRD", "A", "A", 4, "ABABAB", 4, "C", "DAEAFAGAHAIAJAKA", 3,
			31, 56, 0.85, 1.25, true, "enemy/dreadvisagepain", "enemy/dreadvisagedeath", "", "", "",
			"DreadVisage",
			ShapeAtk.MkProj("DreadVisageShot", 6, 14, SST_INT, "enemy/dreadvisagesee", 34),
			ShapeAtk.MkMelee(6, 12, SST_STR, 95, "enemy/dreadvisagesee", 18));
		// Grosshopper Alpha  [2BND]  projectile Demon4FX (single shot) + melee swing | melee est.  proj 15-30  hp 300  (1 classes)
		r.Gen(15, "Grosshopper Alpha", "2BND", "A", "ABCBA", 5, "ABCBABCB", 7, "B", "DCEFGHIJKLMNOPQR", 3,
			25, 60, 1.05, 1.2, false, "grosshopperalpha/pain", "grosshopperalpha/death", "", "", "",
			"GrosshopperAlpha",
			ShapeAtk.MkProj("Demon4FX", 6, 14, SST_INT, "grosshopperalpha/sight", 22),
			ShapeAtk.MkMelee(6, 12, SST_STR, 89, "grosshopperalpha/sight", 18));
		// Priest  [ACOL]  projectile BishopFX (burst of 2) + melee swing | melee est.  proj 1-8  hp 320  (4 classes)
		r.Gen(17, "Priest", "ACOL", "A", "AB", 2, "A", 11, "A", "AGHIJKLMNOP", 4,
			20, 55, 0.8, 1, true, "BishopPain", "BishopDeath", "", "", "",
			"Priest,Vampire,_Vampire,CultDespair_Vampire",
			ShapeAtk.MkVolley("BishopFX", 2, 3, 6, 14, SST_INT, "BishopAttack", 23),
			ShapeAtk.MkMelee(6, 12, SST_STR, 84, "BishopAttack", 18));
		// Knight Archer  [AKNT]  projectile ArcherArrow (single shot) + melee swing | melee est.  proj 3-24  hp 125  res lightning=1.25,lightningtime=1.25,physical=0.75  (4 classes)
		r.Gen(18, "Knight Archer", "AKNT", "A", "ABCD", 5, "EFE", 6, "H", "IJKLMN", 5,
			17, 56, 0.95, 0.88, false, "archer/pain", "archer/death", "", "", "",
			"KnightArcher,KnightArcherLord,CultDespair_KnightArcher,CultDespair_KnightArcherLord",
			ShapeAtk.MkProj("ArcherArrow", 4, 11, SST_INT, "archer/attack", 26),
			ShapeAtk.MkMelee(4, 9, SST_STR, 81, "archer/attack", 18));
		// Arachnotron  [ARAC]  projectile ArachnotronPlasma (burst of 5) + melee swing | melee est.  proj 5-40  hp 500  (5 classes)
		r.Gen(19, "Arachnotron", "BSPI", "A", "ABCDEF", 9, "A|GH", 9, "I", "JKLMNOP", 8,
			64, 64, 0.9, 1, false, "baby/pain", "baby/death", "", "", "",
			"Arachnotron,StealthArachnotron,NewArachnotron,NewStealthArachnotron,NewArachnotron2",
			ShapeAtk.MkVolley("ArachnotronPlasma", 5, 9, 6, 14, SST_INT, "baby/sight", 71),
			ShapeAtk.MkMelee(6, 12, SST_STR, 128, "baby/sight", 18));
		// Arch Wizard  [ARCM]  melee + lunge [a1 : label:Fire3 (ArchWFX1 burst of 10)] [a2 : label:Fire1 (ArchWHomingBallArcane burst of 3)] | melee est.  proj est.  hp 6000  res arcane=0.75,arcanetime=0.75,bleed=1.25,fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25,shadow=0.75,shadowtime=0.75  (1 classes)
		r.Gen(20, "Arch Wizard", "ARCM", "A", "ABA", 4, "A", 1, "A", "B", 3,
			40, 92, 0.9, 1.1, false, "archwizard/pain", "archwizard/die", "", "", "MISL",
			"ArchWizard",
			ShapeAtk.MkVolley("ArchWFX1", 10, 1, 13, 25, SST_INT, "archwizard/see", 74).Lock(),
			ShapeAtk.MkVolley("ArchWHomingBallArcane", 3, 9, 26, 46, SST_INT, "archwizard/see", 69).Lock());
		// Azazel  [AZEW]  melee + lunge | melee 18-35  hp 10000  res poisoncloud=0.25  (2 classes)
		r.Gen(22, "Azazel", "AZEW", "A", "AB", 6, "C", 1, "A", "ABCDEFG", 8,
			64, 92, 0.9, 1.45, false, "azazel/pain", "azazel/die", "ACLO", "AZEP", "AZED",
			"Azazel,AzazelVIEJO",
			ShapeAtk.MkMelee(10, 18, SST_STR, 164, "", 18),
			ShapeAtk.MkLeap(12, 21, SST_STR, 168, 14, "", 40));
		// Shadow Beast  [BDEM]  projectile ShadowBeast_Ball1 (burst of 3) + melee swing | melee est.  proj 5-10  hp 1200  res poison=0.5,poisontime=0.5  (1 classes)
		r.Gen(23, "Shadow Beast", "BDEM", "A", "ABCDEFA", 2, "HI", 6, "G", "RSTUVWXYZ", 6,
			24, 64, 1.03, 0.9, false, "shadowbeast/pain", "shadowbeast/death", "", "", "",
			"ShadowBeast",
			ShapeAtk.MkVolley("ShadowBeast_Ball1", 3, 3, 8, 16, SST_INT, "shadowbeast/sight", 19),
			ShapeAtk.MkMelee(8, 14, SST_STR, 88, "shadowbeast/sight", 18));
		// Flesh Gargoyle  [BGAR]  projectile GiantBoneProjectile (single shot) + melee | melee 10-24  proj 12-20  hp 1200  (1 classes)
		r.Gen(24, "Flesh Gargoyle", "BGAR", "A", "ABCB", 6, "EFGHI", 3, "J", "KLMNOP", 5,
			31, 56, 1.05, 0.75, true, "FGargoylepain", "FGargoyledeath", "", "", "",
			"FleshGargoyle",
			ShapeAtk.MkMelee(8, 14, SST_STR, 95, "", 18),
			ShapeAtk.MkProj("GiantBoneProjectile", 8, 16, SST_INT, "FGargoylesee", 21));
		// Ironlich  [BLCH]  projectile HeadFX1 (single shot) + melee swing | melee est.  proj 1-8  hp 1000  res arcane=0.75,bleed=0,fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,poison=0.75,poisontime=0  (5 classes)
		r.Gen(25, "Ironlich", "LICH", "A", "A", 4, "AB", 12, "A", "CDEFGHI", 6,
			20, 72, 0.8, 1, false, "ironlich/pain", "ironlich/death", "", "", "",
			"Ironlich,NewIronLich,_IronLich,crimsonlich,CultDespair_IronLich",
			ShapeAtk.MkProj("HeadFX1", 8, 16, SST_INT, "ironlich/attack", 31),
			ShapeAtk.MkMelee(8, 14, SST_STR, 84, "ironlich/attack", 18));
	}

	static void Part2(ShapeRegistry r)
	{
		// Bruiserdemon  [BRUS]  projectile BruiserBall (single shot) + melee | melee 35-55  proj 62-82  hp 1500  res fire=0.5,firetime=0.5,ice=2,icetime=2  (1 classes)
		r.Gen(27, "Bruiserdemon", "BRUS", "A", "ABCD", 6, "EFG", 6, "N", "ABCDEFGHIJKLMNOP", 4,
			24, 68, 0.85, 1, false, "superbaron/pain", "superbaron/death", "", "", "BRUD",
			"_bruiserdemon",
			ShapeAtk.MkMelee(9, 16, SST_STR, 88, "baron/melee", 18),
			ShapeAtk.MkProj("BruiserBall", 9, 18, SST_INT, "baron/melee", 24));
		// Hellsmith  [BSMT]  projectile FireShot (spread of 5) + melee | melee 20-160  proj 3-24  hp 10000  res fire=0.2,firetime=0.75,ice=1.25,poisoncloud=0.25  (1 classes)
		r.Gen(28, "Hellsmith", "BSMT", "A", "ABCD", 7, "EFGB", 5, "P", "QRSTUVWXY", 6,
			32, 140, 1.1, 1.5, false, "minotaur/pain", "minotaur/death", "", "", "",
			"Hellsmith",
			ShapeAtk.MkMelee(10, 18, SST_STR, 196, "minotaur/attack1", 18),
			ShapeAtk.MkSpread("FireShot", 5, 3, 10, 20, SST_INT, "minotaur/attack1", 19));
		// Satyr  [BSTY]  melee + lunge | melee 8-25  hp 180  (6 classes)
		r.Gen(29, "Satyr", "STYR", "A", "ABCD", 6, "EFG|PQR", 3, "H", "IJKLMNO", 5,
			20, 56, 0.98, 0.9, false, "Satyr/Hit", "Satyr/Die", "", "", "",
			"Satyr,BloodSatyr,MoonSatyr,PossessedSatyr,BloodSatyrVIEJO,SatyrVIEJO",
			ShapeAtk.MkMelee(4, 9, SST_STR, 88, "baron/melee", 18),
			ShapeAtk.MkLeap(6, 12, SST_STR, 92, 14, "baron/melee", 40));
		// Bunny  [BUNN]  melee + lunge | melee 30-50  hp 4000  res fire=0.5,lightning=0.5  (2 classes)
		r.Gen(30, "Bunny", "BUNN", "A", "ABCD", 4, "BCDCB", 2, "A", "IJKLM", 4,
			20, 32, 0.8, 1, false, "", "", "", "", "",
			"KillerBunny,_FriendlyBunny",
			ShapeAtk.MkMelee(10, 18, SST_STR, 70, "baron/melee", 18),
			ShapeAtk.MkLeap(12, 21, SST_STR, 74, 14, "baron/melee", 40));
		// Sorcerer1  [CRCR]  projectile SorcererFX1 (single shot) + melee swing | melee 26-46  proj 10-80  hp 20000  res fire=0.75,firetime=0.75,ice=1.25,icetime=1.25,poisoncloud=0.25  (4 classes)
		r.Gen(31, "Sorcerer1", "SRCR", "A", "ABCD", 5, "QRS", 7, "Q", "EFGHIJKLMNOLMNOL", 8,
			28, 100, 1, 1, false, "dsparilserpent/pain", "dsparilserpent/death", "", "", "",
			"Sorcerer1,NewSorcerer1,_Sorcerer1,CultRider",
			ShapeAtk.MkProj("SorcererFX1", 9, 18, SST_INT, "dsparilserpent/attack", 22),
			ShapeAtk.MkMelee(9, 16, SST_STR, 92, "dsparilserpent/attack", 18));
		// Cult Adept  [CULT]  projectile CultAdeptShot (spread of 2) + melee swing | melee est.  proj 1-8  hp 125  (3 classes)
		r.Gen(33, "Cult Adept", "CULT", "A", "ABCD", 5, "EF", 8, "G", "HIJKLM", 6,
			20, 56, 0.85, 0.88, false, "monster/culpai", "monster/culdth", "", "", "",
			"CultAdept,WanderNecromancer,WanderNecromancer02",
			ShapeAtk.MkSpread("CultAdeptShot", 2, 8, 4, 11, SST_INT, "monster/culatk", 22),
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "monster/culatk", 18));
		// Dark Lich  [DLCH]  melee + lunge [a1 : label:Fire4 (DarkLichHomingBall spread of 2)] [a2 : label:Fire2 (UndeadSpiritAttack burst of 4)] | melee est.  proj est.  hp 7000  res arcane=0.75,arcanetime=0.75,bleed=0,fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,poison=0.75,poisontime=0,shadow=0.75,shadowtime=0.75  (1 classes)
		r.Gen(35, "Dark Lich", "DLCH", "A", "A", 3, "AB", 8, "A", "B", 3,
			52, 92, 0.8, 1, false, "ironlich/pain", "ironlich/death", "", "", "MISL",
			"DarkLich",
			ShapeAtk.MkSpread("DarkLichHomingBall", 2, 12, 35, 55, SST_INT, "ironlich/attack", 22).Lock(),
			ShapeAtk.MkVolley("UndeadSpiritAttack", 4, 10, 10, 20, SST_INT, "ironlich/attack", 54).Lock());
		// Wicked  [DOSH]  projectile WickedShot (single shot) + melee swing | melee est.  proj 15-30  hp 275  (3 classes)
		r.Gen(36, "Wicked", "WICK", "A", "ABCDA", 4, "IJKL", 5, "M", "NOP", 5,
			28, 56, 0.9, 0.8, true, "monster/wikpai", "monster/wikdth", "", "", "",
			"Wicked,WickedVIEJO,DukeofSheol",
			ShapeAtk.MkProj("WickedShot", 6, 14, SST_INT, "monster/wiksit", 29),
			ShapeAtk.MkMelee(6, 12, SST_STR, 92, "monster/wiksit", 18));
		// Dragon  [DRAG]  projectile DragonFireball (single shot) + melee swing | melee est.  proj 6-48  hp 4100  res fire=0.5,firetime=0.5,ice=1.5,icetime=1.5,poisoncloud=0.25  (3 classes)
		r.Gen(37, "Dragon", "DRAG", "D", "CBABCDCBA", 5, "E", 8, "F", "GHIJ", 4,
			22, 60, 0.85, 1, true, "DragonPain", "DragonDeath", "", "", "",
			"Dragon,_Dragon,NewDragon",
			ShapeAtk.MkProj("DragonFireball", 8, 16, SST_INT, "DragonAttack", 22),
			ShapeAtk.MkMelee(8, 14, SST_STR, 86, "DragonAttack", 18));
		// Darkimp  [DRKV]  projectile NewDarkImpBall (single shot) + melee swing | melee est.  proj 3-20  hp 500  res holy=2,holytime=2,shadow=0.5,shadowtime=0.5  (1 classes)
		r.Gen(38, "Darkimp", "DRKV", "A", "ABCD", 5, "ABC", 5, "H", "E", 3,
			20, 56, 0.9, 1, false, "imp/pain", "imp/death", "", "", "ACLO",
			"_darkimp",
			ShapeAtk.MkProj("NewDarkImpBall", 6, 14, SST_INT, "imp/sight", 22),
			ShapeAtk.MkMelee(6, 12, SST_STR, 70, "imp/sight", 18));
	}

	static void Part3(ShapeRegistry r)
	{
		// Hellduke  [DUKE]  projectile Dukeshot (single shot) + melee | melee est.  proj 50-70  hp 8000  res poisoncloud=0.25  (1 classes)
		r.Gen(39, "Hellduke", "DUKE", "A", "ABCD", 6, "EFEFEFEF", 9, "G", "HJKLNOP", 8,
			40, 110, 1, 1, false, "cyber/pain", "hellduke/death", "", "", "",
			"Hellduke",
			ShapeAtk.MkMelee(10, 18, SST_STR, 140, "hellduke/sight", 18),
			ShapeAtk.MkProj("Dukeshot", 10, 20, SST_INT, "hellduke/sight", 22));
		// Earth Lich  [ELIC]  projectile EarthLichRock (single shot) + melee swing | melee est.  proj 15-30  hp 350  res bleed=0,fire=0.75,firetime=0.75,lightning=0.5,lightningtime=0.5,physical=0.75,poisontime=0  (2 classes)
		r.Gen(40, "Earth Lich", "ELIC", "A", "A", 10, "B", 14, "A", "CDE", 6,
			20, 56, 0.8, 0.9, true, "", "EarthLich/Death", "", "", "",
			"EarthLich,EarthLichVIEJO",
			ShapeAtk.MkProj("EarthLichRock", 6, 14, SST_INT, "ironlich/sight", 20),
			ShapeAtk.MkMelee(6, 12, SST_STR, 84, "ironlich/sight", 18));
		// Ice Conjurer  [FVLC]  projectile NewIceGuyFX (burst of 10) + melee swing | melee est.  proj 1-8  hp 800  res ice=0.5  (2 classes)
		r.Gen(44, "Ice Conjurer", "IVLC", "A", "A", 9, "BCBCBCBC", 6, "E", "EFGHIJKLMN", 4,
			16, 60, 0.95, 1, true, "conjurer/pain", "conjurer/death", "", "", "",
			"IceConjurer_,FireConjurer_",
			ShapeAtk.MkVolley("NewIceGuyFX", 10, 3, 8, 16, SST_INT, "conjurer/sight", 68),
			ShapeAtk.MkMelee(8, 14, SST_STR, 80, "conjurer/sight", 18));
		// Gun Crusader  [GCRU]  projectile CultBulletTracer (spread of 6) + melee swing | melee est.  proj 1-8  hp 100  (2 classes)
		r.Gen(45, "Gun Crusader", "GCRU", "A", "ABCD", 5, "EFE", 10, "G", "HIJKLMN", 6,
			20, 56, 0.85, 0.88, false, "monster/culpai", "monster/culdth", "", "", "",
			"GunCrusader,CultDespair_GunCrusader",
			ShapeAtk.MkSpread("CultBulletTracer", 6, 6, 4, 11, SST_INT, "monster/culatk", 36),
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "monster/culatk", 18));
		// Gun Priest  [GPST]  projectile CultBulletTracer (burst of 6) + melee swing | melee est.  proj 1-8  hp 50  (4 classes)
		r.Gen(47, "Gun Priest", "GPST", "A", "ABCD", 5, "EFE|YEFEY", 4, "G", "HIJKLMN", 6,
			20, 56, 0.85, 0.88, false, "monster/culpai", "monster/culdth", "", "", "",
			"GunPriest,GunTemplar,CultDespair_GunPriest,CultDespair_GunTemplar",
			ShapeAtk.MkVolley("CultBulletTracer", 6, 8, 4, 11, SST_INT, "monster/culatk", 64),
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "monster/culatk", 18));
		// Griffin  [GRYF]  projectile CentaurFX (burst of 2) + melee | melee 12-15  proj 4-32  hp 1200  (1 classes)
		r.Gen(48, "Griffin", "GRYF", "A", "ABCD", 8, "EFG", 5, "H", "IJKLM", 6,
			32, 70, 0.95, 1, false, "Griffin/pain", "Griffin/death", "", "", "",
			"Griffin",
			ShapeAtk.MkMelee(8, 14, SST_STR, 96, "", 18),
			ShapeAtk.MkVolley("CentaurFX", 2, 12, 8, 16, SST_INT, "Griffin/sight", 36));
		// Lime Slime  [GSLM]  melee + lunge | melee 5-8  hp 250  res bleed=0,fire=1.5,firetime=1.5,ice=1.5,icetime=1.5,poison=0,poisontime=0,slime=0  (1 classes)
		r.Gen(49, "Lime Slime", "GSLM", "A", "GDEFE", 2, "H|KG|KHIJO", 1, "A", "LMNMLMNMLMNML", 3,
			16, 26, 0.8, 1.05, false, "", "spawn/die", "", "", "",
			"LimeSlime",
			ShapeAtk.MkMelee(6, 12, SST_STR, 80, "", 18),
			ShapeAtk.MkLeap(8, 15, SST_STR, 84, 14, "", 40));
		// Zombie Dog  [HDOG]  melee + lunge | melee 12-20  hp 80  (1 classes)
		r.Gen(51, "Zombie Dog", "HDOG", "A", "ABCD", 4, "EFG", 4, "H", "IJK", 8,
			20, 40, 1.05, 1.15, false, "monsters/hellhound/pain", "monsters/hellhound/die", "", "", "",
			"ZombieDog",
			ShapeAtk.MkMelee(4, 9, SST_STR, 70, "monsters/hellhound/bite", 18),
			ShapeAtk.MkLeap(6, 12, SST_STR, 74, 14, "monsters/hellhound/bite", 40));
		// Cacodemon  [HEAD]  projectile CacodemonBall (single shot) + melee swing | melee est.  proj 5-40  hp 400  res lightning=0.75,lightningtime=0.75  (4 classes)
		r.Gen(52, "Cacodemon", "HEAD", "A", "A", 3, "BCD", 5, "E", "GHIJKL", 7,
			31, 56, 0.8, 1, true, "caco/pain", "caco/death", "", "", "",
			"Cacodemon,StealthCacodemon,NewCacodemon,NewStealthCacodemon",
			ShapeAtk.MkProj("CacodemonBall", 6, 14, SST_INT, "caco/sight", 21),
			ShapeAtk.MkMelee(6, 12, SST_STR, 115, "caco/sight", 18));
		// Hierophant  [HIER]  projectile HieroBall1 (burst of 4) + melee | melee 25-44  proj 15-30  hp 950  res holy=0.6,holytime=0.6,shadow=1.25,shadowtime=1.25  (1 classes)
		r.Gen(53, "Hierophant", "HIER", "A", "ABACDCA", 6, "EFGA", 5, "P", "QRSTUVWX", 6,
			20, 56, 0.85, 1.15, false, "monster/Hiepai", "monster/Hiedth", "", "", "",
			"Hierophant",
			ShapeAtk.MkMelee(8, 14, SST_STR, 84, "baron/melee", 18),
			ShapeAtk.MkVolley("HieroBall1", 4, 8, 8, 16, SST_INT, "baron/melee", 54));
	}

	static void Part4(ShapeRegistry r)
	{
		// Ancient Drake  [HKDR]  projectile DragonFireball (burst of 2) + melee swing | melee est.  proj 6-48  hp 10000  res fire=0.5,firetime=0.5,ice=1.5,icetime=1.5,lightning=1.25,poisoncloud=0.25  (1 classes)
		r.Gen(54, "Ancient Drake", "HKDR", "B", "ABCDBCDCBA", 4, "EBCDCBA", 7, "F", "ABCD", 4,
			88, 128, 1.1, 1, true, "DragonPain", "DragonDeath", "", "", "HKDD",
			"AncientDrake",
			ShapeAtk.MkVolley("DragonFireball", 2, 8, 10, 20, SST_INT, "DragonAttack", 58),
			ShapeAtk.MkMelee(10, 18, SST_STR, 152, "DragonAttack", 18));
		// Ice Guy  [ICEY]  projectile IceGuyFX (spread of 2) + melee swing | melee 16-24  proj 1-8  hp 300  res bleed=0,fire=2,firetime=2,ice=0.1,icetime=0.1,poisontime=0  (15 classes)
		r.Gen(55, "Ice Guy", "ICEY", "A", "ABCD", 4, "EFGF", 4, "A", "A", 3,
			22, 75, 0.95, 1, false, "lavdpain", "IceGuyShatter", "", "", "",
			"IceGuy,NewIceGuy,_iceguy,icegolem,lavagolem,sludgegolem,SludgeGiantSplit,SludgeGiantSplitfinal,LavaGolemFamiliar,WendigoFamiliar,LavaGolemVIEJO,SludgeGolemVIEJO,GiantSludgeGolem,WendigoFamiliarEgg,LavaGolemFamiliarEgg",
			ShapeAtk.MkSpread("IceGuyFX", 2, 8, 4, 11, SST_INT, "IceGuyAttack", 24),
			ShapeAtk.MkMelee(4, 9, SST_STR, 86, "IceGuyAttack", 18));
		// Black Knight  [KNGT]  projectile KFireBall (spread of 7) + melee | melee 8-28  proj 2-16  hp 500  res lightning=1.5,lightningtime=1.5,physical=0.75  (2 classes)
		r.Gen(57, "Black Knight", "KNGT", "E", "ABCD", 4, "EFGHIJE", 3, "E", "KLMNOPQR", 5,
			24, 72, 0.82, 0.95, false, "dknight/pain", "dknight/death", "", "", "",
			"BlackKnight,DreadKnight",
			ShapeAtk.MkMelee(6, 12, SST_STR, 116, "dknight/melee", 18),
			ShapeAtk.MkSpread("KFireBall", 7, 3, 6, 14, SST_INT, "dknight/melee", 28));
		// Korax  [KORX]  melee + lunge [a2 : WraithFX1 burst of 6] | melee est.  proj 4-32  hp 14000  res holy=1.25,holytime=1.25,normal=0.5,poison=0.75,poisoncloud=0.25,poisontime=0.75,shadow=0.75,shadowtime=0.75  (3 classes)
		r.Gen(58, "Korax", "KORX", "A", "ABCDA", 9, "E", 7, "H", "IJKLMNOPQRSTUV", 5,
			65, 115, 0.85, 1, false, "KoraxPain", "KoraxDeath", "", "", "",
			"Korax,_Korax,NewKorax",
			ShapeAtk.MkMelee(10, 18, SST_STR, 129, "KoraxAttack", 18),
			ShapeAtk.MkVolley("WraithFX1", 6, 6, 5, 40, SST_INT, "KoraxAttack", 46).More("Demon1FX1,Demon2FX1,FireDemonMissile,CentaurFX,SerpentFX").Lock());
		// Lost Spirit  [LSPI]  melee + dash [a1 : leap] [a2 : label:Missile2 (WVSpell1+WVSpell2+WVSpell3+WVSpell4 spread of 4)] | melee est.  proj est.  hp 150  res arcane=1.5,arcanetime=1.5,bleed=0,physical=0,poisontime=0  (1 classes)
		r.Gen(61, "Lost Spirit", "LSPI", "A", "ACBD", 8, "A|CB", 5, "A", "EFGHIJ", 6,
			32, 32, 1, 1, true, "", "LostSpirit/death", "", "", "",
			"_LostSpirit",
			ShapeAtk.MkLeap(6, 12, SST_STR, 100, 14, "LostSpirit/active", 40),
			ShapeAtk.MkSpread("WVSpell1", 4, 8, 1, 8, SST_INT, "LostSpirit/active", 22).More("WVSpell2,WVSpell3,WVSpell4").Lock());
		// Medusa  [MEDU]  projectile MedusaBall (single shot) + melee | melee 14-25  proj 2-7  hp 425  res fire=1.25,firetime=1.25,poison=0.5,poisontime=0.5  (1 classes)
		r.Gen(62, "Medusa", "MEDU", "A", "ABCD", 8, "AE", 9, "F", "GHIJKLMNOP", 6,
			20, 56, 0.8, 0.95, false, "Medusa/Pain", "Medusa/Death", "", "", "",
			"MEDUSA",
			ShapeAtk.MkMelee(6, 12, SST_STR, 84, "Medusa/Melee", 18),
			ShapeAtk.MkProj("MedusaBall", 6, 14, SST_INT, "Medusa/Melee", 24));
		// Minotaur  [MNTR]  projectile MinotaurFX1 (single shot) + melee | melee est.  proj est.  hp 3000  (2 classes)
		r.Gen(63, "Minotaur", "MNTR", "A", "ABCD", 5, "VWX", 9, "E", "FGHIJKLMNOPQRST", 5,
			28, 100, 1, 1, false, "minotaur/pain", "minotaur/death", "", "", "",
			"Minotaur,MinotaurFriend",
			ShapeAtk.MkMelee(9, 16, SST_STR, 92, "", 18),
			ShapeAtk.MkProj("MinotaurFX1", 9, 18, SST_INT, "", 22));
		// Serpentipede  [PSCE]  projectile WraithFX1 (single shot) + melee | melee 8-12  proj 5-40  hp 120  (1 classes)
		r.Gen(66, "Serpentipede", "PSCE", "A", "ABCD", 6, "EFG", 5, "H", "IJKLM", 6,
			20, 56, 0.8, 1, false, "Serpentipede/pain", "Serpentipede/death", "", "", "",
			"Serpentipede",
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "Serpentipede/attack", 18),
			ShapeAtk.MkProj("WraithFX1", 4, 11, SST_INT, "Serpentipede/attack", 20));
		// Purple Goo  [PSLM]  melee + lunge | melee 10-20  hp 150  res bleed=0,fire=1.5,firetime=1.5,ice=1.5,icetime=1.5,poison=0,poisontime=0,slime=0  (2 classes)
		r.Gen(67, "Purple Goo", "PSLM", "A", "GDEFE", 2, "H|KG|KHIJI", 1, "A", "LMNMLMNMLMNML", 3,
			16, 26, 0.9, 1, false, "", "spawn/die", "", "", "",
			"PurpleGoo,PurpleMiniGoo",
			ShapeAtk.MkMelee(4, 9, SST_STR, 80, "", 18),
			ShapeAtk.MkLeap(6, 12, SST_STR, 84, 14, "", 40));
		// Pyro Demon  [PYRO]  projectile FireShot (burst of 6) + melee swing | melee est.  proj 3-24  hp 6000  res fire=0.2,firetime=0.2,ice=2,icetime=2  (2 classes)
		r.Gen(68, "Pyro Demon", "PYRO", "A", "ABCD", 6, "B|EFGHIJK", 4, "Q", "RSTUVWXYZ", 8,
			30, 92, 0.85, 1.3, false, "pyro/pain", "pyro/death", "", "", "",
			"_PyroDemon,_PyroDemonBoss",
			ShapeAtk.MkVolley("FireShot", 6, 4, 10, 20, SST_INT, "pyro/see", 50),
			ShapeAtk.MkMelee(10, 18, SST_STR, 94, "pyro/see", 18));
	}

	static void Part5(ShapeRegistry r)
	{
		// Roach  [ROAC]  projectile RoachBall (spread of 2) + melee | melee est.  proj 1-2  hp 55  res bleed=2,poison=0.5,poisontime=0.5  (2 classes)
		r.Gen(69, "Roach", "ROAC", "A", "BCDE", 4, "A|FG", 8, "H", "IJKLM", 6,
			20, 56, 0.9, 1, false, "Roach/Pain", "Roach/Death", "", "", "",
			"Roach,RoachVIEJO",
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "Roach/Sight", 18),
			ShapeAtk.MkSpread("RoachBall", 2, 3, 4, 11, SST_INT, "Roach/Sight", 30));
		// Cult Zealot  [RSON]  melee + lunge [a1 : label:Attack1 (DarkZealotLightning_Slither+DarkZealotLightning burst of 6)] [a2 : shield] | melee est.  proj est.  hp 700  res arcane=0.75,arcanetime=0.75,bleed=1.25,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25  (1 classes)
		r.Gen(70, "Cult Zealot", "RSON", "A", "ABCD", 6, "ABC", 5, "G", "HIJKLMN", 6,
			20, 56, 0.85, 1, false, "CultZealot/Pain", "CultZealot/Die", "", "BDEM", "",
			"CultZealot",
			ShapeAtk.MkVolley("DarkZealotLightning_Slither", 6, 5, 15, 30, SST_INT, "CultZealot/See", 53).More("DarkZealotLightning").Lock(),
			ShapeAtk.MkShield(55, "CultZealot/Pain", 90));
		// Demon  [SARG]  melee + lunge | melee 11-24  hp 200  (7 classes)
		r.Gen(71, "Demon", "SARG", "A", "ABCD", 4, "EFG", 8, "H", "IJKLMN", 5,
			20, 56, 0.85, 1, false, "demon/pain", "demon/death", "", "", "",
			"Demon,Spectre,StealthDemon,FlemoidusCycloptisCommonus,NewDemon,NewStealthDemon,NewSpectre",
			ShapeAtk.MkMelee(4, 9, SST_STR, 90, "demon/melee", 18),
			ShapeAtk.MkLeap(6, 12, SST_STR, 94, 14, "demon/melee", 40));
		// Shadow Hunter  [SHAH]  projectile ShadowBullet (single shot) + melee swing [a1 : hitscan shot x1 (ShadowBullet damage)] [a2 : label:DisarmerGlaiveFoe (GlaiveShadowFoe single shot)] | melee est.  proj 4-32  hp 180  (1 classes)
		r.Gen(72, "Shadow Hunter", "SHAH", "A", "ABCD", 8, "ABABA", 14, "A", "A", 3,
			16, 56, 0.8, 1, false, "Shadow/Pain", "Shadow/Death", "SHAG", "SHAP", "",
			"ShadowHunter",
			ShapeAtk.MkShot(1, 1.5, 4, 32, SST_AGI, "Shadow/Sight", 16).ColorOf("ShadowBullet").Lock(),
			ShapeAtk.MkProj("GlaiveShadowFoe", 10, 15, SST_INT, "Shadow/Sight", 43).Lock());
		// Snake  [SNKE]  projectile SnakeProjA (burst of 3) + melee swing | melee est.  proj 1-8  hp 400  (5 classes)
		r.Gen(75, "Snake", "SNKE", "A", "ABCD", 4, "F", 41, "E", "GHIJKLMNOP", 5,
			22, 70, 0.85, 1, false, "snake/pain", "snake/death", "", "", "",
			"Snake,NewSnake,_Snake,Hadesian,VerminViper",
			ShapeAtk.MkVolley("SnakeProjA", 3, 4, 6, 14, SST_INT, "snake/attack", 47),
			ShapeAtk.MkMelee(6, 12, SST_STR, 86, "snake/attack", 18));
		// Sorcerer2  [SOR2]  projectile Sorcerer2FX1 (single shot) + melee swing | melee est.  proj 1-8  hp 1000  res arcane=0.75,arcanetime=0.75,bleed=1.25,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisoncloud=0.25,poisontime=1.25  (2 classes)
		r.Gen(76, "Sorcerer2", "SOR2", "M", "MNOP", 4, "RST", 12, "Q", "ABCDEFGHIJKLMNO", 7,
			16, 70, 0.95, 1, false, "dsparil/pain", "dsparil/scream", "", "", "SDTH",
			"Sorcerer2,NewSorcerer2",
			ShapeAtk.MkProj("Sorcerer2FX1", 9, 18, SST_INT, "dsparil/attack", 44),
			ShapeAtk.MkMelee(9, 16, SST_STR, 80, "dsparil/attack", 18));
		// Heresiarch  [SORC]  projectile SorcererFX1 (single shot) + melee swing | melee est.  proj 10-80  hp 13000  res arcane=0.75,arcanetime=0.75,bleed=1.25,physical=1.25,poison=1.25,poisoncloud=0.25,poisontime=1.25  (3 classes)
		r.Gen(77, "Heresiarch", "SORC", "A", "ABCD", 5, "F", 18, "G", "HIJKLMNOPQRSTUVW", 5,
			40, 110, 1, 1, false, "SorcererPain", "SorcererDeathScream", "", "", "",
			"Heresiarch,_HeresiarchNew,NewHeresiarch",
			ShapeAtk.MkProj("SorcererFX1", 10, 20, SST_INT, "SorcererSight", 22),
			ShapeAtk.MkMelee(10, 18, SST_STR, 240, "SorcererSight", 18));
		// Blackspider  [SP2M]  melee + lunge | melee 4-10  hp 80  res fire=1.25,firetime=1.25  (6 classes)
		r.Gen(78, "Blackspider", "SPD1", "A", "ABCD", 3, "E", 13, "E", "FGHIJK", 5,
			10, 30, 1, 0.3, false, "H2Spider/Act", "H2Spider/Death", "", "", "",
			"blackspider,blackspidersum,brownspider,PoisonWidowmaker,MagmaWidowmaker,FrostWidowmaker",
			ShapeAtk.MkMelee(4, 9, SST_STR, 70, "", 18),
			ShapeAtk.MkLeap(6, 12, SST_STR, 74, 14, "", 40));
		// Pyro Succubus  [SUC1]  projectile FireBall1 (spread of 2) + melee swing | melee est.  proj 10-20  hp 800  res fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=1.5,icetime=1.5  (1 classes)
		r.Gen(79, "Pyro Succubus", "SUC1", "A", "ABCDA", 4, "EFGEFGE", 4, "G", "HIRSTUVW", 6,
			16, 64, 1, 1.1, false, "PYROPAIN", "PYRODTH", "", "", "",
			"PyroSuccubus",
			ShapeAtk.MkSpread("FireBall1", 2, 14, 8, 16, SST_INT, "PYROSIT", 36),
			ShapeAtk.MkMelee(8, 14, SST_STR, 80, "PYROSIT", 18));
		// Succubus  [SUCT]  projectile VampireRoundBeam (spread of 3) + melee swing | melee est.  proj 1-1  hp 60  (1 classes)
		r.Gen(80, "Succubus", "SUCT", "A", "AB", 4, "HGFH", 3, "H", "IJKLMNOPQ", 6,
			20, 56, 0.8, 1, false, "succubus/pain", "succubus/die", "", "", "",
			"Succubus",
			ShapeAtk.MkSpread("VampireRoundBeam", 3, 8, 4, 11, SST_INT, "succubus/see", 14),
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "succubus/see", 18));
	}

	static void Part6(ShapeRegistry r)
	{
		// Pyro Succubus Fly  [SUFY]  projectile FireBall1 (spread of 2) + melee swing | melee est.  proj 10-20  hp 800  res fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=1.5,icetime=1.5  (1 classes)
		r.Gen(81, "Pyro Succubus Fly", "SUFY", "A", "ABCDABCD", 4, "EFGEFGE", 4, "G", "HIRSTUVW", 6,
			16, 60, 1.05, 1.1, true, "PYROPAIN", "PYRODTH", "SUC1", "SUC1", "SUC1",
			"PyroSuccubusFly",
			ShapeAtk.MkSpread("FireBall1", 2, 14, 8, 16, SST_INT, "PYROSIT", 36),
			ShapeAtk.MkMelee(8, 14, SST_STR, 80, "PYROSIT", 18));
		// Doom Imp  [TROO]  projectile DoomImpBall (single shot) + melee | melee 3-24  proj 3-24  hp 80  (5 classes)
		r.Gen(83, "Doom Imp", "TROO", "A", "ABCD", 6, "EFG", 7, "H", "IJKLM", 6,
			20, 56, 0.8, 1, false, "imp/pain", "imp/death", "", "", "",
			"DoomImp,StealthDoomImp,ArmoredFlemoidusBipedicus,NewDoomImp,NewStealthDoomImp",
			ShapeAtk.MkMelee(4, 9, SST_STR, 70, "", 18),
			ShapeAtk.MkProj("DoomImpBall", 4, 11, SST_INT, "imp/sight", 24));
		// Vore  [VORE]  projectile VoreFirepod (single shot) + melee | melee est.  proj 17-37  hp 600  (1 classes)
		r.Gen(84, "Vore", "VORE", "D", "ABCDEF", 6, "GHIJ", 11, "K", "LMNOPQ", 6,
			20, 64, 0.8, 1.3, false, "Vore/Pain", "Vore/Death", "", "", "",
			"Vore",
			ShapeAtk.MkMelee(8, 14, SST_STR, 84, "Vore/Sight", 18),
			ShapeAtk.MkProj("VoreFirepod", 8, 16, SST_INT, "Vore/Sight", 50));
		// Imp Warlord  [WARI]  melee + lunge [a2 : label:RedFireball (RedSkullBall burst of 2)] | melee 7-12  proj est.  hp 200  res holy=0.75,holytime=0.75,shadow=0.75,shadowtime=0.75  (2 classes)
		r.Gen(85, "Imp Warlord", "WARI", "A", "ABCD", 6, "EFG", 5, "H", "RSTUV", 6,
			16, 64, 0.85, 1.14, false, "orc/pain", "orc/death", "", "", "",
			"ImpWarlord,_ImpWarlord",
			ShapeAtk.MkMelee(6, 12, SST_STR, 70, "", 18),
			ShapeAtk.MkVolley("RedSkullBall", 2, 12, 8, 28, SST_INT, "orc/sight", 40).Lock());
		// King Gravemaster  [ZRDZ]  melee + lunge [a1 : label:dragonball (PyroBlast single shot)] [a2 : label:magic (FireShot burst of 4)] | melee est.  proj est.  hp 12000  res arcane=0.75,arcanetime=0.75,bleed=1.25,fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25,shadow=0.75,shadowtime=0.75  (1 classes)
		r.Gen(87, "King Gravemaster", "ZRDZ", "A", "ABCD", 6, "E", 1, "C", "JFEHIJ", 8,
			40, 150, 1.1, 2, false, "monster/dknpai", "monster/dkndth", "", "", "",
			"KingGravemaster",
			ShapeAtk.MkProj("PyroBlast", 10, 20, SST_INT, "monster/dknsit", 36).Lock(),
			ShapeAtk.MkVolley("FireShot", 4, 4, 3, 24, SST_INT, "monster/dknsit", 32).Lock());
		// Leggion Soldier  [BCHR]  harmless: no attacks | melee est.  hp 1100  res bleed=0.5,lightning=1.2,lightningtime=1.2,physical=0.75,poisontime=0.75  (1 classes)
		r.Gen(88, "Leggion Soldier", "BCHR", "A", "ABCD", 5, "E", 3, "H", "HIHLH", 8,
			10, 56, 1.2, 1, false, "", "Butcher/Explode", "", "", "",
			"LeggionSoldier",
			null,
			null);
		// Chicken  [CHKN]  harmless: no attacks | melee 1-2  hp 10  (3 classes)
		r.Gen(89, "Chicken", "CHKN", "A", "AB", 3, "AC", 9, "D", "EFGHIJKL", 6,
			9, 22, 0.8, 1, false, "chicken/pain", "chicken/death", "", "", "",
			"Chicken,FrightnedChicken,_FriendlyChicken",
			null,
			null);
		// Crab  [CRAB]  harmless: no attacks | melee est.  hp 2  (1 classes)
		r.Gen(90, "Crab", "CRAB", "A", "ABCDABCD", 2, "A|DA", 3, "A", "EFGHIJ", 3,
			14, 8, 0.8, 1, false, "", "", "", "", "",
			"_FriendlyCrab",
			null,
			null);
		// Sheep  [NSHE]  harmless: no attacks | melee est.  hp 40  (1 classes)
		r.Gen(91, "Sheep", "NSHE", "A", "ABCDA", 6, "ABC", 5, "A", "ABCDEF", 5,
			30, 56, 0.8, 1, false, "sight", "sight", "", "NSHP", "NSHD",
			"_FriendlySheep",
			null,
			null);
		// Pig  [PIGY]  harmless: no attacks | melee 2-3  hp 25  (3 classes)
		r.Gen(92, "Pig", "PIGY", "B", "ABCD", 3, "A", 15, "D", "EFGHIJKL", 4,
			12, 22, 0.85, 1, false, "PigPain", "PigDeath", "", "", "",
			"Pig,NewPig,_FriendlyPig",
			null,
			null);
	}

	static void Part7(ShapeRegistry r)
	{
		// Wolf  [W0LF]  melee + lunge | melee est.  hp 500  (1 classes)
		r.Gen(93, "Wolf", "W0LF", "E", "ABCD", 4, "EF|MF", 1, "H", "IJKL", 8,
			12, 36, 1.05, 1, false, "dog/pain", "dog/death", "", "", "",
			"WolfCompanionSummon",
			ShapeAtk.MkMelee(6, 12, SST_STR, 76, "", 18),
			ShapeAtk.MkLeap(8, 15, SST_STR, 80, 14, "", 40));
		// Cult Necromancer  [CMYS]  projectile CultMysticShot (burst of 7) + melee swing | melee est.  proj 1-8  hp 50  (8 classes)
		r.Gen(94, "Cult Necromancer", "CMYS", "A", "ABCD", 5, "C", 1, "G", "HIJKLMN", 6,
			20, 56, 0.85, 0.88, false, "monster/culpai", "monster/culdth", "ACLO", "", "",
			"MageBoss,MysticDiabolist,CultMystic,WanderMage,WanderMage02,FriendlyMageAlly,FriendlyMageAlly02,CultDespair_CultMystic",
			ShapeAtk.MkVolley("CultMysticShot", 7, 4, 4, 11, SST_INT, "monster/culatk", 38),
			ShapeAtk.MkMelee(4, 9, SST_STR, 84, "monster/culatk", 18));
	}

	static void Extras(ShapeRegistry r)
	{
		r.AddKills(1, "_Ettin,CultDespair_Ettin,Ettin,EttinMash,NewEttin,NewEttinMash");
		r.AddKills(1, "_Bormereth,_ChainMailEttin,bormereth,ChainmailEttin,CultDespair_ChainmailEttin");
		r.AddKills(2, "_Centaur,Centaur,CentaurLeader,CentaurMash,CultDespair_Centaur,NewCentaur,NewCentaurMash");
		r.AddKills(2, "_CentaurLeader,CentaurWarChief,CentaurWarChiefVIEJO,CultDespair_CentaurLeader,NewCentaurLeader");
		r.AddKills(3, "_FireDemon,CultDespair_FireDemon,CultDespair_NewFireDemon,FireDemon,NewFireDemon");
		r.AddKills(3, "_firedemonqueen,CultDespair_FireDemonCommander,CultDespair_FireDemonLeader,FireDemonCommander,FireDemonLeader,firedemonqueen");
		r.AddKills(4, "_Wraith,CultDespair_Wraith,CultDespair_WraithBuried,NewWraith,NewWraithBuried,Wraith,WraithBuried,wraithweak");
		r.AddKills(4, "_Ghostie,CultDespair_Ghostie,CultDespair_GhostieBuried,CultDespair_PoisonWraith,CultDespair_PoisonWraithBuried,Ghostie,GhostieBuried,PoisonWraith,PoisonWraithBuried");
		r.AddKills(5, "_HeresiarchNewBishop,Bishop,CultDespair_Bishop,HeresiarchNewBishop,NewBishop");
		r.AddKills(5, "_Darkpatriarch,CultDespair_DarkPatriarch,CultDespair_Disciple,Darkpatriarch,Disciple");
		r.AddKills(6, "CultDespair_HereticImp,HereticImp,HereticImpLeader,NewHereticImp");
		r.AddKills(6, "CultDespair_FireImp,FireImp,IceImp,NewHereticImpLeader,PoisonImp,PoisonImpVIEJO");
		r.AddKills(7, "_Mummy,_MummyGhost,_MummyLeader,_MummyLeaderGhost,CultDespair_Mummy,CultDespair_MummyGhost,CultDespair_MummyLeader,CultDespair_MummyLeaderGhost,Mummy,MummyGhost,MummyLeader,MummyLeaderGhost,NewMummy,NewMummyGhost,NewMummyLeader,NewMummyLeaderGhost");
		r.AddKills(7, "CultDespair_StoneGolem,Goldgolem,IronGolem,StoneGolem");
		r.AddKills(8, "_Knight,_KnightGhost,CultDespair_KnightGhost,Knight,KnightGhost,NewKnight,NewKnightGhost");
		r.AddKills(8, "CultDespair_Knight,OblivionKnight");
		r.AddKills(9, "_ClinkHeretic,Clink,CultDespair_ClinkHeretic,CultDespair_RazreBlade,NewClink,Newclinkheretic,RazreBlade");
		r.AddKills(9, "BloodyScythe");
		r.AddKills(10, "_NewWizardDsparil,_Wizard,CultDespair_Wizard,NewWizard,NewWizardDsparil,Wizard");
		r.AddKills(10, "ApprenticeofDsparil");
		r.AddKills(11, "_Beast,Beast,CultDespair_Beast,NewBeast");
		r.AddKills(12, "_Demon1,CultDespair_Demon1,Demon1,Demon1Mash,NewDemon1,NewDemon1Mash");
		r.AddKills(13, "_Demon5,BrownSerpent,BrownSerpentVIEJO,Demon3,demon4,Demon5");
		r.AddKills(13, "_Demon2,CultDespair_Demon2,Demon2,Demon2Mash,NewDemon2,NewDemon2Mash");
	}

	static void Stats(ShapeRegistry r)
	{
		r.Tune(1, 175, 7, 12, 0, 0, 0, 0, 18, 0, "");
		r.Tune(2, 200, 8, 15, 4, 32, 0, 0, 21, 0, "lightning=1.5,lightningtime=1.5,physical=0.75");
		r.Tune(3, 80, 0, 0, 1, 8, 0, 0, 0, 26, "fire=0.5,firetime=0.5,ice=2,icetime=2");
		r.Tune(4, 150, 6, 16, 15, 30, 0, 0, 24, 26, "holy=1.5,holytime=1.5,poisontime=0");
		r.Tune(5, 130, 0, 0, 1, 8, 0, 0, 0, 14, "holy=0.3,holytime=0.3,shadow=2,shadowtime=2");
		r.Tune(6, 40, 5, 12, 1, 8, 0, 0, 21, 14, "");
		r.Tune(7, 100, 8, 9, 4, 32, 0, 0, 21, 0, "");
		r.Tune(8, 200, 15, 30, 7, 56, 15, 30, 41, 43, "bleed=0,holy=1.5,holytime=1.5,poisontime=0");
		r.Tune(9, 150, 8, 15, 0, 0, 8, 15, 21, 33, "bleed=0.75,lightning=1.5,lightningtime=1.5,poisontime=0.75");
		r.Tune(10, 260, 0, 0, 3, 24, 0, 0, 0, 52, "arcane=0.75,arcanetime=0.75,bleed=1.25,physical=1.25,poison=1.25,poisontime=1.25");
		r.Tune(11, 300, 0, 0, 4, 32, 0, 0, 22, 24, "fire=0.75,firetime=0.75");
		r.Tune(12, 250, 16, 18, 5, 40, 0, 0, 21, 23, "fire=0.75,firetime=0.75,ice=1.25,icetime=1.25");
		r.Tune(13, 250, 7, 12, 5, 40, 0, 0, 21, 23, "ice=1.25,icetime=1.25,poison=0.75,poisontime=0.75");
		r.Tune(14, 400, 0, 0, 4, 8, 0, 0, 0, 32, "");
		r.Tune(15, 300, 0, 0, 15, 30, 0, 0, 0, 64, "");
		r.Tune(17, 320, 0, 0, 1, 8, 0, 0, 0, 19, "");
		r.Tune(18, 125, 0, 0, 3, 24, 0, 0, 0, 26, "lightning=1.25,lightningtime=1.25,physical=0.75");
		r.Tune(19, 500, 0, 0, 5, 40, 0, 0, 0, 35, "");
		r.Tune(20, 6000, 0, 0, 0, 0, 0, 0, 14, 0, "arcane=0.75,arcanetime=0.75,bleed=1.25,fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25,shadow=0.75,shadowtime=0.75");
		r.Tune(22, 10000, 18, 35, 0, 0, 0, 0, 14, 23, "poisoncloud=0.25");
		r.Tune(23, 1200, 0, 0, 5, 10, 0, 0, 0, 20, "poison=0.5,poisontime=0.5");
		r.Tune(24, 1200, 10, 24, 12, 20, 0, 0, 21, 23, "");
		r.Tune(25, 1000, 0, 0, 1, 8, 0, 0, 0, 32, "arcane=0.75,bleed=0,fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,poison=0.75,poisontime=0");
		r.Tune(27, 1500, 35, 55, 62, 82, 0, 0, 24, 26, "fire=0.5,firetime=0.5,ice=2,icetime=2");
		r.Tune(28, 10000, 20, 160, 3, 24, 0, 0, 26, 20, "fire=0.2,firetime=0.75,ice=1.25,poisoncloud=0.25");
		r.Tune(29, 180, 8, 25, 0, 0, 0, 0, 24, 0, "");
		r.Tune(30, 4000, 30, 50, 0, 0, 0, 0, 16, 17, "fire=0.5,lightning=0.5");
		r.Tune(31, 20000, 26, 46, 10, 80, 0, 0, 0, 29, "fire=0.75,firetime=0.75,ice=1.25,icetime=1.25,poisoncloud=0.25");
		r.Tune(33, 125, 0, 0, 1, 8, 0, 0, 0, 24, "");
		r.Tune(35, 7000, 0, 0, 0, 0, 0, 0, 0, 24, "arcane=0.75,arcanetime=0.75,bleed=0,fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,poison=0.75,poisontime=0,shadow=0.75,shadowtime=0.75");
		r.Tune(36, 275, 0, 0, 15, 30, 0, 0, 0, 28, "");
		r.Tune(37, 4100, 0, 0, 6, 48, 0, 0, 0, 16, "fire=0.5,firetime=0.5,ice=1.5,icetime=1.5,poisoncloud=0.25");
		r.Tune(38, 500, 0, 0, 3, 20, 0, 0, 0, 0, "holy=2,holytime=2,shadow=0.5,shadowtime=0.5");
		r.Tune(39, 8000, 0, 0, 50, 70, 0, 0, 60, 70, "poisoncloud=0.25");
		r.Tune(40, 350, 0, 0, 15, 30, 0, 0, 0, 22, "bleed=0,fire=0.75,firetime=0.75,lightning=0.5,lightningtime=0.5,physical=0.75,poisontime=0");
		r.Tune(44, 800, 0, 0, 1, 8, 0, 0, 0, 56, "ice=0.5");
		r.Tune(45, 100, 0, 0, 1, 8, 0, 0, 0, 38, "");
		r.Tune(47, 50, 0, 0, 1, 8, 0, 0, 0, 40, "");
		r.Tune(48, 1200, 12, 15, 4, 32, 0, 0, 21, 38, "");
		r.Tune(49, 250, 5, 8, 0, 0, 0, 0, 14, 14, "bleed=0,fire=1.5,firetime=1.5,ice=1.5,icetime=1.5,poison=0,poisontime=0,slime=0");
		r.Tune(51, 80, 12, 20, 0, 0, 0, 0, 18, 0, "");
		r.Tune(52, 400, 0, 0, 5, 40, 0, 0, 0, 23, "lightning=0.75,lightningtime=0.75");
		r.Tune(53, 950, 25, 44, 15, 30, 0, 0, 26, 48, "holy=0.6,holytime=0.6,shadow=1.25,shadowtime=1.25");
		r.Tune(54, 10000, 0, 0, 6, 48, 0, 0, 0, 57, "fire=0.5,firetime=0.5,ice=1.5,icetime=1.5,lightning=1.25,poisoncloud=0.25");
		r.Tune(55, 300, 16, 24, 1, 8, 0, 0, 0, 24, "bleed=0,fire=2,firetime=2,ice=0.1,icetime=0.1,poisontime=0");
		r.Tune(57, 500, 8, 28, 2, 16, 0, 0, 27, 26, "lightning=1.5,lightningtime=1.5,physical=0.75");
		r.Tune(58, 14000, 0, 0, 4, 32, 0, 0, 0, 15, "holy=1.25,holytime=1.25,normal=0.5,poison=0.75,poisoncloud=0.25,poisontime=0.75,shadow=0.75,shadowtime=0.75");
		r.Tune(61, 150, 0, 0, 0, 0, 0, 0, 0, 0, "arcane=1.5,arcanetime=1.5,bleed=0,physical=0,poisontime=0");
		r.Tune(62, 425, 14, 25, 2, 7, 0, 0, 24, 26, "fire=1.25,firetime=1.25,poison=0.5,poisontime=0.5");
		r.Tune(63, 3000, 0, 0, 0, 0, 0, 0, 33, 29, "");
		r.Tune(66, 120, 8, 12, 5, 40, 0, 0, 21, 20, "");
		r.Tune(67, 150, 10, 20, 0, 0, 0, 0, 14, 14, "bleed=0,fire=1.5,firetime=1.5,ice=1.5,icetime=1.5,poison=0,poisontime=0,slime=0");
		r.Tune(68, 6000, 0, 0, 3, 24, 0, 0, 0, 40, "fire=0.2,firetime=0.2,ice=2,icetime=2");
		r.Tune(69, 55, 0, 0, 1, 2, 0, 0, 30, 32, "bleed=2,poison=0.5,poisontime=0.5");
		r.Tune(70, 700, 0, 0, 0, 0, 0, 0, 0, 0, "arcane=0.75,arcanetime=0.75,bleed=1.25,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25");
		r.Tune(71, 200, 11, 24, 0, 0, 0, 0, 30, 0, "");
		r.Tune(72, 180, 0, 0, 4, 32, 0, 0, 0, 70, "");
		r.Tune(75, 400, 0, 0, 1, 8, 0, 0, 0, 49, "");
		r.Tune(76, 1000, 0, 0, 1, 8, 0, 0, 0, 44, "arcane=0.75,arcanetime=0.75,bleed=1.25,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisoncloud=0.25,poisontime=1.25");
		r.Tune(77, 13000, 0, 0, 10, 80, 0, 0, 0, 26, "arcane=0.75,arcanetime=0.75,bleed=1.25,physical=1.25,poison=1.25,poisoncloud=0.25,poisontime=1.25");
		r.Tune(78, 80, 4, 10, 0, 0, 0, 0, 19, 0, "fire=1.25,firetime=1.25");
		r.Tune(79, 800, 0, 0, 10, 20, 0, 0, 0, 36, "fire=0.75,firetime=0.75,holy=1.5,holytime=1.5,ice=1.5,icetime=1.5");
		r.Tune(80, 60, 0, 0, 1, 1, 0, 0, 0, 20, "");
		r.Tune(81, 800, 0, 0, 10, 20, 0, 0, 0, 36, "fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=1.5,icetime=1.5");
		r.Tune(83, 80, 3, 24, 3, 24, 0, 0, 27, 29, "");
		r.Tune(84, 600, 0, 0, 17, 37, 0, 0, 50, 52, "");
		r.Tune(85, 200, 7, 12, 0, 0, 0, 0, 21, 0, "holy=0.75,holytime=0.75,shadow=0.75,shadowtime=0.75");
		r.Tune(87, 12000, 0, 0, 0, 0, 0, 0, 0, 14, "arcane=0.75,arcanetime=0.75,bleed=1.25,fire=0.75,firetime=0.75,holy=1.25,holytime=1.25,ice=0.75,icetime=0.75,lightning=0.75,lightningtime=0.75,physical=1.25,poison=1.25,poisontime=1.25,shadow=0.75,shadowtime=0.75");
		r.Tune(88, 1100, 0, 0, 0, 0, 0, 0, 14, 14, "bleed=0.5,lightning=1.2,lightningtime=1.2,physical=0.75,poisontime=0.75");
		r.Tune(89, 10, 1, 2, 0, 0, 0, 0, 24, 0, "");
		r.Tune(90, 2, 0, 0, 0, 0, 0, 0, 15, 0, "");
		r.Tune(91, 40, 0, 0, 0, 0, 0, 0, 0, 0, "");
		r.Tune(92, 25, 2, 3, 0, 0, 0, 0, 21, 0, "");
		r.Tune(93, 500, 0, 0, 0, 0, 0, 0, 14, 14, "");
		r.Tune(94, 50, 0, 0, 1, 8, 0, 0, 0, 14, "");
		r.Harmless(88);
		r.Harmless(89);
		r.Harmless(90);
		r.Harmless(91);
		r.Harmless(92);
		// body sizes: exactly the original creatures' (the human is the town peasant's)
		r.Size(1, 22, 58, 0.85);
		r.Reach(1, 96);
		r.HitSounds(1, "EttinAttack", "EttinSwing");
		r.Voice(1, "EttinActive");
		r.Size(2, 20, 64, 1);
		r.Reach(2, 80);
		r.HitSounds(2, "CentaurAttack", "CentaurSwing");
		r.Voice(2, "CentaurActive");
		r.Size(3, 20, 56, 1);
		r.Reach(3, 84);
		r.Voice(3, "FireDemonActive");
		r.Size(4, 20, 55, 1);
		r.Reach(4, 85);
		r.HitSounds(4, "WraithAttack", "");
		r.Voice(4, "WraithActive");
		r.Size(5, 20, 55, 1);
		r.Reach(5, 84);
		r.Voice(5, "BishopActiveSounds");
		r.Size(6, 16, 36, 1);
		r.Reach(6, 70);
		r.HitSounds(6, "himp/attack", "himp/attack");
		r.Voice(6, "himp/active");
		r.Size(7, 22, 62, 1);
		r.Reach(7, 74);
		r.HitSounds(7, "mummy/attack2", "");
		r.Voice(7, "mummy/active");
		r.Size(8, 24, 78, 1);
		r.Reach(8, 96);
		r.HitSounds(8, "hknight/melee", "SpiritActive");
		r.Voice(8, "hknight/active");
		r.Size(9, 20, 64, 1);
		r.Reach(9, 88);
		r.HitSounds(9, "Clink/Attack", "Clink/Swing");
		r.Voice(9, "clink/active");
		r.Size(10, 16, 56, 0.85);
		r.Reach(10, 80);
		r.Voice(10, "wizard/active");
		r.Size(11, 32, 74, 1);
		r.Reach(11, 96);
		r.Voice(11, "beast/active");
		r.Size(12, 32, 72, 1);
		r.Reach(12, 114);
		r.HitSounds(12, "", "DemonAttack");
		r.Voice(12, "DemonActive");
		r.Size(13, 20, 72, 1);
		r.Reach(13, 102);
		r.HitSounds(13, "", "DemonAttack");
		r.Voice(13, "DemonActive");
		r.Size(14, 31, 56, 1.25);
		r.Reach(14, 95);
		r.Voice(14, "enemy/dreadvisageidle");
		r.Size(15, 25, 60, 1.2);
		r.Reach(15, 89);
		r.Voice(15, "grosshopperalpha/sight");
		r.Size(17, 20, 55, 1);
		r.Reach(17, 84);
		r.Voice(17, "BishopActiveSounds");
		r.Size(18, 17, 56, 0.88);
		r.Reach(18, 81);
		r.Voice(18, "archer/growl");
		r.Size(19, 64, 64, 1);
		r.Reach(19, 128);
		r.Voice(19, "baby/active");
		r.Size(20, 40, 92, 1.1);
		r.Reach(20, 112);
		r.Voice(20, "archwizard/act");
		r.Size(22, 64, 92, 1.45);
		r.Reach(22, 164);
		r.HitSounds(22, "baron/melee", "");
		r.Voice(22, "azazel/act");
		r.Size(23, 24, 64, 0.9);
		r.Reach(23, 88);
		r.Voice(23, "shadowbeast/active");
		r.Size(24, 31, 56, 0.75);
		r.Reach(24, 95);
		r.HitSounds(24, "baron/melee", "");
		r.Voice(24, "FGargoyleactive");
		r.Size(25, 20, 72, 1);
		r.Reach(25, 84);
		r.Voice(25, "ironlich/active");
		r.Size(27, 24, 68, 1);
		r.Reach(27, 88);
		r.HitSounds(27, "baron/melee", "");
		r.Voice(27, "superbaron/act");
		r.Size(28, 32, 140, 1.5);
		r.Reach(28, 196);
		r.HitSounds(28, "monster/hamhit", "monster/hamswg");
		r.Voice(28, "minotaur/active");
		r.Size(29, 20, 56, 0.9);
		r.Reach(29, 88);
		r.HitSounds(29, "baron/melee", "");
		r.Voice(29, "Satyr/Act");
		r.Size(30, 20, 32, 1);
		r.Reach(30, 70);
		r.HitSounds(30, "baron/melee", "");
		r.Size(31, 28, 100, 1);
		r.Reach(31, 92);
		r.Voice(31, "dsparilserpent/active");
		r.Size(33, 20, 56, 0.88);
		r.Reach(33, 84);
		r.Voice(33, "monster/culact");
		r.Size(35, 52, 92, 1);
		r.Reach(35, 116);
		r.Voice(35, "ironlich/active");
		r.Size(36, 28, 56, 0.8);
		r.Reach(36, 92);
		r.Voice(36, "monster/wikact");
		r.Size(37, 22, 60, 1);
		r.Reach(37, 86);
		r.Voice(37, "DragonActive");
		r.Size(38, 20, 56, 1);
		r.Reach(38, 70);
		r.Voice(38, "imp/active");
		r.Size(39, 40, 110, 1);
		r.Reach(39, 140);
		r.Voice(39, "cyber/active");
		r.Size(40, 20, 56, 0.9);
		r.Reach(40, 84);
		r.Voice(40, "ironlich/active");
		r.Size(44, 16, 60, 1);
		r.Reach(44, 80);
		r.Voice(44, "conjurer/active");
		r.Size(45, 20, 56, 0.88);
		r.Reach(45, 84);
		r.Voice(45, "monster/culact");
		r.Size(47, 20, 56, 0.88);
		r.Reach(47, 84);
		r.Voice(47, "monster/culact");
		r.Size(48, 32, 70, 1);
		r.Reach(48, 96);
		r.HitSounds(48, "baron/melee", "");
		r.Voice(48, "Griffin/active");
		r.Size(49, 16, 26, 1.05);
		r.Reach(49, 80);
		r.HitSounds(49, "Spawn/hit", "none");
		r.Voice(49, "spawn/sight");
		r.Size(51, 20, 40, 1.15);
		r.Reach(51, 70);
		r.HitSounds(51, "baron/melee", "");
		r.Voice(51, "monsters/hellhound/bark");
		r.Size(52, 31, 56, 1);
		r.Reach(52, 115);
		r.Voice(52, "caco/active");
		r.Size(53, 20, 56, 1.15);
		r.Reach(53, 84);
		r.HitSounds(53, "baron/melee", "");
		r.Voice(53, "monster/Hieact");
		r.Size(54, 88, 128, 1);
		r.Reach(54, 152);
		r.Voice(54, "DragonActive");
		r.Size(55, 22, 75, 1);
		r.Reach(55, 86);
		r.HitSounds(55, "", "weapons/burning");
		r.Voice(55, "IceGuyActive");
		r.Size(57, 24, 72, 0.95);
		r.Reach(57, 116);
		r.HitSounds(57, "dknight/melee", "dknight/swing");
		r.Voice(57, "dknight/active");
		r.Size(58, 65, 115, 1);
		r.Reach(58, 129);
		r.Voice(58, "KoraxActive");
		r.Size(61, 32, 32, 1);
		r.Reach(61, 96);
		r.Voice(61, "LostSpirit/active");
		r.Size(62, 20, 56, 0.95);
		r.Reach(62, 84);
		r.HitSounds(62, "Medusa/Melee", "");
		r.Voice(62, "Medusa/Active");
		r.Size(63, 28, 100, 1);
		r.Reach(63, 92);
		r.HitSounds(63, "minotaur/melee", "");
		r.Voice(63, "minotaur/active");
		r.Size(66, 20, 56, 1);
		r.Reach(66, 84);
		r.HitSounds(66, "himp/attack", "himp/attack");
		r.Voice(66, "Serpentipede/active");
		r.Size(67, 16, 26, 1);
		r.Reach(67, 80);
		r.HitSounds(67, "Spawn/hit", "none");
		r.Voice(67, "spawn/sight");
		r.Size(68, 30, 92, 1.3);
		r.Reach(68, 94);
		r.Voice(68, "pyro/idle");
		r.Size(69, 20, 56, 1);
		r.Reach(69, 84);
		r.Voice(69, "Roach/Active");
		r.Size(70, 20, 56, 1);
		r.Reach(70, 104);
		r.Voice(70, "CultZealot/Act");
		r.Size(71, 20, 56, 1);
		r.Reach(71, 90);
		r.HitSounds(71, "", "Demon/melee");
		r.Voice(71, "Demon/Active");
		r.Size(72, 16, 56, 1);
		r.Reach(72, 80);
		r.Voice(72, "Shadow/Idle");
		r.Size(75, 22, 70, 1);
		r.Reach(75, 86);
		r.Voice(75, "snake/active");
		r.Size(76, 16, 70, 1);
		r.Reach(76, 80);
		r.Voice(76, "dsparil/active");
		r.Size(77, 40, 110, 1);
		r.Reach(77, 240);
		r.Voice(77, "SorcererActive");
		r.Size(78, 10, 30, 0.3);
		r.Reach(78, 70);
		r.HitSounds(78, "", "H2Spider/Melee");
		r.Voice(78, "H2Spider/Act");
		r.Size(79, 16, 64, 1.1);
		r.Reach(79, 80);
		r.Voice(79, "pyr/active");
		r.Size(80, 20, 56, 1);
		r.Reach(80, 84);
		r.Voice(80, "succubus/act");
		r.Size(81, 16, 60, 1.1);
		r.Reach(81, 80);
		r.Voice(81, "pyr/active");
		r.Size(83, 20, 56, 1);
		r.Reach(83, 70);
		r.HitSounds(83, "imp/melee", "");
		r.Voice(83, "imp/active");
		r.Size(84, 20, 64, 1.3);
		r.Reach(84, 84);
		r.Voice(84, "Vore/Active");
		r.Size(85, 16, 64, 1.14);
		r.Reach(85, 70);
		r.HitSounds(85, "ImpWarlordAttack", "ImpWarlordSwing");
		r.Voice(85, "orc/active");
		r.Size(87, 40, 150, 2);
		r.Reach(87, 104);
		r.Voice(87, "monster/dknact");
		r.Size(88, 10, 56, 1);
		r.Reach(88, 80);
		r.HitSounds(88, "EttinAttack", "EttinSwing");
		r.Voice(88, "SOLDACT");
		r.Size(89, 9, 22, 1);
		r.Reach(89, 73);
		r.Voice(89, "chicken/active");
		r.Size(90, 14, 8, 1);
		r.Reach(90, 70);
		r.Size(91, 30, 56, 1);
		r.Reach(91, 94);
		r.Voice(91, "sight");
		r.Size(92, 12, 22, 1);
		r.Reach(92, 76);
		r.HitSounds(92, "PigAttack", "");
		r.Voice(92, "PigActive1");
		r.Size(93, 12, 36, 1);
		r.Reach(93, 76);
		r.HitSounds(93, "", "HunterSounds/WolfAtk");
		r.Size(94, 20, 56, 0.88);
		r.Reach(94, 84);
		r.Voice(94, "monster/culact");
		r.Size(0, 15, 55, 1.15);       // the CoD town villager
		r.ShieldPose(2, "E");     // the Centaur's own guard frame (CENT E)
		r.ManaColor("ArachnotronPlasma", 3);
		r.ManaColor("ArcherArrow", 2);
		r.ManaColor("ArchWFX1", 1);
		r.ManaColor("ArchWHomingBallArcane", 1);
		r.ManaColor("BeastBall", 3);
		r.ManaColor("BishopFX", 3);
		r.ManaColor("BruiserBall", 3);
		r.ManaColor("CacodemonBall", 1);
		r.ManaColor("CentaurFX", 1);
		r.ManaColor("CultAdeptShot", 3);
		r.ManaColor("CultBulletTracer", 3);
		r.ManaColor("CultMysticShot", 3);
		r.ManaColor("DarkLichHomingBall", 1);
		r.ManaColor("DarkZealotLightning_Slither", 3);
		r.ManaColor("Demon1FX1", 3);
		r.ManaColor("Demon2FX1", 2);
		r.ManaColor("Demon4FX", 2);
		r.ManaColor("DoomImpBall", 1);
		r.ManaColor("DragonFireball", 3);
		r.ManaColor("DreadVisageShot", 3);
		r.ManaColor("Dukeshot", 3);
		r.ManaColor("EarthLichRock", 3);
		r.ManaColor("FireBall1", 3);
		r.ManaColor("FireDemonMissile", 3);
		r.ManaColor("FireShot", 3);
		r.ManaColor("GiantBoneProjectile", 3);
		r.ManaColor("GlaiveShadowFoe", 3);
		r.ManaColor("HeadFX1", 1);
		r.ManaColor("HereticImpBall", 3);
		r.ManaColor("HieroBall1", 3);
		r.ManaColor("IceGuyFX", 1);
		r.ManaColor("KFireBall", 3);
		r.ManaColor("KnightAxe", 2);
		r.ManaColor("MedusaBall", 2);
		r.ManaColor("MinotaurFX1", 3);
		r.ManaColor("MummyFX1", 3);
		r.ManaColor("NewDarkImpBall", 1);
		r.ManaColor("NewIceGuyFX", 1);
		r.ManaColor("PyroBlast", 3);
		r.ManaColor("RedSkullBall", 3);
		r.ManaColor("RoachBall", 2);
		r.ManaColor("ShadowBeast_Ball1", 2);
		r.ManaColor("ShadowBullet", 3);
		r.ManaColor("SnakeProjA", 1);
		r.ManaColor("Sorcerer2FX1", 1);
		r.ManaColor("SorcererFX1", 3);
		r.ManaColor("UndeadSpiritAttack", 2);
		r.ManaColor("VampireRoundBeam", 3);
		r.ManaColor("VoreFirepod", 3);
		r.ManaColor("WickedShot", 3);
		r.ManaColor("WizardFX1", 1);
		r.ManaColor("WraithFX1", 3);
		r.ManaColor("WVSpell1", 3);
		r.ShieldPose(70, "F");
		r.FinishStats();
	}

	static void Fill(ShapeRegistry r)
	{
		Part1(r);
		Part2(r);
		Part3(r);
		Part4(r);
		Part5(r);
		Part6(r);
		Part7(r);
		Extras(r);
		r.BuildLookup();
		Stats(r);
	}
}
