// =============================================================================
//  NPC HOSTAGE SYSTEM (open.mp & SA-MP)
// =============================================================================

#define FILTERSCRIPT

#if defined __has_include
    #if __has_include(<open.mp>)
        #include <open.mp>
    #else
        #include <a_samp>
    #endif
#else
    #tryinclude <open.mp>
    #if !defined OPENMP
        #include <a_samp>
    #endif
#endif

#include <FCNPC>
#include <GPS>
#include <sscanf2>
#include <zcmd>

#if !defined DIALOG_STYLE_TABLIST_HEADER
    #define DIALOG_STYLE_TABLIST_HEADER 5
#endif

#define MAX_HOSTAGES_PER_PLAYER 3
#define FEAR_DECAY_RATE 0.5 
#define FEAR_TICK_RATE 500

enum E_HOSTAGE_DATA
{
    hNPCID,
    hControllerID,
    Float:hFear,
    hState, // 0 = Idle, 1 = Hands Up, 2 = Following, 3 = Kneeling, 4 = Panicked
    bool:hIsFollowing,
    bool:hIsInVehicle,
    bool:hBlindfolded,
    hSpawnSkin
}

new HostageData[MAX_PLAYERS][MAX_HOSTAGES_PER_PLAYER][E_HOSTAGE_DATA];
new PlayerHostageCount[MAX_PLAYERS] = {0, ...};

enum E_NPC_HOSTAGE_GLOBAL
{
    bool:npcIsHostage,
    bool:npcIsWanderer,
    npcControllerID,
    npcSlotIndex,
    Float:npcFear,
    npcState,
    bool:npcIsFollowing,
    bool:npcIsInVehicle,
    bool:npcBlindfolded,
    bool:npcIsFleeing,
    npcSpawnSkin
}

new NPCHostageGlobal[MAX_PLAYERS][E_NPC_HOSTAGE_GLOBAL];

#define DIALOG_HOSTAGE_LIST 2049
#define DIALOG_HOSTAGE_CTRL 2050

new const Float:LSSpawnPoints[][] = {
    {1481.0, -1750.0, 15.0}, // City Hall / Pershing Square
    {1154.0, -1770.0, 14.0}, // Pershing Square/PD
    {1368.0, -1279.0, 13.5}, // Ammunation Commerce
    {1722.0, -1888.0, 13.5}, // Ganton/Groove Street
    {2244.0, -1665.0, 15.5}, // Ten Green Bottles Ganton
    {2036.0, -1404.0, 17.0}, // Jefferson
    {1173.0, -1323.0, 14.0}, // Hospital LS / Market
    {924.0, -1352.0, 13.5},  // Market Station
    {325.0, -1799.0, 4.5},   // Santa Maria Beach
    {491.0, -1727.0, 11.0},  // Santa Maria Beach Pier
    {831.0, -1102.0, 24.0},  // Cemetery / Temple
    {1462.0, -1013.0, 26.0}, // Mulholland Intersection
    {1804.0, -1929.0, 13.5}, // Idlewood Gas Station
    {1922.0, -1777.0, 13.5}, // Idlewood 24/7
    {1180.0, -901.0, 43.0},  // Richman
    {1430.0, -2287.0, 13.5}, // LS Airport Entrance
    {2435.0, -1671.0, 13.5}, // East LS
    {2101.0, -1803.0, 13.5}, // Ganton / Idlewood border
    {1002.0, -1675.0, 13.5}, // LS Bank Area
    {587.0, -1245.0, 17.5}   // Verona Mall Area
};

new const MaleFirstNames[][] = {
    "James", "John", "Robert", "Michael", "William", "David", "Richard", "Joseph", "Thomas", "Charles",
    "Christopher", "Daniel", "Matthew", "Anthony", "Mark", "Donald", "Steven", "Paul", "Andrew", "Joshua",
    "Kenneth", "Kevin", "Brian", "George", "Edward", "Ronald", "Timothy", "Jason", "Jeffrey", "Ryan",
    "Jacob", "Gary", "Nicholas", "Eric", "Jonathan", "Stephen", "Larry", "Justin", "Scott", "Brandon",
    "Benjamin", "Samuel", "Gregory", "Alexander", "Frank", "Patrick", "Raymond", "Jack", "Dennis", "Jerry"
};

new const FemaleFirstNames[][] = {
    "Mary", "Patricia", "Jennifer", "Linda", "Elizabeth", "Barbara", "Susan", "Jessica", "Sarah", "Karen",
    "Lisa", "Nancy", "Betty", "Margaret", "Sandra", "Ashley", "Kimberly", "Emily", "Donna", "Michelle",
    "Carol", "Amanda", "Dorothy", "Melissa", "Deborah", "Stephanie", "Rebecca", "Sharon", "Laura", "Cynthia",
    "Kathleen", "Amy", "Shirley", "Angela", "Helen", "Anna", "Brenda", "Pamela", "Nicole", "Samantha",
    "Katherine", "Emma", "Ruth", "Christine", "Catherine", "Debra", "Rachel", "Carolyn", "Janet", "Virginia"
};

new const LastNames[][] = {
    "Smith", "Johnson", "Williams", "Brown", "Jones", "Miller", "Davis", "Garcia", "Rodriguez", "Wilson",
    "Martinez", "Anderson", "Taylor", "Thomas", "Hernandez", "Moore", "Martin", "Jackson", "Thompson", "White",
    "Lopez", "Lee", "Gonzalez", "Harris", "Clark", "Lewis", "Robinson", "Walker", "Perez", "Hall",
    "Young", "Allen", "Sanchez", "Wright", "King", "Scott", "Green", "Baker", "Adams", "Nelson",
    "Hill", "Ramirez", "Campbell", "Mitchell", "Roberts", "Carter", "Phillips", "Evans", "Turner", "Torres"
};

forward DestroyReleasedNPC(npcid);
forward InitiateNPCHostage(playerid, npcid);
forward ShowHostageControlDialog(playerid, slot);
forward ReleaseHostage(npcid);
forward ExecuteHostage(npcid);
forward EnterHostagePanicFlee(npcid);
forward TriggerNPCSpawns();
forward OrderNPCWander(npcid);
forward DelayedNPCKill(npcid);
forward ResetWandererAfterFlee(npcid);
forward HostageTimerTick();

