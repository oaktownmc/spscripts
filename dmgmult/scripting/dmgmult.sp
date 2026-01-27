/*
    Damage Multiplier - configure damage multipliers

    sm_dmgmult <multiplier>                 - set the global damage multiplier
    sm_admgmult <#userid|name> [multiplier] - set or get a player's damage
                                              multiplier for when they are the
                                              attacker.
    sm_vdmgmult <#userid|name> [multiplier] - set or get a player's damage
                                              multiplier for when they are the
                                              victim.
*/

#include <sourcemod>
#include <sdkhooks>

#pragma semicolon 1
#pragma newdecls required

#define DEFAULT_MULT 1.0
// todo: fix colors
//#define POSITIVE_COLOR 0x04
//#define NEUTRAL_COLOR 0x08
//#define NEGATIVE_COLOR 0x07

public Plugin myinfo = {
    name        = "Damage Multiplier",
    author      = "Headless, Chromatik, and Pug | base by Dr. McKay",
    description = "Modifies damage dealt to players",
    version     = "1.2.0",
    url         = "oaktown.cc"
};


float multiplier = DEFAULT_MULT;
float attacker_multipliers[MAXPLAYERS];
float victim_multipliers[MAXPLAYERS];

public void OnPluginStart()
{
    RegAdminCmd("sm_dmgmult", CmdDamageMult, ADMFLAG_SLAY);
    RegAdminCmd("sm_admgmult", CmdAttackerDamageMult, ADMFLAG_SLAY);
    RegAdminCmd("sm_vdmgmult", CmdVictimDamageMult, ADMFLAG_SLAY);
    LoadTranslations("common.phrases");

    for (int i = 1; i < MaxClients; i++) {
        attacker_multipliers[i] = DEFAULT_MULT;
        victim_multipliers[i] = DEFAULT_MULT;

        if (IsClientInGame(i)) {
            SDKHook(i, SDKHook_OnTakeDamage, OnTakeDamage);
        }
    }

    PrintToServer("[SM] Damage Multiplier has loaded.");
}

public void OnPluginEnd()
{
    PrintToServer("[SM] Damage Multiplier is no longer loaded.");
}

public void OnClientPutInServer(int client) {
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
    attacker_multipliers[client] = DEFAULT_MULT;
    victim_multipliers[client] = DEFAULT_MULT;
}

/*
char GetColorOfFloat(float num) {
    if (num > 0) return POSITIVE_COLOR;
    if (num == 0) return NEUTRAL_COLOR;
    return NEGATIVE_COLOR;
}
*/

Action CmdDamageMult(int client, int args)
{
    char arg1[32];
    GetCmdArg(1, arg1, sizeof(arg1));

    if (args < 1)
    {
        ReplyToCommand(
            client,
            "Usage: sm_dmgmult <multiplier>\n\
                Damage multiplier for all players.\n\
                Example: sm_dmgmult 5.0\n\
                Default value is %.1f, current value is %.1f",
            POSITIVE_COLOR,
            DEFAULT_MULT,
            multiplier
        );
        return Plugin_Handled;
    }

    multiplier = StringToFloat(arg1);
    ReplyToCommand(client, "[SM] Set global damage multiplier to %.1f.", multiplier);

    return Plugin_Handled;
}

