// ============================================================================================================
// Quest rewards for everybody.
//
// The people of Cult of Despair pay for a finished task with a conversation reply that "gives" something (gold, a potion, an artifact, a key, a puzzle piece: the "giveitem" of the
// map's dialogue script), and the engine hands it to the one player who is talking. In a co-op game that player alone got the reward. Now everybody does: when a conversation hands
// a player something that is a reward, every other player in the game receives the same.
//
// What counts as a reward and what does not: the engine does not say which reply gave what, so it is read from what changed in the talking player's inventory while the
// conversation lasted (and for the one tic after it: the reply that ends a conversation gives its gift in the same tic). Something went UP that is worth sharing (gold, an artifact or
// potion, a key, a puzzle piece, an accessory) and nothing that is spent in a trade went DOWN (gold, Golden Tokens, consumables: a purchase or a swap is not a reward, and the others
// do not get a free copy of it). Handing over a quest item (a puzzle piece) for a reward is not a trade: it is how a task is turned in.
//
// Everything here runs on every machine alike, from the same conversation and inventory state, so a co-op game stays in step. Nothing happens in a single-player game.
// ============================================================================================================
class WoCoDQuestShare : EventHandler
{
	bool talking[MAXPLAYERS];     // was in a conversation on the last tic
	// what each player in (or just out of) a conversation carried of the kinds that matter, on the last tic: player, class name, amount, "spent in a trade" or not
	Array<int> sP;
	Array<Name> sN;
	Array<int> sA;
	Array<int> sC;
	// the same, read now
	Array<Name> cN;
	Array<int> cA;
	Array<int> cC;

	// worth sharing, or worth watching
	static bool Tracked(Inventory it)
	{
		if (it.bInvBar || it is "PuzzleItem" || it is "Key") return true;
		Name n = it.GetClassName();
		return n == 'Money' || n == 'LivingSteelAmuletItem' || n == 'PurplePotionRound' || n == 'PurpleMossClump' || n == 'RegenYellowMagickPotion' || n == 'FriendlyFamiliarEgg' || n == 'ForceCube' || n == 'Chestkey';
	}

	// something a trade takes away: gold, Golden Tokens, consumables (a puzzle piece or a key handed over for a reward is not)
	static bool CostKind(Inventory it)
	{
		Name n = it.GetClassName();
		if (n == 'Money' || n == 'GoldenToken') return true;
		return it.bInvBar && !(it is "PuzzleItem") && !(it is "Key");
	}

	void ReadNow(Actor mo)
	{
		cN.Clear(); cA.Clear(); cC.Clear();
		for (Inventory it = mo.Inv; it; it = it.Inv)
		{
			if (!Tracked(it)) continue;
			cN.Push(it.GetClassName()); cA.Push(it.Amount); cC.Push(CostKind(it) ? 1 : 0);
		}
	}

	int NowAmount(Name n)
	{
		for (int i = 0; i < cN.Size(); i++) if (cN[i] == n) return cA[i];
		return 0;
	}

	int BeforeAmount(int p, Name n)
	{
		for (int i = 0; i < sP.Size(); i++) if (sP[i] == p && sN[i] == n) return sA[i];
		return 0;
	}

	void Forget(int p)
	{
		for (int i = sP.Size() - 1; i >= 0; i--) if (sP[i] == p) { sP.Delete(i); sN.Delete(i); sA.Delete(i); sC.Delete(i); }
	}

	void Store(int p)
	{
		Forget(p);
		for (int i = 0; i < cN.Size(); i++) { sP.Push(p); sN.Push(cN[i]); sA.Push(cA[i]); sC.Push(cC[i]); }
	}

	// a gift the others were given must not be taken for a reward of their own, should one of them be in a conversation just now
	void Bump(int p, Name n, int d)
	{
		for (int i = 0; i < sP.Size(); i++) if (sP[i] == p && sN[i] == n) { sA[i] += d; return; }
		if (talking[p]) { sP.Push(p); sN.Push(n); sA.Push(d); sC.Push(0); }
	}

	void Tell(int to, String what)
	{
		if (to == consoleplayer) Console.Printf("\cf%s", what);
	}

	void Share(int from, Name what, int amount)
	{
		class<Inventory> cls = (class<Inventory>)(what);
		if (!cls) return;
		String label = (what == 'Money') ? String.Format("%d gold", amount) : String.Format("%s", GetDefaultByType(cls).GetTag());
		bool any = false;
		for (int j = 0; j < MAXPLAYERS; j++)
		{
			if (j == from || !playeringame[j] || !players[j].mo) continue;
			let mo = players[j].mo;
			int before = mo.CountInv(cls);
			mo.GiveInventory(cls, amount);
			int got = mo.CountInv(cls) - before;
			if (got <= 0) continue;
			Bump(j, what, got);
			any = true;
			Tell(j, String.Format("%s's quest reward is yours as well: %s", players[from].GetUserName(), (what == 'Money') ? String.Format("%d gold", got) : label));
		}
		if (any) Tell(from, "Your reward was shared with the other players.");
	}

	// what this player gained since the last tic: shared, unless it was bought
	void Compare(int p)
	{
		for (int i = 0; i < sP.Size(); i++)
		{
			if (sP[i] != p || sC[i] == 0) continue;
			if (NowAmount(sN[i]) < sA[i]) return;                 // gold, tokens or a consumable went down: a trade
		}
		for (int k = 0; k < cN.Size(); k++)
		{
			if (cN[k] == 'GoldenToken') continue;
			int d = cA[k] - BeforeAmount(p, cN[k]);
			if (d > 0) Share(p, cN[k], d);
		}
	}

	override void WorldTick()
	{
		if (!multiplayer || deathmatch) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) { talking[p] = false; Forget(p); continue; }
			bool now = players[p].ConversationNPC != null;
			if (now || talking[p])
			{
				ReadNow(players[p].mo);
				if (talking[p]) Compare(p);
				Store(p);
			}
			else if (sP.Size() > 0) Forget(p);
			talking[p] = now;
		}
	}
}