public OnFilterScriptInit()
{
    printf("\n-------------------------------------------------------------");
    printf(" NPC Hostage System Filterscript Loaded  ");
    printf("-------------------------------------------------------------\n");

    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        NPCHostageGlobal[i][npcIsHostage] = false;
        NPCHostageGlobal[i][npcIsWanderer] = false;
        NPCHostageGlobal[i][npcControllerID] = INVALID_PLAYER_ID;
        NPCHostageGlobal[i][npcSlotIndex] = -1;
        NPCHostageGlobal[i][npcFear] = 0.0;
        NPCHostageGlobal[i][npcState] = 0;
        NPCHostageGlobal[i][npcIsFollowing] = false;
        NPCHostageGlobal[i][npcIsInVehicle] = false;
        NPCHostageGlobal[i][npcBlindfolded] = false;
        NPCHostageGlobal[i][npcIsFleeing] = false;
        NPCHostageGlobal[i][npcSpawnSkin] = 0;

        PlayerHostageCount[i] = 0;
        for(new j = 0; j < MAX_HOSTAGES_PER_PLAYER; j++)
        {
            HostageData[i][j][hNPCID] = INVALID_PLAYER_ID;
            HostageData[i][j][hControllerID] = INVALID_PLAYER_ID;
            HostageData[i][j][hFear] = 0.0;
            HostageData[i][j][hState] = 0;
            HostageData[i][j][hIsFollowing] = false;
            HostageData[i][j][hIsInVehicle] = false;
            HostageData[i][j][hBlindfolded] = false;
            HostageData[i][j][hSpawnSkin] = 0;
        }
    }
    
    SetTimer("TriggerNPCSpawns", 5000, false);
    SetTimer("HostageTimerTick", 500, true);
    return 1;
}

public OnFilterScriptExit()
{
    
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(FCNPC_IsValid(i))
        {
            FCNPC_Destroy(i);
        }
    }
    printf("Hostage System Filterscript Unloaded.");
    return 1;
}

public OnPlayerConnect(playerid)
{
    PlayerHostageCount[playerid] = 0;
    for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
    {
        HostageData[playerid][i][hNPCID] = INVALID_PLAYER_ID;
        HostageData[playerid][i][hControllerID] = INVALID_PLAYER_ID;
        HostageData[playerid][i][hFear] = 0.0;
        HostageData[playerid][i][hState] = 0;
        HostageData[playerid][i][hIsFollowing] = false;
        HostageData[playerid][i][hIsInVehicle] = false;
        HostageData[playerid][i][hBlindfolded] = false;
        HostageData[playerid][i][hSpawnSkin] = 0;
    }
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    if(PlayerHostageCount[playerid] > 0)
    {
        for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
        {
            new npcid = HostageData[playerid][i][hNPCID];
            if(npcid != INVALID_PLAYER_ID && FCNPC_IsValid(npcid))
            {
                ReleaseHostage(npcid);
            }
        }
    }
    return 1;
}

stock Float:GetDistanceBetweenPoints(Float:x1, Float:y1, Float:z1, Float:x2, Float:y2, Float:z2)
{
    return VectorSize(x1 - x2, y1 - y2, z1 - z2);
}

stock IsThreatWeapon(weaponid)
{
    switch(weaponid)
    {
        case 22..34, 38: return 1; 
    }
    return 0;
}

stock SendProximityMessage(npcid, Float:max_dist, color, const msg[])
{
    if (npcid == INVALID_PLAYER_ID || !IsPlayerConnected(npcid)) return 0;
    
    new Float:nx, Float:ny, Float:nz;
    GetPlayerPos(npcid, nx, ny, nz);
    
    new vw = GetPlayerVirtualWorld(npcid);
    new interior = GetPlayerInterior(npcid);
    
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(IsPlayerConnected(i) && !IsPlayerNPC(i))
        {
            if(GetPlayerVirtualWorld(i) == vw && GetPlayerInterior(i) == interior)
            {
                if(GetPlayerDistanceFromPoint(i, nx, ny, nz) <= max_dist)
                {
                    SendClientMessage(i, color, msg);
                }
            }
        }
    }
    return 1;
}

stock IsVehicleLocked(vehicleid)
{
    new engine, lights, alarm, doors, bonnet, boot, objective;
    GetVehicleParamsEx(vehicleid, engine, lights, alarm, doors, bonnet, boot, objective);
    return (doors == 1);
}

stock GetVacantPassengerSeat(vehicleid)
{
    new bool:seatTaken[4] = {false, ...};
    for(new i = 0; i < MAX_PLAYERS; i++)
    {
        if(IsPlayerConnected(i) && IsPlayerInAnyVehicle(i) && GetPlayerVehicleID(i) == vehicleid)
        {
            new seat = GetPlayerVehicleSeat(i);
            if(seat >= 0 && seat < 4)
            {
                seatTaken[seat] = true;
            }
        }
    }
    for(new s = 1; s < 4; s++)
    {
        if(!seatTaken[s]) return s;
    }
    return -1;
}

stock GetNearbyLSNode(Float:x, Float:y, Float:z, &Float:outX, &Float:outY, &Float:outZ)
{
    new MapNode:node = INVALID_MAP_NODE_ID;
    GetClosestMapNodeToPoint(x, y, z, node);
    if(node == INVALID_MAP_NODE_ID)
    {
        new Float:ang = float(random(360));
        new Float:dist = 15.0 + float(random(25));
        outX = x + dist * floatsin(-ang, degrees);
        outY = y + dist * floatcos(-ang, degrees);
        outZ = z;
        return 0;
    }
    
    new count = 0;
    GetMapNodeConnectionCount(node, count);
    if(count > 0)
    {
        new randIdx = random(count);
        new Connection:conn = INVALID_CONNECTION_ID;
        GetMapNodeConnection(node, randIdx, conn);
        new MapNode:target = INVALID_MAP_NODE_ID;
        GetConnectionTarget(conn, target);
        if(target != INVALID_MAP_NODE_ID)
        {
            GetMapNodePos(target, outX, outY, outZ);
            outZ += 1.15;
            return 1;
        }
    }
    
    GetMapNodePos(node, outX, outY, outZ);
    outZ += 1.15;
    return 1;
}

public TriggerNPCSpawns()
{
    Spawn100WanderingNPCs();
}

