// Simply a package which requires other addons.
class CfgPatches {
    class ADDON {
        units[] = {};
        weapons[] = {};
        requiredVersion = REQUIRED_VERSION;
        // after the standard compositions, whose Military Marine categories these go into
        requiredAddons[] = {"snkg_lst", "ALiVE_composition_a3"};
        // Without the LST Mk.2 mod these compositions name objects that do not exist, so the game skips
        // this addon instead of stopping with a missing-addon error.
        skipWhenMissingDependencies = 1;
        versionDesc = "ALiVE";
        VERSION_CONFIG;
        author = MODULE_AUTHOR;
        authors[] = {"Jman"};
        authorUrl = "http://alivemod.com/";
    };
};
