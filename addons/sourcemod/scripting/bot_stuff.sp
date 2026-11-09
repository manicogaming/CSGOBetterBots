#pragma semicolon 1

#include <sourcemod>
#include <sdkhooks>
#include <sdktools>
#include <cstrike>
#include <eItems>
#include <smlib>
#include <navmesh>
#include <dhooks>
#include <botmimic>
#include <PTaH>
#include <bot_steamids>

enum
{
	DEFIDX_DEAGLE = 1,
	DEFIDX_DUALIES = 2,
	DEFIDX_FIVESEVEN = 3,
	DEFIDX_GLOCK = 4,
	DEFIDX_AK47 = 7,
	DEFIDX_AUG = 8,
	DEFIDX_AWP = 9,
	DEFIDX_FAMAS = 10,
	DEFIDX_G3SG1 = 11,
	DEFIDX_GALIL = 13,
	DEFIDX_M249 = 14,
	DEFIDX_M4A4 = 16,
	DEFIDX_MAC10 = 17,
	DEFIDX_P90 = 19,
	DEFIDX_MP5SD = 23,
	DEFIDX_UMP45 = 24,
	DEFIDX_XM1014 = 25,
	DEFIDX_BIZON = 26,
	DEFIDX_MAG7 = 27,
	DEFIDX_NEGEV = 28,
	DEFIDX_SAWEDOFF = 29,
	DEFIDX_TEC9 = 30,
	DEFIDX_P2000 = 32,
	DEFIDX_MP7 = 33,
	DEFIDX_MP9 = 34,
	DEFIDX_NOVA = 35,
	DEFIDX_P250 = 36,
	DEFIDX_SCAR20 = 38,
	DEFIDX_SG556 = 39,
	DEFIDX_SSG08 = 40,
	DEFIDX_C4 = 49,
	DEFIDX_M4A1S = 60,
	DEFIDX_USPS = 61,
	DEFIDX_CZ75 = 63,
	DEFIDX_REVOLVER = 64,
	DEFIDX_FLASH = 43,
	DEFIDX_HE = 44,
	DEFIDX_SMOKE = 45,
	DEFIDX_MOLOTOV = 46,
	DEFIDX_DECOY = 47,
	DEFIDX_INCENDIARY = 48
};

char g_szCrosshairCode[MAXPLAYERS+1][35], g_szPreviousBuy[MAXPLAYERS+1][128];
bool g_bIsBombScenario, g_bIsHostageScenario, g_bFreezetimeEnd, g_bBombPlanted, g_bHalftimeSwitch, g_bIsCompetitive;
bool g_bForceT, g_bForceCT;
bool g_bUseCZ75[MAXPLAYERS+1], g_bUseUSP[MAXPLAYERS+1], g_bUseM4A1S[MAXPLAYERS+1], g_bDontSwitch[MAXPLAYERS+1], g_bDropWeapon[MAXPLAYERS+1], g_bHasGottenDrop[MAXPLAYERS+1], g_bCheapDrop[MAXPLAYERS+1], g_bBuyingCheapDrop[MAXPLAYERS+1];
bool g_bIsProBot[MAXPLAYERS+1], g_bThrowGrenade[MAXPLAYERS+1], g_bUncrouch[MAXPLAYERS+1];
int g_iProfileRank[MAXPLAYERS+1], g_iPlayerColor[MAXPLAYERS+1], g_iTarget[MAXPLAYERS+1], g_iPrevTarget[MAXPLAYERS+1], g_iDoingSmokeNum[MAXPLAYERS+1], g_iActiveWeapon[MAXPLAYERS+1];
int g_iCurrentRound, g_iRoundsPlayed, g_iCTScore, g_iTScore;
int g_iProfileRankOffset, g_iPlayerColorOffset;
int g_iBotTargetSpotOffset, g_iBotNearbyEnemiesOffset, g_iFireWeaponOffset, g_iEnemyVisibleOffset, g_iBotProfileOffset, g_iBotSafeTimeOffset, g_iBotEnemyOffset, g_iBotLookAtSpotStateOffset, g_iBotMoraleOffset, g_iBotTaskOffset, g_iBotDispositionOffset, g_iBotIgnoreEnemiesTimestampOffset;
float g_fBotOrigin[MAXPLAYERS+1][3], g_fTargetPos[MAXPLAYERS+1][3], g_fNadeTarget[MAXPLAYERS+1][3], g_fNadeSolveTarget[MAXPLAYERS+1][3];
float g_fOriginalNoisePos[MAXPLAYERS+1][3];
float g_fRoundStart, g_fFreezeTimeEnd;
float g_fLookAngleMaxAccel[MAXPLAYERS+1], g_fReactionTime[MAXPLAYERS+1], g_fAggression[MAXPLAYERS+1], g_fShootTimestamp[MAXPLAYERS+1], g_fThrowNadeTimestamp[MAXPLAYERS+1], g_fCrouchTimestamp[MAXPLAYERS+1];
float g_fSniperRetreatCooldown[MAXPLAYERS+1];
float g_fSniperDodgeUntil[MAXPLAYERS+1];
float g_fSniperDodgeFlip[MAXPLAYERS+1];
int g_iSniperDodgeDir[MAXPLAYERS+1];
float g_fReloadRetreatCooldown[MAXPLAYERS+1];
bool g_bReloadRetreatActive[MAXPLAYERS+1];
bool g_bPistolUpgradeDone[MAXPLAYERS+1];
float g_fLooseBombMoveCooldown[MAXPLAYERS+1];
float g_fBomberRotateCooldown[MAXPLAYERS+1];
int g_iDropReceiver[MAXPLAYERS+1];
// Cheap-drop state machine: 0=idle 1=buy-pending 2=deploy-wait 3=aiming 4=pickup-wait
int g_iCheapStage[MAXPLAYERS+1];
float g_fCheapStageTime[MAXPLAYERS+1];
float g_fDirectDropAimTime[MAXPLAYERS+1];
// Recovery/delivery can finish before the engine releases the donation look-at.
bool g_bDropWaitForNeutral[MAXPLAYERS+1];
int g_iCheapDefIndex[MAXPLAYERS+1];
// Entity references survive index reuse; delivery is not confirmed until ownership changes.
int g_iDropPickupRef[MAXPLAYERS+1], g_iOriginalDropRef[MAXPLAYERS+1];
int g_iIncomingDropDonor[MAXPLAYERS+1], g_iCheapBoughtRef[MAXPLAYERS+1];
float g_fOriginalDropDeadline[MAXPLAYERS+1];
int g_iAWPIntentRef[MAXPLAYERS+1];
bool g_bAWPPrefInjected[MAXPLAYERS+1];
int g_iSavedWeaponPrefs[MAXPLAYERS+1][9];
int g_iBombEscapeDecision[MAXPLAYERS+1]; // 0=objective, 1=escaping, 2=holding safely
float g_fEscapeNextCheck[MAXPLAYERS+1], g_fEscapeNextOrder[MAXPLAYERS+1];
float g_fEscapeProgressTime[MAXPLAYERS+1], g_fEscapeProgressPos[MAXPLAYERS+1][3];
Address g_pEscapeExpectedState[MAXPLAYERS+1];
float g_fEscapeCoverPos[MAXPLAYERS+1][3], g_fEscapeCoverCheck[MAXPLAYERS+1];
#define BOMB_ESCAPE_SAFE_DISTANCE 1750.0
#define BOMB_ESCAPE_GOAL_DISTANCE 1900.0
#define BOMB_ESCAPE_RUN_SPEED 210.0
float g_fMildBlindUntil[MAXPLAYERS+1];
float g_fSavedBlindUntil[MAXPLAYERS+1];
bool g_bBlindSwapped[MAXPLAYERS+1];
int g_iBlindUntilTimeOffset;
int g_iBomberOffset;
int g_iIsStuckOffset;
int g_iNearbyFriendsOffset;
int g_iDispositionOffset;
int g_iSafeTimeOffset;
int g_iRoundStartOffset;
float g_fStuckSince[MAXPLAYERS+1];
int g_iStuckStage[MAXPLAYERS+1];
float g_fLastWiggle[MAXPLAYERS+1];
float g_fStuckEpisodePos[MAXPLAYERS+1][3];
float g_fStuckEpisodeEnd[MAXPLAYERS+1];
int g_iStuckEpisodeCount[MAXPLAYERS+1];
float g_fJumpLoopAnchor[MAXPLAYERS+1][3];
int g_iJumpLoopCount[MAXPLAYERS+1];
float g_fJumpLoopCooldown[MAXPLAYERS+1];
bool g_bJumpHeld[MAXPLAYERS+1];
bool g_bBotDebug = false;
float g_fCarrierCalloutCooldown = 0.0;
int g_iCarrierWaitCount = 0;
float g_fCarrierWatchPos[3];
float g_fCarrierStillSince = 0.0;
float g_fCarrierWatchLastLog = 0.0;
float g_fCarrierKickCooldown = 0.0;
float g_fCarrierNotPlantingSince = 0.0;
bool g_bRescueGuardDuty[MAXPLAYERS+1];
float g_fLoneTZoneCooldown = 0.0;
int g_iEarliestPlantOffset;
int g_iMustRunTimerOffset;
int g_iLooseBombOffset;
float g_fTSpawnCentroid[3], g_fCTSpawnCentroid[3];
bool g_bSpawnsValid = false;
float g_fBombsiteCenters[4][3];
int g_iBombsiteCount = 0;
float g_fRescueZoneCenters[4][3];
int g_iRescueZoneCount = 0;
Handle g_hDropWeaponsTimer;
Handle g_hBombEscapeTimer;
Handle g_hEscapeFromBomb;
Handle g_hBotHide;
ConVar g_hMpFreezetime;
Handle g_hGoingToPlant;
int g_iChatterOffset;
float g_fBombPos[3];
float g_fRetakeBombDeadline;
bool g_bRetakeRouteCached[MAXPLAYERS+1], g_bRetakeRouteValid[MAXPLAYERS+1];
float g_fRetakeRouteCheck[MAXPLAYERS+1], g_fRetakeRouteDistance[MAXPLAYERS+1];
float g_fRetakeRouteOrigin[MAXPLAYERS+1][3], g_fRetakeRouteBomb[MAXPLAYERS+1][3];
bool g_bNadeResolved[MAXPLAYERS+1];
int g_iNadeSolveDefIndex[MAXPLAYERS+1];
ConVar g_cvGameMode;
ConVar g_cvGameType;
ConVar g_cvRecoilScale;
ConVar g_cvMaxRounds;
ConVar g_cvOTMaxRounds;
ConVar g_cvHalftime;
ConVar g_cvCanClinch;
ConVar g_cvFreezeTime;
ConVar g_cvGravity;
ConVar g_cvMolotovDetonateTime;
ConVar g_cvMolotovMaxSlope;
Handle g_hBotMoveTo;
int g_iBotStateOffset, g_iBotFetchBombStateOffset;
int g_iBombRescueUserId; // current assignment from Timer_PlantGate
Handle g_hLookupBone;
Handle g_hGetBonePosition;
Handle g_hBotIsVisible;
Handle g_hBotIsHiding;
Handle g_hBotEquipBestWeapon;
Handle g_hBotSetLookAt;
Handle g_hSetCrosshairCode;
Handle g_hSwitchWeaponCall;
Handle g_hIsLineBlockedBySmoke;
Handle g_hBotThrowGrenade;
Handle g_hAddMoney;
Handle g_hOnAudibleEvent;
Handle g_hTryToRetreat;
Address g_pTheBots;
CNavArea g_pCurrArea[MAXPLAYERS+1];
int g_iPlayerResourceEntity = -1;
int g_iAliveCountT, g_iAliveCountCT;
int g_iAvgMoneyT, g_iAvgMoneyCT;
float g_fLastNavUpdate[MAXPLAYERS+1][3];
float g_fWeaponPickupCooldown[MAXPLAYERS+1];
float g_fNadeLineupCooldown[MAXPLAYERS+1];
float g_fNadeArrivedTimestamp[MAXPLAYERS+1];
float g_fBreakableRepathCooldown[MAXPLAYERS+1];

enum struct NadeLineup
{
	float fPos[3];
	float fLook[3];
	int iDefIndex;
	char szReplay[128];
	float fTimestamp;
	int iTeam;
}

ArrayList g_aNades;

static const char g_szTopBotNames[][] =
{
    "sh1ro", "ZywOo", "ropz", "donk", "m0NESY"
};

static char g_szBoneNames[][] =  {
	"neck_0", 
	"pelvis", 
	"spine_0", 
	"spine_1", 
	"spine_2", 
	"spine_3", 
	"clavicle_l",
	"clavicle_r",
	"arm_upper_L", 
	"arm_lower_L", 
	"hand_L", 
	"arm_upper_R", 
	"arm_lower_R", 
	"hand_R", 
	"leg_upper_L",  
	"leg_lower_L", 
	"ankle_L",
	"leg_upper_R", 
	"leg_lower_R",
	"ankle_R"
};

enum RouteType
{
	DEFAULT_ROUTE = 0, 
	FASTEST_ROUTE, 
	SAFEST_ROUTE, 
	RETREAT_ROUTE
}

float g_fBotCurrentGoal[MAXPLAYERS+1][3];
float g_fBotNextRepathTime[MAXPLAYERS+1];
RouteType g_eBotCurrentRoute[MAXPLAYERS+1];

enum PriorityType
{
	PRIORITY_LOWEST = -1,
	PRIORITY_LOW, 
	PRIORITY_MEDIUM, 
	PRIORITY_HIGH, 
	PRIORITY_UNINTERRUPTABLE
}

enum LookAtSpotState
{
	NOT_LOOKING_AT_SPOT,			///< not currently looking at a point in space
	LOOK_TOWARDS_SPOT,				///< in the process of aiming at m_lookAtSpot
	LOOK_AT_SPOT,					///< looking at m_lookAtSpot
	NUM_LOOK_AT_SPOT_STATES
}

enum GrenadeTossState
{
	NOT_THROWING,				///< not yet throwing
	START_THROW,				///< lining up throw
	THROW_LINED_UP,				///< pause for a moment when on-line
	FINISH_THROW				///< throwing
}

enum TaskType
{
	SEEK_AND_DESTROY,
	PLANT_BOMB,
	FIND_TICKING_BOMB,
	DEFUSE_BOMB,
	GUARD_TICKING_BOMB,
	GUARD_BOMB_DEFUSER,
	GUARD_LOOSE_BOMB,
	GUARD_BOMB_ZONE,
	GUARD_INITIAL_ENCOUNTER,
	ESCAPE_FROM_BOMB,
	HOLD_POSITION,
	FOLLOW,
	VIP_ESCAPE,
	GUARD_VIP_ESCAPE_ZONE,
	COLLECT_HOSTAGES,
	RESCUE_HOSTAGES,
	GUARD_HOSTAGES,
	GUARD_HOSTAGE_RESCUE_ZONE,
	MOVE_TO_LAST_KNOWN_ENEMY_POSITION,
	MOVE_TO_SNIPER_SPOT,
	SNIPING,
	ESCAPE_FROM_FLAMES,
	NUM_TASKS
}

enum DispositionType
{
	ENGAGE_AND_INVESTIGATE,								///< engage enemies on sight and investigate enemy noises
	OPPORTUNITY_FIRE,									///< engage enemies on sight, but only look towards enemy noises, dont investigate
	SELF_DEFENSE,										///< only engage if fired on, or very close to enemy
	IGNORE_ENEMIES,										///< ignore all enemies - useful for ducking around corners, running away, etc
	NUM_DISPOSITIONS
}

enum GamePhase
{
	GAMEPHASE_WARMUP_ROUND,
	GAMEPHASE_PLAYING_STANDARD,	
	GAMEPHASE_PLAYING_FIRST_HALF,
	GAMEPHASE_PLAYING_SECOND_HALF,
	GAMEPHASE_HALFTIME,
	GAMEPHASE_MATCH_ENDED,    
	GAMEPHASE_MAX
}

public Plugin myinfo = 
{
	name = "BOT Improvement", 
	author = "manico", 
	description = "Improves bots and does other things.", 
	version = "1.4.5", 
	url = "http://steamcommunity.com/id/manico001"
};

// ============================================================
// CS2 dual-def aliasing (shared config with bot_inventory)
// CS2-model variants (e.g. weapon_ak47_cs2) must be treated as their
// source weapon in every list, priority, and comparison here.
// ============================================================
int g_iCS2SrcDefMap[1024];
int g_iNativePrefWeaponDef[MAXPLAYERS+1];
Address g_pNativePrefProfile[MAXPLAYERS+1];
bool g_bContestDefuse[MAXPLAYERS+1];
float g_fContestDefuseOrder[MAXPLAYERS+1];

void LoadCS2DefAliases()
{
	for (int i = 0; i < sizeof(g_iCS2SrcDefMap); i++)
		g_iCS2SrcDefMap[i] = 0;
	
	char szPath[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, szPath, sizeof(szPath), "configs/botinventory_cs2defs.cfg");
	
	if (!FileExists(szPath))
		return;
	
	KeyValues kv = new KeyValues("CS2Defs");
	if (!kv.ImportFromFile(szPath))
	{
		delete kv;
		return;
	}
	
	int iCount;
	if (kv.JumpToKey("weapons") && kv.GotoFirstSubKey())
	{
		do
		{
			char szDef[8];
			kv.GetSectionName(szDef, sizeof(szDef));
			int iSrcDef = StringToInt(szDef);
			int iAltDef = kv.GetNum("cs2_def", 0);
			
			if (iSrcDef > 0 && iSrcDef < sizeof(g_iCS2SrcDefMap) && iAltDef > 0 && iAltDef < sizeof(g_iCS2SrcDefMap))
			{
				g_iCS2SrcDefMap[iAltDef] = iSrcDef;
				iCount++;
			}
		}
		while (kv.GotoNextKey());
	}
	
	delete kv;
	
	if (iCount)
		LogMessage("[Bot Stuff] CS2 dual-def aliasing: %d mappings loaded.", iCount);
}

stock int GetWeaponDefAliased(int iWeapon)
{
	int iDefIndex = GetEntProp(iWeapon, Prop_Send, "m_iItemDefinitionIndex");
	
	if (iDefIndex > 0 && iDefIndex < sizeof(g_iCS2SrcDefMap) && g_iCS2SrcDefMap[iDefIndex])
		return g_iCS2SrcDefMap[iDefIndex];
	
	return iDefIndex;
}

// Native BumpWeapon compares exact item IDs. Preserve the held variant's rank.
// Canonical-only mode keeps AWP snapshots and cleanup free of temporary aliases.
void SyncNativeWeaponPreference(int client, bool canonicalOnly = false, bool force = false)
{
    if (!IsValidClient(client) || !IsFakeClient(client)) return;
    Address profile = view_as<Address>(GetEntData(client, g_iBotProfileOffset));
    if (profile == Address_Null) return;
    int actual = 0, source = 0;
    if (!canonicalOnly && IsPlayerAlive(client))
    {
        int primary = GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY);
        if (IsValidEntity(primary))
        {
            actual = GetEntProp(primary, Prop_Send, "m_iItemDefinitionIndex");
            if (actual > 0 && actual < sizeof(g_iCS2SrcDefMap)) source = g_iCS2SrcDefMap[actual];
        }
    }
    if (!canonicalOnly && !force && g_pNativePrefProfile[client] == profile
        && g_iNativePrefWeaponDef[client] == actual) return;
    int count = LoadFromAddress(profile + view_as<Address>(0x40), NumberType_Int32);
    if (count < 0 || count > 16) return;
    for (int i = 0; i < count; i++)
    {
        Address slot = profile + view_as<Address>(0x20 + i * 2);
        int value = LoadFromAddress(slot, NumberType_Int16);
        int canonical = value;
        if (value > 0 && value < sizeof(g_iCS2SrcDefMap) && g_iCS2SrcDefMap[value])
            canonical = g_iCS2SrcDefMap[value];
        int desired = source != 0 && canonical == source ? actual : canonical;
        if (desired != value) StoreToAddress(slot, desired, NumberType_Int16);
    }
    g_pNativePrefProfile[client] = profile;
    g_iNativePrefWeaponDef[client] = canonicalOnly ? -1 : actual;
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client) || !IsFakeClient(client)) continue;
        RestoreWeaponPreference(client);
        SyncNativeWeaponPreference(client, true);
    }
}

public void OnPluginStart()
{
	LoadCS2DefAliases();

    g_cvGameMode = FindConVar("game_mode");
    g_cvGameType = FindConVar("game_type");
    g_cvRecoilScale = FindConVar("weapon_recoil_scale");
    g_cvMaxRounds = FindConVar("mp_maxrounds");
    g_cvOTMaxRounds = FindConVar("mp_overtime_maxrounds");
    g_cvHalftime = FindConVar("mp_halftime");
    g_cvCanClinch = FindConVar("mp_match_can_clinch");
    g_cvFreezeTime = FindConVar("mp_freezetime");
    g_cvGravity = FindConVar("sv_gravity");
    g_cvMolotovDetonateTime = FindConVar("molotov_throw_detonate_time");
    g_cvMolotovMaxSlope = FindConVar("weapon_molotov_maxdetonateslope");
    
    g_bIsCompetitive = (g_cvGameMode.IntValue == 1 && g_cvGameType.IntValue == 0);
    
    HookEventEx("round_prestart", OnRoundPreStart);
    HookEventEx("round_start", OnRoundStart);
    HookEventEx("round_end", OnRoundEnd);
    HookEventEx("round_freeze_end", OnFreezetimeEnd);
    
    HookEventEx("player_spawn", OnPlayerSpawn);
    HookEventEx("player_death", OnPlayerDeath);
    
    HookEventEx("weapon_zoom", OnWeaponZoom);
    HookEventEx("weapon_fire", OnWeaponFire);

    HookEventEx("bomb_planted", OnBombPlanted);
    HookEventEx("bomb_defused", OnBombDefused);
    HookEventEx("bomb_beginplant", OnBombBeginPlant);
    HookEventEx("hostage_follows", OnHostageFollows);
    HookEntityOutput("prop_door_rotating", "OnOpen", Output_PropDoorMoving);
    HookEntityOutput("prop_door_rotating", "OnClose", Output_PropDoorMoving);
    HookEventEx("bomb_exploded", OnBombExploded);
    g_hMpFreezetime = FindConVar("mp_freezetime");
    CreateTimer(2.0, Timer_RescueGuard, _, TIMER_REPEAT);
    
    LoadSDK();
    LoadDetours();
    
    RegConsoleCmd("team", Command_Team);
    RegConsoleCmd("sm_botdebug", Command_BotDebug);
    RegConsoleCmd("sm_validate_bots", Command_ValidateBots);
}

public Action Command_Team(int iClient, int iArgs)
{
    if (iArgs < 2)
    {
        PrintToServer("Usage: team <TeamName> <t|ct>");
        return Plugin_Handled;
    }

    char szTeam[32], szSide[8], szPath[PLATFORM_MAX_PATH];
    GetCmdArg(1, szTeam, sizeof(szTeam));
    GetCmdArg(2, szSide, sizeof(szSide));

    if (strcmp(szSide, "ct", false) != 0 && strcmp(szSide, "t", false) != 0)
    {
        PrintToServer("Invalid side: %s (use t or ct)", szSide);
        return Plugin_Handled;
    }

    BuildPath(Path_SM, szPath, sizeof(szPath), "configs/bot_rosters.txt");
    if (!FileExists(szPath))
    {
        PrintToServer("Configuration file not found: %s", szPath);
        return Plugin_Handled;
    }

    KeyValues hKv = new KeyValues("Teams");
    if (!hKv.ImportFromFile(szPath))
    {
        delete hKv;
        PrintToServer("Unable to parse configuration file: %s", szPath);
        return Plugin_Handled;
    }

    if (!hKv.JumpToKey(szTeam))
    {
        delete hKv;
        PrintToServer("Unknown team: %s", szTeam);
        return Plugin_Handled;
    }

    char szPlayers[256], szLogo[64];
    hKv.GetString("players", szPlayers, sizeof(szPlayers));
    hKv.GetString("logo", szLogo, sizeof(szLogo), "");
    delete hKv;

    ServerCommand("bot_kick %s all", szSide);

    char szPlayerNames[5][MAX_NAME_LENGTH];
    int iCount = ExplodeString(szPlayers, ",", szPlayerNames, sizeof(szPlayerNames), sizeof(szPlayerNames[]));

    for (int i = 0; i < iCount; i++)
    {
        TrimString(szPlayerNames[i]);
        if (szPlayerNames[i][0] != '\0')
        {
            ServerCommand("bot_add_%s \"%s\"", szSide, szPlayerNames[i]);
        }
    }

    if (szLogo[0] != '\0')
    {
        int iLogoSlot = strcmp(szSide, "ct", false) == 0 ? 1 : 2;
        ServerCommand("mp_teamlogo_%d %s", iLogoSlot, szLogo);
    }

    return Plugin_Handled;
}

public Action Command_BotDebug(int iClient, int iArgs)
{
	g_bBotDebug = !g_bBotDebug;
	ReplyToCommand(iClient, "[BotDebug] Logging %s (Escort/Sniper/Unstuck/CarrierWatch)", g_bBotDebug ? "ON" : "OFF");
	return Plugin_Handled;
}

public Action Command_ValidateBots(int iClient, int iArgs)
{
    char szPath[PLATFORM_MAX_PATH];
    BuildPath(Path_SM, szPath, sizeof(szPath), "configs/bot_rosters.txt");
    if (!FileExists(szPath))
    {
        PrintToServer("[Validate] Configuration file not found: %s", szPath);
        return Plugin_Handled;
    }

    KeyValues hKv = new KeyValues("Teams");
    if (!hKv.ImportFromFile(szPath))
    {
        delete hKv;
        PrintToServer("[Validate] Unable to parse configuration file: %s", szPath);
        return Plugin_Handled;
    }

    if (!hKv.GotoFirstSubKey())
    {
        delete hKv;
        PrintToServer("[Validate] No teams found.");
        return Plugin_Handled;
    }

    int iMissing, iTotal;
    do
    {
        char szTeamName[64], szPlayers[256];
        hKv.GetSectionName(szTeamName, sizeof(szTeamName));
        hKv.GetString("players", szPlayers, sizeof(szPlayers));

        char szPlayerNames[5][MAX_NAME_LENGTH];
        int iCount = ExplodeString(szPlayers, ",", szPlayerNames, sizeof(szPlayerNames), sizeof(szPlayerNames[]));

        for (int i = 0; i < iCount; i++)
        {
            TrimString(szPlayerNames[i]);
            if (szPlayerNames[i][0] == '\0')
                continue;

            iTotal++;
            if (!IsNameInBotDatabase(szPlayerNames[i]))
            {
                PrintToServer("[Validate] MISSING: \"%s\" (team: %s) not found in bot_info.json", szPlayerNames[i], szTeamName);
                iMissing++;
            }
        }
    }
    while (hKv.GotoNextKey());

    delete hKv;
    PrintToServer("[Validate] Done. %d/%d players checked, %d missing from bot_info.json.", iTotal, iTotal, iMissing);
    return Plugin_Handled;
}

public void OnMapStart()
{
	g_iBombRescueUserId = 0;
    g_bSpawnsValid = false;
    g_bIsCompetitive = (g_cvGameMode.IntValue == 1 && g_cvGameType.IntValue == 0);

    g_iProfileRankOffset = FindSendPropInfo("CCSPlayerResource", "m_nPersonaDataPublicLevel");
    if (g_iProfileRankOffset == -1)
    {
        LogError("Failed to find m_nPersonaDataPublicLevel offset");
    }
    
    g_iPlayerColorOffset = FindSendPropInfo("CCSPlayerResource", "m_iCompTeammateColor");
    if (g_iPlayerColorOffset == -1)
    {
        LogError("Failed to find m_iCompTeammateColor offset");
    }

    char szMap[PLATFORM_MAX_PATH];
    GetCurrentMap(szMap, sizeof(szMap));
    GetMapDisplayName(szMap, szMap, sizeof(szMap));
    ParseMapNades(szMap);

    g_bIsBombScenario = (FindEntityByClassname(-1, "func_bomb_target") != -1);
    g_bIsHostageScenario = (FindEntityByClassname(-1, "func_hostage_rescue") != -1);

    CreateTimer(1.0, Timer_CheckPlayer, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
    CreateTimer(0.1, Timer_MoveToBomb, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
    CreateTimer(0.5, Timer_PlantGate, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

    g_iPlayerResourceEntity = GetPlayerResourceEntity();
    if (g_iPlayerResourceEntity != -1)
    {
        SDKHook(g_iPlayerResourceEntity, SDKHook_ThinkPost, OnThinkPost);
    }
    else
    {
        LogError("Failed to find player resource entity");
    }

    for (int i = 1; i <= MaxClients; i++)
        if (IsClientInGame(i))
        {
            SDKHook(i, SDKHook_WeaponSwitch, OnEscapeWeaponSwitch);
            SDKHook(i, SDKHook_WeaponCanUse, OnDropWeaponCanUse);
        }

    Array_Fill(g_iPlayerColor, MaxClients + 1, -1);
}

public Action Timer_CheckPlayer(Handle hTimer, any data)
{
	int iHalfRound = g_cvMaxRounds.IntValue / 2;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i))
			continue;

		if (IsItMyChance(2.0))
		{
			FakeClientCommand(i, "+lookatweapon");
			FakeClientCommand(i, "-lookatweapon");
		}

		if (g_bDropWeapon[i] || HasIncomingDrop(i) || g_iOriginalDropRef[i] != 0)
			continue;

		bool bInBuyZone = view_as<bool>(GetEntProp(i, Prop_Send, "m_bInBuyZone"));
		if (!bInBuyZone)
			continue;

		int iAccount = GetEntProp(i, Prop_Send, "m_iAccount");
		int iTeam = GetClientTeam(i);
		int iArmor = GetEntProp(i, Prop_Data, "m_ArmorValue");
		bool bHasDefuser = view_as<bool>(GetEntProp(i, Prop_Send, "m_bHasDefuser"));
		bool bHasHelmet = view_as<bool>(GetEntProp(i, Prop_Send, "m_bHasHelmet"));
		int iPrimary = GetPlayerWeaponSlot(i, CS_SLOT_PRIMARY);

		char szCurrentWeapon[64];
		GetClientWeapon(i, szCurrentWeapon, sizeof(szCurrentWeapon));
		bool bDefaultPistol = IsDefaultPistol(szCurrentWeapon);
		
		bool bHasPrimary = IsValidEntity(iPrimary);
		int iFriendsWithPrimary = GetFriendsWithPrimary(i);

		if (g_iCurrentRound == 0 || g_iCurrentRound == iHalfRound)
		{
			int iRand = Math_GetRandomInt(1, 100);
			
			if (iRand <= 2)
				FakeClientCommand(i, "buy %s", (iTeam == CS_TEAM_CT) ? "elite" : "vest");
			else if (iRand <= 32)
				FakeClientCommand(i, "buy %s", (iTeam == CS_TEAM_CT) ? "defuser" : "p250");
			else if (iRand <= 92)
				FakeClientCommand(i, "buy vest");
			
			continue;
		}

		if (bHasPrimary || (iFriendsWithPrimary >= 1 && !bDefaultPistol))
		{
			if (iArmor < 50 || !bHasHelmet)
				FakeClientCommand(i, "buy vesthelm");

			if (iTeam == CS_TEAM_CT && !bHasDefuser)
				FakeClientCommand(i, "buy defuser");

			float fFreezeWindow = g_cvFreezeTime.FloatValue - 2.0;
			if (fFreezeWindow < 0.0)
				fFreezeWindow = 0.0;

			if (GetGameTime() - g_fRoundStart > fFreezeWindow && !g_bFreezetimeEnd)
			{
				FakeClientCommand(i, "buy smokegrenade");
				FakeClientCommand(i, "buy flashbang");
				FakeClientCommand(i, "buy flashbang");
				
				switch (Math_GetRandomInt(1, 3))
				{
					case 1: FakeClientCommand(i, "buy hegrenade");
					case 2: FakeClientCommand(i, "buy molotov");
					case 3:
					{
						FakeClientCommand(i, "buy hegrenade");
						FakeClientCommand(i, "buy molotov");
					}
				}
			}
		}
		else if (!IsTeamForcing(iTeam) && ((((iTeam == CS_TEAM_T) ? g_iAvgMoneyT : g_iAvgMoneyCT) < 3000 && iAccount > 2000 && !bHasPrimary) || iFriendsWithPrimary >= 1))
		{
			BuyEcoPistolAndGear(i, bDefaultPistol, iTeam, bHasDefuser);
		}
	}

	return Plugin_Continue;
}

