// ----------------------------------------------------------------------------
// CfgALiVEHumanitarianItems
//
// Registry consumed by the shared ALiVE_ItemChoiceMulti_Water /
// ALiVE_ItemChoiceMulti_Ration controls (see
// fnc_edenItemChoiceMultiLoad.sqf). Enumerates known "water" and
// "ration" classnames per source mod, gated by `cfgPatchesName` so
// items from unloaded mods don't clutter the Eden dropdown.
//
// Unlike Cfg3rdPartyFactions (which is a refinement layer over
// CfgFactionClasses auto-detection), THIS registry IS the source of
// truth for the humanitarian-item multi-selects. There's no
// authoritative config subclass in the engine equivalent to
// CfgFactionClasses for arbitrary items, so we maintain the list
// here.
//
// This class is intentionally open -- any addon (a 3rd-party compat
// PBO, a mission-maker's own mod) can extend the registry by
// declaring additional subclasses in its own config.cpp. No ALiVE
// core changes required to add new mod-specific item sources.
//
// Runtime behaviour: the classnames listed here also populate the
// built-in ALiVE_CivPop_Interaction_WaterItems /
// ALiVE_CivPop_Interaction_RationItems arrays in static/CivPop.hpp
// for the civ humanitarian-aid interaction code path. The two lists
// are intentionally kept in sync; keep both current when adding or
// removing entries.
//
// Schema per subclass:
//   cfgPatchesName (string)  REQUIRED - CfgPatches class to detect.
//                                       Entry skipped if not loaded.
//                                       Use "A3_Characters_F" for
//                                       vanilla A3 (always present)
//                                       or "ALiVE_main" for ALiVE
//                                       core items.
//   displayName    (string)  REQUIRED - mod label shown in the
//                                       dropdown entry suffix
//                                       (e.g. "ACE_Canteen (ACE3)").
//   class water {                       OPTIONAL - water items
//       class <ClassName> {
//           displayName (string) REQUIRED - human-readable label.
//       };
//   };
//   class ration {                      OPTIONAL - ration items
//       class <ClassName> { displayName = "..."; };
//   };
//
// All classnames matched case-insensitively against CfgWeapons /
// CfgMagazines (or CfgVehicles for item-props) at runtime; casing
// in the registry doesn't matter.
// ----------------------------------------------------------------------------

class CfgALiVEHumanitarianItems {

    // Vanilla Arma 3 has no food or drink a player can carry: its cans and Tactical Bacon
    // are props only, and Item_Can_V1_F to V3_F and Item_TacticalBacon_F, listed here
    // before, are not classes at all.

    // ALiVE core items -- always loaded alongside the mod itself.
    class ALiVE_Core {
        cfgPatchesName = "ALiVE_main";
        displayName    = "ALiVE";
        class water {
            class ALiVE_Waterbottle { displayName = "$STR_ALIVE_NAME_WATER_BOTTLE"; };
        };
        class ration {
            class ALiVE_Humrat { displayName = "$STR_ALIVE_NAME_RICE_PACK"; };
        };
    };