stock Spawn100WanderingNPCs()
{
    new name[40];
    new Float:sx, Float:sy, Float:sz, Float:sa;
    new skin;
    
    new civSkins[] = {2, 7, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 28, 29, 30, 47, 48, 59, 60, 72, 73, 101, 137, 170, 180, 188};
    
    for(new i = 0; i < 100; i++)
    {
        new sp = i % sizeof(LSSpawnPoints);
        sx = LSSpawnPoints[sp][0] + (float(random(30)) - 15.0);
        sy = LSSpawnPoints[sp][1] + (float(random(30)) - 15.0);
        sz = LSSpawnPoints[sp][2] + 0.5;
        sa = float(random(360));
        
        new MapNode:node = INVALID_MAP_NODE_ID;
        GetClosestMapNodeToPoint(sx, sy, sz, node);
        if(node != INVALID_MAP_NODE_ID)
        {
            GetMapNodePos(node, sx, sy, sz);
            sz += 1.15;
        }
        
        new isFemale = random(2);
        if(isFemale)
        {
            format(name, sizeof(name), "%s_%s", FemaleFirstNames[random(sizeof(FemaleFirstNames))], LastNames[random(sizeof(LastNames))]);
        }
        else
        {
            format(name, sizeof(name), "%s_%s", MaleFirstNames[random(sizeof(MaleFirstNames))], LastNames[random(sizeof(LastNames))]);
        }
        
        new npcid = FCNPC_Create(name);
        if(npcid != INVALID_PLAYER_ID)
        {
            skin = civSkins[random(sizeof(civSkins))];
            FCNPC_Spawn(npcid, skin, sx, sy, sz);
            FCNPC_SetAngle(npcid, sa);
            
            NPCHostageGlobal[npcid][npcIsHostage] = false;
            NPCHostageGlobal[npcid][npcIsWanderer] = true;
            
            SetTimerEx("OrderNPCWander", 3000 + random(5000), false, "i", npcid);
        }
    }
    printf("[Hostage AI]: Successfully spawned 100 unique wandering civilians in LS.");
}

public OrderNPCWander(npcid)
{
    if(!FCNPC_IsValid(npcid) || !FCNPC_IsSpawned(npcid) || FCNPC_IsDead(npcid)) return;
    if(NPCHostageGlobal[npcid][npcIsHostage] || NPCHostageGlobal[npcid][npcIsFleeing]) return;
    
    new Float:nx, Float:ny, Float:nz;
    FCNPC_GetPosition(npcid, nx, ny, nz);
    
    new Float:fx, Float:fy, Float:fz;
    GetNearbyLSNode(nx, ny, nz, fx, fy, fz);
    
    FCNPC_GoTo(npcid, fx, fy, fz, FCNPC_MOVE_TYPE_WALK, FCNPC_MOVE_SPEED_WALK, FCNPC_MOVE_MODE_AUTO, FCNPC_MOVE_PATHFINDING_AUTO);
}

public FCNPC_OnReachDestination(npcid)
{
    if(NPCHostageGlobal[npcid][npcIsWanderer] && !NPCHostageGlobal[npcid][npcIsHostage])
    {
        SetTimerEx("OrderNPCWander", 2000 + random(4000), false, "i", npcid);
    }
    return 1;
}