void BuyEcoPistolAndGear(int iClient, bool bDefaultPistol, int iTeam, bool bHasDefuser)
{
	if (bDefaultPistol)
	{
		switch (Math_GetRandomInt(1, 5))
		{
			case 1: FakeClientCommand(iClient, "buy p250");
			case 2: FakeClientCommand(iClient, "buy tec9");
			case 3: FakeClientCommand(iClient, "buy deagle");
		}
	}
	else
	{
		switch (Math_GetRandomInt(1, 20))
		{
			case 1: FakeClientCommand(iClient, "buy vest");
			case 10: FakeClientCommand(iClient, "buy %s", (iTeam == CS_TEAM_CT && !bHasDefuser) ? "defuser" : "vest");
		}
	}
}

void CheckBomberRotation()
{
	// Find which bombsite zone the known bomb carrier is nearest to, then pull
	// idle/guarding CTs from the OTHER site toward it. Reads m_bomber directly so
	// it fires the instant any CT sees the carrier, not after radio chatter — and
	// keeps working even if that spotter dies before the callout would have gone out.
	int iBomber = -1;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i) || !IsFakeClient(i) || GetClientTeam(i) != CS_TEAM_CT)
			continue;

		int iCarrier = GetEntDataEnt2(i, g_iBomberOffset);
		if (IsValidClient(iCarrier) && IsPlayerAlive(iCarrier) && GetClientTeam(iCarrier) == CS_TEAM_T)
		{
			iBomber = iCarrier;
			break;
		}
	}

	if (iBomber == -1)
		return;

	float fBomberPos[3];
	GetClientAbsOrigin(iBomber, fBomberPos);

	// Only treat it as a site hit if the carrier is actually near a site — a carrier
	// spotted mid-map isn't committed yet and shouldn't collapse the defense.
	if (!IsNearBombsite(fBomberPos, 1400.0))
		return;

	// Live carrier sighting = strong evidence: send up to 3 responders
	RotateTeamToward(CS_TEAM_CT, fBomberPos, 3);
}

void RotateTeamToward(int iTeam, float fTargetPos[3], int iMaxMovers, bool bMarkRescueDuty = false)
{
	// Collect eligible rotators, then send only the closest iMaxMovers — the rest hold
	// their posts. One trigger pulls a couple of responders, not the whole team.
	int iCandidates[MAXPLAYERS+1];
	float fCandDist[MAXPLAYERS+1];
	int iNumCand = 0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i) || !IsFakeClient(i) || GetClientTeam(i) != iTeam)
			continue;

		// Don't pull a bot that's fighting, already close, or busy defusing/escaping
		if (GetEntData(i, g_iEnemyVisibleOffset, 1) || GetEntData(i, g_iBotNearbyEnemiesOffset, 1) != 0)
			continue;

		TaskType eTask = GetTask(i);
		if (eTask == DEFUSE_BOMB || eTask == ESCAPE_FROM_BOMB || eTask == ESCAPE_FROM_FLAMES)
			continue;

		float fDist = GetVectorDistance(g_fBotOrigin[i], fTargetPos);

		// Already near the threatened site? Stay and hold.
		if (fDist < 1200.0)
			continue;

		if (GetGameTime() < g_fBomberRotateCooldown[i])
			continue;

		iCandidates[iNumCand] = i;
		fCandDist[iNumCand] = fDist;
		iNumCand++;
	}

	int iMovers = (iNumCand < iMaxMovers) ? iNumCand : iMaxMovers;
	for (int m = 0; m < iMovers; m++)
	{
		int iBest = -1;
		float fBest = 999999.0;
		for (int c = 0; c < iNumCand; c++)
		{
			if (iCandidates[c] != -1 && fCandDist[c] < fBest)
			{
				fBest = fCandDist[c];
				iBest = c;
			}
		}
		if (iBest == -1)
			break;

		int iBot = iCandidates[iBest];
		iCandidates[iBest] = -1;

		BotMoveTo(iBot, fTargetPos, FASTEST_ROUTE);
		g_fBomberRotateCooldown[iBot] = GetGameTime() + 2.0;
		if (bMarkRescueDuty)
			g_bRescueGuardDuty[iBot] = true;
	}
}

public Action Timer_PlantGate(Handle hTimer, any data)
{
	// Re-evaluate the assignment every pass; never retain a previous rescuer.
	g_iBombRescueUserId = 0;
	if (!g_bIsBombScenario || g_bBombPlanted || !g_bFreezetimeEnd)
		return Plugin_Continue;

	CheckBomberRotation();

	// --- Loose bomb rescue: if the bomb is on the ground, make sure someone fetches it in time ---
	int iLooseC4 = FindLooseBombCached();
	if (iLooseC4 != -1)
	{
		float fBombPos[3];
		GetEntPropVector(iLooseC4, Prop_Send, "m_vecOrigin", fBombPos);

		float fRoundLeft = (g_fFreezeTimeEnd + float(GameRules_GetProp("m_iRoundTime"))) - GetGameTime();

		// Time needed to plant after pickup: travel to a site + plant time. Escalate as the round winds down.
		// Under 45s left, stop trusting the engine's organic pickup and draft the nearest T.
		if (fRoundLeft < 45.0)
		{
			int iBest = -1;
			float fBestDist = 999999.0;
			for (int i = 1; i <= MaxClients; i++)
			{
				if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_T)
					continue;

				if (IsValidEntity(GetPlayerWeaponSlot(i, CS_SLOT_C4)))
				{
					iBest = -1; // someone already has it
					break;
				}

				// Don't yank a bot mid-fight
				if (GetEntData(i, g_iBotNearbyEnemiesOffset, 1) != 0 || GetEntData(i, g_iEnemyVisibleOffset, 1))
					continue;

				float fDist = GetVectorDistance(g_fBotOrigin[i], fBombPos);
				if (fDist < fBestDist)
				{
					fBestDist = fDist;
					iBest = i;
				}
			}

			if (iBest != -1)
			{
				// MoveTo changes the native state, so retain the bomb purpose separately.
				g_iBombRescueUserId = GetClientUserId(iBest);
				BotMoveTo(iBest, fBombPos, FASTEST_ROUTE);
			}
		}

		return Plugin_Continue;
	}

	// Find the bot carrying the bomb
	int iCarrier = -1;
	int iAliveT = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_T)
			continue;

		iAliveT++;
		if (IsValidEntity(GetPlayerWeaponSlot(i, CS_SLOT_C4)))
			iCarrier = i;
	}

	if (iCarrier == -1 || !IsFakeClient(iCarrier))
		return Plugin_Continue;

	// Last T alive: no one to escort him, nothing to announce
	if (iAliveT <= 1)
		return Plugin_Continue;

	// Wander kick: the engine's plant branch silently falls through to Hunt when
	// GetClosestZone/GetRandomPositionInZone fail (nav connectivity holes) — the
	// carrier then wanders the map indefinitely despite it being plant time. If it's
	// past the engine's earliest-plant time and the carrier still isn't on the plant
	// task, re-target him at a site center with our own move.
	float fEarliestPlant = view_as<float>(LoadFromAddress(g_pTheBots + view_as<Address>(g_iEarliestPlantOffset), NumberType_Int32));
	if (GetGameTime() >= fEarliestPlant && GetTask(iCarrier) != PLANT_BOMB
		&& !GetEntData(iCarrier, g_iEnemyVisibleOffset, 1))
	{
		if (g_fCarrierNotPlantingSince == 0.0)
			g_fCarrierNotPlantingSince = GetGameTime();
		else if (GetGameTime() - g_fCarrierNotPlantingSince > 8.0 && g_iBombsiteCount > 0)
		{
			if (!g_bSpawnsValid)
				ComputeSpawnCentroids();

			int iBest = 0;
			float fBestDist = 999999.0;
			for (int z = 0; z < g_iBombsiteCount; z++)
			{
				float fDist = GetVectorDistance(g_fBotOrigin[iCarrier], g_fBombsiteCenters[z]);
				if (fDist < fBestDist)
				{
					fBestDist = fDist;
					iBest = z;
				}
			}

			BotMoveTo(iCarrier, g_fBombsiteCenters[iBest], SAFEST_ROUTE);
			g_fCarrierNotPlantingSince = 0.0; // re-arm; retries every 8s while it persists
			PrintToServer("[CarrierWatch] %N past plant time but task=%d, kicked toward site",
				iCarrier, view_as<int>(GetTask(iCarrier)));
		}
	}
	else
	{
		g_fCarrierNotPlantingSince = 0.0;
	}

	// Watchdog (diagnostic): a pre-plant carrier stationary for 20s+ outside combat is
	// pathological regardless of cause — log his task so the next occurrence identifies
	// itself. No behavior change, log-only.
	if (GetVectorDistance(g_fBotOrigin[iCarrier], g_fCarrierWatchPos) < 100.0)
	{
		if (g_fCarrierStillSince == 0.0)
		{
			g_fCarrierStillSince = GetGameTime();
			g_fCarrierWatchLastLog = g_fCarrierStillSince;
		}
		else if (!GetEntData(iCarrier, g_iEnemyVisibleOffset, 1))
		{
			float fStill = GetGameTime() - g_fCarrierStillSince;

			if (GetGameTime() - g_fCarrierWatchLastLog > 20.0)
			{
				PrintToServer("[CarrierWatch] %N stationary %.0fs pre-plant, task=%d stuck=%d pos=(%.0f %.0f %.0f)",
					iCarrier, fStill, view_as<int>(GetTask(iCarrier)),
					GetEntData(iCarrier, g_iIsStuckOffset, 1),
					g_fBotOrigin[iCarrier][0], g_fBotOrigin[iCarrier][1], g_fBotOrigin[iCarrier][2]);
				g_fCarrierWatchLastLog = GetGameTime();
			}

			// Remedy: 25s of standstill on ANY task is pathological — re-issue the move
			// to the nearest site. Catches silent path failures (no path -> no movement,
			// no stuck flag, no Wiggle -> unstuck ladder can't see it) and plant-spot
			// validation stalls alike. Worst case it re-paths to where he was headed.
			if (fStill > 25.0 && GetGameTime() >= g_fCarrierKickCooldown && g_iBombsiteCount > 0)
			{
				if (!g_bSpawnsValid)
					ComputeSpawnCentroids();

				int iBest = 0;
				float fBestDist = 999999.0;
				for (int z = 0; z < g_iBombsiteCount; z++)
				{
					float fDist = GetVectorDistance(g_fBotOrigin[iCarrier], g_fBombsiteCenters[z]);
					if (fDist < fBestDist)
					{
						fBestDist = fDist;
						iBest = z;
					}
				}

				BotMoveTo(iCarrier, g_fBombsiteCenters[iBest], SAFEST_ROUTE);
				g_fCarrierKickCooldown = GetGameTime() + 10.0;
				PrintToServer("[CarrierWatch] %N kicked toward site after %.0fs standstill", iCarrier, fStill);
			}
		}
	}
	else
	{
		g_fCarrierWatchPos = g_fBotOrigin[iCarrier];
		g_fCarrierStillSince = 0.0;
	g_fCarrierNotPlantingSince = 0.0;
	g_fLoneTZoneCooldown = 0.0;
	for (int j = 1; j <= MaxClients; j++)
		g_bRescueGuardDuty[j] = false;
	}

	// Vanilla bug: when Idle runs before IsTimeToPlantBomb, the carrier branch silently
	// falls through to the general sniper-camp logic — a sniper-rifle carrier can enter
	// an INDEFINITE hide (duration -1) near spawn and never plant, timing out the round.
	// Our AWP preference system makes sniper carriers common, so kick camping carriers
	// toward the nearest site; Idle re-runs the plant logic when the move completes.
	TaskType eCarrierTask = GetTask(iCarrier);
	if ((eCarrierTask == MOVE_TO_SNIPER_SPOT || eCarrierTask == SNIPING)
		&& !GetEntData(iCarrier, g_iEnemyVisibleOffset, 1) && g_iBombsiteCount > 0)
	{
		if (!g_bSpawnsValid)
			ComputeSpawnCentroids();

		int iBest = 0;
		float fBestDist = 999999.0;
		for (int z = 0; z < g_iBombsiteCount; z++)
		{
			float fDist = GetVectorDistance(g_fBotOrigin[iCarrier], g_fBombsiteCenters[z]);
			if (fDist < fBestDist)
			{
				fBestDist = fDist;
				iBest = z;
			}
		}

		BotMoveTo(iCarrier, g_fBombsiteCenters[iBest], FASTEST_ROUTE);

		if (g_bBotDebug)
			PrintToServer("[Escort] Carrier %N was sniper-camping, kicked toward site", iCarrier);
	}

	// Already escorted? A teammate only counts if he's close AND has line of sight
	// to the carrier — a walled-off teammate can't trade the kill.
	float fCarrierEyes[3];
	GetClientEyePosition(iCarrier, fCarrierEyes);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iCarrier || !IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_T)
			continue;

		float fMatePos[3];
		GetClientAbsOrigin(i, fMatePos); // fresh read: g_fBotOrigin is bot-only, humans escort too

		if (GetVectorDistance(g_fBotOrigin[iCarrier], fMatePos) > 700.0)
			continue;

		float fMateEyes[3];
		GetClientEyePosition(i, fMateEyes);

		if (IsPointVisible(fCarrierEyes, fMateEyes))
			return Plugin_Continue;
	}

	// Carrier is alone: broadcast "going to plant, follow me". The engine's BotFollowMeme
	// makes non-busy teammates within travel range path to him and escort. Throttled
	// engine-side (20s m_planInterval), so calling every tick is safe — it self-limits.
	if (GetGameTime() >= g_fCarrierCalloutCooldown)
	{
		Address pChatter = view_as<Address>(GetEntData(iCarrier, g_iChatterOffset));
		if (pChatter != Address_Null)
		{
			SDKCall(g_hGoingToPlant, pChatter, 0); // UNDEFINED_PLACE; FollowMeme still attaches
			g_fCarrierCalloutCooldown = GetGameTime() + 5.0;

			if (g_bBotDebug)
				PrintToServer("[Escort] Carrier %N alone, calling for follow", iCarrier);
		}

		// If the nearest teammate is far, don't keep walking deeper alone — take cover
		// nearby and let the escort close the gap. HARD-CAPPED at 2 holds per round:
		// repeated holds can chain into a full-round hide (escort stacks up without
		// LOS -> still 'alone' -> hold again, with each retreat drifting backward).
		// Clock guard at 50s leaves ample time to plant after giving up on the escort.
		float fRoundTimeLeft = (g_fFreezeTimeEnd + float(GameRules_GetProp("m_iRoundTime"))) - GetGameTime();
		if (fRoundTimeLeft > 50.0 && g_iCarrierWaitCount < 2)
		{
			float fNearest = 999999.0;
			for (int i = 1; i <= MaxClients; i++)
			{
				if (i == iCarrier || !IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_T)
					continue;

				float fMatePos[3];
				GetClientAbsOrigin(i, fMatePos);
				float fDist = GetVectorDistance(g_fBotOrigin[iCarrier], fMatePos);
				if (fDist < fNearest)
					fNearest = fDist;
			}

			if (fNearest > 1200.0 && !GetEntData(iCarrier, g_iEnemyVisibleOffset, 1))
			{
				BotTryToRetreat(iCarrier, 300.0, 2.5);
				g_iCarrierWaitCount++;

				if (g_bBotDebug)
					PrintToServer("[Escort] Carrier %N holding for escort (%d/2)", iCarrier, g_iCarrierWaitCount);
			}
		}
	}

	return Plugin_Continue;
}

public Action Timer_MoveToBomb(Handle hTimer, any data)
{
	if (!g_bBombPlanted || g_iAliveCountT != 0 || g_iAliveCountCT != 1)
		return Plugin_Continue;

	int iPlantedC4 = FindEntityByClassname(-1, "planted_c4");
	if (!IsValidEntity(iPlantedC4))
		return Plugin_Continue;

	float fC4Pos[3];
	GetEntPropVector(iPlantedC4, Prop_Send, "m_vecOrigin", fC4Pos);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_CT)
			continue;

		if (GetTask(i) == ESCAPE_FROM_BOMB || GetTask(i) == ESCAPE_FROM_FLAMES)
			continue;

		if (GetVectorDistance(g_fBotOrigin[i], fC4Pos) > 30.0)
		{
			SwitchWeapon(i, GetPlayerWeaponSlot(i, CS_SLOT_KNIFE));
			BotMoveTo(i, fC4Pos, FASTEST_ROUTE);
		}
	}

	return Plugin_Continue;
}


bool HasIncomingDrop(int client)
{
    return g_iDropPickupRef[client] != 0 || g_iIncomingDropDonor[client] != 0;
}

int DropReservationOwner(int weapon)
{
    int ref = EntIndexToEntRef(weapon);
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client) || !IsPlayerAlive(client)) continue;
        if (g_iOriginalDropRef[client] == ref || g_iDropPickupRef[client] == ref) return client;
    }
    return 0;
}

public Action OnDropWeaponCanUse(int client, int weapon)
{
    if (!IsFakeClient(client) || !IsValidEntity(weapon)) return Plugin_Continue;
    if (GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity") != -1) return Plugin_Continue;
    int owner = DropReservationOwner(weapon);
    return owner != 0 && owner != client ? Plugin_Handled : Plugin_Continue;
}

void SetDropLookAt(int donor, const float eyes[3])
{
    BotSetLookAt(donor, "Use entity", eyes, PRIORITY_HIGH, 3.0, false, 5.0, false);
    g_bDropWaitForNeutral[donor] = true;
}

bool WaitingForDropLookReset(int donor)
{
    if (!g_bDropWaitForNeutral[donor]) return false;
    // The engine starts the duration when aim arrives, not when SetLookAt is called.
    // Wait for its neutral state instead of guessing with a timer or clearing its aim.
    if (view_as<LookAtSpotState>(GetEntData(donor, g_iBotLookAtSpotStateOffset)) != NOT_LOOKING_AT_SPOT)
        return true;
    g_bDropWaitForNeutral[donor] = false;
    return false;
}

void FinishDropOrder(int donor)
{
    int receiver = g_iDropReceiver[donor];
    if (receiver > 0 && receiver <= MaxClients && g_iIncomingDropDonor[receiver] == donor)
        g_iIncomingDropDonor[receiver] = 0;
    g_bDropWeapon[donor] = false;
    g_bCheapDrop[donor] = false;
    g_iCheapStage[donor] = 0;
    g_iDropReceiver[donor] = -1;
}

void ClearDropClaims(int client)
{
    FinishDropOrder(client);
    g_bDropWaitForNeutral[client] = false;
    g_iDropPickupRef[client] = 0;
    g_iOriginalDropRef[client] = 0;
    g_iCheapBoughtRef[client] = 0;
    g_iIncomingDropDonor[client] = 0;
    for (int donor = 1; donor <= MaxClients; donor++)
        if (g_iDropReceiver[donor] == client) FinishDropOrder(donor);
}

bool CanReachDrop(int client, int weapon, float radius)
{
    float pos[3], origin[3], eyes[3];
    GetClientAbsOrigin(client, origin);
    GetClientEyePosition(client, eyes);
    GetEntPropVector(weapon, Prop_Send, "m_vecOrigin", pos);
    return GetVectorDistance(origin, pos) <= radius && IsPointVisible(eyes, pos);
}

void TryCollectReservedDrop(int client, int weapon, bool recoverOriginal = false)
{
    if (!IsFakeClient(client)) return;
    int current = GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY);
    if (IsValidEntity(current) && (!recoverOriginal || EntIndexToEntRef(current) != g_iCheapBoughtRef[client])) return;
    if (HasLiveCombatEnemy(client) || GetTask(client) == PLANT_BOMB || GetTask(client) == DEFUSE_BOMB
        || IsBombEscapeCommitted(client) || ShouldPrioritizeBombOverWeapons(client)) return;
    if (CanReachDrop(client, weapon, 72.0))
    {
        // A cancelled purchase may still be holding the temporary cheap gun.
        if (IsValidEntity(current))
        {
            CS_DropWeapon(client, current, false);
            if (IsValidEntity(GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY))) return;
        }
        // Equip this existing nearby entity: no spawning, duplication or remote pickup.
        EquipPlayerWeapon(client, weapon);
        if (GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY) == weapon) SwitchWeapon(client, weapon);
    }
    else if (g_bFreezetimeEnd && CanReachDrop(client, weapon, 256.0))
    {
        float pos[3];
        GetEntPropVector(weapon, Prop_Send, "m_vecOrigin", pos);
        if (NavMesh_GetNearestArea(pos, false, 50.0, false, true) != INVALID_NAV_AREA)
            BotMoveTo(client, pos, FASTEST_ROUTE);
    }
}

void ClaimReceiverWeapon(int receiver, int weapon)
{
    g_iDropPickupRef[receiver] = EntIndexToEntRef(weapon);
    g_iIncomingDropDonor[receiver] = 0;
}

bool ProcessDropClaims()
{
    bool pending = false;
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsValidClient(client) || !IsPlayerAlive(client))
        {
            ClearDropClaims(client);
            continue;
        }
        int donor = g_iIncomingDropDonor[client];
        if (donor != 0 && (!IsValidClient(donor) || !IsPlayerAlive(donor)
            || !g_bDropWeapon[donor] || g_iDropReceiver[donor] != client))
            g_iIncomingDropDonor[client] = 0;
        if (g_iDropPickupRef[client] != 0)
        {
            int weapon = EntRefToEntIndex(g_iDropPickupRef[client]);
            int primary = GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY);
            if (IsValidEntity(primary))
            {
                // Any acquired primary satisfies the receiver's need; release the spare.
                g_bHasGottenDrop[client] = true;
                g_iDropPickupRef[client] = 0;
            }
            else if (!IsValidEntity(weapon) || GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity") != -1)
                g_iDropPickupRef[client] = 0;
            else
            {
                // Keep this delivery pending while the weapon exists on the floor.
                // Distance and elapsed time must not authorize a replacement purchase.
                TryCollectReservedDrop(client, weapon);
                if (GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY) == weapon)
                {
                    g_bHasGottenDrop[client] = true;
                    g_iDropPickupRef[client] = 0;
                }
            }
        }
        if (g_iOriginalDropRef[client] != 0)
        {
            int weapon = EntRefToEntIndex(g_iOriginalDropRef[client]);
            if (!IsValidEntity(weapon)) g_iOriginalDropRef[client] = 0;
            else
            {
                int owner = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
                bool recovering = !g_bDropWeapon[client] || g_iCheapStage[client] == 4;
                if (owner == client && recovering) g_iOriginalDropRef[client] = 0;
                else if (owner != -1 && owner != client) g_iOriginalDropRef[client] = 0;
                else if (recovering && owner == -1)
                {
                    if (!g_bFreezetimeEnd) g_fOriginalDropDeadline[client] = now + 8.0;
                    TryCollectReservedDrop(client, weapon, true);
                    if (GetPlayerWeaponSlot(client, CS_SLOT_PRIMARY) == weapon
                        || now >= g_fOriginalDropDeadline[client]) g_iOriginalDropRef[client] = 0;
                }
            }
            if (g_iOriginalDropRef[client] == 0)
            {
                g_iCheapBoughtRef[client] = 0;
                if (g_iCheapStage[client] == 4) FinishDropOrder(client);
            }
        }
        if (HasIncomingDrop(client) || g_iOriginalDropRef[client] != 0) pending = true;
    }
    return pending;
}

int FindNearbyDropForReceiver(int client)
{
    int weapon = -1, best = -1;
    float origin[3], pos[3], bestDistance = 73.0;
    GetClientAbsOrigin(client, origin);
    while ((weapon = FindEntityByClassname(weapon, "weapon_*")) != -1)
    {
        if (!HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
            || GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity") != -1
            || DropReservationOwner(weapon) != 0) continue;
        if (eItems_GetWeaponSlotByDefIndex(GetWeaponDefAliased(weapon)) != CS_SLOT_PRIMARY) continue;
        if (!CanReachDrop(client, weapon, 72.0)) continue;
        GetEntPropVector(weapon, Prop_Send, "m_vecOrigin", pos);
        float distance = GetVectorDistance(origin, pos);
        if (distance < bestDistance) { best = weapon; bestDistance = distance; }
    }
    return best;
}

public Action Timer_DropWeapons(Handle hTimer, any data)
{
    if (GetGameTime() - g_fRoundStart <= 3.0)
        return Plugin_Continue;

    bool pendingClaims = ProcessDropClaims();
    if (g_bFreezetimeEnd)
    {
        if (pendingClaims) return Plugin_Continue;
        g_hDropWeaponsTimer = null;
        return Plugin_Stop;
    }

    ArrayList aBotsT = new ArrayList(2);
    ArrayList aBotsCT = new ArrayList(2);

    for (int iClient = 1; iClient <= MaxClients; iClient++)
    {
        if (!IsValidClient(iClient) || !IsFakeClient(iClient) || !IsPlayerAlive(iClient) || g_bDropWeapon[iClient] || WaitingForDropLookReset(iClient))
            continue;

        if (g_iOriginalDropRef[iClient] != 0) continue;
        g_bCheapDrop[iClient] = false;
        int iPrimaryWeapon = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
        if (!IsValidEntity(iPrimaryWeapon))
            continue;

        int iDefIndex = GetWeaponDefAliased(iPrimaryWeapon);
        CSWeaponID eWeaponID = CS_ItemDefIndexToID(iDefIndex);
        if (eWeaponID == CSWeapon_NONE)
            continue;

        int iMoney = GetEntProp(iClient, Prop_Send, "m_iAccount");
        int iWeaponPrice = CS_GetWeaponPrice(iClient, eWeaponID);
        if (iMoney < iWeaponPrice)
            continue;

        GetEntityClassname(iPrimaryWeapon, g_szPreviousBuy[iClient], sizeof(g_szPreviousBuy[]));
        ReplaceString(g_szPreviousBuy[iClient], sizeof(g_szPreviousBuy[]), "weapon_", "");

        int iEntry[2];
        iEntry[0] = iClient;
        iEntry[1] = iMoney;

        int iTeam = GetClientTeam(iClient);
        if (iTeam == CS_TEAM_T)
            aBotsT.PushArray(iEntry);
        else if (iTeam == CS_TEAM_CT)
            aBotsCT.PushArray(iEntry);
    }

    SortADTArrayCustom(aBotsT, Sort_BotMoneyDesc);
    SortADTArrayCustom(aBotsCT, Sort_BotMoneyDesc);

    bool bNeedDropT, bNeedDropCT;
    AssignDrops(aBotsT, aBotsCT, bNeedDropT, bNeedDropCT);

    if (bNeedDropT)
        CollectCheapDroppers(aBotsT, CS_TEAM_T);

    if (bNeedDropCT)
        CollectCheapDroppers(aBotsCT, CS_TEAM_CT);

    if ((bNeedDropT && aBotsT.Length > 0) || (bNeedDropCT && aBotsCT.Length > 0))
        AssignDrops(aBotsT, aBotsCT, bNeedDropT, bNeedDropCT);

    delete aBotsT;
    delete aBotsCT;

    // Force-buy pistol top-up: the engine only rolls a pistol upgrade 33% of the time
    // above $1000, and executes it AFTER armor — so force-buying bots routinely end up
    // on default pistols with money left over. Once the engine's buying has settled,
    // upgrade any bot still on his stock pistol with no primary and no incoming drop.
    for (int iClient = 1; iClient <= MaxClients; iClient++)
    {
        if (!IsValidClient(iClient) || !IsFakeClient(iClient) || !IsPlayerAlive(iClient))
            continue;

        if (g_bPistolUpgradeDone[iClient] || g_bHasGottenDrop[iClient] || HasIncomingDrop(iClient))
            continue;

        if (!GetEntProp(iClient, Prop_Send, "m_bInBuyZone"))
            continue;

        if (IsValidEntity(GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY)))
            continue;

        int iPistol = GetPlayerWeaponSlot(iClient, CS_SLOT_SECONDARY);
        if (!IsValidEntity(iPistol))
            continue;

        int iPistolDef = GetEntProp(iPistol, Prop_Send, "m_iItemDefinitionIndex");
        if (iPistolDef != DEFIDX_GLOCK && iPistolDef != DEFIDX_P2000 && iPistolDef != DEFIDX_USPS)
            continue; // already upgraded

        int iMoney = GetEntProp(iClient, Prop_Send, "m_iAccount");
        bool bIsT = (GetClientTeam(iClient) == CS_TEAM_T);

        if (iMoney >= 700)
            FakeClientCommand(iClient, "buy deagle");
        else if (iMoney >= 500)
            FakeClientCommand(iClient, bIsT ? "buy tec9" : "buy fn57");
        else if (iMoney >= 300)
            FakeClientCommand(iClient, "buy p250");
        else
            continue;

        g_bPistolUpgradeDone[iClient] = true;
    }

    return Plugin_Continue;
}

