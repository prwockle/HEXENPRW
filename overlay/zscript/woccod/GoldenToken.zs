// Cult of Despair's Golden Token (dropped by Golden Chakras, spent at the Cave Merchant).
//
// It was a DECORATE "PuzzleItem". The engine's PuzzleItem has a co-op rule: "Can't carry more than 1 of each puzzle
// item in coop netplay", and puzzle items also stay on the floor in multiplayer. So in a co-op game each player could
// hold only ONE token no matter how many they found. Tokens are currency, so this class keeps everything about the
// original but lets them stack in co-op exactly like single player, and a token is taken by whoever picks it up.
class GoldenToken : PuzzleItem
{
	Default
	{
		Scale 0.90;
		PuzzleItem.Number 42;
		Inventory.MaxAmount 0x7FFFFFFF;
		Inventory.Icon "GLDSB0";
		Inventory.PickupSound "TokenItemSound";
		Inventory.PickupMessage "GOLDEN TOKEN";
		Tag "$TAG_PuzzGoldenToken";
		+FLOATBOB;
		Radius 8;
	}
	States
	{
	Spawn:
		GLDS A 5 Bright;
		Loop;
	}

	override bool HandlePickup(Inventory item)
	{
		if (item.GetClass() == GetClass())
		{
			// stack, as a normal item does (PuzzleItem.HandlePickup would refuse this in co-op)
			if (Amount < MaxAmount)
			{
				if (Amount > 0 && Amount + item.Amount < 0) Amount = 0x7FFFFFFF;
				else Amount += item.Amount;
				if (Amount > MaxAmount) Amount = MaxAmount;
				item.bPickupGood = true;
			}
			return true;
		}
		return Super.HandlePickup(item);
	}

	// PuzzleItem.ShouldStay() is true in multiplayer (the item stays so every player can take "their one").
	// With stacking that would let one player collect the same token forever, so it is consumed like in single player.
	override bool ShouldStay()
	{
		return false;
	}
}