public HostageTimerTick()
{
    for(new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        if(!IsPlayerConnected(playerid) || IsPlayerNPC(playerid)) continue;
        
        new weapon = GetPlayerWeapon(playerid);
        if(!IsThreatWeapon(weapon)) continue;
        
        new targetid = GetPlayerTargetPlayer(playerid);
        if(targetid == INVALID_PLAYER_ID) continue;
        
        if(!IsPlayerNPC(targetid) || !FCNPC_IsValid(targetid)) continue;
        
        new Float:px, Float:py, Float:pz, Float:nx, Float:ny, Float:nz;
        GetPlayerPos(playerid, px, py, pz);
        FCNPC_GetPosition(targetid, nx, ny, nz);
        
        if(GetDistanceBetweenPoints(px, py, pz, nx, ny, nz) > 15.0) continue;
        
        if(NPCHostageGlobal[targetid][npcIsHostage])
        {
            if(NPCHostageGlobal[targetid][npcControllerID] == playerid)
            {
                NPCHostageGlobal[targetid][npcFear] += 2.5; 
                if(NPCHostageGlobal[targetid][npcFear] > 100.0) NPCHostageGlobal[targetid][npcFear] = 100.0;
            }
            continue;
        }
        
        if(PlayerHostageCount[playerid] >= MAX_HOSTAGES_PER_PLAYER)
        {
            SendClientMessage(playerid, 0xFF6B6BFF, "Error: You cannot control more than 3 hostages simultaneously!");
            continue;
        }
        
        InitiateNPCHostage(playerid, targetid);
    }

    for(new n = 0; n < MAX_PLAYERS; n++)
    {
        if(FCNPC_IsValid(n) && NPCHostageGlobal[n][npcIsHostage])
        {
            new playerid = NPCHostageGlobal[n][npcControllerID];
            new slot = NPCHostageGlobal[n][npcSlotIndex];
            
            new Float:pHealth;
            GetPlayerHealth(playerid, pHealth);
            
            if(!IsPlayerConnected(playerid) || GetPlayerState(playerid) == PLAYER_STATE_WASTED || pHealth <= 0.0)
            {
                ReleaseHostage(n);
                continue;
            }
            
            NPCHostageGlobal[n][npcFear] -= FEAR_DECAY_RATE;
            if(NPCHostageGlobal[n][npcFear] < 0.0) NPCHostageGlobal[n][npcFear] = 0.0;
            
            new Float:px, Float:py, Float:pz, Float:nx, Float:ny, Float:nz;
            GetPlayerPos(playerid, px, py, pz);
            FCNPC_GetPosition(n, nx, ny, nz);
            new Float:dist = GetDistanceBetweenPoints(px, py, pz, nx, ny, nz);
            
            if(NPCHostageGlobal[n][npcIsFleeing])
            {
                if(!FCNPC_IsMoving(n))
                {
                    NPCHostageGlobal[n][npcIsFleeing] = false;
                    NPCHostageGlobal[n][npcState] = 3; 
                    FCNPC_ApplyAnimation(n, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                }
                
                HostageData[playerid][slot][hFear] = NPCHostageGlobal[n][npcFear];
                HostageData[playerid][slot][hState] = NPCHostageGlobal[n][npcState];
                continue;
            }
            
            if(NPCHostageGlobal[n][npcFear] >= 100.0 && random(100) < 5 && !NPCHostageGlobal[n][npcIsFollowing] && !NPCHostageGlobal[n][npcIsInVehicle])
            {
                EnterHostagePanicFlee(n);
                continue;
            }
            
            if(NPCHostageGlobal[n][npcIsFollowing] && !NPCHostageGlobal[n][npcIsInVehicle])
            {
                if(dist > 15.0)
                {
                    NPCHostageGlobal[n][npcIsFollowing] = false;
                    HostageData[playerid][slot][hIsFollowing] = false;
                    FCNPC_Stop(n);
                    
                    FCNPC_ResetAnimation(n);
                    FCNPC_ClearAnimations(n);
                    
                    if(NPCHostageGlobal[n][npcState] == 3)
                        FCNPC_ApplyAnimation(n, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                    else
                        FCNPC_ApplyAnimation(n, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
                        
                    SendClientMessage(playerid, 0xFF6B6BFF, "Error: Your hostage has lost track of you because you ran too far!");
                }
                else if(dist > 2.0)
                {
                    if (!FCNPC_IsMoving(n))
                    {
                        FCNPC_ResetAnimation(n);
                        FCNPC_ClearAnimations(n);
                    }
                    FCNPC_GoToPlayer(n, playerid, FCNPC_MOVE_TYPE_RUN, FCNPC_MOVE_SPEED_RUN);
                }
                else
                {
                    if (FCNPC_IsMoving(n))
                    {
                        FCNPC_Stop(n);
                        FCNPC_SetAngleToPlayer(n, playerid);
                        
                        FCNPC_ResetAnimation(n);
                        FCNPC_ClearAnimations(n);

                        if(NPCHostageGlobal[n][npcState] == 3)
                            FCNPC_ApplyAnimation(n, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                        else
                            FCNPC_ApplyAnimation(n, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
                    }
                    else
                    {
                        FCNPC_SetAngleToPlayer(n, playerid);
                    }
                }
            }
            
            HostageData[playerid][slot][hFear] = NPCHostageGlobal[n][npcFear];
            HostageData[playerid][slot][hState] = NPCHostageGlobal[n][npcState];
        }
    }
}

public OnPlayerWeaponShot(playerid, weaponid, hittype, hitid, Float:fX, Float:fY, Float:fZ)
{
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    
    for(new n = 0; n < MAX_PLAYERS; n++)
    {
        if(FCNPC_IsValid(n) && FCNPC_IsSpawned(n) && !FCNPC_IsDead(n))
        {
            new Float:nx, Float:ny, Float:nz;
            FCNPC_GetPosition(n, nx, ny, nz);
            new Float:dist = GetDistanceBetweenPoints(px, py, pz, nx, ny, nz);
            
            if(dist <= 20.0)
            {
                if(NPCHostageGlobal[n][npcIsHostage])
                {
                    NPCHostageGlobal[n][npcFear] += 20.0;
                    if(NPCHostageGlobal[n][npcFear] > 100.0) NPCHostageGlobal[n][npcFear] = 100.0;

                    FCNPC_Stop(n);
                    FCNPC_ApplyAnimation(n, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                }
                else if(NPCHostageGlobal[n][npcIsWanderer])
                {
                    FCNPC_Stop(n);
                    
                    new Float:fx, Float:fy, Float:fz;
                    GetNearbyLSNode(nx, ny, nz, fx, fy, fz);
                    
                    FCNPC_GoTo(n, fx, fy, fz, FCNPC_MOVE_TYPE_SPRINT, FCNPC_MOVE_SPEED_SPRINT);
                    NPCHostageGlobal[n][npcIsFleeing] = true;

                    SetTimerEx("ResetWandererAfterFlee", 8000, false, "i", n);
                }
            }
        }
    }
    return 1;
}

public InitiateNPCHostage(playerid, npcid)
{
    new slot = -1;
    for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
    {
        if(HostageData[playerid][i][hNPCID] == INVALID_PLAYER_ID)
        {
            slot = i;
            break;
        }
    }
    if(slot == -1) return 0;
    
    NPCHostageGlobal[npcid][npcIsHostage] = true;
    NPCHostageGlobal[npcid][npcControllerID] = playerid;
    NPCHostageGlobal[npcid][npcSlotIndex] = slot;
    NPCHostageGlobal[npcid][npcFear] = 50.0;
    NPCHostageGlobal[npcid][npcState] = 1; // Hands up
    NPCHostageGlobal[npcid][npcBlindfolded] = false;
    NPCHostageGlobal[npcid][npcIsFleeing] = false;
    NPCHostageGlobal[npcid][npcSpawnSkin] = FCNPC_GetSkin(npcid);
    
    HostageData[playerid][slot][hNPCID] = npcid;
    HostageData[playerid][slot][hControllerID] = playerid;
    HostageData[playerid][slot][hFear] = 50.0;
    HostageData[playerid][slot][hState] = 1;
    HostageData[playerid][slot][hIsFollowing] = false;
    HostageData[playerid][slot][hIsInVehicle] = false;
    HostageData[playerid][slot][hBlindfolded] = false;
    HostageData[playerid][slot][hSpawnSkin] = FCNPC_GetSkin(npcid);
    
    PlayerHostageCount[playerid]++;
    
    FCNPC_Stop(npcid);
    FCNPC_SetAngleToPlayer(npcid, playerid);

    FCNPC_ApplyAnimation(npcid, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
    
    new msg[128];
    format(msg, sizeof(msg), "~b~HOSTAGE CAPTURED~n~~w~Use ~g~/hostage~w~ to command!");
    GameTextForPlayer(playerid, msg, 4000, 3);
    return 1;
}

public EnterHostagePanicFlee(npcid)
{
    new playerid = NPCHostageGlobal[npcid][npcControllerID];
    new slot = NPCHostageGlobal[npcid][npcSlotIndex];
    
    NPCHostageGlobal[npcid][npcIsFleeing] = true;
    NPCHostageGlobal[npcid][npcIsFollowing] = false;
    NPCHostageGlobal[npcid][npcState] = 4; // Panicked
    
    HostageData[playerid][slot][hIsFollowing] = false;
    
    new Float:nx, Float:ny, Float:nz;
    FCNPC_GetPosition(npcid, nx, ny, nz);
    new Float:fx, Float:fy, Float:fz;
    GetNearbyLSNode(nx, ny, nz, fx, fy, fz);

    FCNPC_GoTo(npcid, fx, fy, fz, FCNPC_MOVE_TYPE_SPRINT, FCNPC_MOVE_SPEED_SPRINT);
    
    SendClientMessage(playerid, 0xFF6B6BFF, "Warning: Your hostage has panicked under extreme fear and is running away!");
}

public ReleaseHostage(npcid)
{
    if(!FCNPC_IsValid(npcid) || !NPCHostageGlobal[npcid][npcIsHostage]) return 0;
    
    new playerid = NPCHostageGlobal[npcid][npcControllerID];
    new slot = NPCHostageGlobal[npcid][npcSlotIndex];
    
    FCNPC_Stop(npcid);
    FCNPC_ResetAnimation(npcid);
    FCNPC_ClearAnimations(npcid);
    
    new Float:nx, Float:ny, Float:nz;
    FCNPC_GetPosition(npcid, nx, ny, nz);
    new Float:fx, Float:fy, Float:fz;
    GetNearbyLSNode(nx, ny, nz, fx, fy, fz);
    
    FCNPC_GoTo(npcid, fx, fy, fz, FCNPC_MOVE_TYPE_RUN, FCNPC_MOVE_SPEED_RUN);
    SetTimerEx("DestroyReleasedNPC", 8000, false, "i", npcid);
    
    if(playerid != INVALID_PLAYER_ID)
    {
        HostageData[playerid][slot][hNPCID] = INVALID_PLAYER_ID;
        HostageData[playerid][slot][hControllerID] = INVALID_PLAYER_ID;
        HostageData[playerid][slot][hFear] = 0.0;
        HostageData[playerid][slot][hState] = 0;
        HostageData[playerid][slot][hIsFollowing] = false;
        HostageData[playerid][slot][hIsInVehicle] = false;
        HostageData[playerid][slot][hBlindfolded] = false;
        
        PlayerHostageCount[playerid]--;
        if(PlayerHostageCount[playerid] < 0) PlayerHostageCount[playerid] = 0;
    }
    
    NPCHostageGlobal[npcid][npcIsHostage] = false;
    NPCHostageGlobal[npcid][npcControllerID] = INVALID_PLAYER_ID;
    NPCHostageGlobal[npcid][npcSlotIndex] = -1;
    NPCHostageGlobal[npcid][npcFear] = 0.0;
    NPCHostageGlobal[npcid][npcState] = 0;
    NPCHostageGlobal[npcid][npcBlindfolded] = false;
    NPCHostageGlobal[npcid][npcIsFleeing] = false;
    return 1;
}

public DestroyReleasedNPC(npcid)
{
    if(FCNPC_IsValid(npcid) && !NPCHostageGlobal[npcid][npcIsHostage])
    {
        FCNPC_Destroy(npcid);
    }
}

public ExecuteHostage(npcid)
{
    if(!FCNPC_IsValid(npcid) || !NPCHostageGlobal[npcid][npcIsHostage]) return 0;
    
    new playerid = NPCHostageGlobal[npcid][npcControllerID];
    new slot = NPCHostageGlobal[npcid][npcSlotIndex];

    FCNPC_Stop(npcid);
    FCNPC_ApplyAnimation(npcid, "PED", "KO_shot_face", 4.1, 0, 1, 1, 1, 0);
 
    SetTimerEx("DelayedNPCKill", 1500, false, "i", npcid);
    
    if(playerid != INVALID_PLAYER_ID)
    {
        HostageData[playerid][slot][hNPCID] = INVALID_PLAYER_ID;
        HostageData[playerid][slot][hControllerID] = INVALID_PLAYER_ID;
        HostageData[playerid][slot][hFear] = 0.0;
        HostageData[playerid][slot][hState] = 0;
        HostageData[playerid][slot][hIsFollowing] = false;
        HostageData[playerid][slot][hIsInVehicle] = false;
        HostageData[playerid][slot][hBlindfolded] = false;
        
        PlayerHostageCount[playerid]--;
        if(PlayerHostageCount[playerid] < 0) PlayerHostageCount[playerid] = 0;
    }
    
    NPCHostageGlobal[npcid][npcIsHostage] = false;
    NPCHostageGlobal[npcid][npcControllerID] = INVALID_PLAYER_ID;
    NPCHostageGlobal[npcid][npcSlotIndex] = -1;
    NPCHostageGlobal[npcid][npcFear] = 0.0;
    NPCHostageGlobal[npcid][npcState] = 0;
    NPCHostageGlobal[npcid][npcBlindfolded] = false;
    NPCHostageGlobal[npcid][npcIsFleeing] = false;
    
    SetTimerEx("DestroyReleasedNPC", 10000, false, "i", npcid);
    return 1;
}

public DelayedNPCKill(npcid)
{
    if(FCNPC_IsValid(npcid) && FCNPC_IsSpawned(npcid) && !FCNPC_IsDead(npcid))
    {
        FCNPC_Kill(npcid);
    }
    return 1;
}

public ResetWandererAfterFlee(npcid)
{
    if(FCNPC_IsValid(npcid) && FCNPC_IsSpawned(npcid) && !FCNPC_IsDead(npcid))
    {
        if(NPCHostageGlobal[npcid][npcIsWanderer] && !NPCHostageGlobal[npcid][npcIsHostage])
        {
            FCNPC_Stop(npcid);
            FCNPC_ResetAnimation(npcid);
            FCNPC_ClearAnimations(npcid);
            OrderNPCWander(npcid);
        }
    }
    return 1;
}

public ShowHostageControlDialog(playerid, slot)
{
    new npcid = HostageData[playerid][slot][hNPCID];
    if(npcid == INVALID_PLAYER_ID || !FCNPC_IsValid(npcid)) return;
    
    new npcName[MAX_PLAYER_NAME] = "", header[128], info[1024];
    GetPlayerName(npcid, npcName, sizeof(npcName));
    format(header, sizeof(header), "{3498DB}[Hostage Control]: {FFFFFF}%s", npcName);
    
    format(info, sizeof(info), "Command Option\tStatus / Info\tAction\n");
    
    if(HostageData[playerid][slot][hIsFollowing])
        format(info, sizeof(info), "%s{FFFFFF}1. Make NPC Follow\t{2ECC71}ACTIVE (Following)\t{E74C3C}[Halt]\n", info);
    else
        format(info, sizeof(info), "%s{FFFFFF}1. Make NPC Follow\t{E74C3C}INACTIVE (Stopped)\t{2ECC71}[Order]\n", info);
        
    if(HostageData[playerid][slot][hState] == 1)
        format(info, sizeof(info), "%s{FFFFFF}2. Hands Up / Down\t{2ECC71}ACTIVE (Hands Up)\t{E74C3C}[Lower]\n", info);
    else
        format(info, sizeof(info), "%s{FFFFFF}2. Hands Up / Down\t{E74C3C}INACTIVE (Hands Down)\t{2ECC71}[Raise]\n", info);
        
    if(HostageData[playerid][slot][hState] == 3)
        format(info, sizeof(info), "%s{FFFFFF}3. Kneel Down\t{2ECC71}ACTIVE (Kneeling)\t{E74C3C}[Stand Up]\n", info);
    else
        format(info, sizeof(info), "%s{FFFFFF}3. Kneel Down\t{E74C3C}INACTIVE (Standing)\t{2ECC71}[Order Kneel]\n", info);
        
    new inVehStr[64];
    if(IsPlayerInAnyVehicle(npcid)) format(inVehStr, sizeof(inVehStr), "{2ECC71}Inside Vehicle (Seat: %d)", FCNPC_GetVehicleSeat(npcid));
    else format(inVehStr, sizeof(inVehStr), "{E74C3C}Outside Vehicle");
    format(info, sizeof(info), "%s{FFFFFF}4. Get In Vehicle\t%s\t{2ECC71}[Board]\n", info, inVehStr);
    
    format(info, sizeof(info), "%s{FFFFFF}5. Get Out Vehicle\t%s\t{E74C3C}[De-board]\n", info, inVehStr);
    
    new blindfoldStatus[32];
    if(HostageData[playerid][slot][hBlindfolded]) format(blindfoldStatus, sizeof(blindfoldStatus), "{E74C3C}BLINDFOLDED");
    else format(blindfoldStatus, sizeof(blindfoldStatus), "{2ECC71}NONE");
    format(info, sizeof(info), "%s{FFFFFF}6. Blindfold (RP)\t%s\t{2ECC71}[Toggle]\n", info, blindfoldStatus);
    
    new Float:fear = HostageData[playerid][slot][hFear];
    new fearColor[16];
    if(fear > 70.0) format(fearColor, sizeof(fearColor), "{E74C3C}");
    else if(fear > 30.0) format(fearColor, sizeof(fearColor), "{FFC107}");
    else format(fearColor, sizeof(fearColor), "{2ECC71}");
    
    format(info, sizeof(info), "%s{FFFFFF}7. Threaten Hostage\t%sFear: %.0f%%\t{2ECC71}[Shout]\n", info, fearColor, fear);
    format(info, sizeof(info), "%s{FFFFFF}8. Release Hostage\t{2ECC71}Set free cleanly\t{2ECC71}[Release]\n", info);
    format(info, sizeof(info), "%s{FFFFFF}9. Execute Hostage\t{E74C3C}RP Execution\t{E74C3C}[DESTRUCTIVE]", info);
    
    SetPVarInt(playerid, "ActiveHostageSlot", slot);
    ShowPlayerDialog(playerid, DIALOG_HOSTAGE_CTRL, DIALOG_STYLE_TABLIST_HEADER, header, info, "Select", "Back");
}

public OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if(dialogid == DIALOG_HOSTAGE_LIST)
    {
        if(!response) return 1;
        
        new count = 0, selected_slot = -1;
        for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
        {
            new npcid = HostageData[playerid][i][hNPCID];
            if(npcid != INVALID_PLAYER_ID && FCNPC_IsValid(npcid))
            {
                if(count == listitem)
                {
                    selected_slot = i;
                    break;
                }
                count++;
            }
        }
        
        if(selected_slot != -1)
        {
            ShowHostageControlDialog(playerid, selected_slot);
        }
        else
        {
            cmd_hostage(playerid, "");
        }
        return 1;
    }
    
    if(dialogid == DIALOG_HOSTAGE_CTRL)
    {
        new slot = GetPVarInt(playerid, "ActiveHostageSlot");
        new npcid = HostageData[playerid][slot][hNPCID];
        
        if(!response)
        {
            DeletePVar(playerid, "ActiveHostageSlot");
            cmd_hostage(playerid, "");
            return 1;
        }
        
        if(npcid == INVALID_PLAYER_ID || !FCNPC_IsValid(npcid))
        {
            DeletePVar(playerid, "ActiveHostageSlot");
            cmd_hostage(playerid, "");
            return 1;
        }
        
        new npcName[MAX_PLAYER_NAME] = "", msg[128], pName[MAX_PLAYER_NAME];
        GetPlayerName(npcid, npcName, sizeof(npcName));
        GetPlayerName(playerid, pName, sizeof(pName));
        
        switch(listitem)
        {
            case 0:
            {
                if(HostageData[playerid][slot][hIsFollowing])
                {
                    HostageData[playerid][slot][hIsFollowing] = false;
                    NPCHostageGlobal[npcid][npcIsFollowing] = false;
                    FCNPC_Stop(npcid);
                    
                    FCNPC_ResetAnimation(npcid);
                    FCNPC_ClearAnimations(npcid);

                    if(HostageData[playerid][slot][hState] == 3)
                        FCNPC_ApplyAnimation(npcid, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                    else
                        FCNPC_ApplyAnimation(npcid, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
                    
                    format(msg, sizeof(msg), "* %s orders their hostage %s to stop following.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~r~HALTED~n~~w~Hostage stopped", 2500, 3);
                }
                else
                {
                    if(HostageData[playerid][slot][hFear] < 30.0 && random(100) < 50)
                    {
                        SendClientMessage(playerid, 0xFF6B6BFF, "Error: Your hostage's fear is too low! Threaten them to make them comply.");
                    }
                    else
                    {
                        HostageData[playerid][slot][hIsFollowing] = true;
                        NPCHostageGlobal[npcid][npcIsFollowing] = true;
                        NPCHostageGlobal[npcid][npcState] = 2;
                        HostageData[playerid][slot][hState] = 2;
                        
                        FCNPC_ResetAnimation(npcid);
                        FCNPC_ClearAnimations(npcid);
                        FCNPC_GoToPlayer(npcid, playerid, FCNPC_MOVE_TYPE_RUN, FCNPC_MOVE_SPEED_RUN);
                        
                        format(msg, sizeof(msg), "* %s orders their hostage %s to follow them.", pName, npcName);
                        SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                        GameTextForPlayer(playerid, "~b~FOLLOWING~n~~w~Hostage follows you", 2500, 3);
                    }
                }
            }
            case 1:
            {
                HostageData[playerid][slot][hIsFollowing] = false;
                NPCHostageGlobal[npcid][npcIsFollowing] = false;
                FCNPC_Stop(npcid);

                FCNPC_ResetAnimation(npcid);
                FCNPC_ClearAnimations(npcid);

                if(HostageData[playerid][slot][hState] == 1)
                {
                    HostageData[playerid][slot][hState] = 0;
                    NPCHostageGlobal[npcid][npcState] = 0;
                    FCNPC_ApplyAnimation(npcid, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                    
                    format(msg, sizeof(msg), "* %s orders their hostage %s to lower their hands.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~r~HANDS DOWN~n~~w~Hands lowered", 2500, 3);
                }
                else
                {
                    HostageData[playerid][slot][hState] = 1;
                    NPCHostageGlobal[npcid][npcState] = 1;
                    FCNPC_ApplyAnimation(npcid, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
                    
                    format(msg, sizeof(msg), "* %s orders their hostage %s to put their hands up.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~g~HANDS UP~n~~w~Hands raised", 2500, 3);
                }
            }
            case 2:
            {
                HostageData[playerid][slot][hIsFollowing] = false;
                NPCHostageGlobal[npcid][npcIsFollowing] = false;
                FCNPC_Stop(npcid);

                FCNPC_ResetAnimation(npcid);
                FCNPC_ClearAnimations(npcid);

                if(HostageData[playerid][slot][hState] == 3)
                {
                    HostageData[playerid][slot][hState] = 1;
                    NPCHostageGlobal[npcid][npcState] = 1;
                    FCNPC_ApplyAnimation(npcid, "PED", "handsup", 4.0, 0, 0, 0, 1, 0);
                    
                    format(msg, sizeof(msg), "* %s orders their hostage %s to stand up.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~g~STOOD UP~n~~w~Hostage stands", 2500, 3);
                }
                else
                {
                    HostageData[playerid][slot][hState] = 3;
                    NPCHostageGlobal[npcid][npcState] = 3;
                    
                    FCNPC_ApplyAnimation(npcid, "PED", "cower", 4.0, 0, 0, 0, 1, 0);
                    
                    format(msg, sizeof(msg), "* %s orders their hostage %s to kneel down.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~g~KNEELING~n~~w~Hostage kneels", 2500, 3);
                }
            }
            case 3:
            {
                if(HostageData[playerid][slot][hIsInVehicle])
                {
                    SendClientMessage(playerid, 0xFF6B6BFF, "Error: Your hostage is already inside a vehicle!");
                }
                else
                {
                    new Float:nx, Float:ny, Float:nz;
                    FCNPC_GetPosition(npcid, nx, ny, nz);
                    new closestVeh = INVALID_VEHICLE_ID;
                    new Float:minDist = 15.0;
                    
                    for(new v = 1; v < MAX_VEHICLES; v++)
                    {
                        if(GetVehicleModel(v) != 0)
                        {
                            new Float:vx, Float:vy, Float:vz;
                            GetVehiclePos(v, vx, vy, vz);
                            new Float:dist = GetDistanceBetweenPoints(nx, ny, nz, vx, vy, vz);
                            if(dist < minDist)
                            {
                                minDist = dist;
                                closestVeh = v;
                            }
                        }
                    }
                    
                    if(closestVeh == INVALID_VEHICLE_ID)
                    {
                        SendClientMessage(playerid, 0xFF6B6BFF, "Error: No vehicle found within 15 meters of the hostage!");
                    }
                    else
                    {
                        if(IsVehicleLocked(closestVeh))
                        {
                            SendClientMessage(playerid, 0xFF6B6BFF, "Error: The nearest vehicle is locked!");
                        }
                        else
                        {
                            new seat = GetVacantPassengerSeat(closestVeh);
                            if(seat == -1)
                            {
                                SendClientMessage(playerid, 0xFF6B6BFF, "Error: The nearest vehicle has no vacant passenger seats!");
                            }
                            else
                            {
                                HostageData[playerid][slot][hIsInVehicle] = true;
                                NPCHostageGlobal[npcid][npcIsInVehicle] = true;
                                
                                FCNPC_Stop(npcid);
                                FCNPC_ResetAnimation(npcid);
                                FCNPC_ClearAnimations(npcid);
                                
                                FCNPC_EnterVehicle(npcid, closestVeh, seat, FCNPC_MOVE_TYPE_WALK);
                                
                                format(msg, sizeof(msg), "* %s orders %s to enter the vehicle.", pName, npcName);
                                SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                                GameTextForPlayer(playerid, "~g~BOARDING~n~~w~Entering vehicle...", 2500, 3);
                            }
                        }
                    }
                }
            }
            case 4:
            {
                if(!HostageData[playerid][slot][hIsInVehicle])
                {
                    SendClientMessage(playerid, 0xFF6B6BFF, "Error: Your hostage is not inside a vehicle!");
                }
                else
                {
                    HostageData[playerid][slot][hIsInVehicle] = false;
                    NPCHostageGlobal[npcid][npcIsInVehicle] = false;
                    
                    FCNPC_ExitVehicle(npcid);
                    
                    format(msg, sizeof(msg), "* %s orders %s to get out of the vehicle.", pName, npcName);
                    SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
                    GameTextForPlayer(playerid, "~r~DE-BOARDING~n~~w~Exiting vehicle...", 2500, 3);
                }
            }
            case 5:
            {
                HostageData[playerid][slot][hBlindfolded] = !HostageData[playerid][slot][hBlindfolded];
                NPCHostageGlobal[npcid][npcBlindfolded] = HostageData[playerid][slot][hBlindfolded];
                
                new actionStr[32];
                if(HostageData[playerid][slot][hBlindfolded])
                {
                    format(actionStr, sizeof(actionStr), "places a blindfold on");
                    GameTextForPlayer(playerid, "~r~BLINDFOLDED~n~~w~Hostage blindfolded", 2500, 3);
                }
                else
                {
                    format(actionStr, sizeof(actionStr), "removes the blindfold from");
                    GameTextForPlayer(playerid, "~g~UNBLINDFOLDED~n~~w~Blindfold removed", 2500, 3);
                }
                
                format(msg, sizeof(msg), "* %s %s %s.", pName, actionStr, npcName);
                SendProximityMessage(playerid, 15.0, 0x9B59B6FF, msg);
            }
            case 6:
            {
                NPCHostageGlobal[npcid][npcFear] += 15.0;
                if(NPCHostageGlobal[npcid][npcFear] > 100.0) NPCHostageGlobal[npcid][npcFear] = 100.0;
                HostageData[playerid][slot][hFear] = NPCHostageGlobal[npcid][npcFear];
                
                format(msg, sizeof(msg), "* %s screams at their hostage: Shut your mouth and don't make a sound or you're dead!", pName);
                SendProximityMessage(playerid, 15.0, 0xE74C3CFF, msg);
                GameTextForPlayer(playerid, "~r~SHOUTED~n~~w~Fear level increased!", 2500, 3);
            }
            case 7:
            {
                ReleaseHostage(npcid);
                DeletePVar(playerid, "ActiveHostageSlot");
                GameTextForPlayer(playerid, "~g~RELEASED~n~~w~Hostage set free", 3000, 3);
                return 1;
            }
            case 8:
            {
                ExecuteHostage(npcid);
                DeletePVar(playerid, "ActiveHostageSlot");
                GameTextForPlayer(playerid, "~r~EXECUTED~n~~w~Hostage eliminated", 4000, 3);
                return 1;
            }
        }
        
        ShowHostageControlDialog(playerid, slot);
        return 1;
    }
    return 0;
}

public OnPlayerDeath(playerid, killerid, reason)
{
    if(PlayerHostageCount[playerid] > 0)
    {
        for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
        {
            new npcid = HostageData[playerid][i][hNPCID];
            if(npcid != INVALID_PLAYER_ID && FCNPC_IsValid(npcid))
            {
                ReleaseHostage(npcid);
            }
        }
    }
    return 1;
}

public FCNPC_OnDeath(npcid, killerid, reason)
{
    if(NPCHostageGlobal[npcid][npcIsHostage])
    {
        new playerid = NPCHostageGlobal[npcid][npcControllerID];
        new slot = NPCHostageGlobal[npcid][npcSlotIndex];
        
        new npcName[MAX_PLAYER_NAME] = "", msg[128];
        GetPlayerName(npcid, npcName, sizeof(npcName));
        format(msg, sizeof(msg), "* Hostage %s has died/been killed!", npcName);
        SendProximityMessage(npcid, 20.0, 0xE74C3CFF, msg);
        
        if(playerid != INVALID_PLAYER_ID)
        {
            HostageData[playerid][slot][hNPCID] = INVALID_PLAYER_ID;
            HostageData[playerid][slot][hControllerID] = INVALID_PLAYER_ID;
            HostageData[playerid][slot][hFear] = 0.0;
            HostageData[playerid][slot][hState] = 0;
            HostageData[playerid][slot][hIsFollowing] = false;
            HostageData[playerid][slot][hIsInVehicle] = false;
            HostageData[playerid][slot][hBlindfolded] = false;
            
            PlayerHostageCount[playerid]--;
            if(PlayerHostageCount[playerid] < 0) PlayerHostageCount[playerid] = 0;
            
            SendClientMessage(playerid, 0xFF6B6BFF, "Warning: Your active hostage has died!");
        }
        
        NPCHostageGlobal[npcid][npcIsHostage] = false;
        NPCHostageGlobal[npcid][npcControllerID] = INVALID_PLAYER_ID;
        NPCHostageGlobal[npcid][npcSlotIndex] = -1;
        NPCHostageGlobal[npcid][npcFear] = 0.0;
        NPCHostageGlobal[npcid][npcState] = 0;
        NPCHostageGlobal[npcid][npcBlindfolded] = false;
        NPCHostageGlobal[npcid][npcIsFleeing] = false;
    }
    return 1;
}

CMD:hostage(playerid, params[])
{
    if(PlayerHostageCount[playerid] == 0)
    {
        SendClientMessage(playerid, 0xFF6B6BFF, "Error: You do not have any active hostages! Aim a threat weapon at a civilian NPC to capture them.");
        return 1;
    }
    
    new str[512], npcName[MAX_PLAYER_NAME] = "";
    format(str, sizeof(str), "Hostage ID\tNPC Name\tFear Level\tCurrent Action\n");
    
    for(new i = 0; i < MAX_HOSTAGES_PER_PLAYER; i++)
    {
        new npcid = HostageData[playerid][i][hNPCID];
        if(npcid != INVALID_PLAYER_ID && FCNPC_IsValid(npcid))
        {
            GetPlayerName(npcid, npcName, sizeof(npcName));
            new actionName[32];
            switch(HostageData[playerid][i][hState])
            {
                case 1: format(actionName, sizeof(actionName), "{2ECC71}Hands Up");
                case 2: format(actionName, sizeof(actionName), "{2ECC71}Following");
                case 3: format(actionName, sizeof(actionName), "{2ECC71}Kneeling");
                case 4: format(actionName, sizeof(actionName), "{E74C3C}Panicked");
                default: format(actionName, sizeof(actionName), "{FFFFFF}Idle");
            }
            
            new blindfoldStr[24];
            if(HostageData[playerid][i][hBlindfolded]) format(blindfoldStr, sizeof(blindfoldStr), " {E74C3C}[Blind]");
            else format(blindfoldStr, sizeof(blindfoldStr), "");
            
            new Float:fear = HostageData[playerid][i][hFear];
            new fearColor[16];
            if(fear > 70.0) format(fearColor, sizeof(fearColor), "{E74C3C}");
            else if(fear > 30.0) format(fearColor, sizeof(fearColor), "{FFC107}");
            else format(fearColor, sizeof(fearColor), "{2ECC71}");
            
            format(str, sizeof(str), "%s{FFFFFF}%d\t{FFFFFF}%s%s\t%s%.0f%%\t%s\n", str, npcid, npcName, blindfoldStr, fearColor, fear, actionName);
        }
    }
    
    ShowPlayerDialog(playerid, DIALOG_HOSTAGE_LIST, DIALOG_STYLE_TABLIST_HEADER, "{3498DB}[Hostage System] {FFFFFF}- Control Panel", str, "Select", "Close");
    return 1;
}

CMD:spawnnpc(playerid, params[])
{
    if(!IsPlayerAdmin(playerid)) return SendClientMessage(playerid, 0xFF6B6BFF, "Error: Only RCON admins can spawn test NPCs!");
    
    new skinid;
    if(sscanf(params, "i", skinid)) skinid = 26;
    
    new Float:x, Float:y, Float:z, Float:a;
    GetPlayerPos(playerid, x, y, z);
    GetPlayerFacingAngle(playerid, a);
    
    new Float:sx = x + 2.0 * floatsin(-a, degrees);
    new Float:sy = y + 2.0 * floatcos(-a, degrees);
    
    new name[MAX_PLAYER_NAME];
    format(name, sizeof(name), "Civilian_%d", random(10000));
    
    new npcid = FCNPC_Create(name);
    if(npcid == INVALID_PLAYER_ID)
    {
        SendClientMessage(playerid, 0xFF6B6BFF, "Error: Failed to create FCNPC! Make sure maxnpc capacity isn't exceeded.");
        return 1;
    }
    
    FCNPC_Spawn(npcid, skinid, sx, sy, z);
    FCNPC_SetAngle(npcid, a + 180.0);
    FCNPC_SetInterior(npcid, GetPlayerInterior(playerid));
    FCNPC_SetVirtualWorld(npcid, GetPlayerVirtualWorld(playerid));
    
    new msg[128];
    format(msg, sizeof(msg), "[Admin Log]: Spawned test civilian FCNPC %s (ID: %d, Skin: %d) in front of you.", name, npcid, skinid);
    SendClientMessage(playerid, 0x2ECC71FF, msg);
    return 1;
}