void AssignDrops(ArrayList aBotsT, ArrayList aBotsCT, bool &bNeedDropT, bool &bNeedDropCT)
{
    bNeedDropT = false;
    bNeedDropCT = false;

    for (int iClient = 1; iClient <= MaxClients; iClient++)
    {
        if (!IsValidClient(iClient) || !IsPlayerAlive(iClient) || g_bHasGottenDrop[iClient] || HasIncomingDrop(iClient) || g_iOriginalDropRef[iClient] != 0)
            continue;

        if (!GetEntProp(iClient, Prop_Send, "m_bInBuyZone"))
            continue;

        int iPrimaryWeapon = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
        int iMoney = GetEntProp(iClient, Prop_Send, "m_iAccount");
        int iTeam = GetClientTeam(iClient);

        if (IsValidEntity(iPrimaryWeapon) || iMoney >= 3000)
            continue;

        if (iTeam != CS_TEAM_T && iTeam != CS_TEAM_CT) continue;
        int floorWeapon = FindNearbyDropForReceiver(iClient);
        if (floorWeapon != -1)
        {
            ClaimReceiverWeapon(iClient, floorWeapon);
            TryCollectReservedDrop(iClient, floorWeapon);
            if (GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY) == floorWeapon)
            {
                g_bHasGottenDrop[iClient] = true;
                g_iDropPickupRef[iClient] = 0;
            }
            continue;
        }
        ArrayList aTeamBots = (iTeam == CS_TEAM_T) ? aBotsT : aBotsCT;
        
        if (aTeamBots.Length == 0)
        {
            if (iTeam == CS_TEAM_T)
                bNeedDropT = true;
            else
                bNeedDropCT = true;

            continue;
        }

        int iEntry[2];
        aTeamBots.GetArray(0, iEntry, 2);
        int iDropBot = iEntry[0];
        aTeamBots.Erase(0);

        g_bDropWeapon[iDropBot] = true;
        g_iDropReceiver[iDropBot] = iClient;
        g_iIncomingDropDonor[iClient] = iDropBot;

        if (g_bCheapDrop[iDropBot])
        {
            // Cheap flow is staged: buy first, settle the deploy, THEN aim and toss.
            g_iCheapStage[iDropBot] = 1;
            g_fCheapStageTime[iDropBot] = GetGameTime();
        }
        else
        {
            // Direct drop of own weapon: aim now, toss on LOOK_AT_SPOT
            float fEyePos[3];
            GetClientEyePosition(iClient, fEyePos);
            SetDropLookAt(iDropBot, fEyePos);
            g_fDirectDropAimTime[iDropBot] = GetGameTime();
        }
    }
}

void CollectCheapDroppers(ArrayList aTeamBots, int iTeam)
{
    aTeamBots.Clear();

    CSWeaponID eRifle = (iTeam == CS_TEAM_T) ? CSWeapon_GALILAR : CSWeapon_FAMAS;
    CSWeaponID eSMG = (iTeam == CS_TEAM_T) ? CSWeapon_MAC10 : CSWeapon_MP9;

    for (int iClient = 1; iClient <= MaxClients; iClient++)
    {
        if (!IsValidClient(iClient) || !IsFakeClient(iClient) || !IsPlayerAlive(iClient) || g_bDropWeapon[iClient] || WaitingForDropLookReset(iClient))
            continue;

        if (GetClientTeam(iClient) != iTeam || g_iOriginalDropRef[iClient] != 0)
            continue;

        int iPrimaryWeapon = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
        if (!IsValidEntity(iPrimaryWeapon))
            continue;

        int iMoney = GetEntProp(iClient, Prop_Send, "m_iAccount");

        if (iMoney >= CS_GetWeaponPrice(iClient, eRifle))
        {
            strcopy(g_szPreviousBuy[iClient], sizeof(g_szPreviousBuy[]), (iTeam == CS_TEAM_T) ? "galilar" : "famas");
            g_iCheapDefIndex[iClient] = (iTeam == CS_TEAM_T) ? DEFIDX_GALIL : DEFIDX_FAMAS;
        }
        else if (iMoney >= CS_GetWeaponPrice(iClient, eSMG))
        {
            strcopy(g_szPreviousBuy[iClient], sizeof(g_szPreviousBuy[]), (iTeam == CS_TEAM_T) ? "mac10" : "mp9");
            g_iCheapDefIndex[iClient] = (iTeam == CS_TEAM_T) ? DEFIDX_MAC10 : DEFIDX_MP9;
        }
        else
            continue;

        g_bCheapDrop[iClient] = true;

        int iEntry[2];
        iEntry[0] = iClient;
        iEntry[1] = iMoney;
        aTeamBots.PushArray(iEntry);
    }

    SortADTArrayCustom(aTeamBots, Sort_BotMoneyDesc);
}

public void OnMapEnd()
{
	if (g_iPlayerResourceEntity != -1 && IsValidEntity(g_iPlayerResourceEntity))
		SDKUnhook(g_iPlayerResourceEntity, SDKHook_ThinkPost, OnThinkPost);

	g_iPlayerResourceEntity = -1;
	g_hDropWeaponsTimer = null;
	g_hBombEscapeTimer = null;
}

public void OnClientPutInServer(int iClient)
{
	SDKHook(iClient, SDKHook_WeaponSwitch, OnEscapeWeaponSwitch);
	SDKHook(iClient, SDKHook_WeaponEquipPost, OnWeaponEquipPost);
	SDKHook(iClient, SDKHook_WeaponDropPost, OnWeaponDropPost);
	SDKHook(iClient, SDKHook_WeaponCanUse, OnDropWeaponCanUse);
}

// Native bomb escape requests the knife every update. Keep a usable gun out
// during combat so repeated switches cannot keep restarting its deploy animation.
public Action OnEscapeWeaponSwitch(int iClient, int iWeapon)
{
    // Also cover native grenade selection, not just plugin-initiated throws.
    if (IsFakeClient(iClient) && IsPlayerAlive(iClient) && GetEntProp(iClient, Prop_Send, "m_bIsScoped")
        && IsValidEntity(iWeapon) && eItems_GetWeaponSlotByDefIndex(GetWeaponDefAliased(iWeapon)) == CS_SLOT_GRENADE)
        return Plugin_Handled;

	if (!IsFakeClient(iClient) || !IsPlayerAlive(iClient) || !IsBombEscapeCommitted(iClient)
		|| GetTask(iClient) == ESCAPE_FROM_FLAMES || iWeapon != GetPlayerWeaponSlot(iClient, CS_SLOT_KNIFE))
		return Plugin_Continue;
	int iEnemy = BotGetEnemy(iClient);
	if (!IsValidClient(iEnemy) || !IsPlayerAlive(iEnemy)) return Plugin_Continue;
	int iActive = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (!IsValidEntity(iActive) || (iActive != GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY)
		&& iActive != GetPlayerWeaponSlot(iClient, CS_SLOT_SECONDARY))) return Plugin_Continue;
	// Permit a knife fallback when the active gun is completely out of ammunition.
	if (GetEntProp(iActive, Prop_Send, "m_iClip1") > 0) return Plugin_Handled;
	if (HasEntProp(iActive, Prop_Send, "m_iPrimaryReserveAmmoCount"))
	{
		if (GetEntProp(iActive, Prop_Send, "m_iPrimaryReserveAmmoCount") > 0) return Plugin_Handled;
	}
	else
	{
		int iAmmoType = GetEntProp(iActive, Prop_Send, "m_iPrimaryAmmoType");
		if (iAmmoType >= 0 && GetEntProp(iClient, Prop_Send, "m_iAmmo", _, iAmmoType) > 0) return Plugin_Handled;
	}
	return Plugin_Continue;
}

void UpdateBombEscapeWeapon(int iClient)
{
	int iEnemy = BotGetEnemy(iClient);
	int iActive = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (IsValidClient(iEnemy) && IsPlayerAlive(iEnemy))
	{
		if (!IsValidEntity(iActive) || (iActive != GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY)
			&& iActive != GetPlayerWeaponSlot(iClient, CS_SLOT_SECONDARY)))
			BotEquipBestWeapon(iClient, true);
	}
	else if (g_iBombEscapeDecision[iClient] == 1)
	{
		int iKnife = GetPlayerWeaponSlot(iClient, CS_SLOT_KNIFE);
		if (IsValidEntity(iKnife) && iActive != iKnife) SwitchWeapon(iClient, iKnife);
	}
}

public void OnWeaponEquipPost(int iClient, int iWeapon)
{
    SyncNativeWeaponPreference(iClient, false, true);
	if (!IsFakeClient(iClient) || !IsValidEntity(iWeapon) || g_bAWPPrefInjected[iClient])
		return;

	int iDefIndex = GetWeaponDefAliased(iWeapon);
	if (iDefIndex != DEFIDX_AWP)
		return;

	InjectAWPPreference(iClient);
}

public void OnWeaponDropPost(int iClient, int iWeapon)
{
    SyncNativeWeaponPreference(iClient, true);
	if (!IsFakeClient(iClient) || !g_bAWPPrefInjected[iClient] || !IsValidEntity(iWeapon))
		return;

	int iDefIndex = GetWeaponDefAliased(iWeapon);
	if (iDefIndex != DEFIDX_AWP)
		return;

	RestoreWeaponPreference(iClient);
}

void InjectAWPPreference(int iClient)
{
	Address pProfile = view_as<Address>(GetEntData(iClient, g_iBotProfileOffset));
	if (pProfile == Address_Null)
		return;

	int iCount = LoadFromAddress(pProfile + view_as<Address>(0x40), NumberType_Int32);
	if (iCount < 0 || iCount > 16)
		return;

	// Already an AWPer by profile? Don't touch it
	for (int i = 0; i < iCount; i++)
	{
		if (LoadFromAddress(pProfile + view_as<Address>(0x20 + i * 2), NumberType_Int16) == DEFIDX_AWP)
			return;
	}

	SyncNativeWeaponPreference(iClient, true);
	// Save canonical IDs so restoration cannot resurrect a stale variant.
	// Save the preference block (array 0x20-0x3F + count 0x40) as 9 dwords
	for (int i = 0; i < 9; i++)
		g_iSavedWeaponPrefs[iClient][i] = LoadFromAddress(pProfile + view_as<Address>(0x20 + i * 4), NumberType_Int32);

	// Shift entries up one slot and prepend the AWP
	int iNewCount = (iCount < 16) ? iCount + 1 : 16;
	for (int i = iNewCount - 1; i >= 1; i--)
	{
		int iVal = LoadFromAddress(pProfile + view_as<Address>(0x20 + (i - 1) * 2), NumberType_Int16);
		StoreToAddress(pProfile + view_as<Address>(0x20 + i * 2), iVal, NumberType_Int16);
	}
	StoreToAddress(pProfile + view_as<Address>(0x20), DEFIDX_AWP, NumberType_Int16);
	StoreToAddress(pProfile + view_as<Address>(0x40), iNewCount, NumberType_Int32);

	g_bAWPPrefInjected[iClient] = true;
    SyncNativeWeaponPreference(iClient, false, true);
}

void RestoreWeaponPreference(int iClient)
{
	if (!g_bAWPPrefInjected[iClient])
		return;

	g_bAWPPrefInjected[iClient] = false;

	if (!IsClientInGame(iClient) || !IsFakeClient(iClient))
		return;

	Address pProfile = view_as<Address>(GetEntData(iClient, g_iBotProfileOffset));
	if (pProfile == Address_Null)
		return;

	for (int i = 0; i < 9; i++)
		StoreToAddress(pProfile + view_as<Address>(0x20 + i * 4), g_iSavedWeaponPrefs[iClient][i], NumberType_Int32);
    SyncNativeWeaponPreference(iClient, false, true);
}

public void OnClientPostAdminCheck(int iClient)
{
    if (!IsFakeClient(iClient))
    {
        char szColor[64];
        GetClientInfo(iClient, "cl_color", szColor, sizeof(szColor));
        g_iPlayerColor[iClient] = StringToInt(szColor);
        return;
    }

    g_iProfileRank[iClient] = Math_GetRandomInt(1, 40);
    g_bIsProBot[iClient] = IsBotInDatabase(iClient);

    if (g_bIsProBot[iClient])
    {
        GetBotCrosshairCode(iClient, g_szCrosshairCode[iClient], sizeof(g_szCrosshairCode[]));

        char szBotName[MAX_NAME_LENGTH];
        GetClientName(iClient, szBotName, sizeof(szBotName));

        if (IsTopBot(szBotName))
        {
            g_fLookAngleMaxAccel[iClient] = 100000.0;
            g_fReactionTime[iClient] = 0.0;
            g_fAggression[iClient] = 1.0;
        }
        else
        {
            g_fLookAngleMaxAccel[iClient] = Math_GetRandomFloat(4000.0, 7000.0);
            g_fReactionTime[iClient] = Math_GetRandomFloat(0.165, 0.325);
            g_fAggression[iClient] = Math_GetRandomFloat(0.0, 1.0);
        }
    }

    g_bUseUSP[iClient] = IsItMyChance(75.0);
    g_bUseM4A1S[iClient] = IsItMyChance(50.0);
    g_bUseCZ75[iClient] = IsItMyChance(20.0);
    g_fBotCurrentGoal[iClient][0] = 0.0;
    g_fBotCurrentGoal[iClient][1] = 0.0;
    g_fBotCurrentGoal[iClient][2] = 0.0;
    g_fBotNextRepathTime[iClient] = 0.0;
    g_eBotCurrentRoute[iClient] = DEFAULT_ROUTE;
    g_pCurrArea[iClient] = INVALID_NAV_AREA;
}

public void OnRoundPreStart(Event eEvent, const char[] szName, bool bDontBroadcast)
{
    g_iCurrentRound = GameRules_GetProp("m_totalRoundsPlayed");

    g_bForceT = false;
    g_bForceCT = false;

    int iOvertimePlaying = GameRules_GetProp("m_nOvertimePlaying");
    GamePhase eGamePhase = view_as<GamePhase>(GameRules_GetProp("m_gamePhase"));

    if (g_cvHalftime.BoolValue && eGamePhase == GAMEPHASE_PLAYING_FIRST_HALF)
    {
        int iRoundsBeforeHalftime = iOvertimePlaying ? g_cvMaxRounds.IntValue + ((2 * iOvertimePlaying - 1) * (g_cvOTMaxRounds.IntValue / 2)) : (g_cvMaxRounds.IntValue / 2);
        if (iRoundsBeforeHalftime > 0 && g_iRoundsPlayed == iRoundsBeforeHalftime - 1)
        {
            g_bHalftimeSwitch = true;
            g_bForceT = true;
            g_bForceCT = true;
        }
    }

    if (eGamePhase != GAMEPHASE_PLAYING_FIRST_HALF)
    {
        int iNumWinsToClinch = GetNumWinsToClinch();
        if (g_iCTScore == iNumWinsToClinch - 1)
            g_bForceT = true;
        if (g_iTScore == iNumWinsToClinch - 1)
            g_bForceCT = true;
    }

    if (g_cvMaxRounds.IntValue > 0)
    {
        int iLastRound = (g_cvMaxRounds.IntValue - 1) + (iOvertimePlaying * g_cvOTMaxRounds.IntValue);
        if (g_iCurrentRound == iLastRound)
        {
            g_bForceT = true;
            g_bForceCT = true;
        }
    }
}

public void OnRoundStart(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	g_iBombRescueUserId = 0;
	g_bFreezetimeEnd = false;
	g_bBombPlanted = false;
	g_fRoundStart = GetGameTime();

	bool bIsScenario = g_bIsBombScenario || g_bIsHostageScenario;
	int iTeam = g_bIsBombScenario ? CS_TEAM_CT : CS_TEAM_T;
	int iOppositeTeam = g_bIsBombScenario ? CS_TEAM_T : CS_TEAM_CT;

	for (int i = 1; i <= MaxClients; i++)
	{
		ClearDropClaims(i);
        g_iNativePrefWeaponDef[i] = -1; // Profile may have been reset in place.
		g_bHasGottenDrop[i] = false;

		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i))
			continue;

		if (g_bAWPPrefInjected[i])
		{
			int iPrimary = GetPlayerWeaponSlot(i, CS_SLOT_PRIMARY);
			if (!IsValidEntity(iPrimary) || GetWeaponDefAliased(iPrimary) != DEFIDX_AWP)
				RestoreWeaponPreference(i);
		}

		g_bUncrouch[i] = IsItMyChance(50.0);
		g_bDontSwitch[i] = false;
		g_bDropWeapon[i] = false;
		g_bCheapDrop[i] = false;
		g_iCheapStage[i] = 0;
		g_iAWPIntentRef[i] = 0;
		g_bReloadRetreatActive[i] = false;
		g_bThrowGrenade[i] = false;
		g_bNadeResolved[i] = false;

		g_iTarget[i] = -1;
		g_iPrevTarget[i] = -1;
		g_iDoingSmokeNum[i] = -1;
		g_fNadeArrivedTimestamp[i] = 0.0;
		g_iDropReceiver[i] = -1;

		g_fShootTimestamp[i] = 0.0;
		g_fThrowNadeTimestamp[i] = 0.0;
		g_fCrouchTimestamp[i] = 0.0;
		g_fSniperRetreatCooldown[i] = 0.0;
		g_fReloadRetreatCooldown[i] = 0.0;
		g_fLooseBombMoveCooldown[i] = 0.0;
		g_fBomberRotateCooldown[i] = 0.0;
		ResetBombEscape(i);
		g_fMildBlindUntil[i] = 0.0;
		g_bBlindSwapped[i] = false;

		if (bIsScenario)
		{
			int iClientTeam = GetClientTeam(i);

			if (iClientTeam == iTeam)
				SetEntData(i, g_iBotMoraleOffset, -3);
			else if (g_bHalftimeSwitch && iClientTeam == iOppositeTeam)
				SetEntData(i, g_iBotMoraleOffset, 1);
		}
	}

	g_bHalftimeSwitch = false;
	g_fCarrierCalloutCooldown = 0.0;
	g_iCarrierWaitCount = 0;
	g_fCarrierStillSince = 0.0;

	g_iAvgMoneyT = GetTeamAverageMoney(CS_TEAM_T);
	g_iAvgMoneyCT = GetTeamAverageMoney(CS_TEAM_CT);


	if (g_bIsCompetitive)
	{
		delete g_hDropWeaponsTimer;
		g_hDropWeaponsTimer = CreateTimer(0.5, Timer_DropWeapons, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
	}
}

public void OnRoundEnd(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	EndBombEscape();
    int iEnt = -1;
    
    while ((iEnt = FindEntityByClassname(iEnt, "cs_team_manager")) != -1)
    {
        int iTeamNum = GetEntProp(iEnt, Prop_Send, "m_iTeamNum");
        int iScore = GetEntProp(iEnt, Prop_Send, "m_scoreTotal");

        if (iTeamNum == CS_TEAM_CT)
            g_iCTScore = iScore;
        else if (iTeamNum == CS_TEAM_T)
            g_iTScore = iScore;
    }
    
    g_iRoundsPlayed = GameRules_GetProp("m_totalRoundsPlayed");
}

public Action Timer_RushSpread(Handle hTimer, any data)
{
	// Defending-team early rushes all target the enemy spawn (cs_bot_hunt.cpp: first 45s,
	// Hunt goal = random enemy spawn point), and identical costs line the rushers up in a
	// conga. Give each rusher a personal via-point between the spawns with lateral spread:
	// MoveTo completes there -> Idle -> Hunt re-rolls the spawn rush -> same endpoint,
	// different corridors. Bots that took guard/camp tasks are untouched (they're not on
	// SEEK_AND_DESTROY).
	if (!g_bSpawnsValid)
		ComputeSpawnCentroids();
	if (!g_bSpawnsValid)
		return Plugin_Stop;

	int iDefTeam = g_bIsBombScenario ? CS_TEAM_CT : CS_TEAM_T;
	float fOwn[3], fEnemy[3];
	if (iDefTeam == CS_TEAM_CT)
	{
		Array_Copy(g_fCTSpawnCentroid, fOwn, 3);
		Array_Copy(g_fTSpawnCentroid, fEnemy, 3);
	}
	else
	{
		Array_Copy(g_fTSpawnCentroid, fOwn, 3);
		Array_Copy(g_fCTSpawnCentroid, fEnemy, 3);
	}

	float fAxis[3], fPerp[3];
	MakeVectorFromPoints(fOwn, fEnemy, fAxis);
	float fSpawnDist = GetVectorLength(fAxis);
	if (fSpawnDist < 1000.0)
		return Plugin_Stop;

	NormalizeVector(fAxis, fAxis);
	fPerp[0] = -fAxis[1];
	fPerp[1] = fAxis[0];
	fPerp[2] = 0.0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != iDefTeam)
			continue;

		if (GetTask(i) != SEEK_AND_DESTROY)
			continue;

		if (!IsItMyChance(70.0))
			continue;

		// Try a few candidate via-points: 35-65% along the spawn axis, up to ±35% lateral
		for (int iTry = 0; iTry < 6; iTry++)
		{
			float fFrac = Math_GetRandomFloat(0.35, 0.65);
			float fSide = Math_GetRandomFloat(-0.35, 0.35);

			float fPoint[3];
			fPoint[0] = fOwn[0] + fAxis[0] * fSpawnDist * fFrac + fPerp[0] * fSpawnDist * fSide;
			fPoint[1] = fOwn[1] + fAxis[1] * fSpawnDist * fFrac + fPerp[1] * fSpawnDist * fSide;
			fPoint[2] = fOwn[2] + fAxis[2] * fSpawnDist * fFrac;

			CNavArea pArea = NavMesh_GetNearestArea(fPoint, false, 600.0, false, true);
			if (pArea == INVALID_NAV_AREA)
				continue;

			float fCenter[3];
			if (!pArea.GetCenter(fCenter))
				continue;

			BotMoveTo(i, fCenter, FASTEST_ROUTE);
			break;
		}
	}

	return Plugin_Stop;
}

void ComputeSpawnCentroids()
{
	float fSum[3];
	int iEnt = -1, iCount = 0;
	while ((iEnt = FindEntityByClassname(iEnt, "info_player_terrorist")) != -1)
	{
		float fPos[3];
		GetEntPropVector(iEnt, Prop_Data, "m_vecAbsOrigin", fPos);
		AddVectors(fSum, fPos, fSum);
		iCount++;
	}
	if (iCount == 0)
		return;
	ScaleVector(fSum, 1.0 / float(iCount));
	Array_Copy(fSum, g_fTSpawnCentroid, 3);

	fSum[0] = fSum[1] = fSum[2] = 0.0;
	iEnt = -1;
	iCount = 0;
	while ((iEnt = FindEntityByClassname(iEnt, "info_player_counterterrorist")) != -1)
	{
		float fPos[3];
		GetEntPropVector(iEnt, Prop_Data, "m_vecAbsOrigin", fPos);
		AddVectors(fSum, fPos, fSum);
		iCount++;
	}
	if (iCount == 0)
		return;
	ScaleVector(fSum, 1.0 / float(iCount));
	Array_Copy(fSum, g_fCTSpawnCentroid, 3);

	g_iBombsiteCount = 0;
	iEnt = -1;
	while ((iEnt = FindEntityByClassname(iEnt, "func_bomb_target")) != -1 && g_iBombsiteCount < 4)
	{
		float fMins[3], fMaxs[3], fOrigin[3];
		GetEntPropVector(iEnt, Prop_Data, "m_vecMins", fMins);
		GetEntPropVector(iEnt, Prop_Data, "m_vecMaxs", fMaxs);
		GetEntPropVector(iEnt, Prop_Data, "m_vecOrigin", fOrigin);

		g_fBombsiteCenters[g_iBombsiteCount][0] = fOrigin[0] + (fMins[0] + fMaxs[0]) * 0.5;
		g_fBombsiteCenters[g_iBombsiteCount][1] = fOrigin[1] + (fMins[1] + fMaxs[1]) * 0.5;
		g_fBombsiteCenters[g_iBombsiteCount][2] = fOrigin[2] + (fMins[2] + fMaxs[2]) * 0.5;
		g_iBombsiteCount++;
	}

	g_iRescueZoneCount = 0;
	iEnt = -1;
	while ((iEnt = FindEntityByClassname(iEnt, "func_hostage_rescue")) != -1 && g_iRescueZoneCount < 4)
	{
		float fMins[3], fMaxs[3], fOrigin[3];
		GetEntPropVector(iEnt, Prop_Data, "m_vecMins", fMins);
		GetEntPropVector(iEnt, Prop_Data, "m_vecMaxs", fMaxs);
		GetEntPropVector(iEnt, Prop_Data, "m_vecOrigin", fOrigin);

		g_fRescueZoneCenters[g_iRescueZoneCount][0] = fOrigin[0] + (fMins[0] + fMaxs[0]) * 0.5;
		g_fRescueZoneCenters[g_iRescueZoneCount][1] = fOrigin[1] + (fMins[1] + fMaxs[1]) * 0.5;
		g_fRescueZoneCenters[g_iRescueZoneCount][2] = fOrigin[2] + (fMins[2] + fMaxs[2]) * 0.5;
		g_iRescueZoneCount++;
	}

	g_bSpawnsValid = true;
}

bool IsNearBombsite(const float fPos[3], float fRange)
{
	for (int i = 0; i < g_iBombsiteCount; i++)
	{
		if (GetVectorDistance(fPos, g_fBombsiteCenters[i]) < fRange)
			return true;
	}
	return false;
}

public void OnFreezetimeEnd(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	g_bFreezetimeEnd = true;
	g_fFreezeTimeEnd = GetGameTime();
	UpdateAliveTeamCounts();

	if (g_bIsBombScenario || g_bIsHostageScenario)
		CreateTimer(1.0, Timer_RushSpread, _, TIMER_FLAG_NO_MAPCHANGE);

	for (int i = 1; i <= MaxClients; i++)
	{
        FinishDropOrder(i);
        g_fOriginalDropDeadline[i] = GetGameTime() + 8.0;
		g_iAWPIntentRef[i] = 0;
		g_bReloadRetreatActive[i] = false;
		g_bPistolUpgradeDone[i] = false;
		g_iDropReceiver[i] = -1;

		// Stuck/dodge state is per-life: a bot who died mid-episode would otherwise
		// respawn with g_fStuckSince still set, making the ladder consider itself
		// already engaged and jump straight to the repath stage.
		g_fStuckSince[i] = 0.0;
		g_iStuckStage[i] = 0;
		g_iStuckEpisodeCount[i] = 0;
		g_fStuckEpisodeEnd[i] = 0.0;
		g_fLastWiggle[i] = 0.0;
		g_iJumpLoopCount[i] = 0;
		g_bJumpHeld[i] = false;
		g_fSniperDodgeUntil[i] = 0.0;
	}
}

public void OnBombExploded(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	EndBombEscape();
}

