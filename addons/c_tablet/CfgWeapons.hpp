class CfgWeapons {
    // CBA's plain item, as ALiVE's water bottle is: the item type it had before, 620, is the game's own for a toolkit,
    // so whoever carried a tablet could repair vehicles with it (#1301)
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;
    class ALIVE_Tablet: CBA_MiscItem
    {
        scope = 2;
        scopeArsenal=2;
        displayName = "$STR_ALIVE_Tablet";
        picture = "\x\alive\addons\m_tablet\data\UI\gear_tablet_CA.paa";
        model = "\x\alive\addons\m_tablet\Tablet";
        descriptionShort = "$STR_ALIVE_Tablet1";
        class ItemInfo: CBA_MiscItem_ItemInfo
        {
            mass = 8;
        };
    };
};