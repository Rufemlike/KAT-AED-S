class Extended_PreInit_EventHandlers {
    class aeds_main {
        init = "call compile preprocessFileLineNumbers '\aeds\addons\main\XEH_preInit.sqf'";
    };
};

class Extended_PostInit_EventHandlers {
    class aeds_main {
        init = "call compile preprocessFileLineNumbers '\aeds\addons\main\XEH_postInit.sqf'";
    };
};