public void OnBombPlanted(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	g_bBombPlanted = true;
	g_fRetakeBombDeadline = 0.0;
	for (int i = 1; i <= MaxClients; i++) g_bRetakeRouteCached[i] = false;

	// A planted bomb ends the "quiet early round" premise: collapse every bot's safe
	// time (engine semantics: safeTime = elapsed - 2, only if still in the safe period).
	// Ends knife-out jogging and noise-response dampening for uncontacted bots.
	float fElapsed = GetGameTime() - view_as<float>(LoadFromAddress(g_pTheBots + view_as<Address>(g_iRoundStartOffset), NumberType_Int32));
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i))
			continue;

		if (GetEntDataFloat(i, g_iSafeTimeOffset) > fElapsed)
			SetEntDataFloat(i, g_iSafeTimeOffset, fElapsed - 2.0);
	}

	int iPlantedC4 = FindEntityByClassname(-1, "planted_c4");
	if (IsValidEntity(iPlantedC4))
	{
		GetEntPropVector(iPlantedC4, Prop_Send, "m_vecOrigin", g_fBombPos);
		g_fRetakeBombDeadline = GetEntPropFloat(iPlantedC4, Prop_Send, "m_flC4Blow");
	}

	delete g_hBombEscapeTimer;
	g_hBombEscapeTimer = CreateTimer(0.25, Timer_BombEscape, _, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

public void OnBombDefused(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	EndBombEscape();
}

public Action Timer_BombEscape(Handle hTimer, any data)
{
	if (!g_bBombPlanted)
	{
		g_hBombEscapeTimer = null;
		return Plugin_Stop;
	}

	int iC4 = FindEntityByClassname(-1, "planted_c4");
	if (!IsValidEntity(iC4) || !GetEntProp(iC4, Prop_Send, "m_bBombTicking"))
	{
		g_hBombEscapeTimer = null; // this callback returns Stop; do not delete its handle
		EndBombEscape();
		return Plugin_Stop;
	}

	g_fRetakeBombDeadline = GetEntPropFloat(iC4, Prop_Send, "m_flC4Blow");
	float fTimeLeft = g_fRetakeBombDeadline - GetGameTime();
	if (fTimeLeft <= 0.0)
		return Plugin_Continue;

	// Is a CT actively defusing? Ts shouldn't start thinking about escape while the
	// bomb is being taken — intercepting the defuser comes first. If the defuse gets
	// aborted, escape logic resumes naturally on the next tick.
	bool bDefuseInProgress = false;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidClient(i) && IsPlayerAlive(i) && GetClientTeam(i) == CS_TEAM_CT && GetEntProp(i, Prop_Send, "m_bIsDefusing"))
		{
			bDefuseInProgress = true;
			break;
		}
	}

	// --- Defuse kit priority: if a kit carrier can make it, kitless bots yield ---
	// The engine races CTs to the bomb with zero kit awareness; a kitless bot (10s
	// defuse) claiming it over a kit teammate (5s) throws close rounds.
	if (fTimeLeft > 12.0 && !bDefuseInProgress)
	{
		float fC4Pos[3];
		GetEntPropVector(iC4, Prop_Send, "m_vecOrigin", fC4Pos);

		// Best kit carrier: any alive CT with a kit, minimal ETA
		int iKitCarrier = -1;
		float fKitETA = 999999.0;
		for (int i = 1; i <= MaxClients; i++)
		{
			if (!IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_CT)
				continue;

			if (IsBombEscapeCommitted(i) || !GetEntProp(i, Prop_Send, "m_bHasDefuser"))
				continue;

			float fRouteDistance, fETA;
			if (!GetBombTravelEstimate(i, fRouteDistance, fETA)) continue;
			if (fETA < fKitETA)
			{
				fKitETA = fETA;
				iKitCarrier = i;
			}
		}

		// Kit carrier exists and arrives with room for the 5s kit defuse
		if (iKitCarrier != -1 && fKitETA + 6.5 < fTimeLeft)
		{
			for (int i = 1; i <= MaxClients; i++)
			{
				if (i == iKitCarrier || !IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_CT)
					continue;

				if (IsBombEscapeCommitted(i))
					continue;

				TaskType eCTTask = GetTask(i);
				if (eCTTask != DEFUSE_BOMB && eCTTask != FIND_TICKING_BOMB)
					continue;

				// Never interrupt a defuse already in progress
				if (GetEntProp(i, Prop_Send, "m_bIsDefusing"))
					continue;

				if (GetEntProp(i, Prop_Send, "m_bHasDefuser"))
					continue;


				// Yield: fall back to a covering position off the bomb while the kit arrives.
				// MoveTo keeps them fully combat-capable, unlike a retreat.
				float fPos[3], fDir[3], fCoverPos[3];
				GetClientAbsOrigin(i, fPos);
				MakeVectorFromPoints(fC4Pos, fPos, fDir);
				if (GetVectorLength(fDir) < 1.0)
					continue;
				NormalizeVector(fDir, fDir);
				fCoverPos[0] = fC4Pos[0] + fDir[0] * 350.0;
				fCoverPos[1] = fC4Pos[1] + fDir[1] * 350.0;
				fCoverPos[2] = fC4Pos[2];

				BotMoveTo(i, fCoverPos, FASTEST_ROUTE);
			}

			// Get the kit carrier moving if he's a bot dawdling on something else
			if (IsFakeClient(iKitCarrier) && !GetEntData(iKitCarrier, g_iEnemyVisibleOffset, 1))
			{
				TaskType eKitTask = GetTask(iKitCarrier);
				if (eKitTask != DEFUSE_BOMB && eKitTask != FIND_TICKING_BOMB && eKitTask != ESCAPE_FROM_FLAMES)
					BotMoveTo(iKitCarrier, fC4Pos, FASTEST_ROUTE);
			}
		}
	}

	// Dynamic retake approach speed: the engine walks the last 1500 units to the site
	// whenever >15s remain — a fixed rule that wastes ~10s of clock. Replace with a
	// time budget: walking is stealth bought in seconds, affordable only when
	// timeLeft covers run-travel + defuse + margin, and worth buying in proportion
	// to how many enemies still hold the site. When the budget says no, keep the
	// engine's must-run timer topped up: its Walk() no-ops while that runs.
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_CT)
			continue;

		TaskType eApproachTask = GetTask(i);
		if (eApproachTask != DEFUSE_BOMB && eApproachTask != FIND_TICKING_BOMB)
			continue;

		float fDist, fRunTime;
		bool bHasRetakeRoute = GetBombTravelEstimate(i, fDist, fRunTime);
		float fDefuseTime = GetEntProp(i, Prop_Send, "m_bHasDefuser") ? 5.0 : 10.0;
		float fSlack = fTimeLeft - fRunTime - fDefuseTime - 3.0;

		// Stealth window scales with defenders remaining; no enemies -> no sneaking
		float fWindow = 250.0 + 175.0 * float(g_iAliveCountT);
		if (fWindow > 900.0)
			fWindow = 900.0;

		float fWalkExtraCost = fWindow * 0.0037; // walk-vs-run seconds over the window

		bool bAllowWalk = bHasRetakeRoute && g_iAliveCountT > 0 && fDist < fWindow && fSlack > fWalkExtraCost;
		if (!bAllowWalk)
		{
			// Renewed every 0.25s tick while vetoed; expires naturally when allowed
			SetEntDataFloat(i, g_iMustRunTimerOffset, 0.5);
			SetEntDataFloat(i, g_iMustRunTimerOffset + 4, GetGameTime() + 0.5);
		}
	}

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i))
			continue;

        GetClientAbsOrigin(i, g_fBotOrigin[i]);
        // A live defuse overrides even an already-committed T escape.
        if (GetClientTeam(i) == CS_TEAM_T && bDefuseInProgress)
        {
            if (IsBombEscapeCommitted(i) || GetTask(i) == ESCAPE_FROM_BOMB)
            {
                ResetBombEscape(i);
                g_bContestDefuse[i] = true;
                BotEquipBestWeapon(i, true);
                if (g_bBotDebug) PrintToServer("[Escape] %N returning to contest defuse", i);
            }
            if (g_bContestDefuse[i] && GetTask(i) != ESCAPE_FROM_FLAMES)
            {
                SetEntData(i, g_iBotTaskOffset, view_as<int>(GUARD_TICKING_BOMB));
                SetDisposition(i, ENGAGE_AND_INVESTIGATE);
                // Preserve combat; otherwise leave the old escape cover/path.
                if (!HasLiveCombatEnemy(i) && GetGameTime() >= g_fContestDefuseOrder[i])
                {
                    BotMoveTo(i, g_fBombPos, FASTEST_ROUTE);
                    BotEquipBestWeapon(i, true);
                    g_fContestDefuseOrder[i] = GetGameTime() + 0.75;
                }
                SetEntDataFloat(i, g_iMustRunTimerOffset, 0.5);
                SetEntDataFloat(i, g_iMustRunTimerOffset + 4, GetGameTime() + 0.5);
            }
            continue;
        }
        g_bContestDefuse[i] = false;
        if (IsBombEscapeCommitted(i))
		{
			MaintainBombEscape(i, fTimeLeft);
			continue;
		}

		bool bNativeEscape = GetTask(i) == ESCAPE_FROM_BOMB;
		bool bImpossibleDefuse = false;
		if (GetClientTeam(i) == CS_TEAM_CT && GetEntProp(i, Prop_Send, "m_bIsDefusing"))
		{
			// Preserve a winning stick; do not charge the full 5/10 seconds again.
			float fFinish = GetEntPropFloat(iC4, Prop_Send, "m_flDefuseCountDown");
			if (fFinish > 0.0 && fFinish <= GetEntPropFloat(iC4, Prop_Send, "m_flC4Blow"))
				continue;
			bImpossibleDefuse = true;
		}
		if (!bNativeEscape && !bImpossibleDefuse && (fTimeLeft > 20.0 || GetGameTime() < g_fEscapeNextCheck[i]))
			continue;
		g_fEscapeNextCheck[i] = GetGameTime() + 1.0 + float(i % 4) * 0.05;

		if (GetTask(i) == ESCAPE_FROM_FLAMES)
			continue;

		if (GetClientTeam(i) == CS_TEAM_CT && !bNativeEscape && !bImpossibleDefuse)
		{
			float fDefuseTime = GetEntProp(i, Prop_Send, "m_bHasDefuser") ? 5.0 : 10.0;
			float fRetakeDistance, fRetakeTime;
			bool bHasRetakeRoute = GetBombTravelEstimate(i, fRetakeDistance, fRetakeTime);
			// Missing navigation alone must not discard a winnable round. Without a
			// route, only the defuse duration itself can establish that time is up.
			if (fTimeLeft > (bHasRetakeRoute ? fRetakeTime : 0.0) + fDefuseTime + 0.5)
				continue;
		}
		else if (!bNativeEscape && !bImpossibleDefuse)
		{
			float fTravel;
			bool bHasRoute = EstimateEscapeTravel(i, 6000.0, fTravel);
			float fLeaveAt = bHasRoute ? fTravel / BOMB_ESCAPE_RUN_SPEED + 2.0 : 12.0;
			if (fLeaveAt < 5.0) fLeaveAt = 5.0;
			if (fTimeLeft > fLeaveAt)
				continue;
		}

		g_iBombEscapeDecision[i] = 1;
		g_fEscapeProgressTime[i] = GetGameTime();
		g_fEscapeProgressPos[i] = g_fBotOrigin[i];
		g_fEscapeNextOrder[i] = 0.0;
		g_bThrowGrenade[i] = false;
		g_iDoingSmokeNum[i] = -1;
		g_fSniperDodgeUntil[i] = 0.0;
		if (BotMimic_IsPlayerMimicing(i)) BotMimic_StopPlayerMimic(i);
		if (g_bBotDebug) PrintToServer("[Escape] %N committed with %.1fs remaining", i, fTimeLeft);
		MaintainBombEscape(i, fTimeLeft);
	}
	return Plugin_Continue;
}

bool HasLiveCombatEnemy(int iClient)
{
	int iEnemy = BotGetEnemy(iClient);
	return IsValidClient(iEnemy) && IsPlayerAlive(iEnemy);
}

bool IsBombEscapeCommitted(int iClient)
{
	return g_bBombPlanted && g_iBombEscapeDecision[iClient] != 0;
}

void ResetBombEscape(int iClient)
{
	g_bRetakeRouteCached[iClient] = false;
    g_bContestDefuse[iClient] = false;
    g_fContestDefuseOrder[iClient] = 0.0;
	g_iBombEscapeDecision[iClient] = 0;
	g_fEscapeNextCheck[iClient] = 0.0;
	g_fEscapeCoverCheck[iClient] = 0.0;
	g_fEscapeNextOrder[iClient] = 0.0;
	g_pEscapeExpectedState[iClient] = Address_Null;
}

void EndBombEscape()
{
	g_bBombPlanted = false;
	delete g_hBombEscapeTimer;
	for (int i = 1; i <= MaxClients; i++)
	{
		bool bCommitted = g_iBombEscapeDecision[i] != 0;
		ResetBombEscape(i);
		if (!bCommitted || !IsValidClient(i) || !IsFakeClient(i) || !IsPlayerAlive(i)) continue;
		SetEntData(i, g_iBotTaskOffset, view_as<int>(SEEK_AND_DESTROY));
		SetDisposition(i, ENGAGE_AND_INVESTIGATE);
		float fPos[3];
		GetClientAbsOrigin(i, fPos);
		// End our hold/path without another arbitrary retreat or long-lived hide.
		SDKCall(g_hBotMoveTo, i, fPos, FASTEST_ROUTE);
		BotEquipBestWeapon(i, true);
	}
}

// Physical route cost: area-center segments and ladder length, without the
// stock callback's artificial jump/crouch penalties being counted as distance.
public int BombTravelPathCost(CNavArea area, CNavArea from, CNavLadder ladder, any data)
{
	if (from == INVALID_NAV_AREA) return 0;
	float fLength;
	if (ladder != INVALID_NAV_LADDER) fLength = ladder.Length;
	else
	{
		float fFrom[3], fTo[3];
		if (!from.GetCenter(fFrom) || !area.GetCenter(fTo)) return -1;
		fLength = GetVectorDistance(fFrom, fTo);
	}
	return from.CostSoFar + RoundToCeil(fLength);
}

bool GetBombTravelEstimate(int iClient, float &fDistance, float &fSeconds)
{
	fDistance = 0.0;
	fSeconds = 0.0;
	if (!g_bBombPlanted) return false;
	float fOrigin[3];
	GetClientAbsOrigin(iClient, fOrigin);
	float fNow = GetGameTime();
	bool bMoved = GetVectorDistance(fOrigin, g_fRetakeRouteOrigin[iClient]) >= 200.0
		|| GetVectorDistance(g_fBombPos, g_fRetakeRouteBomb[iClient]) >= 32.0;
	if (!g_bRetakeRouteCached[iClient] || fNow - g_fRetakeRouteCheck[iClient] >= 1.0
		|| (bMoved && fNow - g_fRetakeRouteCheck[iClient] >= 0.25))
	{
		g_bRetakeRouteCached[iClient] = true;
		g_bRetakeRouteValid[iClient] = false;
		g_fRetakeRouteCheck[iClient] = fNow;
		g_fRetakeRouteOrigin[iClient] = fOrigin;
		g_fRetakeRouteBomb[iClient] = g_fBombPos;
		g_fRetakeRouteDistance[iClient] = 0.0;
		if (NavMesh_Exists())
		{
			CNavArea pStart = NavMesh_GetNearestArea(fOrigin);
			CNavArea pBomb = NavMesh_GetNearestArea(g_fBombPos);
			if (pStart != INVALID_NAV_AREA && pBomb != INVALID_NAV_AREA)
			{
				if (pStart == pBomb)
				{
					g_fRetakeRouteDistance[iClient] = GetVectorDistance(fOrigin, g_fBombPos);
					g_bRetakeRouteValid[iClient] = true;
				}
				else if (NavMesh_BuildPath(pStart, pBomb, g_fBombPos, BombTravelPathCost))
				{
					float fStartCenter[3], fBombCenter[3];
					if (pStart.GetCenter(fStartCenter) && pBomb.GetCenter(fBombCenter))
					{
						// Include both endpoints rather than assuming bot/bomb sit at area centers.
						g_fRetakeRouteDistance[iClient] = float(pBomb.CostSoFar)
							+ GetVectorDistance(fOrigin, fStartCenter) + GetVectorDistance(fBombCenter, g_fBombPos);
						g_bRetakeRouteValid[iClient] = true;
					}
				}
			}
		}
	}
	if (!g_bRetakeRouteValid[iClient]) return false;
	fDistance = g_fRetakeRouteDistance[iClient];
	fSeconds = fDistance / BOMB_ESCAPE_RUN_SPEED;
	return true;
}

// One bounded nav search. Costs are route estimates, not straight-line radii.
// Estimates departure timing only; native EscapeFromBomb owns the actual path.
bool EstimateEscapeTravel(int iClient, float fBudget, float &fTravel)
{
	CNavArea pStart = NavMesh_GetNearestArea(g_fBotOrigin[iClient]);
	if (pStart == INVALID_NAV_AREA || !NavMesh_Exists()) return false;
	ArrayStack hAreas = new ArrayStack();
	NavMesh_CollectSurroundingAreas(hAreas, pStart, fBudget);
	float fCenter[3], fBestCost = 999999.0;
	float fBestDistance = GetVectorDistance(g_fBotOrigin[iClient], g_fBombPos) + 50.0;
	bool bFound = false, bSafe = false;
	fTravel = 0.0;
	while (!hAreas.Empty)
	{
		CNavArea pArea = view_as<CNavArea>(hAreas.Pop());
		if (!pArea.GetCenter(fCenter)) continue;
		float fDistance = GetVectorDistance(fCenter, g_fBombPos);
		float fCost = float(pArea.CostSoFar);
		float fDirect = GetVectorDistance(g_fBotOrigin[iClient], fCenter);
		if (fCost < fDirect) fCost = fDirect;
		bool bCandidateSafe = fDistance >= BOMB_ESCAPE_GOAL_DISTANCE;
		if ((bCandidateSafe && (!bSafe || fCost < fBestCost)) || (!bSafe && !bCandidateSafe && fDistance > fBestDistance))
		{
			bFound = true;
			bSafe = bCandidateSafe;
			fBestCost = fCost;
			fBestDistance = fDistance;
			fTravel = fCost;
		}
	}
	delete hAreas;
	return bFound;
}

// Conservative straight corridor check: the selected cover must be directly
// reachable, and the complete segment must stay outside the bomb danger sphere.
bool IsSafeEscapeSegment(const float fStart[3], const float fEnd[3])
{
	float fDir[3], fBombDir[3], fNearest[3];
	MakeVectorFromPoints(fStart, fEnd, fDir);
	MakeVectorFromPoints(fStart, g_fBombPos, fBombDir);
	float fLengthSq = GetVectorDotProduct(fDir, fDir);
	float fT = fLengthSq > 0.0 ? GetVectorDotProduct(fBombDir, fDir) / fLengthSq : 0.0;
	if (fT < 0.0) fT = 0.0;
	if (fT > 1.0) fT = 1.0;
	for (int k = 0; k < 3; k++) fNearest[k] = fStart[k] + fDir[k] * fT;
	return GetVectorDistance(fNearest, g_fBombPos) >= BOMB_ESCAPE_SAFE_DISTANCE;
}

bool FindBombEscapeCover(int iClient, float fGoal[3])
{
	CNavArea pStart = NavMesh_GetNearestArea(g_fBotOrigin[iClient]);
	if (pStart == INVALID_NAV_AREA) return false;
	ArrayStack hAreas = new ArrayStack();
	NavMesh_CollectSurroundingAreas(hAreas, pStart, 600.0);
	float fCurrentDistance = GetVectorDistance(g_fBotOrigin[iClient], g_fBombPos);
	float fCenter[3], fPos[3], fBestScore = 999999.0;
	bool bFound = false, bCanGoFarther = false;
	int iEnemy = BotGetEnemy(iClient);
	bool bEnemy = IsValidClient(iEnemy) && IsPlayerAlive(iEnemy);
	float fEnemyEyes[3];
	if (bEnemy) GetClientEyePosition(iEnemy, fEnemyEyes);
	while (!hAreas.Empty)
	{
		CNavArea pArea = view_as<CNavArea>(hAreas.Pop());
		if (!pArea.GetCenter(fCenter)) continue;
		if (GetVectorDistance(fCenter, g_fBombPos) > fCurrentDistance + 150.0)
			bCanGoFarther = true;
		// Same-area spots avoid a cover route winding back through the bombsite.
		if (pArea != pStart) continue;
		ArrayStack hSpots = new ArrayStack();
		pArea.GetHidingSpots(hSpots);
		while (!hSpots.Empty)
		{
			HidingSpot spot = view_as<HidingSpot>(hSpots.Pop());
			if (!spot.HasGoodCover() || spot.IsExposed()) continue;
			spot.GetPosition(fPos);
			float fDistance = GetVectorDistance(g_fBotOrigin[iClient], fPos);
			if (fDistance > 350.0 || !IsSafeEscapeSegment(g_fBotOrigin[iClient], fPos)) continue;
			float fEyes[3], fSpotEyes[3];
			GetClientEyePosition(iClient, fEyes);
			fSpotEyes = fPos;
			fSpotEyes[2] += HalfHumanHeight;
			if (!IsPointVisible(fEyes, fSpotEyes)) continue;
			float fStart[3], fEnd[3], fMins[3] = {-16.0, -16.0, 0.0}, fMaxs[3] = {16.0, 16.0, 54.0};
			fStart = g_fBotOrigin[iClient];
			fEnd = fPos;
			fStart[2] += 2.0;
			fEnd[2] += 2.0;
			TR_TraceHullFilter(fStart, fEnd, fMins, fMaxs, MASK_PLAYERSOLID, TraceEntityFilterStuff);
			if (TR_DidHit()) continue;
			float fScore = fDistance;
			if (bEnemy && IsPointVisible(fEnemyEyes, fSpotEyes)) fScore += 500.0;
			if (fScore < fBestScore)
			{
				fBestScore = fScore;
				fGoal = fPos;
				bFound = true;
			}
		}
		delete hSpots;
	}
	delete hAreas;
	return bFound && !bCanGoFarther;
}

void MaintainBombEscape(int iClient, float fTimeLeft)
{
	// Immediate fire avoidance can temporarily take precedence; commitment survives it.
	if (GetTask(iClient) == ESCAPE_FROM_FLAMES) return;
	float fNow = GetGameTime();
	// Combat may stop, crouch, or retreat normally. Preserve escape commitment,
	// but do not replace its state or treat time spent fighting as a stalled escape.
	if (HasLiveCombatEnemy(iClient))
	{
		g_fEscapeProgressTime[iClient] = fNow;
		g_fEscapeProgressPos[iClient] = g_fBotOrigin[iClient];
		g_fEscapeNextOrder[iClient] = 0.0;
		g_pEscapeExpectedState[iClient] = Address_Null; // Re-enter running escape after combat.
		return;
	}
	bool bSafe = GetVectorDistance(g_fBotOrigin[iClient], g_fBombPos) >= BOMB_ESCAPE_SAFE_DISTANCE;
	SetEntData(iClient, g_iBotTaskOffset, view_as<int>(ESCAPE_FROM_BOMB));
	SetDisposition(iClient, OPPORTUNITY_FIRE);
	if (!bSafe)
	{
		SetEntDataFloat(iClient, g_iMustRunTimerOffset, 0.5);
		SetEntDataFloat(iClient, g_iMustRunTimerOffset + 4, fNow + 0.5);
	}
	if (fNow < g_fEscapeNextOrder[iClient]) return;
	Address pState = view_as<Address>(GetEntData(iClient, g_iBotStateOffset));
	if (bSafe && g_iBombEscapeDecision[iClient] == 2)
	{
		int iEnemy = BotGetEnemy(iClient);
		bool bEnemy = IsValidClient(iEnemy) && IsPlayerAlive(iEnemy);
		bool bNearCover = GetVectorDistance(g_fBotOrigin[iClient], g_fEscapeCoverPos[iClient]) < 350.0;
		// Allow local combat, but recover the stable position after combat or drift.
		if ((!bEnemy || !bNearCover) && (!BotIsHiding(iClient) || !bNearCover))
		{
			if (IsSafeEscapeSegment(g_fBotOrigin[iClient], g_fEscapeCoverPos[iClient]))
				SDKCall(g_hBotHide, iClient, g_fEscapeCoverPos[iClient], fTimeLeft + 0.5, true);
			else
				g_iBombEscapeDecision[iClient] = 1;
			if (!BotIsHiding(iClient)) g_iBombEscapeDecision[iClient] = 1;
			g_fEscapeNextOrder[iClient] = fNow + 1.0;
		}
		if (g_iBombEscapeDecision[iClient] == 2) return;
		g_pEscapeExpectedState[iClient] = Address_Null;
	}
	if (bSafe && fNow >= g_fEscapeCoverCheck[iClient])
	{
		g_fEscapeCoverCheck[iClient] = fNow + 2.0;
		if (FindBombEscapeCover(iClient, g_fEscapeCoverPos[iClient]))
		{
			SDKCall(g_hBotHide, iClient, g_fEscapeCoverPos[iClient], fTimeLeft + 0.5, true);
			if (BotIsHiding(iClient))
			{
				g_iBombEscapeDecision[iClient] = 2;
				BotEquipBestWeapon(iClient, true);
				g_fEscapeNextOrder[iClient] = fNow + 1.0;
				if (g_bBotDebug) PrintToServer("[Escape] %N taking nearby safe cover", iClient);
				return;
			}
		}
	}

	bool bWasHolding = g_iBombEscapeDecision[iClient] == 2;
	g_iBombEscapeDecision[iClient] = 1;
	if (GetVectorDistance(g_fBotOrigin[iClient], g_fEscapeProgressPos[iClient]) > 60.0)
	{
		g_fEscapeProgressPos[iClient] = g_fBotOrigin[iClient];
		g_fEscapeProgressTime[iClient] = fNow;
	}
	bool bStalled = fNow - g_fEscapeProgressTime[iClient] > 3.0;
	if (bWasHolding || bStalled || pState != g_pEscapeExpectedState[iClient])
	{
		// Keep the dedicated escape state. MoveTo can immediately Idle on CTs
		// during a plant, and loses the escape state's continuous path renewal.
		SDKCall(g_hEscapeFromBomb, iClient);
		g_pEscapeExpectedState[iClient] = view_as<Address>(GetEntData(iClient, g_iBotStateOffset));
		g_fEscapeNextOrder[iClient] = fNow + 1.0;
		if (bStalled || bWasHolding)
		{
			g_fEscapeProgressTime[iClient] = fNow;
			g_fEscapeProgressPos[iClient] = g_fBotOrigin[iClient];
		}
		if (g_bBotDebug) PrintToServer("[Escape] %N %s, %.1fs left", iClient, bStalled ? "retrying stalled escape" : "entering/restoring escape", fTimeLeft);
	}
}

bool FindRepathGoal(int iClient, float fGoal[3], float fBudget = 450.0)
{
	// Farthest reachable area within a short travel budget — a nearby but distinctly
	// different position, forcing a genuinely new path around whatever we're wedged on.
	// The budget widens with repeat failures: a goal that keeps routing back through
	// the same choke needs to be farther away to escape it.
	if (g_pCurrArea[iClient] == INVALID_NAV_AREA)
		return false;

	ArrayStack hStack = new ArrayStack();
	NavMesh_CollectSurroundingAreas(hStack, g_pCurrArea[iClient], fBudget);

	bool bFound = false;
	float fCenter[3], fBestDist = 150.0; // require meaningful displacement

	while (!hStack.Empty)
	{
		CNavArea pArea = view_as<CNavArea>(hStack.Pop());
		if (!pArea.GetCenter(fCenter))
			continue;

		float fDist = GetVectorDistance(g_fBotOrigin[iClient], fCenter);
		if (fDist > fBestDist)
		{
			fBestDist = fDist;
			fGoal[0] = fCenter[0];
			fGoal[1] = fCenter[1];
			fGoal[2] = fCenter[2];
			bFound = true;
		}
	}

	delete hStack;
	return bFound;
}

public void Output_PropDoorMoving(const char[] szOutput, int iCaller, int iActivator, float fDelay)
{
	// Prop doors never fire the door_moving game event (verified: both firer callsites
	// are in CBaseDoor - brush doors only), so bots are natively deaf to them. Feed the
	// same OnAudibleEvent pipeline the engine uses for brush doors: 1100u, MEDIUM,
	// non-hostile, everyone but the opener. Event ptr is unused on this path.
	if (iActivator < 1 || iActivator > MaxClients || !IsValidClient(iActivator))
		return;

	float fDoorPos[3];
	GetEntPropVector(iCaller, Prop_Data, "m_vecOrigin", fDoorPos);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iActivator || !IsValidClient(i) || !IsPlayerAlive(i) || !IsFakeClient(i))
			continue;

		BotOnAudibleEvent(i, view_as<Event>(null), iActivator, 1100.0, PRIORITY_MEDIUM, false, false, fDoorPos);
	}
}

public void OnHostageFollows(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	// A CT grabbed a hostage. While another hostage remains, the engine keeps every T
	// camped on it — the rescuer gets a free walk to the zone. Send a couple of Ts to
	// guard the rescue zone nearest to the grab.
	if (!g_bIsHostageScenario)
		return;

	if (!g_bSpawnsValid)
		ComputeSpawnCentroids();
	if (g_iRescueZoneCount == 0)
		return;

	float fGrabPos[3];
	int iRescuer = GetClientOfUserId(eEvent.GetInt("userid"));
	if (IsValidClient(iRescuer))
		GetClientAbsOrigin(iRescuer, fGrabPos);
	else
		return;

	// Zone the rescuer is most likely heading to: the one nearest the grab
	int iBest = 0;
	float fBestDist = 999999.0;
	for (int i = 0; i < g_iRescueZoneCount; i++)
	{
		float fDist = GetVectorDistance(fGrabPos, g_fRescueZoneCenters[i]);
		if (fDist < fBestDist)
		{
			fBestDist = fDist;
			iBest = i;
		}
	}

	RotateTeamToward(CS_TEAM_T, g_fRescueZoneCenters[iBest], RescueGuardQuota(), true);
}

// How many Ts should hold the rescue zone, by manpower
int RescueGuardQuota()
{
	int iAliveT = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidClient(i) && IsPlayerAlive(i) && GetClientTeam(i) == CS_TEAM_T)
			iAliveT++;
	}

	return (iAliveT >= 4) ? 2 : 1;
}

// Reinforcement + lone-T logic: runs while any hostage is being led (or one T remains)
public Action Timer_RescueGuard(Handle hTimer)
{
	if (!g_bIsHostageScenario || !g_bFreezetimeEnd)
		return Plugin_Continue;

	if (!g_bSpawnsValid)
		ComputeSpawnCentroids();
	if (g_iRescueZoneCount == 0)
		return Plugin_Continue;

	// Count alive Ts and find the lone one if applicable
	int iAliveT = 0, iLoneT = -1;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsValidClient(i) && IsPlayerAlive(i) && GetClientTeam(i) == CS_TEAM_T)
		{
			iAliveT++;
			iLoneT = i;
		}
	}
	if (iAliveT == 0)
		return Plugin_Continue;

	// Last T standing: guarding two hostage rooms is impossible, but every rescue
	// must pass the zone — camp it, regardless of whether a grab happened yet.
	if (iAliveT == 1)
	{
		if (IsFakeClient(iLoneT) && !GetEntData(iLoneT, g_iEnemyVisibleOffset, 1)
			&& GetGameTime() >= g_fLoneTZoneCooldown)
		{
			float fLonePos[3];
			GetClientAbsOrigin(iLoneT, fLonePos);

			int iNearZone = 0;
			float fNearZoneDist = 999999.0;
			for (int z = 0; z < g_iRescueZoneCount; z++)
			{
				float fZoneDist = GetVectorDistance(fLonePos, g_fRescueZoneCenters[z]);
				if (fZoneDist < fNearZoneDist)
				{
					fNearZoneDist = fZoneDist;
					iNearZone = z;
				}
			}

			if (fNearZoneDist > 400.0)
			{
				BotMoveTo(iLoneT, g_fRescueZoneCenters[iNearZone], SAFEST_ROUTE);
				g_fLoneTZoneCooldown = GetGameTime() + 6.0;
				if (g_bBotDebug)
					PrintToServer("[Escort] Last T %N falling back to rescue zone", iLoneT);
			}
		}
		return Plugin_Continue;
	}

	// Reinforcement: while a CT is actively leading a hostage, keep the guard quota
	// filled — replacements for guards that died en route.
	int iLeader = -1;
	int iHostage = -1;
	while ((iHostage = FindEntityByClassname(iHostage, "hostage_entity")) != -1)
	{
		if (GetEntProp(iHostage, Prop_Data, "m_iHealth") <= 0)
			continue;

		int iLed = GetEntPropEnt(iHostage, Prop_Send, "m_leader");
		if (iLed != -1 && IsValidClient(iLed) && IsPlayerAlive(iLed))
		{
			iLeader = iLed;
			break;
		}
	}

	if (iLeader == -1)
	{
		// No active rescue: release duty so a future grab reassigns fresh
		for (int i = 1; i <= MaxClients; i++)
			g_bRescueGuardDuty[i] = false;
		return Plugin_Continue;
	}

	int iOnDuty = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (g_bRescueGuardDuty[i] && IsValidClient(i) && IsPlayerAlive(i) && GetClientTeam(i) == CS_TEAM_T)
		{
			iOnDuty++;

			// Sticky arrival: a duty T at the zone must GUARD the zone — without this,
			// arrival drops into Idle whose hostage logic tempts him back to the rooms.
			// Set the engine's own guard task + an indefinite hide at the zone.
			if (IsFakeClient(i) && GetTask(i) != GUARD_HOSTAGE_RESCUE_ZONE
				&& !GetEntData(i, g_iEnemyVisibleOffset, 1))
			{
				float fGuardPos[3];
				GetClientAbsOrigin(i, fGuardPos);

				for (int z = 0; z < g_iRescueZoneCount; z++)
				{
					if (GetVectorDistance(fGuardPos, g_fRescueZoneCenters[z]) < 400.0)
					{
						SetEntData(i, g_iBotTaskOffset, view_as<int>(GUARD_HOSTAGE_RESCUE_ZONE));
						// Small per-guard offset so two guards don't stack on the center
						float fHidePos[3];
						fHidePos[0] = g_fRescueZoneCenters[z][0] + GetRandomFloat(-100.0, 100.0);
						fHidePos[1] = g_fRescueZoneCenters[z][1] + GetRandomFloat(-100.0, 100.0);
						fHidePos[2] = g_fRescueZoneCenters[z][2];
						SDKCall(g_hBotHide, i, fHidePos, -1.0, false);
						if (g_bBotDebug)
							PrintToServer("[Escort] %N locked onto rescue zone guard", i);
						break;
					}
				}
			}
		}
		else if (g_bRescueGuardDuty[i])
			g_bRescueGuardDuty[i] = false; // died/left: free the slot
	}

	int iQuota = RescueGuardQuota();
	if (iOnDuty < iQuota)
	{
		// Zone the rescuer is heading to: nearest to HIM now
		float fLeaderPos[3];
		GetClientAbsOrigin(iLeader, fLeaderPos);

		int iBest = 0;
		float fBestDist = 999999.0;
		for (int z = 0; z < g_iRescueZoneCount; z++)
		{
			float fDist = GetVectorDistance(fLeaderPos, g_fRescueZoneCenters[z]);
			if (fDist < fBestDist)
			{
				fBestDist = fDist;
				iBest = z;
			}
		}

		RotateTeamToward(CS_TEAM_T, g_fRescueZoneCenters[iBest], iQuota - iOnDuty, true);
		if (g_bBotDebug)
			PrintToServer("[Escort] Rescue guard reinforcement: %d on duty, quota %d", iOnDuty, iQuota);
	}

	return Plugin_Continue;
}

public void OnBombBeginPlant(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	int iPlanter = GetClientOfUserId(eEvent.GetInt("userid"));
	if (!IsValidClient(iPlanter) || !IsPlayerAlive(iPlanter))
		return;

	float fPlanterPos[3];
	GetClientAbsOrigin(iPlanter, fPlanterPos);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iPlanter || !IsValidClient(i) || !IsPlayerAlive(i) || !IsFakeClient(i) || GetClientTeam(i) == GetClientTeam(iPlanter))
			continue;

		BotOnAudibleEvent(i, eEvent, iPlanter, 1100.0, PRIORITY_HIGH, true, false, fPlanterPos);

		if (!g_bIsProBot[i] || !CanThrowNade(i) || g_bThrowGrenade[i])
			continue;

		if (GetTask(i) == ESCAPE_FROM_BOMB || GetTask(i) == ESCAPE_FROM_FLAMES || GetEntityMoveType(i) == MOVETYPE_LADDER)
			continue;

		float fEyePos[3];
		GetClientEyePosition(i, fEyePos);

		if (GetVectorDistance(fPlanterPos, fEyePos) > 1500.0)
			continue;

		if (IsPointVisible(fEyePos, fPlanterPos))
			continue;

		if (!IsItMyChance(30.0))
			continue;

		int iNades[] = {DEFIDX_MOLOTOV, DEFIDX_INCENDIARY, DEFIDX_HE};
		int iNade = FindNadeByDefIndex(i, iNades, sizeof(iNades));
		if (iNade != -1)
			ProcessGrenadeThrow(i, fPlanterPos, iNade);
	}
}

