// LST Mk.2 compositions (needs the LST Mk.2 mod by Snowkinger, Steam Workshop 3840314262).
// They sit in Military >> MarineLarge, so the Custom Military Objective picker lists them under
// Marine, Large. A Marine composition spawns exactly where its module stands, facing the module's
// direction: put a Beached LST module on the waterline facing inland, the others out at sea.
//
// Measured on the mod's models: placed at height 0 on the sea the hull draws about 1.3 m; the main
// deck is clear from 14 m aft of the middle to 34 m forward and 3 to 7 m either side of the centre
// line (the centre line itself is a hatch). Bow is +y. Over the ship an object's height is taken from
// the deck below it, so deck stores are at height 0, as on land.
// Deck stores are fixed props: loose crates and other physics objects get thrown about
// and destroyed when several spawn on a ship deck at once.
// Land vehicles are left out on purpose: the spawner deletes any whose faction differs from the
// objective's, so only crates, props and boats are used.

class CfgGroups
{
    class Empty
    {
        class Military
        {
            class MarineLarge
            {
                class LST_Beached_Landing
                {
                    name = "Beached LST, ramp down, unloading";
                    icon = "\A3\ui_f\data\map\vehicleicons\iconShip_ca.paa";
                    side = 8;
                    // the ship lies 45 m seaward so its lowered ramp reaches the waterline
                    class Object0  {side = 8; vehicle = "LST_Static_Beach"; rank = ""; position[] = {0,-45,0}; dir = 0;};
                    // stores still in the tank deck
                    class Object1  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-2.5,-52,0}; dir = 0;};
                    class Object2  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {2.5,-52,0}; dir = 0;};
                    class Object3  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {-2.5,-46,0}; dir = 0;};
                    class Object4  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {2.5,-46,0}; dir = 0;};
                    // landed on the beach
                    class Object5  {side = 8; vehicle = "CamoNet_BLUFOR_open_F"; rank = ""; position[] = {-9,18,0}; dir = 90;};
                    class Object6  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {-10,15,0}; dir = 10;};
                    class Object7  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {-10,19,0}; dir = 355;};
                    class Object8  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-7,21,0}; dir = 0;};
                    class Object9  {side = 8; vehicle = "Box_NATO_Ammo_F"; rank = ""; position[] = {-7,16,0}; dir = 90;};
                    class Object10 {side = 8; vehicle = "Box_NATO_Wps_F"; rank = ""; position[] = {-7,17.5,0}; dir = 90;};
                    class Object11 {side = 8; vehicle = "Land_MetalBarrel_F"; rank = ""; position[] = {8,14,0}; dir = 0;};
                    class Object12 {side = 8; vehicle = "Land_MetalBarrel_F"; rank = ""; position[] = {8.8,14.4,0}; dir = 0;};
                    class Object13 {side = 8; vehicle = "Land_MetalBarrel_F"; rank = ""; position[] = {8.3,15.2,0}; dir = 0;};
                    class Object14 {side = 8; vehicle = "Land_Pallets_stack_F"; rank = ""; position[] = {10,18,0}; dir = 30;};
                    class Object15 {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {8,20,0}; dir = 15;};
                    class Object16 {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {9.2,21,0}; dir = 75;};
                    class Object17 {side = 8; vehicle = "Land_BagFence_Long_F"; rank = ""; position[] = {-4,28,0}; dir = 0;};
                    class Object18 {side = 8; vehicle = "Land_BagFence_Long_F"; rank = ""; position[] = {4,28,0}; dir = 0;};
                    class Object19 {side = 8; vehicle = "Land_BagFence_Round_F"; rank = ""; position[] = {-8,29,0}; dir = 210;};
                    class Object20 {side = 8; vehicle = "Land_BagFence_Round_F"; rank = ""; position[] = {8,29,0}; dir = 150;};
                };

                class LST_Offshore_Unloading
                {
                    name = "Offshore LST, ramp up, boats alongside";
                    icon = "\A3\ui_f\data\map\vehicleicons\iconShip_ca.paa";
                    side = 8;
                    class Object0  {side = 8; vehicle = "LST_Static"; rank = ""; position[] = {0,0,0}; dir = 0;};
                    // cargo nets over both sides, tops at the rail
                    class Object1  {side = 8; vehicle = "Cargo_Net"; rank = ""; position[] = {-8.7,4,-1}; dir = 0;};
                    class Object2  {side = 8; vehicle = "Cargo_Net"; rank = ""; position[] = {-8.7,16,-1}; dir = 0;};
                    class Object3  {side = 8; vehicle = "Cargo_Net"; rank = ""; position[] = {8.7,4,-1}; dir = 180;};
                    class Object4  {side = 8; vehicle = "Cargo_Net"; rank = ""; position[] = {8.7,16,-1}; dir = 180;};
                    // boats waiting under the nets
                    class Object5  {side = 8; vehicle = "C_Rubberboat"; rank = ""; position[] = {-13,4,0}; dir = 0;};
                    class Object6  {side = 8; vehicle = "C_Rubberboat"; rank = ""; position[] = {13,16,0}; dir = 180;};
                    class Object7  {side = 8; vehicle = "C_Boat_Civil_01_F"; rank = ""; position[] = {-14,18,0}; dir = 0;};
                    // stores on deck waiting to go over the side
                    class Object8  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {-5,6,0}; dir = 0;};
                    class Object9  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {5,6,0}; dir = 0;};
                    class Object10 {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-5,12,0}; dir = 0;};
                    class Object11 {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {5,12,0}; dir = 0;};
                    class Object12 {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {-5,18,0}; dir = 90;};
                    class Object13 {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {5,18,0}; dir = 90;};
                };

                class LST_Forward_Base
                {
                    name = "LST forward base, ramp up";
                    icon = "\A3\ui_f\data\map\vehicleicons\iconShip_ca.paa";
                    side = 8;
                    class Object0  {side = 8; vehicle = "LST_Static"; rank = ""; position[] = {0,0,0}; dir = 0;};
                    // ammunition forward
                    class Object1  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-5,28,0}; dir = 0;};
                    class Object2  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {5,28,0}; dir = 0;};
                    class Object3  {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-5,23,0}; dir = 90;};
                    class Object4  {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {5,23,0}; dir = 90;};
                    class Object5  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {-5,18,0}; dir = 0;};
                    class Object6  {side = 8; vehicle = "CargoNet_01_box_F"; rank = ""; position[] = {5,18,0}; dir = 0;};

                    class Object7  {side = 8; vehicle = "Land_Medevac_house_V1_F"; rank = ""; position[] = {-5,8,0}; dir = 0;};
                    class Object8  {side = 8; vehicle = "Land_PaperBox_closed_F"; rank = ""; position[] = {5,8,0}; dir = 0;};

                    class Object9  {side = 8; vehicle = "Land_PortableLight_single_F"; rank = ""; position[] = {-5,-10,0}; dir = 45;};
                    class Object10 {side = 8; vehicle = "Land_PortableLight_single_F"; rank = ""; position[] = {5,-10,0}; dir = 315;};
                    // a pallet stack here tipped over on the deck and slid 3 m; the boxed pallet stands (held at every spot on deck)
                    class Object11 {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {-5,-4,0}; dir = 0;};
                    class Object12 {side = 8; vehicle = "Land_Pallet_MilBoxes_F"; rank = ""; position[] = {5,-4,0}; dir = 0;};
                };
            };
        };
    };
};
