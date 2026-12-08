class CfgVehicles {
    class kat_AEDItem;
    class aeds_AED_SItem: kat_AEDItem {
        scope = 2;
        scopeCurator = 2;
        displayName = "$STR_AEDS_DisplayName";
        author = "Rufemlike";
        model = "\A3\Structures_F_EPA\Items\Medical\Defibrillator_F.p3d";
        class TransportItems {
            class _xx_aeds_AED_S {
                name = "aeds_AED_S";
                count = 1;
            };
        };

        class ACE_Actions {
            class ACE_MainActions {
                selection = "interaction_point";
                distance = 4.2;
                displayName = "$STR_AEDS_ShortName";
                condition = "true";

                class AEDS_ViewMonitor {
                    displayName = "$STR_AEDS_ViewMonitor";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic";
                    statement = "[_player, _target, 1] call aeds_main_fnc_viewMonitor";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aedx_monitor.paa";
                };
                class AEDS_AnalyzeRhythm {
                    displayName = "$STR_KAT_Circulation_AnalyzeRhythm";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 2] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "[_player, (_target getVariable ['kat_circulation_Defibrillator_Patient', objNull]), 'AED'] call kat_circulation_fnc_AED_Analyze";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aed_shock.paa";
                };
                class AEDS_ManualCharge {
                    displayName = "$STR_KAT_Circulation_Defibrillator_Action_Charge";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 7] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "[_player, (_target getVariable ['kat_circulation_Defibrillator_Patient', objNull])] call aeds_main_fnc_manualCharge";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aed_shock.paa";
                };
                class AEDS_CancelCharge {
                    displayName = "$STR_KAT_Circulation_Defibrillator_Action_CancelCharge";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 8] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "private _p = _target getVariable ['kat_circulation_Defibrillator_Patient', objNull]; _p setVariable ['kat_circulation_DefibrillatorInUse', false, true]; _p setVariable ['kat_circulation_Defibrillator_Charged', false, true];";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aed_shock.paa";
                };
                class AEDS_Shock {
                    displayName = "$STR_KAT_Circulation_Defibrillator_Action_Shock";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 3] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "(_target getVariable ['kat_circulation_Defibrillator_Patient', objNull]) setVariable ['kat_circulation_Defibrillator_Charged', false, true]";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aed_shock.paa";
                };
                class AEDS_PlacePads {
                    displayName = "$STR_AEDS_Action_PlacePads";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 0] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "";
                    insertChildren = "[_player, _target] call aeds_main_fnc_addPlacedActions";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aed_pads.paa";
                };
                class AEDS_RemovePads: AEDS_PlacePads {
                    displayName = "$STR_KAT_Circulation_Defibrillator_Action_RemovePads";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {[_player, _target, 4] call kat_circulation_fnc_DefibrillatorPlaced_CheckCondition}";
                    statement = "[_player, (_target getVariable ['kat_circulation_Defibrillator_Patient', objNull]), 'body', 'DefibrillatorRemovePads'] call ace_medical_treatment_fnc_treatment";
                    insertChildren = "";
                };
                class AEDS_EnableAudio {
                    displayName = "$STR_AEDS_EnableAudio";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {!(_target getVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false])}";
                    statement = "_target setVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', true, true]; [_target, true] call kat_circulation_fnc_AEDXPlaced_VitalsMonitor_SetVolume;";
                    showDisabled = 0;
                    icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_on.paa";
                };
                class AEDS_DisableAudio: AEDS_EnableAudio {
                    displayName = "$STR_AEDS_DisableAudio";
                    condition = "[_player, kat_circulation_medLvl_AED] call ace_medical_treatment_fnc_isMedic && {_target getVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false]}";
                    statement = "_target setVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false, true]; [_target, false] call kat_circulation_fnc_AEDXPlaced_VitalsMonitor_SetVolume;";
                    icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_off.paa";
                };
            };
        };
    };

    class ACE_medicalSupplyCrate;
    class ACE_medicalSupplyCrate_advanced: ACE_medicalSupplyCrate {
        class TransportItems {
            class _xx_aeds_AED_S {
                name = "aeds_AED_S";
                count = 1;
            };
        };
    };

    class Man;
    class CAManBase: Man {
        class ACE_SelfActions {
            class KAT_Equipment {
                class AEDS_place {
                    displayName = "$STR_AEDS_Place";
                    condition = "'aeds_AED_S' in (items _player) && {!((_player getVariable ['kat_circulation_MedicDefibrillator_Patient', objNull]) getVariable ['kat_circulation_DefibrillatorInUse', false])}";
                    statement = "[_player, 'aeds_AED_S'] call kat_circulation_fnc_placeAED";
                    icon = "\aeds\addons\main\ui\icon_aeds_small_ca.paa";
                    showDisabled = 0;
                };
                class AEDS_Interactions {
                    displayName = "$STR_AEDS_ShortName";
                    condition = "'aeds_AED_S' in (items _player)";
                    icon = "\aeds\addons\main\ui\icon_aeds_small_ca.paa";
                    class AEDS_ViewMonitor {
                        displayName = "$STR_AEDS_ViewMonitor";
                        condition = "true";
                        statement = "[_player, objNull, 2] call aeds_main_fnc_viewMonitor";
                        showDisabled = 0;
                        icon = "\x\kat\addons\circulation\ui\icon_aedx_monitor.paa";
                    };
                    class AEDS_DisableAudio {
                        displayName = "$STR_AEDS_DisableAudio";
                        condition = "_player getVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false]";
                        statement = "_player setVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false, true]; private _p = _player getVariable ['kat_circulation_MedicDefibrillator_Patient', objNull]; if (!isNull _p) then {_p setVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', false, true];};";
                        showDisabled = 0;
                        icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_off.paa";
                    };
                    class AEDS_EnableAudio: AEDS_DisableAudio {
                        displayName = "$STR_AEDS_EnableAudio";
                        condition = "!(_player getVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', false])";
                        statement = "_player setVariable ['kat_circulation_AED_X_VitalsMonitor_Volume', true, true]; private _p = _player getVariable ['kat_circulation_MedicDefibrillator_Patient', objNull]; if (!isNull _p) then {_p setVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', true, true];};";
                        icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_on.paa";
                    };
                };
            };
        };
    };
};
