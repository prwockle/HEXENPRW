// ============================================================================
// ===== CLASE CLAVE MAESTRA (Maneja la lógica común de todos los Spotz) =====
// ============================================================================
class BaseSpotZ : Actor
{
    int tiempoEspera;

    default
    {
        //$Category "Monsters"
        +NOBLOCKMAP;
        +NOSECTOR;
        +TELESTOMP;
    }

    override void PostBeginPlay()
    {
        Super.PostBeginPlay();
        tiempoEspera = 0;
    }

    protected void AgregarEnemigo(out Array<string> lista, out Array<int> pesos, string nombre, int peso)
    {
        lista.Push(nombre);
        pesos.Push(peso);
    }

    // WoCoD multiplayer fix: this used to read players[consoleplayer], which is a DIFFERENT player on every
    // machine, so in co-op each machine saw a different level, built a different monster list (several Spotz add
    // monsters above level 11/12/14/19/20) and desynced. Now: the highest "Level" of everyone in the game.
    // Every machine holds the same player state, so every machine gets the same answer. Single player is unchanged.
    protected int ObtenerNivelJugador()
    {
        int playerLevel = 1;
        for (int i = 0; i < MAXPLAYERS; i++)
        {
            if (!playeringame[i] || !players[i].mo) continue;
            let levelItem = players[i].mo.FindInventory("Level");
            if (levelItem && levelItem.Amount > playerLevel) playerLevel = levelItem.Amount;
        }
        return playerLevel;
    }

    protected void ProcesarSpawn(Array<string> posibles, Array<int> probabilidades)
    {
        int pesoTotal = 0;
        for (int i = 0; i < probabilidades.Size(); i++) { pesoTotal += probabilidades[i]; }
        if (pesoTotal <= 0) return;
        int dado = Random[SpotzRand](0, pesoTotal - 1);
        int sumaActual = 0;
        string enemigoElegido = "";
        for (int i = 0; i < posibles.Size(); i++)
        {
            sumaActual += probabilidades[i];
            if (dado < sumaActual) { enemigoElegido = posibles[i]; break; }
        }
        if (enemigoElegido != "")
        {
            let nuevoEnemigo = Spawn(enemigoElegido, pos, ALLOW_REPLACE);
            if (nuevoEnemigo) 
            { 
				// 1. HERENCIA DE ORIENTACIÓN Y ESCALA COMPLETA (UDMF Ready)
                nuevoEnemigo.angle = self.angle; 
                nuevoEnemigo.pitch = self.pitch;
                nuevoEnemigo.roll = self.roll;

                // 2. TRANSFERENCIA DE SCRIPTS, ACCIONES Y TAGS DE MAPA (Doom y Hexen)
                nuevoEnemigo.special = self.special;
                
                for (int i = 0; i < 5; i++)
                {
                    nuevoEnemigo.args[i] = self.args[i];
                }
                
                if (self.tid != 0)
                {
                    nuevoEnemigo.ChangeTID(self.tid);
                }
				
				// 3. TRANSFERENCIA COMPLETA DE FLAGS DE COMPORTAMIENTO DEL MAPA
                
                // Emboscada / Sordera (Ambush)
                if (self.SpawnFlags & MTF_AMBUSH)
                {
                    nuevoEnemigo.bAmbush = true;
                }

                // Monstruo Aliado (Friendly)
                if (self.SpawnFlags & MTF_FRIENDLY)
                {
                    nuevoEnemigo.bFriendly = true;
                    nuevoEnemigo.SetFriendPlayer(null); 
                }

                // Enemigo Dormido (Dormant - Activación por scripts ACS / Líneas de mapa)
                if (self.SpawnFlags & MTF_DORMANT)
                {
                    nuevoEnemigo.Deactivate(self);
                }

                // Invisibilidad parcial (Shadow - Flag de Hexen)
                if (self.SpawnFlags & MTF_SHADOW)
                {
                    nuevoEnemigo.bShadow = true;
                    nuevoEnemigo.A_SetRenderStyle(0.3, STYLE_Translucent);
                }

                	
            }
        }
        Destroy();
    }
}

// ============================================================================
// ===== REEMPLAZOS DE MONSTERS VANILLAS DE HEXEN =============================
// ============================================================================