public void OnPlayerDeath(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	UpdateAliveTeamCounts();

	int iClient = GetClientOfUserId(eEvent.GetInt("userid"));
	if (iClient <= 0 || iClient > MaxClients)
		return;

	if (g_bAWPPrefInjected[iClient])
		RestoreWeaponPreference(iClient);

	// A CT just died to a T push before the plant — that death IS the site callout.
	// Prefer the carrier's position if the victim had eyes on him (most accurate threat
	// point); otherwise use the killer's position. Covers the case where the carrier
	// trails behind a wall while a teammate entry-frags the site anchor: m_bomber was
	// never set, but the death location still tells the team where the hit is going in.
	if (g_bIsBombScenario && !g_bBombPlanted && g_bFreezetimeEnd && GetClientTeam(iClient) == CS_TEAM_CT)
	{
		float fThreatPos[3];
		bool bHaveThreat = false;

		bool bCarrierConfirmed = false;

		if (IsFakeClient(iClient))
		{
			int iCarrier = GetEntDataEnt2(iClient, g_iBomberOffset);
			if (IsValidClient(iCarrier) && IsPlayerAlive(iCarrier) && GetClientTeam(iCarrier) == CS_TEAM_T)
			{
				GetClientAbsOrigin(iCarrier, fThreatPos);
				bHaveThreat = true;
				bCarrierConfirmed = true;
			}
		}

		if (!bHaveThreat)
		{
			int iAttacker = GetClientOfUserId(eEvent.GetInt("attacker"));
			if (IsValidClient(iAttacker) && iAttacker != iClient && IsPlayerAlive(iAttacker) && GetClientTeam(iAttacker) == CS_TEAM_T)
			{
				GetClientAbsOrigin(iAttacker, fThreatPos);
				bHaveThreat = true;
			}
		}

		// Gate on site context: a mid-map skirmish death is not a site hit, and shouldn't
		// pull anchors. Also require the VICTIM to have died near a site — a roamer picked
		// off in connector doesn't mean the site behind him is being taken.
		float fVictimPos[3];
		GetClientAbsOrigin(iClient, fVictimPos);

		if (bHaveThreat && IsNearBombsite(fVictimPos, 1400.0) && IsNearBombsite(fThreatPos, 1400.0))
		{
			// Death-only inference sends 2 responders; a confirmed carrier sighting sends 3
			RotateTeamToward(CS_TEAM_CT, fThreatPos, bCarrierConfirmed ? 3 : 2);
		}
	}

	if (g_bDropWeapon[iClient])
	{
		// Only release the receiver's claim if nothing was delivered yet. At cheap stage
		// 4 the weapon is ALREADY on the ground for him — releasing here made him look
		// unserved (he has no primary until he walks over), so the next assignment pass
		// dispatched a second donor and he got two cheap weapons.
		if (g_iDropReceiver[iClient] != -1 && g_iCheapStage[iClient] < 4)
			g_bHasGottenDrop[g_iDropReceiver[iClient]] = false;

		g_bDropWeapon[iClient] = false;
		g_bCheapDrop[iClient] = false;
		g_iCheapStage[iClient] = 0;

	// Intent-injection leak guard: died before reaching the AWP -> no drop event will
	// ever fire the restore, so do it here (no-op if not injected)
	if (g_iAWPIntentRef[iClient] != 0)
	{
		RestoreWeaponPreference(iClient);
		g_iAWPIntentRef[iClient] = 0;
	}
		g_iDropReceiver[iClient] = -1;
	}
}

void UpdateAliveTeamCounts()
{
	g_iAliveCountT = 0;
	g_iAliveCountCT = 0;

	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i))
			continue;

		int iTeam = GetClientTeam(i);
		if (iTeam == CS_TEAM_T)
			g_iAliveCountT++;
		else if (iTeam == CS_TEAM_CT)
			g_iAliveCountCT++;
	}
}

public void OnWeaponZoom(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	int iClient = GetClientOfUserId(eEvent.GetInt("userid"));
	
	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient) || !IsFakeClient(iClient))
		return;
	
	g_fShootTimestamp[iClient] = GetGameTime();
}

public void OnWeaponFire(Event eEvent, const char[] szName, bool bDontBroadcast)
{
	int iClient = GetClientOfUserId(eEvent.GetInt("userid"));
	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient) || !IsFakeClient(iClient))
		return;

	char szWeaponName[32];
	eEvent.GetString("weapon", szWeaponName, sizeof(szWeaponName));

	if (IsValidClient(g_iTarget[iClient]) && StrEqual(szWeaponName, "weapon_deagle"))
	{
		float fTargetLoc[3];
		GetClientAbsOrigin(g_iTarget[iClient], fTargetLoc);
		
		float fRangeToEnemy = GetVectorDistance(g_fBotOrigin[iClient], fTargetLoc);
		if (fRangeToEnemy > 100.0)
			SetEntDataFloat(iClient, g_iFireWeaponOffset, GetEntDataFloat(iClient, g_iFireWeaponOffset) + Math_GetRandomFloat(0.20, 0.40));
	}

	if ((StrEqual(szWeaponName, "weapon_awp") || StrEqual(szWeaponName, "weapon_ssg08")) && IsItMyChance(50.0))
		RequestFrame(BeginQuickSwitch, GetClientUserId(iClient));

	if (StrEqual(szWeaponName, "weapon_flashbang"))
		CreateTimer(1.1, Timer_AvoidSelfFlash, GetClientUserId(iClient));
}

public void OnThinkPost(int iEnt)
{
	SetEntDataArray(iEnt, g_iProfileRankOffset, g_iProfileRank, MAXPLAYERS + 1);
	SetEntDataArray(iEnt, g_iPlayerColorOffset, g_iPlayerColor, MAXPLAYERS + 1);

	Address pEntAddr = GetEntityAddress(iEnt);
	for (int i = 1; i <= MaxClients; i++)
		if (IsValidClient(i) && IsFakeClient(i))
			SetCrosshairCode(pEntAddr, i, g_szCrosshairCode[i]);
}

public Action CS_OnBuyCommand(int iClient, const char[] szWeapon)
{
	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient) || !IsFakeClient(iClient))
		return Plugin_Continue;

	int iTeam = GetClientTeam(iClient);
	int iAccount = GetEntProp(iClient, Prop_Send, "m_iAccount");
	int iOwnAvgMoney = (iTeam == CS_TEAM_T) ? g_iAvgMoneyT : g_iAvgMoneyCT;
	bool bIsResetRound = IsResetRound();
	bool bIsEco = !bIsResetRound && !IsTeamForcing(iTeam) && iOwnAvgMoney < 3000;
	bool bIsFullSave = bIsEco && iAccount < 2000;

	if (strcmp(szWeapon, "vest") == 0 || strcmp(szWeapon, "vesthelm") == 0 || strcmp(szWeapon, "defuser") == 0)
		return bIsFullSave ? Plugin_Handled : Plugin_Continue;

	if (strcmp(szWeapon, "molotov") == 0 || strcmp(szWeapon, "incgrenade") == 0 || strcmp(szWeapon, "decoy") == 0 ||
	    strcmp(szWeapon, "flashbang") == 0 || strcmp(szWeapon, "hegrenade") == 0 || strcmp(szWeapon, "smokegrenade") == 0)
		return bIsEco ? Plugin_Handled : Plugin_Continue;

	if (strcmp(szWeapon, "p250") == 0 || strcmp(szWeapon, "tec9") == 0 || strcmp(szWeapon, "fiveseven") == 0 ||
	    strcmp(szWeapon, "deagle") == 0 || strcmp(szWeapon, "elite") == 0 || strcmp(szWeapon, "cz75a") == 0 ||
	    strcmp(szWeapon, "hkp2000") == 0 || strcmp(szWeapon, "usp_silencer") == 0 || strcmp(szWeapon, "glock") == 0 ||
	    strcmp(szWeapon, "revolver") == 0)
		return bIsFullSave ? Plugin_Handled : Plugin_Continue;

	if (!g_bBuyingCheapDrop[iClient] && (HasIncomingDrop(iClient) || g_iOriginalDropRef[iClient] != 0))
		return Plugin_Handled;

	if (bIsEco && !g_bBuyingCheapDrop[iClient])
		return Plugin_Handled;

	if (!g_bBuyingCheapDrop[iClient] && GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY) != -1 &&
	    (strcmp(szWeapon, "galilar") == 0 || strcmp(szWeapon, "famas") == 0 || strcmp(szWeapon, "ak47") == 0 ||
	     strcmp(szWeapon, "m4a1") == 0 || strcmp(szWeapon, "ssg08") == 0 || strcmp(szWeapon, "aug") == 0 ||
	     strcmp(szWeapon, "sg556") == 0 || strcmp(szWeapon, "awp") == 0 || strcmp(szWeapon, "scar20") == 0 ||
	     strcmp(szWeapon, "g3sg1") == 0 || strcmp(szWeapon, "nova") == 0 || strcmp(szWeapon, "xm1014") == 0 ||
	     strcmp(szWeapon, "mag7") == 0 || strcmp(szWeapon, "m249") == 0 || strcmp(szWeapon, "negev") == 0 ||
	     strcmp(szWeapon, "mac10") == 0 || strcmp(szWeapon, "mp9") == 0 || strcmp(szWeapon, "mp7") == 0 ||
	     strcmp(szWeapon, "ump45") == 0 || strcmp(szWeapon, "p90") == 0 || strcmp(szWeapon, "bizon") == 0))
		return Plugin_Handled;

	int iEnemyAvgMoney = (iTeam == CS_TEAM_CT) ? g_iAvgMoneyT : g_iAvgMoneyCT;

	if ((strcmp(szWeapon, "ak47") == 0 || strcmp(szWeapon, "m4a1") == 0) && !g_bForceT && !g_bForceCT && !IsValidEntity(GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY)) && IsItMyChance(40.0) && iEnemyAvgMoney < 2500)
	{
		if (iTeam == CS_TEAM_T && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_MAC10))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_mac10", true);
			return Plugin_Changed;
		}
		else if (iTeam == CS_TEAM_CT && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_MP9))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_mp9", true);
			return Plugin_Changed;
		}
	}

	if (strcmp(szWeapon, "m4a1") == 0)
	{
		if (g_bUseM4A1S[iClient] && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_M4A1_SILENCER))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_m4a1_silencer", true);
			return Plugin_Changed;
		}

		if (IsItMyChance(5.0) && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_AUG))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_aug", true);
			return Plugin_Changed;
		}
	}

	if (strcmp(szWeapon, "mac10") == 0 && IsItMyChance(40.0) && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_GALILAR))
	{
		ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_galilar", true);
		return Plugin_Changed;
	}

	if (strcmp(szWeapon, "mp9") == 0)
	{
		if (IsItMyChance(40.0) && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_FAMAS))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_famas", true);
			return Plugin_Changed;
		}

		if (IsItMyChance(15.0) && iAccount >= CS_GetWeaponPrice(iClient, CSWeapon_UMP45))
		{
			ReplaceWeapon(iClient, CS_SLOT_PRIMARY, "weapon_ump45", true);
			return Plugin_Changed;
		}
	}

	if ((strcmp(szWeapon, "tec9") == 0 || strcmp(szWeapon, "fiveseven") == 0) && g_bUseCZ75[iClient])
	{
		ReplaceWeapon(iClient, CS_SLOT_SECONDARY, "weapon_cz75a", true);
		return Plugin_Changed;
	}

	return Plugin_Continue;
}

public MRESReturn BotCOSandSIN(DHookReturn hReturn)
{
	hReturn.Value = 0;
	return MRES_Supercede;
}

public MRESReturn CCSBot_GetPartPosition(DHookReturn hReturn, DHookParam hParams)
{
	int iPlayer = hParams.Get(1);
	int iPart = hParams.Get(2);

	int iBone = LookupBone(iPlayer, "head_0");
	if (iBone < 0 || iPart != 2)
		return MRES_Ignored;

	float fHeadPos[3], fUnused[3];
	GetBonePosition(iPlayer, iBone, fHeadPos, fUnused);
	fHeadPos[2] += 4.0;

	hReturn.SetVector(fHeadPos);
	return MRES_Override;
}

public MRESReturn CCSBot_OnAudibleEvent(int iBot, DHookParam hParams)
{
	if (hParams == null || hParams.IsNull(2))
		return MRES_Ignored;

	int iClient = hParams.Get(2);
	if (!IsValidClient(iClient) || GetClientTeam(iBot) == GetClientTeam(iClient))
		return MRES_Ignored;

	Address pActualOrigin = view_as<Address>(hParams.Get(7));
	if (pActualOrigin != Address_Null)
	{
		// Sound origin override (decoys, etc.)
		g_fOriginalNoisePos[iBot][0] = view_as<float>(LoadFromAddress(pActualOrigin, NumberType_Int32));
		g_fOriginalNoisePos[iBot][1] = view_as<float>(LoadFromAddress(pActualOrigin + view_as<Address>(4), NumberType_Int32));
		g_fOriginalNoisePos[iBot][2] = view_as<float>(LoadFromAddress(pActualOrigin + view_as<Address>(8), NumberType_Int32));
	}
	else
	{
		// Player's origin (ground level)
		GetClientAbsOrigin(iClient, g_fOriginalNoisePos[iBot]);
	}

	return MRES_Ignored;
}

public MRESReturn CCSBot_Blind(int iClient, DHookParam hParams)
{
	// Mild flash (engine's own "shake it off" threshold): record the window so the
	// Update/Upkeep sandwich can hide the blindness from the bot's AI gates only.
	// m_blindUntilTime itself stays untouched: flash assists, the HUD flash, and the
	// PostThink flash-duration chain all keep the full, real duration.
	float fHoldTime = hParams.Get(1);
	float fFadeTime = hParams.Get(2);

	if (fHoldTime < 3.0)
		g_fMildBlindUntil[iClient] = GetGameTime() + fHoldTime + 0.5 * fFadeTime;
	else
		g_fMildBlindUntil[iClient] = 0.0;

	return MRES_Ignored;
}

public MRESReturn CCSBot_ThinkPre(int iClient)
{
	if (g_fMildBlindUntil[iClient] > GetGameTime())
	{
		g_fSavedBlindUntil[iClient] = GetEntDataFloat(iClient, g_iBlindUntilTimeOffset);
		SetEntDataFloat(iClient, g_iBlindUntilTimeOffset, 0.0);
		g_bBlindSwapped[iClient] = true;
	}

	return MRES_Ignored;
}

public MRESReturn CCSBot_Wiggle(int iClient)
{
	// The engine only calls Wiggle from active path movement while stuck — the
	// perfect activation signal for the unstuck ladder: defusers, planters, and
	// campers never path-move, so they can never trigger it.
	g_fLastWiggle[iClient] = GetGameTime();
	return MRES_Ignored;
}

public MRESReturn CCSBot_ThinkPost(int iClient)
{
	if (g_bBlindSwapped[iClient])
	{
		SetEntDataFloat(iClient, g_iBlindUntilTimeOffset, g_fSavedBlindUntil[iClient]);
		g_bBlindSwapped[iClient] = false;
	}

	// Freezetime buy shield: on small maps with spawn-to-spawn LOS, the Update threat
	// pass finds an enemy instantly and Attack() preempts Idle -> Buy — bots never
	// purchase. Nobody can shoot during freezetime anyway, so suppress targeting until
	// it ends and let BuyState run. Skipped when freezetime is very short (fighting
	// readiness matters immediately and the buy would spill into the live round).
	if (!g_bFreezetimeEnd && g_hMpFreezetime != null && g_hMpFreezetime.IntValue >= 3 && IsPlayerAlive(iClient))
		SetEntData(iClient, g_iDispositionOffset, 3, 4); // IGNORE_ENEMIES

	if (IsBombEscapeCommitted(iClient) && GetTask(iClient) != ESCAPE_FROM_FLAMES && !HasLiveCombatEnemy(iClient))
	{
		SetEntData(iClient, g_iBotTaskOffset, view_as<int>(ESCAPE_FROM_BOMB));
		SetDisposition(iClient, OPPORTUNITY_FIRE);
	}

	// Commit to the defuse when covered: DefuseBombState re-sets SELF_DEFENSE every
	// frame, under which any peeking shooter aborts the stick — even with the whole
	// team crossfiring the site. If the engine's own nearby-friend count says we have
	// cover (or the clock makes aborting a guaranteed loss), overwrite to
	// IGNORE_ENEMIES after the state's write so the defuser holds the kit and lets
	// teammates trade.
	if (g_bBombPlanted && !IsBombEscapeCommitted(iClient) && IsPlayerAlive(iClient) && GetEntProp(iClient, Prop_Send, "m_bIsDefusing"))
	{
		bool bCommit = GetEntData(iClient, g_iNearbyFriendsOffset) > 0;

		if (!bCommit)
		{
			int iC4 = FindEntityByClassname(-1, "planted_c4");
			if (IsValidEntity(iC4) && GetEntPropFloat(iC4, Prop_Send, "m_flC4Blow") - GetGameTime() < 12.0)
				bCommit = true; // aborting this late can't restart in time anyway
		}

		if (bCommit)
			SetEntData(iClient, g_iDispositionOffset, 3, 4); // IGNORE_ENEMIES
	}

	return MRES_Ignored;
}

public MRESReturn CCSBot_CanSeeLooseBomb(int iClient, DHookReturn hReturn)
{
	if (!g_bBombPlanted && g_bIsBombScenario && g_bFreezetimeEnd && GetClientTeam(iClient) == CS_TEAM_CT)
	{
		// CRASH GUARD: vanilla's false return was doubling as the null guard for the
		// caller, which fetches the manager's m_looseBomb and dereferences it on our
		// forced-true branch. Our cached entity scan can lag a mid-frame pickup, so
		// gate the override on the manager's own live handle (-1 = nothing loose).
		if (LoadFromAddress(g_pTheBots + view_as<Address>(g_iLooseBombOffset), NumberType_Int32) == -1)
			return MRES_Ignored;

		int iLooseC4 = FindLooseBombCached();
		if (iLooseC4 != -1)
		{
			float fNow = GetGameTime();
			if (GetTask(iClient) != GUARD_LOOSE_BOMB && GetEntData(iClient, g_iBotNearbyEnemiesOffset) == 0 && fNow >= g_fLooseBombMoveCooldown[iClient])
			{
				float fC4Pos[3];
				GetEntPropVector(iLooseC4, Prop_Send, "m_vecOrigin", fC4Pos);

				if (GetVectorDistance(g_fBotOrigin[iClient], fC4Pos) > 500.0)
				{
					BotMoveTo(iClient, fC4Pos, FASTEST_ROUTE);
					g_fLooseBombMoveCooldown[iClient] = fNow + 1.0;
				}
			}

			hReturn.Value = true;
			return MRES_Override;
		}
	}

	return MRES_Ignored;
}

int FindLooseBombCached()
{
	static float fLastCheck = -1.0;
	static int iCachedBomb = -1;

	float fNow = GetGameTime();
	if (fNow == fLastCheck)
		return (iCachedBomb != -1 && IsValidEntity(iCachedBomb)) ? iCachedBomb : -1;

	fLastCheck = fNow;
	iCachedBomb = FindLooseBomb();
	return iCachedBomb;
}

public MRESReturn CCSBot_SetLookAt(int iClient, DHookParam hParams)
{
	char szDesc[64];
	DHookGetParamString(hParams, 1, szDesc, sizeof(szDesc));

	if (strcmp(szDesc, "Defuse bomb") == 0 || strcmp(szDesc, "Use entity") == 0 || strcmp(szDesc, "Open door") == 0 || strcmp(szDesc, "Hostage") == 0 || strcmp(szDesc, "Avoid Flashbang") == 0)
		return MRES_Ignored;
	else if (strcmp(szDesc, "Blind") == 0 || strcmp(szDesc, "Face outward") == 0)
		return MRES_Supercede;
	else if (strcmp(szDesc, "Breakable") == 0)
	{
		g_bDontSwitch[iClient] = true;
		CreateTimer(5.0, Timer_EnableSwitch, GetClientUserId(iClient));

		float fPos[3], fEyes[3];
		DHookGetParamVector(hParams, 2, fPos);
		GetClientEyePosition(iClient, fEyes);

		// Identify the breakable the engine wants shot
		TR_TraceRayFilter(fEyes, fPos, MASK_SOLID, RayType_EndPoint, TraceEntityFilterStuff);
		int iBreakable = TR_DidHit() ? TR_GetEntityIndex() : -1;

		if (iBreakable > 0)
		{
			// Fake breakable: takes damage events but bullets can't break it —
			// func_breakable with health 0 is trigger-only, m_takedamage 0 is immune.
			// Without this veto, bots mag-dump it and stand there with empty guns.
			if (GetEntProp(iBreakable, Prop_Data, "m_takedamage", 1) == 0
				|| GetEntProp(iBreakable, Prop_Data, "m_iHealth") <= 0)
			{
				if (GetGameTime() >= g_fBreakableRepathCooldown[iClient])
				{
					float fGoal[3];
					if (FindRepathGoal(iClient, fGoal, 700.0))
						BotMoveTo(iClient, fGoal, FASTEST_ROUTE);
					g_fBreakableRepathCooldown[iClient] = GetGameTime() + 5.0;
					if (g_bBotDebug)
						PrintToServer("[Breakable] %N target is unbreakable, rerouting", iClient);
				}
				return MRES_Supercede; // no look-at-attack -> no shooting it
			}
		}
		else
		{
			// Center trace hit nothing: multi-damage-state door with the middle blown
			// out — shots at the hole hit air. Slide the aim to a still-solid part by
			// probing offsets across the face until a trace actually lands on an entity.
			float fMid[3], fDelta[3];
			for (int iAxis = 0; iAxis < 2; iAxis++)
			{
				for (int iSign = -1; iSign <= 1; iSign += 2)
				{
					for (int iStep = 1; iStep <= 2; iStep++)
					{
						fMid[0] = fPos[0];
						fMid[1] = fPos[1];
						fMid[2] = fPos[2];

						if (iAxis == 0)
						{
							// horizontal: perpendicular to the eye->pos direction
							fDelta[0] = fPos[1] - fEyes[1];
							fDelta[1] = fEyes[0] - fPos[0];
							fDelta[2] = 0.0;
							NormalizeVector(fDelta, fDelta);
							fMid[0] += fDelta[0] * 22.0 * float(iSign * iStep);
							fMid[1] += fDelta[1] * 22.0 * float(iSign * iStep);
						}
						else
						{
							fMid[2] += 24.0 * float(iSign * iStep);
						}

						TR_TraceRayFilter(fEyes, fMid, MASK_SOLID, RayType_EndPoint, TraceEntityFilterStuff);
						if (TR_DidHit() && TR_GetEntityIndex() > 0)
						{
							DHookSetParamVector(hParams, 2, fMid);
							return MRES_ChangedHandled;
						}
					}
				}
			}

			// The whole face traces empty: nothing solid left worth shooting
			return MRES_Supercede;
		}

		return MRES_Ignored;
	}
	else if (strcmp(szDesc, "Plant bomb on floor") == 0)
	{
		g_bDontSwitch[iClient] = true;
		CreateTimer(5.0, Timer_EnableSwitch, GetClientUserId(iClient));
		return MRES_Supercede;
	}
	else if (strcmp(szDesc, "Last Enemy Position") == 0)
	{
		if (IsValidClient(g_iTarget[iClient]) && IsPlayerAlive(g_iTarget[iClient]) && CanThrowNade(iClient) && IsItMyChance(1.0) && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES && GetEntityMoveType(iClient) != MOVETYPE_LADDER)
		{
			float fPos[3];
			DHookGetParamVector(hParams, 2, fPos);

			int iNades[] = {DEFIDX_HE, DEFIDX_MOLOTOV, DEFIDX_INCENDIARY, DEFIDX_FLASH, DEFIDX_SMOKE};
			int iNade = FindNadeByDefIndex(iClient, iNades, sizeof(iNades));
			if (iNade != -1 && ProcessGrenadeThrow(iClient, fPos, iNade))
				return MRES_Supercede;
		}

		return MRES_Ignored;
	}
	else if (strcmp(szDesc, "GrenadeThrowBend") == 0)
	{
		if (g_bThrowGrenade[iClient])
			hParams.SetVector(2, g_fNadeTarget[iClient]);

		hParams.Set(4, 8.0);
		hParams.Set(6, 1.5);
		return MRES_ChangedHandled;
	}
	else if (strcmp(szDesc, "Noise") == 0)
	{
		bool bIsWalking = !!GetEntProp(iClient, Prop_Send, "m_bIsWalking");
		float fClientEyes[3], fNoisePos[3];
		GetClientEyePosition(iClient, fClientEyes);
		DHookGetParamVector(hParams, 2, fNoisePos);

		if (IsItMyChance(15.0) && IsPointVisible(fClientEyes, fNoisePos) && LineGoesThroughSmoke(fClientEyes, fNoisePos) && !bIsWalking)
			DHookSetParam(hParams, 7, true);

		if (CanThrowNade(iClient) && IsItMyChance(3.0) && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES && GetEntityMoveType(iClient) != MOVETYPE_LADDER)
		{
			int iNades[] = {DEFIDX_HE, DEFIDX_MOLOTOV, DEFIDX_INCENDIARY, DEFIDX_FLASH, DEFIDX_SMOKE};
			int iNade = FindNadeByDefIndex(iClient, iNades, sizeof(iNades));
			if (iNade != -1 && (ProcessGrenadeThrow(iClient, g_fOriginalNoisePos[iClient], iNade) || ProcessGrenadeThrow(iClient, fNoisePos, iNade)))
				return MRES_Supercede;
		}

		if (BotMimic_IsPlayerMimicing(iClient))
		{
			if (g_iDoingSmokeNum[iClient] != -1)
				SetNadeTimestamp(g_iDoingSmokeNum[iClient], GetGameTime());

			BotMimic_StopPlayerMimic(iClient);
		}

		if (eItems_GetWeaponSlotByWeapon(g_iActiveWeapon[iClient]) == CS_SLOT_KNIFE && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES)
			BotEquipBestWeapon(iClient, true);

		g_bDontSwitch[iClient] = true;
		CreateTimer(5.0, Timer_EnableSwitch, GetClientUserId(iClient));

		fNoisePos[2] += 25.0;
		DHookSetParamVector(hParams, 2, fNoisePos);
		return MRES_ChangedHandled;
	}
	else if (strcmp(szDesc, "Nearby enemy gunfire") == 0)
	{
		float fPos[3];
		DHookGetParamVector(hParams, 2, fPos);

		if (CanThrowNade(iClient) && IsItMyChance(25.0) && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES && GetEntityMoveType(iClient) != MOVETYPE_LADDER)
		{
			int iNades[] = {DEFIDX_HE, DEFIDX_MOLOTOV, DEFIDX_INCENDIARY, DEFIDX_FLASH, DEFIDX_SMOKE};
			int iNade = FindNadeByDefIndex(iClient, iNades, sizeof(iNades));
			if (iNade != -1 && (ProcessGrenadeThrow(iClient, g_fOriginalNoisePos[iClient], iNade) || ProcessGrenadeThrow(iClient, fPos, iNade)))
				return MRES_Supercede;
		}

		fPos[2] += 25.0;
		DHookSetParamVector(hParams, 2, fPos);
		return MRES_ChangedHandled;
	}
	else
	{
		float fPos[3];
		DHookGetParamVector(hParams, 2, fPos);
		fPos[2] += 25.0;
		DHookSetParamVector(hParams, 2, fPos);
		return MRES_ChangedHandled;
	}
}

public MRESReturn CCSBot_PickNewAimSpot(int iClient, DHookParam hParams)
{
    if (!g_bIsProBot[iClient])
        return MRES_Ignored;

    g_iTarget[iClient] = BotGetEnemy(iClient);
    g_iActiveWeapon[iClient] = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
    GetClientAbsOrigin(iClient, g_fBotOrigin[iClient]);
    g_fTargetPos[iClient][2] = 0.0;
    SelectBestTargetPos(iClient, g_fTargetPos[iClient]);

    if (!IsValidClient(g_iTarget[iClient]) || !IsPlayerAlive(g_iTarget[iClient]) || g_fTargetPos[iClient][2] == 0.0)
        return MRES_Ignored;

    SetEntDataVector(iClient, g_iBotTargetSpotOffset, g_fTargetPos[iClient]);
    return MRES_Ignored;
}

bool IsLegitimatelyStationary(int iClient)
{
	// The engine's stuck flag is a dumb velocity averager: defusers, planters, and
	// ladder climbers all get flagged. Vanilla masked this (Wiggle only runs from path
	// movement); our unstuck ladder must gate these or it shoves bots mid-defuse/plant.
	if (GetEntProp(iClient, Prop_Send, "m_bIsDefusing"))
		return true;

	if (!(GetEntityFlags(iClient) & FL_ONGROUND))
		return true;

	int iActive = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (IsValidEntity(iActive) && GetWeaponDefAliased(iActive) == DEFIDX_C4
		&& GetEntProp(iActive, Prop_Send, "m_bStartedArming"))
		return true;

	return false;
}

