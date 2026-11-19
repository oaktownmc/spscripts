/*
    Healthy - toggle infinite health mode

    sm_healthy [0|1]                   - toggle infinite health mode or set it depending on
                                         if you supplied args or not.
    sm_sethealthy <#userid|name> [0|1] - toggle infinite health mode on someone else
                                         or set it depending on if you supplied args or not.
    sm_amihealthy                      - replies 0 or 1 depending on whether you are healthy or not.
*/

#include <sdktools>
#include <sdkhooks>
//#include <events>
#pragma newdecls required
#pragma semicolon 1

#define PLUGIN_TAG "[Healthy] "

#define DAMAGE_NO           0   // Godmode
#define DAMAGE_EVENTS_ONLY  1	// Call damage functions, but don't modify health
#define DAMAGE_YES          2   // Allow taking damage
#define DAMAGE_AIM          3   // ???

public Plugin myinfo =
{
    name = "Healthy",
    author = "Pug",
    description = "Toggle infinite health mode.",
    version = "1.1.0",
    url = "None"
}

bool g_Healthies[MAXPLAYERS];

public void OnPluginStart()
{
    LoadTranslations("common.phrases");
    RegAdminCmd("sm_healthy", Command_Healthy, ADMFLAG_GENERIC, "Set infinite health mode. Usage: sm_healthy [0|1]");
    RegAdminCmd("sm_sethealthy", Command_SetHealthy, ADMFLAG_GENERIC, "Set infinite health mode on target. Usage: sm_sethealthy <#userid|name> [0|1]");
    RegConsoleCmd("sm_amihealthy", Command_AmIHealthy, "Prints 0 if healthy mod is off, prints 1 if on.");

    HookEvent("player_spawn", Event_ResetHealthy);
    HookEvent("player_hurt", Event_Hurt);
    HookEvent("player_connect", Event_Connect);

    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client))
            continue;

        DoPlayerStuff(client);
    }
}

void FullHeal(int client)
{
    int health = GetEntProp(client, Prop_Data, "m_iHealth");
    int maxHealth = GetEntProp(client, Prop_Data, "m_iMaxHealth");

    if (health < maxHealth) {
        SetEntProp(client, Prop_Data, "m_iHealth", maxHealth);
    }
}

void SetHealthy(int client, bool value)
{
    g_Healthies[client] = value;
    if (value)
        FullHeal(client);
}

void DoPlayerStuff(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
}

Action Event_Connect(Event event, const char[] name, bool dontBroadcast) {
    int userid = event.GetInt("userid");
    int client = GetClientOfUserId(userid);

    if (client == 0)
        return Plugin_Continue;

    g_Healthies[client] = false;
    DoPlayerStuff(client);

    return Plugin_Continue;
}

Action Event_Hurt(Event event, const char[] name, bool dontBroadcast) {
    int userid = event.GetInt("userid");
    int client = GetClientOfUserId(userid);

    if (client == 0)
        return Plugin_Continue;

    if (!g_Healthies[client])
        return Plugin_Continue;

    FullHeal(client);
    return Plugin_Continue;
}

Action Event_ResetHealthy(Event event, const char[] name, bool dontBroadcast) {
    int userid = event.GetInt("userid");
    int client = GetClientOfUserId(userid);

    if (client == 0)
        return Plugin_Continue;

    g_Healthies[client] = false;

    return Plugin_Continue;
}

/*
// not sure if this is needed?
public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype) {
    // PrintToServer("%N damages %N. It hurts! %f. Type: %d", attacker, victim, damage, damagetype);

    if (!g_Healthies[victim])
        return Plugin_Continue;

    int health = GetEntProp(victim, Prop_Data, "m_iHealth");
    int predictionHealth = health - RoundFloat(damage);
    if (predictionHealth <= 0)
        damage = float(health - 1);

    // PrintToServer("[healthy] %N damages %N. It hurts! %f. Type: %d", attacker, victim, damage, damagetype);
    return Plugin_Changed;
}
*/

Action Command_Healthy(int client, int args)
{
    bool newState = !g_Healthies[client];

    // set newState based on argument
    int stateArgValue;
    if (args >= 1 && GetCmdArgIntEx(1, stateArgValue))
    {
        newState = view_as<bool>(stateArgValue);
    }

    SetHealthy(client, newState);

    if (newState)
        ReplyToCommand(client, "%sYou are now in healthy mode!", PLUGIN_TAG);
    else
        ReplyToCommand(client, "%sYou are no longer in healthy mode!", PLUGIN_TAG);

    return Plugin_Handled;
}

Action Command_SetHealthy(int client, int args)
{
    if (args < 1)
    {
        ReplyToCommand(client, "%sUsage: sm_sethealthy <#userid|name> [0|1]", PLUGIN_TAG);
        return Plugin_Handled;
    }

    char targetBuffer[MAX_NAME_LENGTH];
    char targetName[MAX_TARGET_LENGTH];
    int targetList[MAXPLAYERS];
    int targetCount;
    bool tn_is_ml;

    GetCmdArg(1, targetBuffer, sizeof(targetBuffer));

    if ((targetCount = ProcessTargetString(targetBuffer,
                    client,
                    targetList, MAXPLAYERS,
                    0, // no filter flags
                    targetName, sizeof(targetName),
                    tn_is_ml)) <= 0)
    {
        ReplyToTargetError(client, targetCount);
        return Plugin_Handled;
    }

    bool newState;
    bool toggle = true;

    int stateArgValue;
    if (args >= 2 && GetCmdArgIntEx(2, stateArgValue))
    {
        toggle = false;
        newState = view_as<bool>(stateArgValue);
    }

    for (int i = 0; i < targetCount; i++)
    {
        int target = targetList[i];
        SetHealthy(target, toggle ? !g_Healthies[target] : newState);
    }

    // ReplyToCommand wall of doom
    if (toggle)
    {
        if (tn_is_ml)
            ShowActivity2(client, PLUGIN_TAG, "%N toggled healthy mode for %t.", client, targetName);
        else
            ShowActivity2(client, PLUGIN_TAG, "%N toggled healthy mode for %s.", client, targetName);
    }
    else
    {
        if (newState)
        {
            if (tn_is_ml)
                ShowActivity2(client, PLUGIN_TAG, "%N enabled healthy mode for %t.", client, targetName);
            else
                ShowActivity2(client, PLUGIN_TAG, "%N enabled healthy mode for %s.", client, targetName);
        }
        else
        {
            if (tn_is_ml)
                ShowActivity2(client, PLUGIN_TAG, "%N disabled healthy mode for %t.", client, targetName);
            else
                ShowActivity2(client, PLUGIN_TAG, "%N disabled healthy mode for %s.", client, targetName);
        }
    }
    return Plugin_Handled;
}

Action Command_AmIHealthy(int client, int args)
{
    ReplyToCommand(client, "%d", g_Healthies[client]);
    return Plugin_Handled;
}