Action CmdAttackerDamageMult(int client, int args)
{
    char arg1[MAX_TARGET_LENGTH], arg2[32];
    GetCmdArg(1, arg1, sizeof(arg1));
    GetCmdArg(2, arg2, sizeof(arg2));

    if (args < 1) {
        ReplyToCommand(
            client,
            "Usage: sm_admgmult <#userid|name> [multiplier]\n\
                Damage multiplier for specific players. Applied to attacker's damage.\n\
                Example: sm_admgmult @me 5.0\n",
        );
        return Plugin_Handled;
    }

    char target_name[MAX_TARGET_LENGTH];
    int target_list[MAXPLAYERS], target_count;
    bool tn_is_ml;

    if ((target_count = ProcessTargetString(
        arg1,
        client,
        target_list,
        MAXPLAYERS,
        COMMAND_TARGET_NONE,
        target_name,
        sizeof(target_name),
        tn_is_ml)) <= 0) {
        ReplyToTargetError(client, target_count);
        return Plugin_Handled;
    }

    if (args < 2) {
        if (tn_is_ml) {
            ReplyToCommand(client, "[SM] Attacker damage multipliers for %t:", target_name);
        } else {
            ReplyToCommand(client, "[SM] Attacker damage multipliers for %s:", target_name);
        }
        for (int i = 0; i < target_count; i++) {
            int target = target_list[i];
            float attacker_multiplier = attacker_multipliers[target];
            ReplyToCommand(
                client,
                "    %N - %.1f",
                target,
                GetColorOfFloat(attacker_multiplier),
                attacker_multiplier
            );
        }

        return Plugin_Handled;
    }

    float newmult = StringToFloat(arg2);

    for (int i = 0; i < target_count; i++) {
        attacker_multipliers[target_list[i]] = newmult;
    }

    if (tn_is_ml) {
        ReplyToCommand(client, "[SM] Set attacker damage multiplier for %t to %.1f.", target_name, newmult);
    } else {
        ReplyToCommand(client, "[SM] Set attacker damage multiplier for %s to %.1f.", target_name, newmult);
    }
    return Plugin_Handled;
}

Action CmdVictimDamageMult(int client, int args)
{
    char arg1[MAX_TARGET_LENGTH], arg2[32];
    GetCmdArg(1, arg1, sizeof(arg1));
    GetCmdArg(2, arg2, sizeof(arg2));

    if (args < 1) {
        ReplyToCommand(
            client,
            "Usage: sm_vdmgmult <#userid|name> [multiplier]\n\
                Damage multiplier for specific players. Applied to victim's damage.\n\
                Example: sm_vdmgmult @me 5.0\n",
            POSITIVE_COLOR
        );
        return Plugin_Handled;
    }

    char target_name[MAX_TARGET_LENGTH];
    int target_list[MAXPLAYERS], target_count;
    bool tn_is_ml;

    if ((target_count = ProcessTargetString(
        arg1,
        client,
        target_list,
        MAXPLAYERS,
        COMMAND_TARGET_NONE,
        target_name,
        sizeof(target_name),
        tn_is_ml)) <= 0) {
        ReplyToTargetError(client, target_count);
        return Plugin_Handled;
    }

    if (args < 2) {
        if (tn_is_ml) {
            ReplyToCommand(client, "[SM] Victim damage multipliers for %t:", target_name);
        } else {
            ReplyToCommand(client, "[SM] Victim damage multipliers for %s:", target_name);
        }

        for (int i = 0; i < target_count; i++) {
            int target = target_list[i];
            float victim_multiplier = victim_multipliers[target];
            ReplyToCommand(
                client,
                "    %N - %c%.1f\x01",
                target,
                GetColorOfFloat(victim_multiplier),
                victim_multiplier
            );
        }

        return Plugin_Handled;
    }

    float newmult = StringToFloat(arg2);

    for (int i = 0; i < target_count; i++) {
        victim_multipliers[target_list[i]] = newmult;
    }

    if (tn_is_ml) {
        ReplyToCommand(client, "[SM] Set victim damage multiplier for %t to %.1f.", target_name, newmult);
    } else {
        ReplyToCommand(client, "[SM] Set victim damage multiplier for %s to %.1f.", target_name, newmult);
    }
    return Plugin_Handled;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype) {
    //PrintToServer("attacker: %L, victim: %L", attacker, victim);
    //PrintToServer("old dmg value: %.1f", damage);
    //PrintToServer("dmgmult: %.1f", multiplier);
    //PrintToServer("admgmult: %.1f", attacker_multipliers[attacker]);
    //PrintToServer("vdmgmult: %.1f", victim_multipliers[victim]);
    damage *= multiplier * victim_multipliers[victim];

    if (attacker >= 1 && attacker < MAXPLAYERS) {
        damage *= attacker_multipliers[attacker];
    }

    //PrintToServer("new dmg value: %.1f", damage);
    return Plugin_Changed;
}