class EttinSpotz : BaseSpotZ replaces Ettin
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewEttin", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ChainmailEttin", 30);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewCentaur", 200);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ClinkHeretic", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "StoneGolem", 140);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Satyr", 190);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDemon", 190);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Bormereth", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class Demon1SpotZ : BaseSpotZ replaces Demon1
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDemon1", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewIceGuy", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Demon3", 100);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Medusa", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcherLord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Snake", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewKnightGhost", 90);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "Demon5", 7);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class ZPoisonShroomSpotz : BaseSpotZ replaces ZPoisonShroom
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewZPoisonShroom", 255);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ZSleepShroom", 255);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class AfritSpotZ : BaseSpotZ replaces FireDemon
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewFireDemon", 210);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "FireDemonLeader", 60);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "FireDemonCommander", 30);
        
        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "FireDemonQueen", 9);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class Demon2SpotZ : BaseSpotZ replaces Demon2
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDemon2", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewFatso2", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Guru", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IceGolem", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "SkullWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Beast", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "SludgeGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IronGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "BlackKnight", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "BloodSatyr", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_BruiserDemon", 60);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Demon5", 20);

        if (playerLevel > 14)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "Demon4", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class CentaurSpotZ : BaseSpotZ replaces Centaur
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "ImpWarlord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDoomImp2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeaderGhost", 100);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowHunter", 150);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "MysticDiabolist", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Roach", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_DarkImp", 50);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Succubus", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GunCrusader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcher", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ImpWarlord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "MysticDiabolist", 150);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class CentaurLeaderSpotZ : BaseSpotZ replaces CentaurLeader
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewCentaurLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowBeast", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "PyroSuccubusfly", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "LavaGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GoldGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_IronLich", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Vore", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CentaurWarchief", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CultZealot", 30);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Hierophant", 50);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class SerpentSpotZ : BaseSpotZ replaces Serpent
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewSerpent", 210);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IceStalker", 46);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class SerpentLeaderSpotZ : BaseSpotZ replaces SerpentLeader
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewSerpentLeader", 210);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IceStalkerleader", 46);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class WraithSpotZ : BaseSpotZ replaces Wraith
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewWraith", 210);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Ghostie", 12);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "PoisonWraith", 150);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class WraithBuredSpotZ : BaseSpotZ replaces WraithBuried
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewWraithBuried", 210);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GhostieBuried", 50);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "PoisonWraithBuried", 180);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class BishopSpotZ : BaseSpotZ replaces Bishop
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewBishop", 165);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Priest", 100);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Disciple", 165);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Vampire", 60);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ApprenticeofDsparil", 140);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CrimsonLich", 80);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewWizard", 150);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Wicked", 150);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "EarthLich", 90);

        if (playerLevel > 20)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "DarkPatriarch", 10);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

// ============================================================================
// ===== REEMPLAZOS DE MONSTERS VANILLAS DE HERETIC ===========================
// ============================================================================

class HereticImpSpotz : BaseSpotZ replaces HereticImp
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "FireImp", 255);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IceImp", 255);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "PoisonImp", 255);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class HereticImpLeaderSpotz : BaseSpotZ replaces HereticImpLeader
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Firedemon", 255);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_FireDemonQueen", 14);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class MummySpotz : BaseSpotZ replaces Mummy
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Ettin", 235);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Centaur", 200);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ClinkHeretic", 254);
		AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Roach", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Succubus", 254);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class MummyGhostSpotz : BaseSpotZ replaces MummyGhost
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Centaur", 200);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ClinkHeretic", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "StoneGolem", 140);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Satyr", 190);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDemon", 190);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_ChainMailEttin", 30);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class MummyLeaderSpotz : BaseSpotZ replaces MummyLeader
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDoomImp2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeaderGhost", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GunCrusader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcher", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ImpWarlord", 254);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class MummyLeaderGhostSpotz : BaseSpotZ replaces MummyLeaderGhost
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDoomImp2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_MummyLeaderGhost", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Mysticdiabolist", 100);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GunCrusader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcher", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ImpWarlord", 254);

        if (playerLevel > 11)
        {
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_DarkImp", 8);
        }

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class ClinkSpotz : BaseSpotZ replaces Clink
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ChainMailEttin", 30);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_ClinkHeretic", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "StoneGolem", 140);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewDemon", 190);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Bormereth", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class KnightGhostSpotz : BaseSpotZ replaces KnightGhost
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "Medusa", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcherLord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Snake", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon1", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightGhost", 100);

        if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon5", 15);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class KnightSpotz : BaseSpotZ replaces Knight
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }
		  
        Array<string> posiblesEnemigos; Array<int> probabilidades;
		int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "Medusa", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcherLord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Snake", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon1", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewKnightGhost", 100);
		
		if (playerLevel > 11)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon5", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class SnakeSpotz : BaseSpotZ replaces Snake
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "Medusa", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "KnightArcherLord", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Snake", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon1", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon2", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewKnightGhost", 100);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "SkullWizard", 254);

        if (playerLevel > 12)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon5", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class BeastSpotz : BaseSpotZ replaces Beast
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
		int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "SkullWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Beast", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_BruiserDemon", 7);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "SludgeGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "IronGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "BlackKnight", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "BloodSatyr", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewCentaurLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowBeast", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "PyroSuccubusfly", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "LavaGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GoldGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_IronLich", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Vore", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CentaurWarchief", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CultZealot", 60);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Hierophant", 90);
		
		 if (playerLevel > 14)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_Demon5", 8);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class WizardSpotz : BaseSpotZ replaces Wizard
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;
        int playerLevel = ObtenerNivelJugador();

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewCacodemon", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewBishop", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Priest", 70);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Wraith", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Wicked", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "EarthLich", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Vampire", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ApprenticeofDsparil", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Ghostie", 80);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "CrimsonLich", 154);

        if (playerLevel > 19)
            AgregarEnemigo(posiblesEnemigos, probabilidades, "_DarkPatriarch", 10);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class IronLichSpotz : BaseSpotZ replaces IronLich
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewIceGuy", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Guru", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "_CentaurLeader", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "Vore", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowWizard", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowBeast", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "LavaGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "GoldGolem", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "DreadKnight", 254);
        AgregarEnemigo(posiblesEnemigos, probabilidades, "ShadowWizard", 254);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class MinotaurSpotz : BaseSpotZ replaces Minotaur
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "NewMinotaurHeretic", 254);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}

class Sorcerer1Spotz : BaseSpotZ replaces Sorcerer1
{
    override void Tick()
    {
        Super.Tick();
        if (tiempoEspera < 3) { tiempoEspera++; return; }

        Array<string> posiblesEnemigos; Array<int> probabilidades;

        AgregarEnemigo(posiblesEnemigos, probabilidades, "_Sorcerer1", 254);

        ProcesarSpawn(posiblesEnemigos, probabilidades);
    }
}