public Action OnPlayerRunCmd(int iClient, int &iButtons, int &iImpulse, float fVel[3], float fAngles[3], int &iWeapon, int &iSubtype, int &iCmdNum, int &iTickCount, int &iSeed, int iMouse[2])
{
	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient) || !IsFakeClient(iClient))
		return Plugin_Continue;

	SyncNativeWeaponPreference(iClient);
	bool bChanged = false;

	// Refresh cached state FIRST: every early return below would otherwise leave
	// g_fBotOrigin frozen for the whole episode, and it's read by the stuck ladder,
	// jump-loop bubble, carrier watchdog, rotations and pickup logic alike.
	GetClientAbsOrigin(iClient, g_fBotOrigin[iClient]);

	g_iTarget[iClient] = BotGetEnemy(iClient);
	bool bEscape = IsBombEscapeCommitted(iClient) && GetTask(iClient) != ESCAPE_FROM_FLAMES;

	// --- Sniper open-map dodge: lateral jiggle during the bolt cycle when no retreat
	// cover exists anywhere nearby. Ends before the weapon is ready so the bot can
	// settle and re-scope (sniper fire requires stillness).
	if (GetGameTime() < g_fSniperDodgeUntil[iClient] && (GetEntityFlags(iClient) & FL_ONGROUND))
	{
		if (GetGameTime() >= g_fSniperDodgeFlip[iClient])
		{
			g_iSniperDodgeDir[iClient] = -g_iSniperDodgeDir[iClient];
			g_fSniperDodgeFlip[iClient] = GetGameTime() + 0.35;
		}
		fVel[1] = 250.0 * float(g_iSniperDodgeDir[iClient]);
		bChanged = true; // fall through: the stuck ladder and drop machine still need to run
	}

	// --- Escalating unstuck ladder (replaces the engine's patched-out jump spam) ---
	// Stage 1: crouch (clears head-bump/clip stucks the engine never tries)
	// Stage 2: back off (breaks corner wedges)
	// Stage 3: sidestep toward the open side (smart wiggle)
	// Stage 4: re-path via a fresh MoveTo (the engine never gives up its broken path)
	// Jump-loop detector: a failing nav discontinuity jump (crate/ledge that never
	// lands) resets the engine's stuck monitor every hop — m_isStuck never sets, so
	// Wiggle never fires and the ladder above never engages. Count grounded jump
	// presses inside a small bubble; 3+ without progress means the jump is unwinnable
	// from this approach: repath around it.
	if ((iButtons & IN_JUMP) && (GetEntityFlags(iClient) & FL_ONGROUND) && !g_bJumpHeld[iClient])
	{
		g_bJumpHeld[iClient] = true;
		if (GetVectorDistance(g_fBotOrigin[iClient], g_fJumpLoopAnchor[iClient]) < 80.0)
		{
			if (++g_iJumpLoopCount[iClient] >= 3 && GetGameTime() >= g_fJumpLoopCooldown[iClient])
			{
				float fGoal[3];
				if (FindRepathGoal(iClient, fGoal))
				{
					BotMoveTo(iClient, fGoal, FASTEST_ROUTE);
					if (g_bBotDebug)
						PrintToServer("[Unstuck] %N jump-loop detected, repathing", iClient);
				}
				g_fJumpLoopCooldown[iClient] = GetGameTime() + 4.0;
				g_iJumpLoopCount[iClient] = 0;
			}
		}
		else
		{
			g_fJumpLoopAnchor[iClient] = g_fBotOrigin[iClient];
			g_iJumpLoopCount[iClient] = 1;
		}
	}
	else if (!(iButtons & IN_JUMP))
	{
		g_bJumpHeld[iClient] = false;
	}

	bool bStuckActive = GetEntData(iClient, g_iIsStuckOffset, 1) != 0;
	bool bLadderEngaged = g_fStuckSince[iClient] != 0.0;
	// Start only when the engine itself is wiggling (path-movement stuck); once engaged,
	// keep going on the stuck flag alone (our crouch stage silences Wiggle temporarily).
	if (bStuckActive && !IsLegitimatelyStationary(iClient)
		&& (bLadderEngaged || GetGameTime() - g_fLastWiggle[iClient] < 0.3))
	{
		if (g_fStuckSince[iClient] == 0.0)
		{
			g_fStuckSince[iClient] = GetGameTime();
			g_iStuckStage[iClient] = 0;

			// Escalation memory: re-stuck within 100u of the last episode shortly after
			// it "resolved" means the cheap stages only oscillated us — skip ahead so
			// repeat offenders reach the sidestep/repath instead of crouching forever.
			if (GetGameTime() - g_fStuckEpisodeEnd[iClient] < 5.0
				&& GetVectorDistance(g_fBotOrigin[iClient], g_fStuckEpisodePos[iClient]) < 100.0)
			{
				g_iStuckEpisodeCount[iClient]++;
				if (g_iStuckEpisodeCount[iClient] == 1)
					g_fStuckSince[iClient] -= 2.41; // resume at sidestep (skip the crouch
					                               // and the backpedal that only cleared
					                               // the flag without curing the block)
				else
					g_fStuckSince[iClient] -= 3.2; // third strike: straight to repath
			}
			else
			{
				g_iStuckEpisodeCount[iClient] = 0;
			}

			g_fStuckEpisodePos[iClient] = g_fBotOrigin[iClient];
			if (g_bBotDebug)
				PrintToServer("[Unstuck] %N ladder start (episode %d)", iClient, g_iStuckEpisodeCount[iClient]);
		}

		g_fStuckEpisodeEnd[iClient] = GetGameTime();

		float fStuckDur = GetGameTime() - g_fStuckSince[iClient];

		if (fStuckDur > 0.8 && fStuckDur <= 1.6)
		{
			iButtons |= IN_DUCK;
			return Plugin_Changed;
		}
		else if (fStuckDur > 1.6 && fStuckDur <= 2.4)
		{
			fVel[0] = -250.0;
			return Plugin_Changed;
		}
		else if (fStuckDur > 2.4 && fStuckDur <= 3.2)
		{
			// Pick the open side once per episode, then hold it
			if (g_iStuckStage[iClient] == 0)
			{
				float fEyes[3], fAng[3], fRight[3], fProbe[3];
				GetClientEyePosition(iClient, fEyes);
				GetClientEyeAngles(iClient, fAng);
				GetAngleVectors(fAng, NULL_VECTOR, fRight, NULL_VECTOR);

				fProbe[0] = fEyes[0] + fRight[0] * 60.0;
				fProbe[1] = fEyes[1] + fRight[1] * 60.0;
				fProbe[2] = fEyes[2];
				g_iStuckStage[iClient] = IsPointVisible(fEyes, fProbe) ? 1 : -1;
			}
			fVel[1] = 250.0 * float(g_iStuckStage[iClient]);
			return Plugin_Changed;
		}
		else if (fStuckDur > 3.2)
		{
			// Full re-path: order a move to a nearby reachable area center. Fresh path,
			// and the engine re-decides its task in Idle after arrival.
			float fGoal[3];
			float fBudget = 450.0 + float(g_iStuckEpisodeCount[iClient]) * 250.0;
			if (fBudget > 1200.0)
				fBudget = 1200.0;

			if (FindRepathGoal(iClient, fGoal, fBudget))
			{
				BotMoveTo(iClient, fGoal, FASTEST_ROUTE);
				if (g_bBotDebug)
					PrintToServer("[Unstuck] %N REPATHING (budget %.0f)", iClient, fBudget);
			}
			else if (g_bBotDebug)
				PrintToServer("[Unstuck] %N repath found no goal", iClient);

			// Restart the ladder in case this doesn't take either
			g_fStuckSince[iClient] = GetGameTime();
			g_iStuckStage[iClient] = 0;
		}
	}
	else
	{
		g_fStuckSince[iClient] = 0.0;
		g_iStuckStage[iClient] = 0;

		// Escalation decay: once the bot has genuinely escaped the trouble spot, the
		// history is irrelevant — a later snag elsewhere should start at stage 1 again.
		if (g_iStuckEpisodeCount[iClient] > 0
			&& GetVectorDistance(g_fBotOrigin[iClient], g_fStuckEpisodePos[iClient]) > 400.0)
		{
			g_iStuckEpisodeCount[iClient] = 0;
		}
	}


    if (!g_bFreezetimeEnd && g_bDropWeapon[iClient])
    {
        int receiver = g_iDropReceiver[iClient];
        bool validReceiver = IsValidClient(receiver) && IsPlayerAlive(receiver)
            && GetClientTeam(receiver) == GetClientTeam(iClient);
        if (!validReceiver || IsValidEntity(GetPlayerWeaponSlot(receiver, CS_SLOT_PRIMARY)))
        {
            if (validReceiver) g_bHasGottenDrop[receiver] = true;
            FinishDropOrder(iClient); // Original-weapon reservation survives cancellation.
        }
        else if (!g_bCheapDrop[iClient])
        {
            int primary = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
            if (!IsValidEntity(primary)) FinishDropOrder(iClient);
            else if (view_as<LookAtSpotState>(GetEntData(iClient, g_iBotLookAtSpotStateOffset)) == LOOK_AT_SPOT)
            {
                ClaimReceiverWeapon(receiver, primary);
                CS_DropWeapon(iClient, primary, true);
                if (GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY) != primary)
                    FakeClientCommand(iClient, "buy %s", g_szPreviousBuy[iClient]);
                FinishDropOrder(iClient);
            }
            else if (GetGameTime() - g_fDirectDropAimTime[iClient] > 2.5)
            {
                float eyes[3]; GetClientEyePosition(receiver, eyes);
                SetDropLookAt(iClient, eyes);
                g_fDirectDropAimTime[iClient] = GetGameTime();
            }
        }
        else switch (g_iCheapStage[iClient])
        {
            case 1:
            {
                int original = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
                if (!IsValidEntity(original)) FinishDropOrder(iClient);
                else
                {
                    g_iOriginalDropRef[iClient] = EntIndexToEntRef(original);
                    g_fOriginalDropDeadline[iClient] = GetGameTime() + 8.0;
                    g_bBuyingCheapDrop[iClient] = true;
                    FakeClientCommand(iClient, "buy %s", g_szPreviousBuy[iClient]);
                    g_bBuyingCheapDrop[iClient] = false;
                    int bought = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
                    g_iCheapBoughtRef[iClient] = IsValidEntity(bought) && bought != original ? EntIndexToEntRef(bought) : 0;
                    g_iCheapStage[iClient] = 2;
                    g_fCheapStageTime[iClient] = GetGameTime();
                }
            }
            case 2:
            {
                int active = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
                if (IsValidEntity(active) && EntIndexToEntRef(active) != g_iOriginalDropRef[iClient]
                    && GetWeaponDefAliased(active) == g_iCheapDefIndex[iClient]
                    && GetEntPropFloat(active, Prop_Send, "m_flNextPrimaryAttack") <= GetGameTime())
                {
                    float eyes[3]; GetClientEyePosition(receiver, eyes);
                    SetDropLookAt(iClient, eyes);
                    g_iCheapStage[iClient] = 3;
                    g_fCheapStageTime[iClient] = GetGameTime();
                }
                else if (GetGameTime() - g_fCheapStageTime[iClient] > 2.0) FinishDropOrder(iClient);
            }
            case 3:
            {
                int primary = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
                if (!IsValidEntity(primary) || EntIndexToEntRef(primary) == g_iOriginalDropRef[iClient]
                    || GetWeaponDefAliased(primary) != g_iCheapDefIndex[iClient]) FinishDropOrder(iClient);
                else if (view_as<LookAtSpotState>(GetEntData(iClient, g_iBotLookAtSpotStateOffset)) == LOOK_AT_SPOT)
                {
                    ClaimReceiverWeapon(receiver, primary);
                    CS_DropWeapon(iClient, primary, true);
                    g_iCheapStage[iClient] = 4;
                    g_fOriginalDropDeadline[iClient] = GetGameTime() + 8.0;
                    if (g_iOriginalDropRef[iClient] == 0) FinishDropOrder(iClient);
                }
                else if (GetGameTime() - g_fCheapStageTime[iClient] > 2.5)
                {
                    float eyes[3]; GetClientEyePosition(receiver, eyes);
                    SetDropLookAt(iClient, eyes);
                    g_fCheapStageTime[iClient] = GetGameTime();
                }
            }
            // Stage 4 recovers the original entity; donor selection also waits for look-at neutrality.
        }
    }

	// Refresh weapon data after selection so aim/fire code sees the equipped gun.
	if (bEscape) UpdateBombEscapeWeapon(iClient);
	g_iActiveWeapon[iClient] = GetEntPropEnt(iClient, Prop_Send, "m_hActiveWeapon");
	if (!IsValidEntity(g_iActiveWeapon[iClient]))
		return bChanged ? Plugin_Changed : Plugin_Continue;

	if (!g_bFreezetimeEnd)
		return bChanged ? Plugin_Changed : Plugin_Continue;

	float fNow = GetGameTime();
	int iDefIndex = GetWeaponDefAliased(g_iActiveWeapon[iClient]);

	float fPlayerVelocity[3];
	GetEntPropVector(iClient, Prop_Data, "m_vecAbsVelocity", fPlayerVelocity);
	fPlayerVelocity[2] = 0.0;
	float fSpeed = GetVectorLength(fPlayerVelocity);

	float fMoveDelta = GetVectorDistance(g_fBotOrigin[iClient], g_fLastNavUpdate[iClient]);
	if (fMoveDelta > 32.0 || g_pCurrArea[iClient] == INVALID_NAV_AREA)
	{
		g_pCurrArea[iClient] = NavMesh_GetNearestArea(g_fBotOrigin[iClient]);
		Array_Copy(g_fBotOrigin[iClient], g_fLastNavUpdate[iClient], 3);
	}

	if (bEscape && !HasLiveCombatEnemy(iClient) && g_iBombEscapeDecision[iClient] == 1) iButtons &= ~IN_SPEED;

	// Only skip combat when there is no live current enemy.
	if (bEscape && (!IsValidClient(g_iTarget[iClient]) || !IsPlayerAlive(g_iTarget[iClient])))
	{
		return Plugin_Changed;
	}

	// Normal combat movement also applies while an escaping bot has an enemy.
	if (!bEscape || HasLiveCombatEnemy(iClient))
	{

		int iPrimary = GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY);
		if (IsValidEntity(iPrimary))
		{
			int iPrimaryDef = GetWeaponDefAliased(iPrimary);
			if (iPrimaryDef == DEFIDX_AWP || iPrimaryDef == DEFIDX_SSG08)
			{
				float fNextAttack = GetEntPropFloat(iPrimary, Prop_Send, "m_flNextPrimaryAttack");

				if (fNextAttack > fNow && fNow >= g_fSniperRetreatCooldown[iClient])
				{
					bool bTargetAlive = IsValidClient(g_iTarget[iClient]) && IsPlayerAlive(g_iTarget[iClient]);
					if (bTargetAlive || GetEntData(iClient, g_iBotNearbyEnemiesOffset) > 1)
					{
						if (BotTryToRetreat(iClient, 400.0, 1.5))
						{
							g_fSniperRetreatCooldown[iClient] = fNow + 3.0;
							if (g_bBotDebug)
								PrintToServer("[Sniper] %N retreating (bolt cycle)", iClient);
						}
						// No cover within 400: widen once. Only fires when near cover is absent,
						// so normal maps never see the long-run behavior.
						else if (BotTryToRetreat(iClient, 650.0, 1.5))
						{
							g_fSniperRetreatCooldown[iClient] = fNow + 3.0;
							if (g_bBotDebug)
								PrintToServer("[Sniper] %N retreating (wide search)", iClient);
						}
						else
						{
							// Open-map fallback: no cover exists — do what humans do, strafe-dodge
							// through the bolt cycle and settle just before the weapon is ready
							// (sniper fire needs stillness, so the dodge must end in time).
							g_fSniperDodgeUntil[iClient] = fNextAttack - 0.25;
							if (g_fSniperDodgeUntil[iClient] > fNow + 1.2)
								g_fSniperDodgeUntil[iClient] = fNow + 1.2;
							g_iSniperDodgeDir[iClient] = (GetURandomInt() & 1) ? 1 : -1;
							g_fSniperDodgeFlip[iClient] = fNow + 0.35;
							g_fSniperRetreatCooldown[iClient] = fNextAttack; // one decision per bolt
							if (g_bBotDebug)
								PrintToServer("[Sniper] %N no cover anywhere - strafe dodging", iClient);
						}
					}
					else if (g_bBotDebug)
						PrintToServer("[Sniper] %N bolt cycling but no live target/nearby enemies", iClient);
				}
				// A real player doesn't know the exact instant his bolt cycle ends — the bot
				// only "notices" the weapon is ready after his reaction time has passed.
				// No enemy-visible requirement: with enemies ignored, m_enemy can't refresh,
				// so gating on visibility deadlocks into a blind window when the stale
				// enemy clears. Weapon-ready is the whole purpose test.
				else if (fNextAttack + g_fReactionTime[iClient] <= fNow &&
					GetEntDataFloat(iClient, g_iBotIgnoreEnemiesTimestampOffset) > fNow)
				{
					SetEntDataFloat(iClient, g_iBotIgnoreEnemiesTimestampOffset, -1.0);
				}
			}
		}

		if (fNow >= g_fReloadRetreatCooldown[iClient] && !IsSniperRifle(iDefIndex) &&
			(eItems_GetWeaponSlotByDefIndex(iDefIndex) == CS_SLOT_PRIMARY || eItems_GetWeaponSlotByDefIndex(iDefIndex) == CS_SLOT_SECONDARY) &&
			GetEntProp(g_iActiveWeapon[iClient], Prop_Data, "m_bInReload"))
		{
			bool bEnemyVisible = !!GetEntData(iClient, g_iEnemyVisibleOffset, 1);
			if (bEnemyVisible || GetEntData(iClient, g_iBotNearbyEnemiesOffset) > 0)
			{
				if (BotTryToRetreat(iClient, 400.0, 2.0))
				{
					g_fReloadRetreatCooldown[iClient] = fNow + 5.0;
					g_bReloadRetreatActive[iClient] = true;
				}
			}
		}

		// Cancel OUR reload-retreat ignore once the reload is done (+reaction time):
		// TryToRetreat's IgnoreEnemies(10) far outlives the 2s hide and the reload itself,
		// leaving the bot combat-blind for 6-8s otherwise. Scoped to our retreats only —
		// engine-initiated ignores (flashbang retreats) keep their full duration.
		if (g_bReloadRetreatActive[iClient] && IsValidEntity(g_iActiveWeapon[iClient])
			&& !GetEntProp(g_iActiveWeapon[iClient], Prop_Data, "m_bInReload")
			&& GetEntPropFloat(g_iActiveWeapon[iClient], Prop_Send, "m_flNextPrimaryAttack") + g_fReactionTime[iClient] <= fNow)
		{
			if (GetEntDataFloat(iClient, g_iBotIgnoreEnemiesTimestampOffset) > fNow)
				SetEntDataFloat(iClient, g_iBotIgnoreEnemiesTimestampOffset, -1.0);
			g_bReloadRetreatActive[iClient] = false;
		}

	}

	// Utility lineups and unrelated objectives must not interrupt committed escape.
	if (!bEscape)
	{
		if ((g_iAliveCountT == 0 || g_iAliveCountCT == 0) && !g_bDontSwitch[iClient])
		{
			SwitchWeapon(iClient, GetPlayerWeaponSlot(iClient, CS_SLOT_KNIFE));
		
			if (BotMimic_IsPlayerMimicing(iClient))
	            BotMimic_StopPlayerMimic(iClient);
			
			ResetNadeTimestamps();
			g_iDoingSmokeNum[iClient] = -1;
		}

		if (!GetEntProp(iClient, Prop_Send, "m_bIsScoped") && g_iDoingSmokeNum[iClient] == -1 && fNow >= g_fNadeLineupCooldown[iClient])
		{
			g_iDoingSmokeNum[iClient] = GetNearestGrenade(iClient);
			g_fNadeLineupCooldown[iClient] = fNow + 1.0;
		}

		if (GetDisposition(iClient) == SELF_DEFENSE)
			SetDisposition(iClient, ENGAGE_AND_INVESTIGATE);

		if (g_pCurrArea[iClient] != INVALID_NAV_AREA)
		{
			if (g_pCurrArea[iClient].Attributes & NAV_MESH_WALK)
				iButtons |= IN_SPEED;
			if (g_pCurrArea[iClient].Attributes & NAV_MESH_RUN)
				iButtons &= ~IN_SPEED;
		}

		if (!GetEntProp(iClient, Prop_Send, "m_bIsScoped") && g_iDoingSmokeNum[iClient] != -1 && !BotMimic_IsPlayerMimicing(iClient))
		{
			NadeLineup sNade;
			g_aNades.GetArray(g_iDoingSmokeNum[iClient], sNade);
			float fDisToNade = GetVectorDistance(g_fBotOrigin[iClient], sNade.fPos);
			if (fDisToNade > 600.0 || GetEntData(iClient, g_iBotNearbyEnemiesOffset) > 0)
			{
				g_iDoingSmokeNum[iClient] = -1;
				BotEquipBestWeapon(iClient, true);
			}
			else
			{
				SetNadeTimestamp(g_iDoingSmokeNum[iClient], fNow);
				if (fDisToNade >= 25.0)
				{
					g_fNadeArrivedTimestamp[iClient] = 0.0;
					SmartBotMoveTo(iClient, sNade.fPos, FASTEST_ROUTE, 0.8);
				}
				else
				{
					// 已进入定点25码范围内：彻底停下步伐，绝不继续调用 SmartBotMoveTo 造成与 LookAt 视角冲突引发原地死循环打转！
					AutoStop(iClient, fVel, fAngles);
					BotSetLookAt(iClient, "Use entity", sNade.fLook, PRIORITY_HIGH, 2.0, false, 3.0, false);

					if (g_fNadeArrivedTimestamp[iClient] == 0.0)
						g_fNadeArrivedTimestamp[iClient] = fNow;

					// 速度降至10以下且在地面，或已对准目标角度，立即开始回放投掷
					if ((view_as<LookAtSpotState>(GetEntData(iClient, g_iBotLookAtSpotStateOffset)) == LOOK_AT_SPOT || fDisToNade < 15.0) && fSpeed < 10.0 && (GetEntityFlags(iClient) & FL_ONGROUND))
					{
						BotMimic_PlayRecordFromFile(iClient, sNade.szReplay);
						g_fNadeArrivedTimestamp[iClient] = 0.0;
					}
					// 超过2.5秒仍未成功触发回放（如录像缺失或被障碍卡住），主动超时放弃，切回主武器，杜绝原地罚站打转！
					else if (fNow - g_fNadeArrivedTimestamp[iClient] > 2.5)
					{
						g_iDoingSmokeNum[iClient] = -1;
						g_fNadeArrivedTimestamp[iClient] = 0.0;
						BotEquipBestWeapon(iClient, true);
					}
				}
			}
		}

		if (g_bThrowGrenade[iClient] && eItems_GetWeaponSlotByDefIndex(iDefIndex) == CS_SLOT_GRENADE)
		{
			if (!g_bNadeResolved[iClient] && fSpeed < 5.0)
			{
				float fLookAt[3];
				if (SolveGrenadeToss(iClient, g_fNadeSolveTarget[iClient], fLookAt, g_iNadeSolveDefIndex[iClient]))
					Array_Copy(fLookAt, g_fNadeTarget[iClient], 3);

				g_bNadeResolved[iClient] = true;
			}

			BotThrowGrenade(iClient, g_fNadeTarget[iClient]);
			g_fThrowNadeTimestamp[iClient] = fNow;
		}

		if (IsSafe(iClient))
		{
			iButtons &= ~IN_SPEED;
			if(g_bIsProBot[iClient] && !g_bDontSwitch[iClient] && !BotIsHiding(iClient) && GetTask(iClient) != PLANT_BOMB && GetTask(iClient) != DEFUSE_BOMB && iDefIndex != 49)
				SwitchWeapon(iClient, GetPlayerWeaponSlot(iClient, CS_SLOT_KNIFE));
		}

		if (g_bIsProBot[iClient] && !g_bBombPlanted && GetTask(iClient) != COLLECT_HOSTAGES && GetTask(iClient) != RESCUE_HOSTAGES && GetTask(iClient) != GUARD_LOOSE_BOMB && GetTask(iClient) != PLANT_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES)
		{
			if (fNow >= g_fWeaponPickupCooldown[iClient])
			{
				ProcessWeaponPickup(iClient);
				g_fWeaponPickupCooldown[iClient] = fNow + 0.5;
			}
		}

	}

	// Nav-area WALK flags must not undo the retake timer's must-run decision.
	// Leave normal combat stopping/crouching intact while a current enemy exists.
	if (g_bBombPlanted && GetClientTeam(iClient) == CS_TEAM_CT && !HasLiveCombatEnemy(iClient)
		&& (GetTask(iClient) == DEFUSE_BOMB || GetTask(iClient) == FIND_TICKING_BOMB)
		&& GetEntDataFloat(iClient, g_iMustRunTimerOffset + 4) > fNow)
		iButtons &= ~IN_SPEED;

	if (g_bIsProBot[iClient] && GetDisposition(iClient) != IGNORE_ENEMIES)
		ProcessCombat(iClient, iButtons, fVel, fAngles, iDefIndex, fSpeed, fNow);

	if (!IsBombEscapeCommitted(iClient) && g_bIsProBot[iClient] && CanThrowNade(iClient) && !g_bThrowGrenade[iClient] && !BotMimic_IsPlayerMimicing(iClient) && GetEntityMoveType(iClient) != MOVETYPE_LADDER && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES)
	{
		bool bIsEnemyVisible = !!GetEntData(iClient, g_iEnemyVisibleOffset, 1);

		if (g_bBombPlanted && !bIsEnemyVisible && GetClientTeam(iClient) == CS_TEAM_T && IsCTNearBomb() && IsItMyChance(0.5))
		{
			float fClientEyes[3];
			GetClientEyePosition(iClient, fClientEyes);

			if (!IsPointVisible(fClientEyes, g_fBombPos))
			{
				int iDenialNades[] = {DEFIDX_MOLOTOV, DEFIDX_INCENDIARY, DEFIDX_HE};
				int iNade = FindNadeByDefIndex(iClient, iDenialNades, sizeof(iDenialNades));
				if (iNade != -1)
					ProcessGrenadeThrow(iClient, g_fBombPos, iNade);
			}
		}
	}

	return Plugin_Changed;
}

// FetchBomb is a behavior state, not a TaskType. Weapon MoveTo orders must
// not replace it, even when there is still plenty of round time remaining.
bool ShouldPrioritizeBombOverWeapons(int iClient)
{
	if (!g_bIsBombScenario || g_bBombPlanted || !g_bFreezetimeEnd
		|| GetClientTeam(iClient) != CS_TEAM_T)
		return false;

	if (IsValidEntity(GetPlayerWeaponSlot(iClient, CS_SLOT_C4)))
	{
		float fRoundLeft = g_fFreezeTimeEnd + float(GameRules_GetProp("m_iRoundTime")) - GetGameTime();
		return fRoundLeft <= 35.0;
	}

	if (FindLooseBombCached() == -1)
		return false;

	if (g_iBombRescueUserId == GetClientUserId(iClient))
		return true;

	Address pFetchState = GetEntityAddress(iClient) + view_as<Address>(g_iBotFetchBombStateOffset);
	return view_as<Address>(GetEntData(iClient, g_iBotStateOffset)) == pFetchState;
}