    // ACE3 field-rations PBO.
    class ACE3_FieldRations {
        cfgPatchesName = "ace_field_rations";
        displayName    = "ACE3";
        // The class names ACE 3.21 defines (measured 11 Oct 2026). Spirit, Franta, RedGull,
        // ChickenWithRice, CreamOfChickenSoup, MeatballsWithPasta, HumanitarianRation,
        // SunflowerSeeds and BeefJerky, listed here before, are not ACE classes.
        class water {
            class ACE_Canteen          { displayName = "$STR_ALIVE_NAME_CANTEEN"; };
            class ACE_Canteen_Half     { displayName = "$STR_ALIVE_NAME_CANTEEN_HALF"; };
            class ACE_WaterBottle      { displayName = "$STR_ALIVE_NAME_WATER_BOTTLE"; };
            class ACE_WaterBottle_Half { displayName = "$STR_ALIVE_NAME_WATER_BOTTLE_HALF"; };
            class ACE_Can_Spirit       { displayName = "$STR_ALIVE_NAME_SPIRIT_CAN"; };
            class ACE_Can_Franta       { displayName = "$STR_ALIVE_NAME_FRANTA_CAN"; };
            class ACE_Can_RedGull      { displayName = "$STR_ALIVE_NAME_REDGULL_CAN"; };
        };
        class ration {
            class ACE_MRE_BeefStew             { displayName = "$STR_ALIVE_NAME_MRE_BEEF_STEW"; };
            class ACE_MRE_ChickenTikkaMasala   { displayName = "$STR_ALIVE_NAME_MRE_CHICKEN_TIKKA_MASALA"; };
            class ACE_MRE_ChickenHerbDumplings { displayName = "$STR_ALIVE_NAME_MRE_CHICKEN_WITH_HERB_DUMPLINGS"; };
            class ACE_MRE_CreamChickenSoup     { displayName = "$STR_ALIVE_NAME_MRE_CREAM_CHICKEN_SOUP"; };
            class ACE_MRE_CreamTomatoSoup      { displayName = "$STR_ALIVE_NAME_MRE_CREAM_TOMATO_SOUP"; };
            class ACE_MRE_LambCurry            { displayName = "$STR_ALIVE_NAME_MRE_LAMB_CURRY"; };
            class ACE_MRE_MeatballsPasta       { displayName = "$STR_ALIVE_NAME_MRE_MEATBALLS_AND_PASTA"; };
            class ACE_MRE_SteakVegetables      { displayName = "$STR_ALIVE_NAME_MRE_STEAK_VEGETABLES"; };
            class ACE_Humanitarian_Ration      { displayName = "$STR_ALIVE_NAME_HUMANITARIAN_RATION"; };
            class ACE_Banana                   { displayName = "$STR_ALIVE_NAME_BANANA"; };
            class ACE_Sunflower_Seeds          { displayName = "$STR_ALIVE_NAME_SUNFLOWER_SEEDS"; };
        };
    };

    // MGM Foods mod. cfgPatchesName is a best-guess -- if MGM items
    // don't appear when the mod is loaded, the patch name needs
    // correcting here.
    class MGM_Foods {
        cfgPatchesName = "mgm_foods";
        displayName    = "MGM Foods";
        class water {
            class mgm_item_redgull { displayName = "RedGull"; };
        };
        class ration {
            class mgm_item_mre { displayName = "MRE"; };
        };
    };

    // Kurt's Survival System (KSS). cfgPatchesName best-guess as
    // above; adjust if items don't appear with KSS loaded.
    class KSS {
        cfgPatchesName = "kss_main";
        displayName    = "Kurt's Survival System";
        class water {
            class KSS_water_plastic_bottle { displayName = "$STR_ALIVE_NAME_PLASTIC_WATER_BOTTLE"; };
        };
        class ration {
            class KSS_canned_beef { displayName = "$STR_ALIVE_NAME_CANNED_BEEF"; };
            class KSS_canned_fish { displayName = "$STR_ALIVE_NAME_CANNED_FISH"; };
        };
    };

    // S.O.G. Prairie Fire (Vietnam CDLC). Crate-prop drinks + field
    // rations + fresh food props.
    class VN_SOG_PrairieFire {
        // the addon that defines the S.O.G. food and drink; vn_characters_c is not a patch
        cfgPatchesName = "weapons_f_vietnam_c";
        displayName    = "S.O.G. Prairie Fire";
        class water {
            class vn_prop_drink_01 { displayName = "$STR_ALIVE_NAME_DRINK_CRATE_PROP_1"; };
            class vn_prop_drink_02 { displayName = "$STR_ALIVE_NAME_DRINK_CRATE_PROP_2"; };
            class vn_prop_drink_05 { displayName = "$STR_ALIVE_NAME_DRINK_CRATE_PROP_5"; };
        };
        class ration {
            class vn_b_item_rations_01  { displayName = "$STR_ALIVE_NAME_FIELD_RATION"; };
            class vn_prop_food_fresh_01 { displayName = "$STR_ALIVE_NAME_FRESH_FOOD_PROP_1"; };
            class vn_prop_food_fresh_02 { displayName = "$STR_ALIVE_NAME_FRESH_FOOD_PROP_2"; };
            class vn_prop_food_meal_01  { displayName = "$STR_ALIVE_NAME_MEAL_PROP_1"; };
            class vn_prop_food_sack_01  { displayName = "$STR_ALIVE_NAME_FOOD_SACK_PROP_1"; };
            class vn_prop_food_sack_02  { displayName = "$STR_ALIVE_NAME_FOOD_SACK_PROP_2"; };
        };
    };

};
