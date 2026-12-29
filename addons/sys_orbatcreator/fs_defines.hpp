// ORBAT Creator studio: shared constants.
// Included by every fnc_fs*.sqf after script_component.hpp. Includes nothing
// itself, so the model builds before any UI file exists.
// Author: Jman

#define FS_SCHEMA           1
#define FS_DEFAULT_EDITOR   "classic"
#define FS_VAR_CURRENT      "ALiVE_FS_current"
#define FS_VAR_LIBRARY      "ALiVE_FS_library"
#define FS_VAR_BACKUP       "ALiVE_FS_backup"
#define FS_VAR_QUARANTINE   "ALiVE_FS_quarantine"
#define FS_VAR_PREFS        "ALiVE_FS_prefs"
#define FS_MAX_UNITS        600
#define FS_MAX_VEHICLES     300
#define FS_MAX_GROUPS       600
#define FS_MAX_MEMBERS      40
#define FS_MAX_CATEGORIES   40
#define FS_MAX_POOLS        32
#define FS_MAX_GUNS         400
// gear pool slots that can have a "Nothing" entry: all but the primary weapon (0) and the uniform (3)
#define FS_POOL_NOTHING     [1,2,4,5,6,7]
#define FS_MAX_CRATES       16
#define FS_MAX_CRATE_ROWS   96
// optional parts of an export, one per set of mods (ALiVE_fnc_fsGenPlan)
#define FS_MAX_OPT_PATCHES  8
#define FS_MAX_AUTO_GROUPS  80
#define FS_MAX_LIBRARY      30
#define FS_SIZE_WARN        400000
#define FS_SIZE_MAX         2000000
#define FS_LIBRARY_MAX      4000000
#define FS_AUTOSAVE_GAP     60
#define FS_ALIVE_CATEGORIES ["Infantry","SpecOps","Motorized","Motorized_MTP","Mechanized","Mechanized_MTP","Armored","Artillery","Air","Naval","Support"]
#define FS_ALIVE_DRAWN      ["Infantry","SpecOps","Motorized","Motorized_MTP","Mechanized","Armored","Artillery","Air","Naval"]
// the ALiVE lists still worked out by the studio (faction alive.auto); "crates" also stands for supplies
#define FS_ALIVE_LISTS      ["crates","transport","airTransport","supports","aa"]
#define FS_ALIVE_REFLISTS   ["transport","airTransport","supports","aa"]
#define FS_ALIVE_HOOK_VER   1
#define FS_ROLES            ["leader","rifleman","mg","at","aa","medic","marksman","crew","pilot"]
#define FS_NAME             (localize "STR_ALIVE_FS_NAME")
