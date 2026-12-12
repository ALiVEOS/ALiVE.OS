// Fieldworks (#22): what a trench is lined with. Every class whose mod is loaded is used; the base game's own
// pieces line every trench, Chameleon Trenches earth blocks are added over the cut ground when that mod is loaded.
// Heights were measured in game against the untouched ground, for a floor cut 1.1 m down and 2.4 m wide.
//   cfgPatchesName  - the mod that must be loaded ("" = the game's own object)
//   pieceClass      - the object, placed as a simple object
//   step            - metres between pieces along the line
//   sides[]         - 1 the enemy side, -1 the home side
//   across          - how far out from the trench wall the piece's origin stands
//   acrossJitter    - up to this much further out, at random
//   heightAt        - how far out from the wall the untouched ground is read for its height
//   height[]        - origin above that ground, enemy side then home side
//   top             - when set (not -99), the piece is put so its top is this far above the trench FLOOR beside it,
//                     whatever its model's origin, unless that leaves its bottom more than 5 cm above the lowest
//                     ground under it (then it is lowered to that). This keeps the front parapet at 1.25-1.45 m
//                     over the floor: fire over standing, covered crouched
//   dropCap         - for a piece placed by height[]: it is lowered to the lowest ground one terrain cell beyond
//                     it, by no more than this (0 = never lowered)
//   facing          - 1 faces away from the trench, -1 faces the trench, 0 turned at random
//   groundTexture   - 1: its first texture slot takes the ground's own texture
//   material / hideSelections - a material for that slot (used only if the file exists), selections hidden
//   endCap          - 1: one more piece past each end of the row, turned to face back along it
//   cutsGrass       - 1: left out when Trench Floor Grass is Overgrown
//   onFloor         - 1: stands on the dug floor (across is then from the trench's centre line)
//   decal           - 1: lies flat on the dug ground, laid after the cut, to cover the bare cut ground
//   belt            - 0 always placed; 1 with an Obstacle Belt of Wire or more; 2 only with Wire and Hedgehogs
class CfgALiVETrenchPieces {
    class Frame {
        cfgPatchesName = "";
        pieceClass = "Land_TrenchFrame_01_F";
        step = 4.15;
        sides[] = {1, -1};
        across = 0.16;
        acrossJitter = 0;
        heightAt = 0.16;
        height[] = {-0.59, -0.39};
        top = -99;
        dropCap = 0.25;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
    };
    class GrassCutter {
        cfgPatchesName = "";
        pieceClass = "Land_ClutterCutter_medium_F";
        step = 3;
        sides[] = {1};
        across = 0;
        acrossJitter = 0;
        heightAt = 0;
        height[] = {0, 0};
        top = -99;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
        onFloor = 1;
        cutsGrass = 1;
    };
    // the bare ground the cut leaves either side of the walls (the terrain grid can't make a sharp edge)
    class Soil {
        cfgPatchesName = "";
        pieceClass = "Land_DisturbedSoil_02_decal_F";
        step = 7.3;
        sides[] = {1, -1};
        across = 3.6;
        acrossJitter = 0;
        heightAt = 3.6;
        height[] = {0, 0};
        top = -99;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
        decal = 1;
        aridSkip = 1;   // grey on sand: on arid ground the cut keeps the terrain's own texture
    };
    // Apex's earth trench pieces (base game data, every install has them) laid against the outside of each wall, so
    // the dip the grid leaves is filled up to the wall top and the lining reads as dug in, not standing in a pit.
    // fit = 1: the builder measures the piece, lays its long side along the line and its inner edge on the wall
    class Earth {
        cfgPatchesName = "A3_Structures_F_Exp";
        pieceClass = "Land_Trench_01_grass_F";
        step = 1;
        sides[] = {1, -1};
        across = 0.3;
        acrossJitter = 0;
        heightAt = 0.3;
        height[] = {0, 0};
        top = 1.05;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
        fit = 1;
        aridSkip = 1;
    };
    class Chameleon {
        cfgPatchesName = "Peer_Trenches_Main";
        pieceClass = "Peer_Trench_Straight_Short_Chameleon";
        step = 8.4;
        sides[] = {1, -1};
        across = 4.71;
        acrossJitter = 0;
        heightAt = 0.31;
        height[] = {-1.68, -1.68};
        top = -99;
        facing = -1;
        groundTexture = 1;
        material = "\A3\Structures_F_Enoch\Military\Training\Data\ShellCrater_02_decal_F.rvmat";
        hideSelections[] = {"snow"};
        endCap = 1;
    };
    // the parapet on the enemy side: low enough to fire over standing, high enough to hide a crouched man
    class SandbagsFront {
        cfgPatchesName = "";
        pieceClass = "Land_BagFence_01_long_green_F";
        aridClass = "Land_BagFence_Long_F";
        fitStep = 1;
        step = 3.05;
        sides[] = {1};
        across = 0.75;
        acrossJitter = 0;
        heightAt = 0.75;
        height[] = {0, 0};
        top = 1.2;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
    };
    // the home lip: cover from behind, as high as the bags stand
    class SandbagsHome {
        cfgPatchesName = "";
        pieceClass = "Land_BagFence_01_long_green_F";
        aridClass = "Land_BagFence_Long_F";
        fitStep = 1;
        step = 3.05;
        sides[] = {-1};
        across = 0.75;
        acrossJitter = 0;
        heightAt = 0.75;
        height[] = {0, 0};
        top = 1.5;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
    };
    class Hedgehogs {
        cfgPatchesName = "";
        pieceClass = "Land_CzechHedgehog_01_old_F";
        step = 4;
        sides[] = {1};
        across = 13;
        acrossJitter = 1.5;
        heightAt = 13;
        height[] = {0.70, 0.70};
        top = -99;
        facing = 0;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
        belt = 2;
    };
    class Wire {
        cfgPatchesName = "";
        pieceClass = "Land_Razorwire_F";
        step = 8.4;
        sides[] = {1};
        across = 25;
        acrossJitter = 0;
        heightAt = 25;
        height[] = {0.76, 0.76};
        top = -99;
        facing = 1;
        groundTexture = 0;
        material = "";
        hideSelections[] = {};
        belt = 1;
    };
};
