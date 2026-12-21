// COMPONENT should be defined in the script_component.hpp and included BEFORE this hpp
#define PREFIX ALiVE

// TODO: Consider Mod-wide or Component-narrow versions (or both, depending on wishes!)
#define MAJOR 3
#define MINOR 2
#define PATCHLVL 0
// BUILD should be YYMMDDR eg 1311211. Stamped by the packing step on every
// build, so a log identifies exactly which one an install came from. From the
// tenth build of a day R is a letter (10 = a ... 35 = z, eg 261111b), so it
// stays seven characters. It is text, not a number: SQF reads it as QUOTE(BUILD).
#define BUILD 2604133
// The same build as two numbers, for versionAr[], which CBA's version check
// compares between server and client: the date as YYMMDD, then which build of
// that day, 1 to 35. Kept to six digits each because the mismatch warning in chat
// prints no more than that: the old seven-digit number read 2.6355e+06. Build
// 2612211 now reads 3.2.0.261221.1. Stamped alongside BUILD.
#define BUILD_DATE 260413
#define BUILD_OF_DAY 3
// DEV between releases, RELEASE when one is cut. Moves at the same moment MINOR
// or PATCHLVL does, and back again straight after. Reported at startup so a
// report says which kind of build it came from without anyone having to ask.
#define BUILDTYPE "DEV"

#define CLUSTERBUILD "Arma 3","Arma3",222,154089,"Stable"

#define VERSION MAJOR.MINOR.PATCHLVL.BUILD
#define VERSION_AR MAJOR,MINOR,PATCHLVL,BUILD_DATE,BUILD_OF_DAY

// MINIMAL required version for the Mod. Components can specify others..
#define REQUIRED_VERSION 2.14

/*
 // Defined DEBUG_MODE_NORMAL in a few CBA_fncs to prevent looped logging :)
 #ifndef DEBUG_MODE_NORMAL
 #define DEBUG_MODE_FULL
 #endif
*/

// Set a default debug mode for the component here (See documentation on how to default to each of the modes).
//    #define DEBUG_ENABLED_MAIN
//    #define DEBUG_ENABLED_SYS_ADMINACTIONS
//    #define DEBUG_ENABLED_FNC_STRATEGIC
//    #define DEBUG_ENABLED_mil_cqb
//    #define DEBUG_ENABLED_SYS_NEWSFEED
//    #define DEBUG_ENABLED_SYS_LOGISTICS
//    #define DEBUG_ENABLED_SYS_DATA
//    #define DEBUG_ENABLED_SYS_STATISTICS
//    #define DEBUG_ENABLED_MIL_STRATEGIC
//    #define DEBUG_ENABLED_SYS_PROFILE
//    #define DEBUG_ENABLED_SYS_SIMULATION
//    #define DEBUG_ENABLED_SYS_PLAYER
//    #define DEBUG_ENABLED_SYS_playeroptions
//    #define DEBUG_ENABLED_SYS_viewdistance
//    #define DEBUG_ENABLED_SYS_playertags
//    #define DEBUG_ENABLED_SYS_crewinfo
//    #define DEBUG_ENABLED_SYS_PERF
//    #define DEBUG_ENABLED_SYS_marker
//    #define DEBUG_ENABLED_SYS_spotrep
//    #define DEBUG_ENABLED_SYS_sitrep
//    #define DEBUG_ENABLED_MIL_C2ISTAR
//    #define DEBUG_ENABLED_SYS_patrolrep
//    #define DEBUG_ENABLED_SUP_GROUP_MANAGER
//    #define DEBUG_ENABLED_SUP_COMMAND
//    #define DEBUG_ENABLED_X_LIB
//    #define DEBUG_ENABLED_mil_ied
//    #define DEBUG_ENABLED_mil_ato

// Enable debug-only assertions across every component. ASSERT_DEBUG expands to
// nothing in normal builds, so neither its condition nor message is evaluated.
//#define ALIVE_DEBUG_ASSERTS

#ifdef ALIVE_DEBUG_ASSERTS
    #define ASSERT_DEBUG(CONDITION,MESSAGE) ASSERT_TRUE(CONDITION,MESSAGE);
#else
    #define ASSERT_DEBUG(CONDITION,MESSAGE)
#endif

// Set automated tests
// #define AUTOMATED_TESTS QUOTE(MAIN),QUOTE(SYS_LOGISTICS),QUOTE(SYS_GC),QUOTE(MIL_CQB),QUOTE(MIL_OPCOM)

// Enable context zones for the Arma Script Profiler.
//#define ALIVE_SCRIPT_PROFILING

#ifdef ALIVE_SCRIPT_PROFILING
    #define PROFILE_SCOPE(ID,NAME) private _aliveProfileScope_##ID = createProfileScope NAME;
    #define PROFILE_SCOPE_END(ID) _aliveProfileScope_##ID = nil;
#else
    #define PROFILE_SCOPE(ID,NAME)
    #define PROFILE_SCOPE_END(ID)
#endif

#define MOD(var1) GVARMAIN(var1)
#define QMOD(var1) QUOTE(GVARMAIN(var1))

// CBA defaults RECOMPILE macro to 1 by default
// each component includes cba after this file
// thus always forcing recompile to be on
// switched to use an explicitly different macro (ALIVE_RECOMPILE) to avoid this issue
#ifdef ALIVE_DEV_RECOMPILE_FUNCTIONS
    #define ALIVE_RECOMPILE recompile = 1
#else
    #define ALIVE_RECOMPILE recompile = 0
#endif
#define MODULE_AUTHOR QUOTE(ALiVE Mod Team)
#define MACRO_ADDITEM(ITEM,COUNT) class _xx_##ITEM { \
    name = #ITEM; \
    count = COUNT; \
}
