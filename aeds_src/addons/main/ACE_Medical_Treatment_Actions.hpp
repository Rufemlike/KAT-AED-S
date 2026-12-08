class ACE_Medical_Treatment_Actions {
    class CheckPulse;
    class AEDPlacePads;
    class AEDXCharge;

    class AEDSPlacePads: AEDPlacePads {
        displayName = "$STR_AEDS_Action_PlacePads";
        items[] = {"aeds_AED_S"};
        condition = "[_medic, _patient, 0, 'aeds_AED_S'] call kat_circulation_fnc_Defibrillator_Pads_CheckCondition";
        callbackSuccess = "[_medic, _patient] call kat_airway_fnc_handleRecoveryPosition; [_medic, _patient, 0, 'aeds_AED_S'] call kat_circulation_fnc_Defibrillator_AttachPads; [_medic, _patient] call aeds_main_fnc_onPadsAttached;";
        medicRequired = "kat_circulation_medLvl_AED";
        icon = "\aeds\addons\main\ui\icon_aeds_small_ca.paa";
    };

    class AEDSStationPlacePads: AEDSPlacePads {
        displayName = "$STR_AEDS_Station_Action_PlacePads";
        items[] = {};
        condition = "[_medic, _patient, 1, 'aeds_AED_S', _extraArgs] call kat_circulation_fnc_Defibrillator_Pads_CheckCondition";
        callbackSuccess = "[_medic, _patient] call kat_airway_fnc_handleRecoveryPosition; [_medic, _patient, 1, 'aeds_AED_S', _extraArgs] call kat_circulation_fnc_Defibrillator_AttachPads; [_medic, _patient] call aeds_main_fnc_onPadsAttached;";
    };

    class AEDSVehiclePlacePads: AEDSPlacePads {
        displayName = "$STR_AEDS_Vehicle_Action_PlacePads";
        items[] = {};
        condition = "[_medic, _patient, 2, 'aeds_AED_S'] call kat_circulation_fnc_Defibrillator_Pads_CheckCondition";
        callbackSuccess = "[_medic, _patient, 2, 'aeds_AED_S'] call kat_circulation_fnc_Defibrillator_AttachPads; [_medic, _patient] call aeds_main_fnc_onPadsAttached;";
    };

    class AEDSCharge: AEDXCharge {
        condition = "([_medic, _patient] call ace_medical_treatment_fnc_canCPR) && !(_patient getVariable ['kat_airway_recovery', false]) && (_patient getVariable ['kat_circulation_DefibrillatorPads_Connected', false]) && !(_patient getVariable ['kat_circulation_Defibrillator_Charged', false]) && !(_patient getVariable ['kat_circulation_DefibrillatorInUse', false]) && {((_patient getVariable ['kat_circulation_Defibrillator_Provider', []]) select 2) isEqualTo 'aeds_AED_S'}";
        callbackSuccess = "[_medic, _patient] call aeds_main_fnc_manualCharge";
        medicRequired = "kat_circulation_medLvl_AED";
    };

    class AEDSViewMonitor: CheckPulse {
        displayName = "$STR_AEDS_ViewMonitor";
        displayNameProgress = "";
        icon = "\x\kat\addons\circulation\ui\icon_aedx_monitor.paa";
        category = "examine";
        medicRequired = "kat_circulation_medLvl_AED";
        allowedSelections[] = {"Head", "LeftArm", "RightArm", "Body", "LeftLeg", "RightLeg"};
        treatmentTime = 0.01;
        items[] = {};
        consumeItem = 0;
        condition = "(_patient getVariable ['kat_circulation_DefibrillatorPads_Connected', false]) && {((_patient getVariable ['kat_circulation_Defibrillator_Provider', [-1, -1, -1]]) select 2) isEqualTo 'aeds_AED_S'}";
        callbackStart = "";
        callbackSuccess = "[_medic, _patient, 0] call aeds_main_fnc_viewMonitor";
        animationPatient = "";
        animationPatientUnconscious = "";
        animationPatientUnconsciousExcludeOn[] = {"ainjppnemstpsnonwrfldnon"};
    };

    class DisableAEDSAudio {
        displayName = "$STR_AEDS_DisableAudio";
        displayNameProgress = "";
        icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_off.paa";
        category = "examine";
        treatmentLocations = 0;
        medicRequired = "kat_circulation_medLvl_AED";
        allowedSelections[] = {"Head", "LeftArm", "RightArm", "Body", "LeftLeg", "RightLeg"};
        treatmentTime = 0.01;
        allowSelfTreatment = 0;
        condition = "(_patient getVariable ['kat_circulation_DefibrillatorPads_Connected', false]) && {((_patient getVariable ['kat_circulation_Defibrillator_Provider', [-1, -1, -1]]) select 2) isEqualTo 'aeds_AED_S'} && (_patient getVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', false])";
        callbackProgress = "";
        callbackStart = "";
        callbackFailure = "";
        callbackSuccess = "_patient setVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', false, true]; if (((_patient getVariable ['kat_circulation_Defibrillator_Provider', [-1, -1, -1]]) select 1) isEqualTo 1) then {[((_patient getVariable ['kat_circulation_Defibrillator_Provider', []]) select 0), false] call kat_circulation_fnc_AEDXPlaced_VitalsMonitor_SetVolume};";
        animationPatient = "";
        animationMedic = "";
    };

    class EnableAEDSAudio: DisableAEDSAudio {
        displayName = "$STR_AEDS_EnableAudio";
        icon = "\x\kat\addons\circulation\ui\icon_aedx_volume_on.paa";
        condition = "(_patient getVariable ['kat_circulation_DefibrillatorPads_Connected', false]) && {((_patient getVariable ['kat_circulation_Defibrillator_Provider', [-1, -1, -1]]) select 2) isEqualTo 'aeds_AED_S'} && !(_patient getVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', false])";
        callbackSuccess = "_patient setVariable ['kat_circulation_AED_X_VitalsMonitor_VolumePatient', true, true]; if (((_patient getVariable ['kat_circulation_Defibrillator_Provider', [-1, -1, -1]]) select 1) isEqualTo 1) then {[((_patient getVariable ['kat_circulation_Defibrillator_Provider', []]) select 0), true] call kat_circulation_fnc_AEDXPlaced_VitalsMonitor_SetVolume};";
    };
};
