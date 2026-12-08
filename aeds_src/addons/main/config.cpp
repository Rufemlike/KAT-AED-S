class CfgPatches {
    class aeds_main {
        name = "AED S (PRIMEDIC HeartSave 6)";
        requiredVersion = 2.18;
        units[] = {
            "aeds_AED_SItem"
        };
        weapons[] = {
            "aeds_AED_S"
        };
        magazines[] = {};
        requiredAddons[] = {
            "kat_main",
            "kat_circulation",
            "ace_medical_treatment",
            "cba_settings"
        };
        author = "Rufemlike";
        authors[] = {"Rufemlike"};
        version = 1.0;
        versionStr = "1.0.0";
        versionAr[] = {1, 0, 0};
    };
};

#include "defines.hpp"
#include "CfgFunctions.hpp"
#include "CfgEventHandlers.hpp"
#include "CfgWeapons.hpp"
#include "CfgVehicles.hpp"
#include "ACE_Medical_Treatment_Actions.hpp"
#include "ui\AEDS_Monitor_Dialog.hpp"