void ProcessWeaponPickup(int iClient)
{
	if (HasIncomingDrop(iClient) || g_iOriginalDropRef[iClient] != 0) return;
	float fClientEyes[3];
	GetClientEyePosition(iClient, fClientEyes);

	int iSkipAWP[] = {DEFIDX_AWP, DEFIDX_SSG08, DEFIDX_SCAR20, DEFIDX_G3SG1};
	// Cancel a pending AWP-intent injection if the AWP vanished or someone beat us to it
	if (g_iAWPIntentRef[iClient] != 0)
	{
		int iIntentEnt = EntRefToEntIndex(g_iAWPIntentRef[iClient]);
		bool bLost = (iIntentEnt == INVALID_ENT_REFERENCE);
		if (!bLost)
		{
			int iOwner = GetEntPropEnt(iIntentEnt, Prop_Send, "m_hOwnerEntity");
			if (iOwner == iClient)
				g_iAWPIntentRef[iClient] = 0; // we won the race; injection stays (equip hook is guarded)
			else if (iOwner != -1)
				bLost = true; // someone else grabbed it
		}
		if (bLost)
		{
			RestoreWeaponPreference(iClient);
			g_iAWPIntentRef[iClient] = 0;
		}
	}

    if (ShouldPrioritizeBombOverWeapons(iClient))
    {
        // Cancel only an unfulfilled pickup preference; keep an AWP already acquired.
        if (g_iAWPIntentRef[iClient] != 0)
        {
            RestoreWeaponPreference(iClient);
            g_iAWPIntentRef[iClient] = 0;
        }
        return;
    }

	int iAWPTarget = TryPickupWeapon(iClient, "weapon_awp", iSkipAWP, sizeof(iSkipAWP), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]);

	// Inject the AWP preference at pickup INTENT, not on equip: during the walk the
	// engine's own weapon logic then already prefers the AWP, so other dropped guns
	// near it can't cause pickup-juggling en route.
	if (iAWPTarget != -1 && !g_bAWPPrefInjected[iClient])
	{
		InjectAWPPreference(iClient);
		if (g_bAWPPrefInjected[iClient]) // may decline for natural AWPers
			g_iAWPIntentRef[iClient] = EntIndexToEntRef(iAWPTarget);
	}

	// Once a destination is chosen, later weapon checks must not overwrite it.
	if (iAWPTarget != -1)
		return;

	int iSkipAK[] = {DEFIDX_AK47, DEFIDX_AWP};
	if (TryPickupWeapon(iClient, "weapon_ak47", iSkipAK, sizeof(iSkipAK), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipM4[] = {DEFIDX_AK47, DEFIDX_AWP, DEFIDX_M4A4, DEFIDX_M4A1S};
	if (TryPickupWeapon(iClient, "weapon_m4a1", iSkipM4, sizeof(iSkipM4), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipGalilFamas[] = {DEFIDX_AK47, DEFIDX_AWP, DEFIDX_M4A4, DEFIDX_M4A1S, DEFIDX_FAMAS, DEFIDX_GALIL};
	if (TryPickupWeapon(iClient, "weapon_galilar", iSkipGalilFamas, sizeof(iSkipGalilFamas), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;
	if (TryPickupWeapon(iClient, "weapon_famas", iSkipGalilFamas, sizeof(iSkipGalilFamas), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipSMG[] = {DEFIDX_AK47, DEFIDX_AWP, DEFIDX_M4A4, DEFIDX_M4A1S, DEFIDX_FAMAS, DEFIDX_GALIL, DEFIDX_MAC10, DEFIDX_MP9};
	if (TryPickupWeapon(iClient, "weapon_mac10", iSkipSMG, sizeof(iSkipSMG), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;
	if (TryPickupWeapon(iClient, "weapon_mp9", iSkipSMG, sizeof(iSkipSMG), CS_SLOT_PRIMARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipDeagle[] = {DEFIDX_DEAGLE};
	if (TryPickupWeapon(iClient, "weapon_deagle", iSkipDeagle, sizeof(iSkipDeagle), CS_SLOT_SECONDARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipTec9[] = {DEFIDX_DEAGLE, DEFIDX_TEC9, DEFIDX_FIVESEVEN, DEFIDX_CZ75, DEFIDX_DUALIES};
	if (TryPickupWeapon(iClient, "weapon_tec9", iSkipTec9, sizeof(iSkipTec9), CS_SLOT_SECONDARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;
	if (TryPickupWeapon(iClient, "weapon_fiveseven", iSkipTec9, sizeof(iSkipTec9), CS_SLOT_SECONDARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipP250[] = {DEFIDX_DEAGLE, DEFIDX_TEC9, DEFIDX_FIVESEVEN, DEFIDX_CZ75, DEFIDX_P250, DEFIDX_DUALIES};
	if (TryPickupWeapon(iClient, "weapon_p250", iSkipP250, sizeof(iSkipP250), CS_SLOT_SECONDARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;

	int iSkipUSP[] = {DEFIDX_DEAGLE, DEFIDX_TEC9, DEFIDX_FIVESEVEN, DEFIDX_CZ75, DEFIDX_P250, DEFIDX_P2000, DEFIDX_USPS, DEFIDX_DUALIES};
	if (TryPickupWeapon(iClient, "weapon_hkp2000", iSkipUSP, sizeof(iSkipUSP), CS_SLOT_SECONDARY, fClientEyes, g_fBotOrigin[iClient]) != -1)
		return;
}

void ProcessCombat(int iClient, int &iButtons, float fVel[3], float fAngles[3], int iDefIndex, float fSpeed, float fNow)
{
	g_iTarget[iClient] = BotGetEnemy(iClient);

	float fTargetDistance;
	int iZoomLevel;
	bool bIsEnemyVisible = !!GetEntData(iClient, g_iEnemyVisibleOffset, 1);
	bool bIsHiding = BotIsHiding(iClient);
	bool bIsDucking = !!(GetEntityFlags(iClient) & FL_DUCKING);
	bool bIsReloading = IsPlayerReloading(iClient);
	bool bResumeZoom = !!GetEntProp(iClient, Prop_Send, "m_bResumeZoom");

	if (bResumeZoom)
		g_fShootTimestamp[iClient] = fNow;

	if (HasEntProp(g_iActiveWeapon[iClient], Prop_Send, "m_zoomLevel"))
		iZoomLevel = GetEntProp(g_iActiveWeapon[iClient], Prop_Send, "m_zoomLevel");

	if (bIsHiding && (iDefIndex == DEFIDX_AUG || iDefIndex == DEFIDX_SG556) && iZoomLevel == 0)
		iButtons |= IN_ATTACK2;
	else if (!bIsHiding && (iDefIndex == DEFIDX_AUG || iDefIndex == DEFIDX_SG556) && iZoomLevel == 1)
		iButtons |= IN_ATTACK2;

	if (bIsHiding && g_bUncrouch[iClient])
		iButtons &= ~IN_DUCK;

	if (!IsValidClient(g_iTarget[iClient]) || !IsPlayerAlive(g_iTarget[iClient]) || g_fTargetPos[iClient][2] == 0.0)
	{
		g_iPrevTarget[iClient] = g_iTarget[iClient];
		return;
	}

	if (BotMimic_IsPlayerMimicing(iClient))
	{
		if (g_iDoingSmokeNum[iClient] != -1)
			SetNadeTimestamp(g_iDoingSmokeNum[iClient], fNow);

		BotMimic_StopPlayerMimic(iClient);
	}

	if ((eItems_GetWeaponSlotByDefIndex(iDefIndex) == CS_SLOT_KNIFE || eItems_GetWeaponSlotByDefIndex(iDefIndex) == CS_SLOT_GRENADE) && GetTask(iClient) != ESCAPE_FROM_BOMB && GetTask(iClient) != ESCAPE_FROM_FLAMES)
		BotEquipBestWeapon(iClient, true);

	if (bIsEnemyVisible && GetEntityMoveType(iClient) != MOVETYPE_LADDER)
	{
		if (g_iPrevTarget[iClient] == -1)
			g_fCrouchTimestamp[iClient] = fNow + Math_GetRandomFloat(0.23, 0.25);
		fTargetDistance = GetVectorDistance(g_fBotOrigin[iClient], g_fTargetPos[iClient]);

		float fClientEyes[3], fClientAngles[3], fAimPunchAngle[3], fToAimSpot[3], fAimDir[3];
		GetClientEyePosition(iClient, fClientEyes);
		SubtractVectors(g_fTargetPos[iClient], fClientEyes, fToAimSpot);
		GetClientEyeAngles(iClient, fClientAngles);
		GetEntPropVector(iClient, Prop_Send, "m_aimPunchAngle", fAimPunchAngle);
		ScaleVector(fAimPunchAngle, g_cvRecoilScale.FloatValue);
		AddVectors(fClientAngles, fAimPunchAngle, fClientAngles);
		GetViewVector(fClientAngles, fAimDir);

		float fRangeToEnemy = NormalizeVector(fToAimSpot, fToAimSpot);
		float fOnTarget = GetVectorDotProduct(fToAimSpot, fAimDir);
		float fAimTolerance = Cosine(ArcTangent(32.0 / fRangeToEnemy));

		if (g_iPrevTarget[iClient] == -1 && fOnTarget > fAimTolerance)
			g_fCrouchTimestamp[iClient] = fNow + Math_GetRandomFloat(0.23, 0.25);

		if (IsRifleOrHeavy(iDefIndex) || IsSprayWeapon(iDefIndex))
		{
			bool bIsSpray = IsSprayWeapon(iDefIndex);

			if (fOnTarget > fAimTolerance && !bIsDucking && fTargetDistance < 2000.0 && !bIsSpray)
				AutoStop(iClient, fVel, fAngles);
			else if (fTargetDistance > 2000.0 && GetEntDataFloat(iClient, g_iFireWeaponOffset) == fNow)
				AutoStop(iClient, fVel, fAngles);
			if (fOnTarget > fAimTolerance && fTargetDistance < 2000.0)
			{
				iButtons &= ~IN_ATTACK;
				if (!bIsReloading && (fSpeed < 50.0 || bIsDucking || bIsSpray))
				{
					iButtons |= IN_ATTACK;
					SetEntDataFloat(iClient, g_iFireWeaponOffset, fNow);
				}
			}
		}
		else if (iDefIndex == DEFIDX_DEAGLE)
		{
			if (fNow - GetEntDataFloat(iClient, g_iFireWeaponOffset) < 0.15 && !bIsDucking && !bIsReloading)
				AutoStop(iClient, fVel, fAngles);
		}
		else if (iDefIndex == DEFIDX_AWP || iDefIndex == DEFIDX_SSG08)
		{
			if (fTargetDistance < 2750.0 && !bIsReloading && GetEntProp(iClient, Prop_Send, "m_bIsScoped") && fNow - g_fShootTimestamp[iClient] > 0.4 && GetClientAimTarget(iClient, true) == g_iTarget[iClient])
			{
				iButtons |= IN_ATTACK;
				SetEntDataFloat(iClient, g_iFireWeaponOffset, fNow);
			}
		}

		float fClientLoc[3];
		Array_Copy(g_fBotOrigin[iClient], fClientLoc, 3);
		fClientLoc[2] += HalfHumanHeight;
		if (fNow >= g_fCrouchTimestamp[iClient] && !GetEntProp(g_iActiveWeapon[iClient], Prop_Data, "m_bInReload") && IsPointVisible(fClientLoc, g_fTargetPos[iClient]) && fOnTarget > fAimTolerance && fTargetDistance < 2000.0 && IsRifleOrHeavy(iDefIndex))
			iButtons |= IN_DUCK;

		g_iPrevTarget[iClient] = g_iTarget[iClient];
	}
	else
	{
		g_iPrevTarget[iClient] = g_iTarget[iClient];
	}
}

public void OnPlayerSpawn(Event eEvent, const char[] szName, bool bDontBroadcast)
{
    int iClient = GetClientOfUserId(eEvent.GetInt("userid"));
    if (!IsValidClient(iClient))
        return;

    SetPlayerTeammateColor(iClient);

    if (!IsFakeClient(iClient))
        return;

    if (g_bIsProBot[iClient])
    {
        Address pLocalProfile = view_as<Address>(GetEntData(iClient, g_iBotProfileOffset));
        //All these offsets are inside BotProfileManager::Init which has strings for every botprofile parameter
        StoreToAddress(pLocalProfile + view_as<Address>(104), view_as<int>(g_fLookAngleMaxAccel[iClient]), NumberType_Int32);
        StoreToAddress(pLocalProfile + view_as<Address>(116), view_as<int>(g_fLookAngleMaxAccel[iClient]), NumberType_Int32);
        StoreToAddress(pLocalProfile + view_as<Address>(84), view_as<int>(g_fReactionTime[iClient]), NumberType_Int32);
        StoreToAddress(pLocalProfile + view_as<Address>(4), view_as<int>(g_fAggression[iClient]), NumberType_Int32);
    }

    if (g_bUseUSP[iClient] && GetClientTeam(iClient) == CS_TEAM_CT)
    {
        char szWeapon[32];
        GetClientWeapon(iClient, szWeapon, sizeof(szWeapon));

        if (strcmp(szWeapon, "weapon_hkp2000") == 0)
            ReplaceWeapon(iClient, CS_SLOT_SECONDARY, "weapon_usp_silencer");
    }
}

public void BotMimic_OnPlayerStopsMimicing(int iClient, char[] szName, char[] szCategory, char[] szPath)
{
    g_iDoingSmokeNum[iClient] = -1;
    if (IsValidClient(iClient) && IsPlayerAlive(iClient))
    {
        BotEquipBestWeapon(iClient, true);
    }
}

public void OnClientDisconnect(int iClient)
{
	ClearDropClaims(iClient);
	if (g_bAWPPrefInjected[iClient])
		RestoreWeaponPreference(iClient);

	if (g_bDropWeapon[iClient] && g_iDropReceiver[iClient] != -1 && g_iCheapStage[iClient] < 4)
		g_bHasGottenDrop[g_iDropReceiver[iClient]] = false;

	g_iProfileRank[iClient] = 0;
	g_iPlayerColor[iClient] = -1;
	g_bIsProBot[iClient] = false;
	g_bUseCZ75[iClient] = false;
	g_bUseUSP[iClient] = false;
	g_bUseM4A1S[iClient] = false;
	g_bDontSwitch[iClient] = false;
	g_bDropWeapon[iClient] = false;
	g_bHasGottenDrop[iClient] = false;
	g_bCheapDrop[iClient] = false;
	g_bThrowGrenade[iClient] = false;
	g_bUncrouch[iClient] = false;
	g_iTarget[iClient] = -1;
	g_iPrevTarget[iClient] = -1;
	g_iDoingSmokeNum[iClient] = -1;
	g_fNadeArrivedTimestamp[iClient] = 0.0;
	g_iActiveWeapon[iClient] = -1;
	g_iDropReceiver[iClient] = -1;
	g_fLookAngleMaxAccel[iClient] = 0.0;
	g_fReactionTime[iClient] = 0.0;
	g_fAggression[iClient] = 0.0;
	g_fShootTimestamp[iClient] = 0.0;
	g_fThrowNadeTimestamp[iClient] = 0.0;
	g_fCrouchTimestamp[iClient] = 0.0;
	g_fSniperRetreatCooldown[iClient] = 0.0;
	g_fReloadRetreatCooldown[iClient] = 0.0;
	g_fLooseBombMoveCooldown[iClient] = 0.0;
	g_fWeaponPickupCooldown[iClient] = 0.0;
	g_fNadeLineupCooldown[iClient] = 0.0;
	g_fBotCurrentGoal[iClient][0] = 0.0;
	g_fBotCurrentGoal[iClient][1] = 0.0;
	g_fBotCurrentGoal[iClient][2] = 0.0;
	g_fBotNextRepathTime[iClient] = 0.0;
	g_eBotCurrentRoute[iClient] = DEFAULT_ROUTE;
	g_pCurrArea[iClient] = INVALID_NAV_AREA;
	g_szCrosshairCode[iClient][0] = '\0';

	// Newer per-client systems: a reused slot must not inherit a half-finished cheap
	// drop cycle, a stale AWP intent ref, rescue-guard duty (quota ghost), or a stuck
	// episode history from the previous occupant.
	g_iCheapStage[iClient] = 0;
	g_iCheapDefIndex[iClient] = 0;
	g_iAWPIntentRef[iClient] = 0;
	g_bReloadRetreatActive[iClient] = false;
	g_bRescueGuardDuty[iClient] = false;
	g_fStuckSince[iClient] = 0.0;
	g_iStuckStage[iClient] = 0;
	g_iStuckEpisodeCount[iClient] = 0;
	g_fStuckEpisodeEnd[iClient] = 0.0;
	g_fLastWiggle[iClient] = 0.0;
	g_iJumpLoopCount[iClient] = 0;
	g_bJumpHeld[iClient] = false;
	g_fSniperDodgeUntil[iClient] = 0.0;
	g_fMildBlindUntil[iClient] = 0.0;
	g_bBlindSwapped[iClient] = false;
	ResetBombEscape(iClient);

	RequestFrame(UpdateAliveCountsFrame);
    SyncNativeWeaponPreference(iClient, true);
    g_pNativePrefProfile[iClient] = Address_Null;
    g_iNativePrefWeaponDef[iClient] = -1;

}

public void UpdateAliveCountsFrame(any data)
{
	UpdateAliveTeamCounts();
}

void ParseMapNades(const char[] szMap)
{
	delete g_aNades;
	g_aNades = new ArrayList(sizeof(NadeLineup));

	char szPath[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, szPath, sizeof(szPath), "configs/bot_nades.txt");
	
	if (!FileExists(szPath))
	{
		PrintToServer("Configuration file %s is not found.", szPath);
		return;
	}
	
	KeyValues hKv = new KeyValues("Nades");
	if (!hKv.ImportFromFile(szPath))
	{
		delete hKv;
		PrintToServer("Unable to parse Key Values file %s.", szPath);
		return;
	}
	
	if (!hKv.JumpToKey(szMap))
	{
		delete hKv;
		PrintToServer("No nades found for %s.", szMap);
		return;
	}
	
	if (!hKv.GotoFirstSubKey())
	{
		delete hKv;
		PrintToServer("Nades are not configured right for %s.", szMap);
		return;
	}
	
	do
	{
		NadeLineup sNade;
		char szTeam[4];

		hKv.GetVector("position", sNade.fPos);
		hKv.GetVector("lookat", sNade.fLook);
		sNade.iDefIndex = hKv.GetNum("nadedefindex");
		hKv.GetString("replay", sNade.szReplay, sizeof(sNade.szReplay));
		sNade.fTimestamp = hKv.GetFloat("timestamp");

		sNade.iTeam = CS_TEAM_NONE;
		hKv.GetString("team", szTeam, sizeof(szTeam));
		if (strcmp(szTeam, "CT", false) == 0)
			sNade.iTeam = CS_TEAM_CT;
		else if (strcmp(szTeam, "T", false) == 0)
			sNade.iTeam = CS_TEAM_T;

		g_aNades.PushArray(sNade);
	}
	while (hKv.GotoNextKey());
	
	delete hKv;
}

public void LoadSDK()
{
	GameData hConf = new GameData("botstuff.games");
	if (hConf == null)
		SetFailState("Failed to find botstuff.games game config.");

	g_pTheBots = SetupAddress(hConf, "TheBots");
	g_iBotTargetSpotOffset = SetupOffset(hConf, "CCSBot::m_targetSpot");
	g_iBotNearbyEnemiesOffset = SetupOffset(hConf, "CCSBot::m_nearbyEnemyCount");
	g_iFireWeaponOffset = SetupOffset(hConf, "CCSBot::m_fireWeaponTimestamp");
	g_iEnemyVisibleOffset = SetupOffset(hConf, "CCSBot::m_isEnemyVisible");
	g_iBotProfileOffset = SetupOffset(hConf, "CCSBot::m_pLocalProfile");
	g_iBotSafeTimeOffset = SetupOffset(hConf, "CCSBot::m_safeTime");
	g_iBotEnemyOffset = SetupOffset(hConf, "CCSBot::m_enemy");
	g_iBotLookAtSpotStateOffset = SetupOffset(hConf, "CCSBot::m_lookAtSpotState");
	g_iBotMoraleOffset = SetupOffset(hConf, "CCSBot::m_morale");
	g_iBotTaskOffset = SetupOffset(hConf, "CCSBot::m_task");
	g_iBotStateOffset = SetupOffset(hConf, "CCSBot::m_state");
	g_iBotFetchBombStateOffset = SetupOffset(hConf, "CCSBot::m_fetchBombState");
	g_iBotDispositionOffset = SetupOffset(hConf, "CCSBot::m_disposition");
	g_iBotIgnoreEnemiesTimestampOffset = SetupOffset(hConf, "CCSBot::m_ignoreEnemiesTimer.m_timestamp");
	g_iBlindUntilTimeOffset = SetupOffset(hConf, "CCSPlayer::m_blindUntilTime");
	g_iBomberOffset = SetupOffset(hConf, "CCSBot::m_bomber");
	g_iChatterOffset = SetupOffset(hConf, "CCSBot::m_chatter");
	g_iIsStuckOffset = SetupOffset(hConf, "CCSBot::m_isStuck");
	g_iNearbyFriendsOffset = SetupOffset(hConf, "CCSBot::m_nearbyFriendCount");
	g_iDispositionOffset = SetupOffset(hConf, "CCSBot::m_disposition");
	g_iSafeTimeOffset = SetupOffset(hConf, "CCSBot::m_safeTime");
	g_iRoundStartOffset = SetupOffset(hConf, "CCSBotManager::m_roundStartTimestamp");
	g_iEarliestPlantOffset = SetupOffset(hConf, "CCSBotManager::m_earliestBombPlantTimestamp");
	g_iMustRunTimerOffset = SetupOffset(hConf, "CCSBot::m_mustRunTimer");
	g_iLooseBombOffset = SetupOffset(hConf, "CCSBotManager::m_looseBomb");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::MoveTo");
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	if ((g_hBotMoveTo = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::MoveTo");

	StartPrepSDKCall(SDKCall_Entity);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CBaseAnimating::LookupBone");
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
	PrepSDKCall_SetReturnInfo(SDKType_PlainOldData, SDKPass_Plain);
	if ((g_hLookupBone = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CBaseAnimating::LookupBone");

	StartPrepSDKCall(SDKCall_Entity);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CBaseAnimating::GetBonePosition");
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_ByRef, _, VENCODE_FLAG_COPYBACK);
	PrepSDKCall_AddParameter(SDKType_QAngle, SDKPass_ByRef, _, VENCODE_FLAG_COPYBACK);
	if ((g_hGetBonePosition = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CBaseAnimating::GetBonePosition");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::IsVisible");
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer, VDECODE_FLAG_ALLOWNULL);
	PrepSDKCall_SetReturnInfo(SDKType_Bool, SDKPass_Plain);
	if ((g_hBotIsVisible = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::IsVisible");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::IsAtHidingSpot");
	PrepSDKCall_SetReturnInfo(SDKType_Bool, SDKPass_Plain);
	if ((g_hBotIsHiding = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::IsAtHidingSpot");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::EquipBestWeapon");
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	if ((g_hBotEquipBestWeapon = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::EquipBestWeapon");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::SetLookAt");
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	if ((g_hBotSetLookAt = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::SetLookAt");

	StartPrepSDKCall(SDKCall_Raw);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "SetCrosshairCode");
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
	if ((g_hSetCrosshairCode = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: SetCrosshairCode");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Virtual, "Weapon_Switch");
	PrepSDKCall_AddParameter(SDKType_CBaseEntity, SDKPass_Pointer, VDECODE_FLAG_ALLOWNULL);
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	if ((g_hSwitchWeaponCall = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: Weapon_Switch");

	StartPrepSDKCall(SDKCall_Raw);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CBotManager::IsLineBlockedBySmoke");
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	PrepSDKCall_SetReturnInfo(SDKType_Bool, SDKPass_Plain);
	if ((g_hIsLineBlockedBySmoke = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CBotManager::IsLineBlockedBySmoke");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::ThrowGrenade");
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	if ((g_hBotThrowGrenade = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::ThrowGrenade");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSPlayer::AddAccount");
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
	if ((g_hAddMoney = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSPlayer::AddAccount");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::OnAudibleEvent");
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_CBasePlayer, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer, VDECODE_FLAG_ALLOWNULL);
	if ((g_hOnAudibleEvent = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::OnAudibleEvent");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::TryToRetreat");
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_SetReturnInfo(SDKType_Bool, SDKPass_Plain);
	if ((g_hTryToRetreat = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::TryToRetreat");

	StartPrepSDKCall(SDKCall_Raw);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "BotChatterInterface::GoingToPlantTheBomb");
	PrepSDKCall_AddParameter(SDKType_PlainOldData, SDKPass_Plain);
	if ((g_hGoingToPlant = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: BotChatterInterface::GoingToPlantTheBomb");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::Hide");
	PrepSDKCall_AddParameter(SDKType_Vector, SDKPass_Pointer);
	PrepSDKCall_AddParameter(SDKType_Float, SDKPass_Plain);
	PrepSDKCall_AddParameter(SDKType_Bool, SDKPass_Plain);
	if ((g_hBotHide = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::Hide");

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetFromConf(hConf, SDKConf_Signature, "CCSBot::EscapeFromBomb");
	if ((g_hEscapeFromBomb = EndPrepSDKCall()) == null)
		SetFailState("Failed to create SDKCall: CCSBot::EscapeFromBomb");

	delete hConf;
}

public void LoadDetours()
{
	GameData hConf = new GameData("botstuff.games");
	if (hConf == null)
	{
		SetFailState("Failed to load botstuff.games gamedata.");
		return;
	}

	SetupDetour(hConf, "CCSBot::SetLookAt", Hook_Pre, CCSBot_SetLookAt);
	SetupDetour(hConf, "CCSBot::PickNewAimSpot", Hook_Post, CCSBot_PickNewAimSpot);
	SetupDetour(hConf, "BotCOS", Hook_Pre, BotCOSandSIN);
	SetupDetour(hConf, "BotSIN", Hook_Pre, BotCOSandSIN);
	SetupDetour(hConf, "CCSBot::GetPartPosition", Hook_Pre, CCSBot_GetPartPosition);
	SetupDetour(hConf, "CCSBot::OnAudibleEvent", Hook_Pre, CCSBot_OnAudibleEvent);
	SetupDetour(hConf, "CCSBot::CanSeeLooseBomb", Hook_Post, CCSBot_CanSeeLooseBomb);
	SetupDetour(hConf, "CCSBot::Blind", Hook_Pre, CCSBot_Blind);
	SetupDetour(hConf, "CCSBot::Update", Hook_Pre, CCSBot_ThinkPre);
	SetupDetour(hConf, "CCSBot::Update", Hook_Post, CCSBot_ThinkPost);
	SetupDetour(hConf, "CCSBot::Upkeep", Hook_Pre, CCSBot_ThinkPre);
	SetupDetour(hConf, "CCSBot::Upkeep", Hook_Post, CCSBot_ThinkPost);
	SetupDetour(hConf, "CCSBot::Wiggle", Hook_Pre, CCSBot_Wiggle);

	delete hConf;
}

int LookupBone(int iEntity, const char[] szName)
{
	return SDKCall(g_hLookupBone, iEntity, szName);
}

void GetBonePosition(int iEntity, int iBone, float fOrigin[3], float fAngles[3])
{
	SDKCall(g_hGetBonePosition, iEntity, iBone, fOrigin, fAngles);
}

void BotMoveTo(int iClient, float fOrigin[3], RouteType eRouteType)
{
	if (IsBombEscapeCommitted(iClient)) return;
	SDKCall(g_hBotMoveTo, iClient, fOrigin, eRouteType);
}

void SmartBotMoveTo(int iClient, float fNewGoal[3], RouteType eRouteType, float fMinInterval = 1.0)
{
	if (IsBombEscapeCommitted(iClient)) return;
	if (!IsValidClient(iClient))
		return;

	float fNow = GetGameTime();
	float fDistToOldGoal = GetVectorDistance(g_fBotCurrentGoal[iClient], fNewGoal);

	if (fDistToOldGoal > 64.0 || fNow >= g_fBotNextRepathTime[iClient] || g_eBotCurrentRoute[iClient] != eRouteType)
	{
		Array_Copy(fNewGoal, g_fBotCurrentGoal[iClient], 3);
		g_eBotCurrentRoute[iClient] = eRouteType;
		g_fBotNextRepathTime[iClient] = fNow + fMinInterval;
		SDKCall(g_hBotMoveTo, iClient, g_fBotCurrentGoal[iClient], eRouteType);
	}
}

bool BotIsVisible(int iClient, float fPos[3], bool bTestFOV, int iIgnore = -1)
{
	return SDKCall(g_hBotIsVisible, iClient, fPos, bTestFOV, iIgnore);
}

bool BotIsHiding(int iClient)
{
	return SDKCall(g_hBotIsHiding, iClient);
}

void BotEquipBestWeapon(int iClient, bool bMustEquip)
{
	SDKCall(g_hBotEquipBestWeapon, iClient, bMustEquip);
}

void BotSetLookAt(int iClient, const char[] szDesc, const float fPos[3], PriorityType ePri, float fDuration, bool bClearIfClose, float fAngleTolerance, bool bAttack)
{
	SDKCall(g_hBotSetLookAt, iClient, szDesc, fPos, ePri, fDuration, bClearIfClose, fAngleTolerance, bAttack);
}

void BotThrowGrenade(int iClient, const float fTarget[3])
{
	SDKCall(g_hBotThrowGrenade, iClient, fTarget);
}

void BotOnAudibleEvent(int iBot, Event eEvent, int iPlayer, float fRange, PriorityType ePriority, bool bIsHostile, bool bIsFootstep = false, const float fActualOrigin[3] = NULL_VECTOR)
{
	SDKCall(g_hOnAudibleEvent, iBot, eEvent, iPlayer, fRange, ePriority, bIsHostile, bIsFootstep, fActualOrigin);
}

int BotGetEnemy(int iClient)
{
	return GetEntDataEnt2(iClient, g_iBotEnemyOffset);
}

void SetCrosshairCode(Address pCCSPlayerResource, int iClient, const char[] szCode)
{
	SDKCall(g_hSetCrosshairCode, pCCSPlayerResource, iClient, szCode);
}

void AddMoney(int iClient, int iAmount, bool bTrackChange, bool bItemBought, const char[] szItemName)
{
	SDKCall(g_hAddMoney, iClient, iAmount, bTrackChange, bItemBought, szItemName);
}

void SwitchWeapon(int iClient, int iWeapon)
{
	SDKCall(g_hSwitchWeaponCall, iClient, iWeapon, 0);
}

bool BotTryToRetreat(int iClient, float fMaxRange = 400.0, float fDuration = -1.0)
{
	if (IsBombEscapeCommitted(iClient) && !HasLiveCombatEnemy(iClient)) return false;
	return SDKCall(g_hTryToRetreat, iClient, fMaxRange, fDuration);
}

bool IsDefaultPistol(const char[] szWeapon)
{
	return strcmp(szWeapon, "weapon_hkp2000") == 0 || strcmp(szWeapon, "weapon_usp_silencer") == 0 || strcmp(szWeapon, "weapon_glock") == 0;
}

public int Sort_BotMoneyDesc(int iIndex1, int iIndex2, Handle hArray, Handle hHndl)
{
    int iEntry1[2], iEntry2[2];
    GetArrayArray(hArray, iIndex1, iEntry1, sizeof(iEntry1));
    GetArrayArray(hArray, iIndex2, iEntry2, sizeof(iEntry2));

    if (iEntry1[1] > iEntry2[1]) return -1;
    if (iEntry1[1] < iEntry2[1]) return 1;
    return 0;
}

bool IsTopBot(const char[] szName)
{
    for (int i = 0; i < sizeof(g_szTopBotNames); i++)
    {
        if (strcmp(szName, g_szTopBotNames[i]) == 0)
            return true;
    }
    return false;
}

bool CanThrowNade(int iClient)
{
	return (!GetEntProp(iClient, Prop_Send, "m_bIsScoped")
        && GetGameTime() - g_fThrowNadeTimestamp[iClient] > 5.0
		&& IsValidEntity(GetPlayerWeaponSlot(iClient, CS_SLOT_GRENADE)) && HasRetakeGrenadeBudget(iClient));
}

bool HasRetakeGrenadeBudget(int iClient)
{
	if (!g_bBombPlanted || GetClientTeam(iClient) != CS_TEAM_CT) return true;
	if (IsBombEscapeCommitted(iClient) || GetEntProp(iClient, Prop_Send, "m_bIsDefusing")) return false;

	float fDistance, fTravelTime;
	if (!GetBombTravelEstimate(iClient, fDistance, fTravelTime) || fDistance > 1000.0) return false;

	float fTimeLeft = g_fRetakeBombDeadline - GetGameTime();
	float fDefuseTime = GetEntProp(iClient, Prop_Send, "m_bHasDefuser") ? 5.0 : 10.0;
	// Reserve eight extra seconds for the throw and fighting, with a 20s floor.
	float fRequired = fTravelTime + fDefuseTime + 8.0;
	return fTimeLeft >= 20.0 && fTimeLeft > fRequired;
}

int FindLooseBomb()
{
	int iEnt = -1;
	while ((iEnt = FindEntityByClassname(iEnt, "weapon_c4")) != -1)
	{
		int iOwner = GetEntPropEnt(iEnt, Prop_Send, "m_hOwnerEntity");
		if (!IsValidClient(iOwner))
			return iEnt;
	}
	return -1;
}

bool IsCTNearBomb()
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != CS_TEAM_CT)
			continue;

		float fPos[3];
		GetClientAbsOrigin(i, fPos);
		if (GetVectorDistance(fPos, g_fBombPos) < 500.0)
			return true;
	}
	return false;
}

int FindNadeByDefIndex(int iClient, const int[] iDefIndices, int iCount)
{
	for (int i = 0; i < iCount; i++)
	{
		int iWeapon = eItems_FindWeaponByDefIndex(iClient, iDefIndices[i]);
		if (IsValidEntity(iWeapon))
			return iWeapon;
	}
	return -1;
}

// Restrict pickup searches to unowned weapons; a held gun is not a destination.
int FindNearestDroppedWeapon(int iClient, const char[] szClassname)
{
	int iNearest = -1, iEntity = -1;
	float fOrigin[3], fPosition[3], fNearestDistance = -1.0;
	GetClientAbsOrigin(iClient, fOrigin);

	while ((iEntity = FindEntityByClassname(iEntity, szClassname)) != -1)
	{
		if (GetEntPropEnt(iEntity, Prop_Send, "m_hOwnerEntity") != -1
            || (DropReservationOwner(iEntity) != 0 && DropReservationOwner(iEntity) != iClient))
			continue;

		GetEntPropVector(iEntity, Prop_Send, "m_vecOrigin", fPosition);
		float fDistance = GetVectorDistance(fOrigin, fPosition);
		if (iNearest == -1 || fDistance < fNearestDistance)
		{
			iNearest = iEntity;
			fNearestDistance = fDistance;
		}
	}
	return iNearest;
}

int TryPickupWeapon(int iClient, const char[] szClassname, const int[] iSkipList, int iSkipSize, int iSlot, float fClientEyes[3], float fOrigin[3])
{
	int iWeaponEnt = FindNearestDroppedWeapon(iClient, szClassname);
	if (!IsValidEntity(iWeaponEnt))
		return -1;

	int iCurrent = GetPlayerWeaponSlot(iClient, iSlot);
	if (IsValidEntity(iCurrent))
	{
		int iCurrentDef = GetWeaponDefAliased(iCurrent);
		for (int i = 0; i < iSkipSize; i++)
		{
			if (iCurrentDef == iSkipList[i])
				return -1;
		}
	}

	float fLoc[3];
	GetEntPropVector(iWeaponEnt, Prop_Send, "m_vecOrigin", fLoc);

	if (GetVectorLength(fLoc) == 0.0 || !IsPointVisible(fClientEyes, fLoc))
		return -1;

	if (NavMesh_GetNearestArea(fLoc, false, 50.0, false, true) == INVALID_NAV_AREA)
		return -1;

	BotMoveTo(iClient, fLoc, FASTEST_ROUTE);

	if (GetVectorDistance(fOrigin, fLoc) < 50.0 && IsValidEntity(iCurrent))
		CS_DropWeapon(iClient, iCurrent, false);

	return iWeaponEnt;
}

stock void SetupDetour(GameData hGameData, const char[] szConf, HookMode eMode, DHookCallback hCallback)
{
	DynamicDetour hDetour = DynamicDetour.FromConf(hGameData, szConf);
	if (!hDetour.Enable(eMode, hCallback))
		SetFailState("Failed to setup detour for %s", szConf);
	delete hDetour;
}

stock int SetupOffset(GameData hGameConfig, const char[] szName)
{
	int iOffset = hGameConfig.GetOffset(szName);
	if (iOffset == -1)
		SetFailState("Failed to get %s offset.", szName);
	return iOffset;
}

stock Address SetupAddress(GameData hGameConfig, const char[] szName)
{
	Address pAddr = hGameConfig.GetAddress(szName);
	if (!pAddr)
		SetFailState("Failed to get %s address.", szName);
	return pAddr;
}

int GetFriendsWithPrimary(int iClient)
{
	int iCount = 0;
	int iTeam = GetClientTeam(iClient);

	for (int i = 1; i <= MaxClients; i++)
	{
		if (i == iClient || !IsValidClient(i) || !IsPlayerAlive(i))
			continue;

		if (GetClientTeam(i) != iTeam)
			continue;

		if (IsValidEntity(GetPlayerWeaponSlot(i, CS_SLOT_PRIMARY)))
			iCount++;
	}

	return iCount;
}

int GetNearestGrenade(int iClient)
{
	if (g_bBombPlanted)
		return -1;

	int iClosestNade = -1;
	float fOrigin[3], fDist, fClosestDist = -1.0;

	GetClientAbsOrigin(iClient, fOrigin);

	for (int i = 0; i < g_aNades.Length; i++)
	{
		NadeLineup sNade;
		g_aNades.GetArray(i, sNade);

		if ((GetGameTime() - sNade.fTimestamp) < 25.0)
			continue;

		if (GetClientTeam(iClient) != sNade.iTeam)
			continue;

		int iEntity = eItems_FindWeaponByDefIndex(iClient, sNade.iDefIndex);
		if (!IsValidEntity(iEntity))
			continue;

		fDist = GetVectorDistance(fOrigin, sNade.fPos);
		if (fDist > 250.0)
			continue;

		if (fDist < fClosestDist || fClosestDist == -1.0)
		{
			iClosestNade = i;
			fClosestDist = fDist;
		}
	}

	return iClosestNade;
}

stock int GetNearestEntity(int iClient, const char[] szClassname)
{
	int iNearestEntity = -1, iEntity = -1;
	float fClientOrigin[3], fEntityOrigin[3], fDistance, fNearestDistance = -1.0;
	
	GetClientAbsOrigin(iClient, fClientOrigin);
	
	while ((iEntity = FindEntityByClassname(iEntity, szClassname)) != -1)
	{
		GetEntPropVector(iEntity, Prop_Send, "m_vecOrigin", fEntityOrigin);
		fDistance = GetVectorDistance(fClientOrigin, fEntityOrigin);
		
		if (fDistance < fNearestDistance || fNearestDistance == -1.0)
		{
			iNearestEntity = iEntity;
			fNearestDistance = fDistance;
		}
	}
	
	return iNearestEntity;
}

stock int ReplaceWeapon(int iClient, int iSlot, const char[] szClass, bool bHandleMoney = false)
{
	if (bHandleMoney)
	{
		char szAlias[64];
		strcopy(szAlias, sizeof(szAlias), szClass);
		ReplaceString(szAlias, sizeof(szAlias), "weapon_", "");
		CSWeaponID eWeaponID = CS_AliasToWeaponID(szAlias);
		if (eWeaponID != CSWeapon_NONE)
		{
			int iPrice = CS_GetWeaponPrice(iClient, eWeaponID);
			AddMoney(iClient, -iPrice, true, true, szClass);
		}
	}

	int iWeapon = GetPlayerWeaponSlot(iClient, iSlot);
	
	if (IsValidEntity(iWeapon))
	{
		if (GetEntPropEnt(iWeapon, Prop_Send, "m_hOwnerEntity") != iClient)
			SetEntPropEnt(iWeapon, Prop_Send, "m_hOwnerEntity", iClient);
		
		CS_DropWeapon(iClient, iWeapon, false, true);
		AcceptEntityInput(iWeapon, "Kill");
	}
	
	iWeapon = GivePlayerItem(iClient, szClass);
	
	if (IsValidEntity(iWeapon))
		EquipPlayerWeapon(iClient, iWeapon);
	
	return iWeapon;
}

bool IsPlayerReloading(int iClient)
{
	if (!IsValidEntity(g_iActiveWeapon[iClient]))
		return false;

	if (GetEntProp(g_iActiveWeapon[iClient], Prop_Data, "m_bInReload"))
		return true;

	if (GetEntProp(g_iActiveWeapon[iClient], Prop_Data, "m_iClip1") == 0)
		return true;

	if (GetEntPropFloat(g_iActiveWeapon[iClient], Prop_Send, "m_flNextPrimaryAttack") > GetGameTime())
		return true;

	return false;
}

public void BeginQuickSwitch(int iUserId)
{
    int iClient = GetClientOfUserId(iUserId);
    if (!IsValidClient(iClient))
        return;

    SwitchWeapon(iClient, GetPlayerWeaponSlot(iClient, CS_SLOT_KNIFE));
    RequestFrame(FinishQuickSwitch, iUserId);
}

public void FinishQuickSwitch(int iUserId)
{
	int iClient = GetClientOfUserId(iUserId);
	
	if (!IsValidClient(iClient))
		return;
	
	SwitchWeapon(iClient, GetPlayerWeaponSlot(iClient, CS_SLOT_PRIMARY));
}

public Action Timer_AvoidSelfFlash(Handle hTimer, any iUserId)
{
	int iClient = GetClientOfUserId(iUserId);
	if (!IsValidClient(iClient) || !IsPlayerAlive(iClient))
		return Plugin_Stop;

	float fEyePos[3], fEyeAngles[3], fForward[3], fAway[3];
	GetClientEyePosition(iClient, fEyePos);
	GetClientEyeAngles(iClient, fEyeAngles);

	fEyeAngles[1] += (Math_GetRandomFloat(-1.0, 1.0) < 0.0) ? -120.0 : 120.0;
	GetAngleVectors(fEyeAngles, fForward, NULL_VECTOR, NULL_VECTOR);

	fAway[0] = fEyePos[0] + fForward[0] * 1000.0;
	fAway[1] = fEyePos[1] + fForward[1] * 1000.0;
	fAway[2] = fEyePos[2] + fForward[2] * 1000.0;

	BotSetLookAt(iClient, "Avoid Flashbang", fAway, PRIORITY_UNINTERRUPTABLE, 1.5, false, 5.0, false);
	return Plugin_Stop;
}

public Action Timer_EnableSwitch(Handle hTimer, any iUserId)
{
	int iClient = GetClientOfUserId(iUserId);
	
	if (IsValidClient(iClient))
		g_bDontSwitch[iClient] = false;
	
	return Plugin_Stop;
}

public Action Timer_DontForceThrow(Handle hTimer, any iUserId)
{
	int iClient = GetClientOfUserId(iUserId);
	
	if (IsValidClient(iClient))
	{
		g_bThrowGrenade[iClient] = false;
		BotEquipBestWeapon(iClient, true);
	}
	
	return Plugin_Stop;
}

public void DelayThrow(int iUserId)
{
    int iClient = GetClientOfUserId(iUserId);
    
    if (IsValidClient(iClient))
    {
        // Preserve a scoped gun if a queued request outlived its original selection.
        if (GetEntProp(iClient, Prop_Send, "m_bIsScoped"))
        {
            g_bThrowGrenade[iClient] = false;
            return;
        }
        // Recheck before issuing a new throw; an already-issued throw is left alone.
        if (!HasRetakeGrenadeBudget(iClient))
        {
            g_bThrowGrenade[iClient] = false;
            BotEquipBestWeapon(iClient, true);
            return;
        }
        g_bThrowGrenade[iClient] = true;
        CreateTimer(3.0, Timer_DontForceThrow, iUserId);
    }
}

void SelectBestTargetPos(int iClient, float fTargetPos[3])
{
	if (!IsValidClient(g_iTarget[iClient]) || !IsPlayerAlive(g_iTarget[iClient]))
		return;

	int iHeadBone = LookupBone(g_iTarget[iClient], "head_0");
	int iSpineBone = LookupBone(g_iTarget[iClient], "spine_3");
	if (iHeadBone < 0 || iSpineBone < 0)
		return;

	bool bShootSpine;
	float fHead[3], fBody[3], fBad[3];
	GetBonePosition(g_iTarget[iClient], iHeadBone, fHead, fBad);
	GetBonePosition(g_iTarget[iClient], iSpineBone, fBody, fBad);

	fHead[2] += 4.0;

	bool bHeadVisible = BotIsVisible(iClient, fHead, false, -1);
	bool bBodyVisible = bHeadVisible && BotIsVisible(iClient, fBody, false, -1);

	if (bHeadVisible)
	{
		if (bBodyVisible)
		{
			if (!IsValidEntity(g_iActiveWeapon[iClient])) 
				return;

			int iDefIndex = GetWeaponDefAliased(g_iActiveWeapon[iClient]);

			switch (iDefIndex)
			{
				case DEFIDX_AK47, DEFIDX_AUG, DEFIDX_FAMAS, DEFIDX_GALIL, DEFIDX_M249, DEFIDX_M4A4, DEFIDX_MAC10, DEFIDX_P90, DEFIDX_MP5SD, DEFIDX_UMP45, DEFIDX_XM1014, DEFIDX_BIZON, DEFIDX_MAG7, DEFIDX_NEGEV, DEFIDX_SAWEDOFF, DEFIDX_MP7, DEFIDX_MP9, DEFIDX_NOVA, DEFIDX_SG556, DEFIDX_M4A1S:
				{
					float fTargetDistance = GetVectorDistance(g_fBotOrigin[iClient], fHead);
					if (IsItMyChance(70.0) && fTargetDistance < 2000.0)
						bShootSpine = true;
				}
				case DEFIDX_AWP, DEFIDX_G3SG1, DEFIDX_SCAR20:
				{
					bShootSpine = true;
				}
			}
		}
	}
	else
	{
		// Head wasn't visible, check other bones.
		for (int b = 0; b < sizeof(g_szBoneNames); b++)
		{
			int iBone = LookupBone(g_iTarget[iClient], g_szBoneNames[b]);
			if (iBone < 0)
				continue;

			GetBonePosition(g_iTarget[iClient], iBone, fHead, fBad);

			if (BotIsVisible(iClient, fHead, false, -1))
				break;
			else
				fHead[2] = 0.0;
		}
	}

	if (bShootSpine)
		Array_Copy(fBody, fTargetPos, 3);
	else
		Array_Copy(fHead, fTargetPos, 3);
}

stock void GetViewVector(const float fVecAngle[3], float fOutPut[3])
{
    fOutPut[0] = Cosine(fVecAngle[1] * FLOAT_PI / 180.0);
    fOutPut[1] = Sine(fVecAngle[1] * FLOAT_PI / 180.0);
    fOutPut[2] = -Sine(fVecAngle[0] * FLOAT_PI / 180.0);
}

stock float AngleNormalize(float fAngle)
{
    fAngle -= RoundToFloor(fAngle / 360.0) * 360.0;

    if (fAngle > 180.0)
        fAngle -= 360.0;
    else if (fAngle < -180.0)
        fAngle += 360.0;

    return fAngle;
}

stock bool IsPointVisible(float fStart[3], float fEnd[3])
{
    TR_TraceRayFilter(fStart, fEnd, MASK_VISIBLE_AND_NPCS, RayType_EndPoint, TraceEntityFilterStuff);
    return TR_GetFraction() >= 0.9;
}

public bool TraceEntityFilterStuff(int iEntity, int iMask)
{
    return iEntity > MaxClients;
}

stock bool ProcessGrenadeThrow(int iClient, float fTarget[3], int iGrenadeEnt = -1)
{
	if (GetEntProp(iClient, Prop_Send, "m_bIsScoped") || !HasRetakeGrenadeBudget(iClient)) return false;
	int iGrenadeSlot = iGrenadeEnt != -1 ? iGrenadeEnt : GetPlayerWeaponSlot(iClient, CS_SLOT_GRENADE);
	if (!IsValidEntity(iGrenadeSlot))
		return false;

	int iNadeDefIndex = GetWeaponDefAliased(iGrenadeSlot);

	float fGroundTarget[3];
	fGroundTarget[0] = fTarget[0];
	fGroundTarget[1] = fTarget[1];
	fGroundTarget[2] = fTarget[2];

	float fHeight;
	if (NavMesh_GetGroundHeight(fTarget, fHeight))
		fGroundTarget[2] = fHeight;

	float fLookAt[3];
	if (!SolveGrenadeToss(iClient, fGroundTarget, fLookAt, iNadeDefIndex))
		return false;

	Array_Copy(fLookAt, g_fNadeTarget[iClient], 3);
	Array_Copy(fGroundTarget, g_fNadeSolveTarget[iClient], 3);
	g_iNadeSolveDefIndex[iClient] = iNadeDefIndex;
	g_bNadeResolved[iClient] = false;
	SwitchWeapon(iClient, iGrenadeSlot);
	RequestFrame(DelayThrow, GetClientUserId(iClient));
	return true;
}

bool SolveGrenadeToss(int iClient, const float fTarget[3], float fLookAt[3], int iNadeDefIndex)
{
	float fEyePos[3];
	GetClientEyePosition(iClient, fEyePos);

	float fDelta[3];
	SubtractVectors(fTarget, fEyePos, fDelta);

	float fTargetDist = GetVectorLength(fDelta);
	if (fTargetDist < 250.0)
		return false;

	float fYaw = ArcTangent2(fDelta[1], fDelta[0]) * 180.0 / FLOAT_PI;
	float fGrav = g_cvGravity.FloatValue * 0.4;
	float fThrowSpeed = 750.0 * 0.9;

	// Closed-form ballistic inversion (validated against the engine's own prediction
	// physics): for speed v, gravity g, horizontal distance d, height h, the launch
	// pitch hitting the target is atan((v^2 ± sqrt(v^4 - g(g d^2 + 2 h v^2))) / (g d)).
	// Two roots: low arc and high arc. Simulating just these (plus a small fallback
	// scan when geometry blocks the arc) replaces the old 64-simulation pitch sweep.
	float fHorizDist = SquareRoot(fDelta[0] * fDelta[0] + fDelta[1] * fDelta[1]);
	float fHeight = fDelta[2];

	float fV2 = fThrowSpeed * fThrowSpeed;
	float fDisc = fV2 * fV2 - fGrav * (fGrav * fHorizDist * fHorizDist + 2.0 * fHeight * fV2);

	float fBestDist = 999999.0;
	float fBestPitch = 0.0;

	if (fDisc >= 0.0 && fHorizDist > 1.0)
	{
		float fRoot = SquareRoot(fDisc);

		// Launch-space pitches (engine convention: negative = up), low arc then high arc
		float fCandidates[2];
		fCandidates[0] = -ArcTangent2(fV2 - fRoot, fGrav * fHorizDist) * 180.0 / FLOAT_PI;
		fCandidates[1] = -ArcTangent2(fV2 + fRoot, fGrav * fHorizDist) * 180.0 / FLOAT_PI;

		for (int c = 0; c < 2; c++)
		{
			// Invert the engine's view->launch pitch mapping: launch = view - 10 + |view|/9
			float fLaunch = fCandidates[c];
			float fViewPitch = (fLaunch >= -10.0) ? (fLaunch + 10.0) * 9.0 / 10.0 : (fLaunch + 10.0) * 9.0 / 8.0;
			if (fViewPitch < -75.0 || fViewPitch > 75.0)
				continue;

			float fLandPos[3];
			SimulateGrenade(fEyePos, fYaw, fLaunch, fThrowSpeed, fGrav, iNadeDefIndex, fLandPos);

			float fDist = GetVectorDistance(fLandPos, fTarget);
			if (fDist < fBestDist)
			{
				fBestDist = fDist;
				fBestPitch = fViewPitch;
			}

			// Low arc landed on target: no need to try the mortar arc
			if (fBestDist <= 100.0)
				break;
		}
	}

	// Direct arcs blocked by geometry: small probe scan around the low arc
	if (fBestDist > 200.0)
	{
		float fCenter = fBestPitch;
		for (float fPitch = fCenter - 15.0; fPitch <= fCenter + 15.0; fPitch += 5.0)
		{
			if (fPitch < -75.0 || fPitch > 75.0)
				continue;

			float fLaunchPitch = -10.0 + fPitch + FloatAbs(fPitch) * 10.0 / 90.0;

			float fLandPos[3];
			SimulateGrenade(fEyePos, fYaw, fLaunchPitch, fThrowSpeed, fGrav, iNadeDefIndex, fLandPos);

			float fDist = GetVectorDistance(fLandPos, fTarget);
			if (fDist < fBestDist)
			{
				fBestDist = fDist;
				fBestPitch = fPitch;
			}
		}
	}

	if (fBestDist > 200.0)
		return false;

	float fFinalLandPos[3];
	float fFinalLaunchPitch = -10.0 + fBestPitch + FloatAbs(fBestPitch) * 10.0 / 90.0;
	SimulateGrenade(fEyePos, fYaw, fFinalLaunchPitch, fThrowSpeed, fGrav, iNadeDefIndex, fFinalLandPos);

	fFinalLandPos[2] += 10.0;
	float fTargetRaised[3];
	fTargetRaised[0] = fTarget[0];
	fTargetRaised[1] = fTarget[1];
	fTargetRaised[2] = fTarget[2] + 10.0;

	if (!IsPointVisible(fFinalLandPos, fTargetRaised))
		return false;

	float fDir[3], fAngles[3];
	fAngles[0] = fBestPitch;
	fAngles[1] = fYaw;
	fAngles[2] = 0.0;
	GetAngleVectors(fAngles, fDir, NULL_VECTOR, NULL_VECTOR);

	fLookAt[0] = fEyePos[0] + fDir[0] * 1000.0;
	fLookAt[1] = fEyePos[1] + fDir[1] * 1000.0;
	fLookAt[2] = fEyePos[2] + fDir[2] * 1000.0;

	return true;
}

void SimulateGrenade(const float fEyePos[3], float fYaw, float fLaunchPitch, float fSpeed, float fGravity, int iNadeDefIndex, float fEndPos[3])
{
	float fAngles[3], fDir[3];
	fAngles[0] = fLaunchPitch;
	fAngles[1] = fYaw;
	fAngles[2] = 0.0;

	GetAngleVectors(fAngles, fDir, NULL_VECTOR, NULL_VECTOR);
	NormalizeVector(fDir, fDir);

	float fVel[3], fPos[3], fNext[3];
	fVel[0] = fDir[0] * fSpeed;
	fVel[1] = fDir[1] * fSpeed;
	fVel[2] = fDir[2] * fSpeed;

	// Trace 22 units forward from eye, back up 6 units
	float fSpawn[3];
	fSpawn[0] = fEyePos[0] + fDir[0] * 22.0;
	fSpawn[1] = fEyePos[1] + fDir[1] * 22.0;
	fSpawn[2] = fEyePos[2] + fDir[2] * 22.0;

	float fMins[3] = {-2.0, -2.0, -2.0};
	float fMaxs[3] = {2.0, 2.0, 2.0};

	TR_TraceHullFilter(fEyePos, fSpawn, fMins, fMaxs, MASK_SOLID, TraceEntityFilterStuff);
	float fFrac = TR_GetFraction();
	TR_GetEndPosition(fPos);

	// Only back up if we have enough room (don't push behind eyes)
	if (fFrac * 22.0 > 6.0)
	{
		fPos[0] -= fDir[0] * 6.0;
		fPos[1] -= fDir[1] * 6.0;
		fPos[2] -= fDir[2] * 6.0;
	}

	float fDt = GetTickInterval();
	int iBounces;
	float fDetonateTime = GetNadeDetonateTime(iNadeDefIndex);
	float fThinkInterval = (iNadeDefIndex == DEFIDX_MOLOTOV || iNadeDefIndex == DEFIDX_INCENDIARY) ? 0.1 : 0.2;
	float fNextThink = fThinkInterval;
	float fMolotovMaxSlopeZ = Cosine(DegToRad(g_cvMolotovMaxSlope.FloatValue));

	for (float t = 0.0; t <= 60.0; t += fDt)
	{
		float fNewVelZ = fVel[2] - fGravity * fDt;
		float fAvgVelZ = (fVel[2] + fNewVelZ) * 0.5;

		float fMove[3];
		fMove[0] = fVel[0] * fDt;
		fMove[1] = fVel[1] * fDt;
		fMove[2] = fAvgVelZ * fDt;
		fVel[2] = fNewVelZ;

		fNext[0] = fPos[0] + fMove[0];
		fNext[1] = fPos[1] + fMove[1];
		fNext[2] = fPos[2] + fMove[2];

		TR_TraceHullFilter(fPos, fNext, fMins, fMaxs, MASK_SHOT_HULL, TraceEntityFilterStuff);

		if (TR_GetFraction() != 1.0)
		{
			float fFraction = TR_GetFraction();
			TR_GetEndPosition(fNext);

			float fNormal[3];
			TR_GetPlaneNormal(INVALID_HANDLE, fNormal);
			int iHitEnt = TR_GetEntityIndex();

			// Molotov/incendiary ground detonation
			if ((iNadeDefIndex == DEFIDX_MOLOTOV || iNadeDefIndex == DEFIDX_INCENDIARY) && fNormal[2] >= fMolotovMaxSlopeZ)
			{
				if (iHitEnt == 0 || !IsValidClient(iHitEnt))
				{
					Array_Copy(fNext, fEndPos, 3);
					return;
				}
			}

			// Reflect velocity (PhysicsClipVelocity with overbounce 2.0)
			float fDot = GetVectorDotProduct(fVel, fNormal);
			fVel[0] -= 2.0 * fDot * fNormal[0];
			fVel[1] -= 2.0 * fDot * fNormal[1];
			fVel[2] -= 2.0 * fDot * fNormal[2];

			// STOP_EPSILON - zero out tiny velocity components
			for (int i = 0; i < 3; i++)
			{
				if (fVel[i] > -0.1 && fVel[i] < 0.1)
					fVel[i] = 0.0;
			}

			// Apply elasticity
			float fElasticity = 0.45;
			if (iHitEnt > 0)
			{
				if (IsValidClient(iHitEnt))
					fElasticity *= 0.3;
				else if (HasEntProp(iHitEnt, Prop_Send, "m_flElasticity"))
					fElasticity *= GetEntPropFloat(iHitEnt, Prop_Send, "m_flElasticity");
			}

			if (fElasticity > 0.9)
				fElasticity = 0.9;

			ScaleVector(fVel, fElasticity);

			// Speed dampening on floor hits at high speed
			if (fNormal[2] > 0.7)
			{
				float fSpeedSq = GetVectorDotProduct(fVel, fVel);
				if (fSpeedSq > 96000.0)
				{
					float fVelNorm[3];
					NormalizeVector(fVel, fVelNorm);
					float fDotClamp = GetVectorDotProduct(fVelNorm, fNormal);
					if (fDotClamp > 0.5)
						ScaleVector(fVel, 1.0 - fDotClamp + 0.5);
				}

				if (fSpeedSq < 400.0) // 20^2
				{
					fVel[0] = 0.0;
					fVel[1] = 0.0;
					fVel[2] = 0.0;
					Array_Copy(fNext, fEndPos, 3);
					return;
				}
			}

			// Continue for remainder of tick (traced re-push)
			float fRemaining = (1.0 - fFraction) * fDt;
			if (fRemaining > 0.0)
			{
				float fPush[3];
				fPush[0] = fNext[0] + fVel[0] * fRemaining;
				fPush[1] = fNext[1] + fVel[1] * fRemaining;
				fPush[2] = fNext[2] + fVel[2] * fRemaining;

				TR_TraceHullFilter(fNext, fPush, fMins, fMaxs, MASK_SHOT_HULL, TraceEntityFilterStuff);
				TR_GetEndPosition(fNext);
			}

			iBounces++;
			if (iBounces > 20)
			{
				Array_Copy(fNext, fEndPos, 3);
				return;
			}
		}

		Array_Copy(fNext, fPos, 3);

		// Think-based detonation
		if (t >= fNextThink)
		{
			switch (iNadeDefIndex)
			{
				case DEFIDX_HE, DEFIDX_FLASH:
				{
					if (t >= fDetonateTime)
					{
						Array_Copy(fPos, fEndPos, 3);
						return;
					}
				}
				case DEFIDX_SMOKE:
				{
					if (GetVectorDotProduct(fVel, fVel) <= 0.01) // 0.1^2
					{
						Array_Copy(fPos, fEndPos, 3);
						return;
					}
				}
				case DEFIDX_DECOY:
				{
					if (GetVectorDotProduct(fVel, fVel) < 0.04) // 0.2^2
					{
						Array_Copy(fPos, fEndPos, 3);
						return;
					}
				}
				case DEFIDX_MOLOTOV, DEFIDX_INCENDIARY:
				{
					if (t >= fDetonateTime)
					{
						Array_Copy(fPos, fEndPos, 3);
						return;
					}
				}
			}
			fNextThink = t + fThinkInterval;
		}
	}

	Array_Copy(fPos, fEndPos, 3);
}

float GetNadeDetonateTime(int iNadeDefIndex)
{
	switch (iNadeDefIndex)
	{
		case DEFIDX_HE, DEFIDX_FLASH:
			return 1.5;
		case DEFIDX_MOLOTOV, DEFIDX_INCENDIARY:
			return g_cvMolotovDetonateTime.FloatValue;
	}
	return 60.0; // smoke/decoy detonate by velocity, not time
}

stock bool LineGoesThroughSmoke(const float fFrom[3], const float fTo[3])
{	
    return SDKCall(g_hIsLineBlockedBySmoke, g_pTheBots, fFrom, fTo);
}

stock bool IsSniperRifle(int iDefIndex)
{
	return iDefIndex == DEFIDX_AWP || iDefIndex == DEFIDX_SSG08 || iDefIndex == DEFIDX_SCAR20 || iDefIndex == DEFIDX_G3SG1;
}

stock bool IsRifleOrHeavy(int iDefIndex)
{
	switch (iDefIndex)
	{
		case DEFIDX_AK47, DEFIDX_AUG, DEFIDX_FAMAS, DEFIDX_GALIL, DEFIDX_M249, DEFIDX_M4A4, DEFIDX_NEGEV, DEFIDX_SG556, DEFIDX_M4A1S:
			return true;
	}
	return false;
}

stock bool IsSprayWeapon(int iDefIndex)
{
	switch (iDefIndex)
	{
		case DEFIDX_MAC10, DEFIDX_P90, DEFIDX_MP5SD, DEFIDX_UMP45, DEFIDX_XM1014, DEFIDX_BIZON, DEFIDX_MP7, DEFIDX_MP9:
			return true;
	}
	return false;
}

int GetTeamAverageMoney(int iTeam)
{
	int iTotal, iCount;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || !IsPlayerAlive(i) || GetClientTeam(i) != iTeam)
			continue;

		iTotal += GetEntProp(i, Prop_Send, "m_iAccount");
		iCount++;
	}
	return iCount > 0 ? iTotal / iCount : 0;
}

stock bool IsSafe(int iClient)
{
	return IsFakeClient(iClient) && (GetGameTime() - g_fFreezeTimeEnd) < GetEntDataFloat(iClient, g_iBotSafeTimeOffset);
}

stock TaskType GetTask(int iClient)
{
    return IsFakeClient(iClient) ? view_as<TaskType>(GetEntData(iClient, g_iBotTaskOffset)) : view_as<TaskType>(-1);
}

stock DispositionType GetDisposition(int iClient)
{
    return IsFakeClient(iClient) ? view_as<DispositionType>(GetEntData(iClient, g_iBotDispositionOffset)) : view_as<DispositionType>(-1);
}

stock void SetDisposition(int iClient, DispositionType eDisposition)
{
	if(!IsFakeClient(iClient))
		return;
		
	SetEntData(iClient, g_iBotDispositionOffset, eDisposition);
}

stock void SetPlayerTeammateColor(int iClient)
{
	if (GetClientTeam(iClient) <= CS_TEAM_SPECTATOR)
		return;

	if (g_iPlayerColor[iClient] > -1)
		return;

	for (int iColor = 0; iColor < 5; iColor++)
	{
		bool bColorTaken = false;

		for (int iOther = 1; iOther <= MaxClients; iOther++)
		{
			if (!IsValidClient(iOther))
				continue;

			if (GetClientTeam(iOther) != GetClientTeam(iClient))
				continue;

			if (g_iPlayerColor[iOther] == iColor && iOther != iClient)
			{
				bColorTaken = true;
				break;
			}
		}

		if (!bColorTaken)
		{
			g_iPlayerColor[iClient] = iColor;
			return;
		}
	}

	g_iPlayerColor[iClient] = -1;
}

void AutoStop(int iClient, float fVel[3], float fAngles[3])
{
    float fPlayerVelocity[3], fVelAngle[3];
    GetEntPropVector(iClient, Prop_Data, "m_vecAbsVelocity", fPlayerVelocity);

    float fSpeed = GetVectorLength(fPlayerVelocity);
    if (fSpeed < 1.0)
        return;

    GetVectorAngles(fPlayerVelocity, fVelAngle);
    fVelAngle[1] = fAngles[1] - fVelAngle[1];

    float fDirForward[3];
    GetAngleVectors(fVelAngle, fDirForward, NULL_VECTOR, NULL_VECTOR);

    fVel[0] = -fDirForward[0] * fSpeed;
    fVel[1] = -fDirForward[1] * fSpeed;
}

stock int GetNumWinsToClinch()
{
	int iOvertimePlaying = GameRules_GetProp("m_nOvertimePlaying");
	int iMaxRounds = g_cvMaxRounds.IntValue;
	bool bCanClinch = g_cvCanClinch.BoolValue;
	int iOvertimeMaxRounds = g_cvOTMaxRounds.IntValue;
	
	return (iMaxRounds > 0 && bCanClinch) ? (iMaxRounds / 2) + 1 + iOvertimePlaying * (iOvertimeMaxRounds / 2) : -1;
}

stock bool IsTeamForcing(int iTeam)
{
	return (iTeam == CS_TEAM_T) ? g_bForceT : g_bForceCT;
}

stock bool IsResetRound()
{
	int iMaxRounds = g_cvMaxRounds.IntValue;
	if (g_iCurrentRound == 0 || g_iCurrentRound == iMaxRounds / 2)
		return true;

	int iOTHalf = g_cvOTMaxRounds.IntValue / 2;
	if (iOTHalf > 0 && g_iCurrentRound >= iMaxRounds && (g_iCurrentRound - iMaxRounds) % iOTHalf == 0)
		return true;

	return false;
}

stock bool IsItMyChance(float fChance)
{
    return (fChance > 0.0) && (Math_GetRandomFloat(0.0, 100.0) <= fChance);
}

stock bool IsValidClient(int iClient)
{
	return (iClient > 0 && iClient <= MaxClients && IsClientConnected(iClient) && IsClientInGame(iClient) && !IsClientSourceTV(iClient));
}

void SetNadeTimestamp(int iIndex, float fTime)
{
	NadeLineup sNade;
	g_aNades.GetArray(iIndex, sNade);
	sNade.fTimestamp = fTime;
	g_aNades.SetArray(iIndex, sNade);
}

void ResetNadeTimestamps()
{
	for (int i = 0; i < g_aNades.Length; i++)
	{
		NadeLineup sNade;
		g_aNades.GetArray(i, sNade);
		sNade.fTimestamp = 0.0;
		g_aNades.SetArray(i, sNade);
	}
}
