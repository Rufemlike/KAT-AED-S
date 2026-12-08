class CfgWeapons {
    class kat_AED;
    class CBA_MiscItem_ItemInfo;

    class aeds_AED_S: kat_AED {
        scope = 2;
        author = "Rufemlike";
        displayName = "$STR_AEDS_DisplayName";
        descriptionShort = "$STR_AEDS_Description";
        picture = "\aeds\addons\main\ui\icon_aeds_ca.paa";
        model = "\A3\Structures_F_EPA\Items\Medical\Defibrillator_F.p3d";
        ACE_isMedicalItem = 1;
        class ItemInfo: CBA_MiscItem_ItemInfo {
            mass = 35;
        };
    };
};
