#include "..\defines.hpp"
/*
 * Open PRIMEDIC HeartSave 6 (AED S) Monitor dialog.
 * Source: 0 = direct patient, 1 = placed AED S object, 2 = medic self-interaction
 */
params ["_medic", "_target", ["_source", 0]];

ace_medical_gui_pendingReopen = false;

if (dialog) then {
    closeDialog 0;
};

private _patient = _target;

switch (_source) do {
    case 1: {
        _patient = _target getVariable ["kat_circulation_Defibrillator_Patient", objNull];
    };
    case 2: {
        _patient = _medic getVariable ["kat_circulation_MedicDefibrillator_Patient", objNull];
    };
    default {};
};

aeds_main_monitorTarget = _patient;

createDialog "aeds_main_Monitor_Dialog";

private _dlg = findDisplay IDC_AEDS_MONITOR;
if (isNull _dlg) exitWith {};

[0] call aeds_main_fnc_changeEnergy;

// 1. EKG Sweep Slider PFH (every 4 seconds)
[{
    params ["_args", "_idPFH"];
    _args params ["_dlg"];

    if (isNull _dlg) exitWith {
        [_idPFH] call CBA_fnc_removePerFrameHandler;
    };

    private _slider = _dlg displayCtrl IDC_AEDS_EKG_SLIDER;
    _slider ctrlSetPosition [AEDS_pxToScreen_X(750), (ctrlPosition _slider) select 1, (ctrlPosition _slider) select 2, (ctrlPosition _slider) select 3];
    _slider ctrlCommit 0;

    _slider ctrlSetPosition [AEDS_pxToScreen_X(1234), (ctrlPosition _slider) select 1, (ctrlPosition _slider) select 2, (ctrlPosition _slider) select 3];
    _slider ctrlCommit 4;
}, 4, [_dlg]] call CBA_fnc_addPerFrameHandler;

// 2. Fast UI update PFH (EKG trace, shock button glow, clock, audio indicator)
[{
    params ["_args", "_idPFH"];
    _args params ["_dlg", "_target", "_source"];

    if (isNull _dlg) exitWith {
        [_idPFH] call CBA_fnc_removePerFrameHandler;
    };

    if (_source isEqualTo 1 && {!isNull _target}) then {
        aeds_main_monitorTarget = _target getVariable ["kat_circulation_Defibrillator_Patient", objNull];
    };
    if (_source isEqualTo 2) then {
        aeds_main_monitorTarget = player getVariable ["kat_circulation_MedicDefibrillator_Patient", objNull];
    };

    private _patient = aeds_main_monitorTarget;
    private _pads = false;
    private _isAEDS = false;

    if !(isNull _patient) then {
        _pads = _patient getVariable ["kat_circulation_DefibrillatorPads_Connected", false];
        private _prov = _patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, -1, ""]];
        _isAEDS = (_prov select 2) isEqualTo "aeds_AED_S";
    };

    if (!_pads || !_isAEDS) then {
        ctrlSetText [IDC_AEDS_EKG_MIDTEXT, localize "STR_AEDS_UI_CheckPads"];
        ctrlSetText [IDC_AEDS_MODE_BANNER, localize "STR_AEDS_ShortName"];
        ctrlSetText [IDC_AEDS_EKG, "\aeds\addons\main\ui\aeds_ekg_off_ca.paa"];
        ctrlShow [IDC_AEDS_SHOCK_GLOW, false];
        ctrlShow [IDC_AEDS_CHARGE_LED, false];
        ctrlShow [IDC_AEDS_BTN_CANCEL, false];
    } else {
        ctrlSetText [IDC_AEDS_EKG_MIDTEXT, ""];
        ctrlSetText [IDC_AEDS_MODE_BANNER, localize "STR_AEDS_ShortName"];

        private _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_off_ca.paa";
        private _advRhythm = missionNamespace getVariable ["kat_circulation_AdvRhythm", true];

        if !(isNull (_patient getVariable ["ace_medical_CPR_provider", objNull])) then {
            _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_cpr_ca.paa";
        } else {
            if (!(_patient getVariable ["kat_circulation_heartRestart", false]) && {alive _patient}) then {
                switch (_patient getVariable ["kat_circulation_cardiacArrestType", 0]) do {
                    case 4: { _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_vt_ca.paa"; };
                    case 3: { _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_vf_ca.paa"; };
                    case 2: { _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_sinus_ca.paa"; };
                    case 1: { _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_asystole_ca.paa"; };
                    default {
                        if ((_patient getVariable ["ace_medical_inCardiacArrest", false] && {!_advRhythm}) || {!(alive _patient)}) then {
                            _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_asystole_ca.paa";
                        } else {
                            private _hr = _patient getVariable ["ace_medical_heartRate", 0];
                            _ekgDisplay = switch (true) do {
                                case (_hr >= 130): { "\aeds\addons\main\ui\aeds_ekg_sinus_130_ca.paa" };
                                case (_hr >= 110): { "\aeds\addons\main\ui\aeds_ekg_sinus_120_ca.paa" };
                                case (_hr >= 90):  { "\aeds\addons\main\ui\aeds_ekg_sinus_100_ca.paa" };
                                case (_hr >= 70):  { "\aeds\addons\main\ui\aeds_ekg_sinus_ca.paa" };
                                case (_hr >= 50):  { "\aeds\addons\main\ui\aeds_ekg_sinus_60_ca.paa" };
                                case (_hr > 0):    { "\aeds\addons\main\ui\aeds_ekg_sinus_40_ca.paa" };
                                default { "\aeds\addons\main\ui\aeds_ekg_asystole_ca.paa" };
                            };
                        };
                    };
                };
            } else {
                _ekgDisplay = "\aeds\addons\main\ui\aeds_ekg_asystole_ca.paa";
            };
        };

        ctrlSetText [IDC_AEDS_EKG, _ekgDisplay];

        private _charged = _patient getVariable ["kat_circulation_Defibrillator_Charged", false];
        private _inUse = _patient getVariable ["kat_circulation_DefibrillatorInUse", false];

        if (_charged) then {
            private _blink = (floor (diag_tickTime * 3) % 2) isEqualTo 0;
            ctrlShow [IDC_AEDS_SHOCK_GLOW, _blink];
            ctrlShow [IDC_AEDS_CHARGE_LED, true];
            ctrlShow [IDC_AEDS_BTN_CANCEL, true];
        } else {
            ctrlShow [IDC_AEDS_SHOCK_GLOW, false];
            ctrlShow [IDC_AEDS_CHARGE_LED, _inUse];
            ctrlShow [IDC_AEDS_BTN_CANCEL, false];
        };
    };

    date params ["", "", "", "_hours", "_minutes"];
    ctrlSetText [IDC_AEDS_TIME, format ["%1:%2", [_hours, 2] call CBA_fnc_formatNumber, [_minutes, 2] call CBA_fnc_formatNumber]];

    private _t = time;
    private _eh = floor (_t / 3600);
    private _em = floor ((_t / 60) - (_eh * 60));
    private _es = floor (_t % 60);
    ctrlSetText [IDC_AEDS_ELAPSEDTIME, format ["%1:%2:%3", [_eh, 2] call CBA_fnc_formatNumber, [_em, 2] call CBA_fnc_formatNumber, [_es, 2] call CBA_fnc_formatNumber]];

    private _volOn = if !(isNull _patient) then {
        _patient getVariable ["kat_circulation_AED_X_VitalsMonitor_VolumePatient", false]
    } else {
        player getVariable ["kat_circulation_AED_X_VitalsMonitor_Volume", false]
    };
    ctrlSetText [IDC_AEDS_AUDIO_STATUS, localize (["STR_AEDS_UI_BeepOff", "STR_AEDS_UI_BeepOn"] select _volOn)];
}, 0.2, [_dlg, _target, _source]] call CBA_fnc_addPerFrameHandler;

// 3. 1-second numeric vitals PFH (HR digits & Shock tally only)
[{
    params ["_args", "_idPFH"];
    _args params ["_dlg"];

    if (isNull _dlg) exitWith {
        [_idPFH] call CBA_fnc_removePerFrameHandler;
    };

    private _patient = aeds_main_monitorTarget;
    private _pads = !(isNull _patient) && {_patient getVariable ["kat_circulation_DefibrillatorPads_Connected", false]};
    private _isAEDS = !(isNull _patient) && {((_patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, -1, ""]]) select 2) isEqualTo "aeds_AED_S"};

    if (!_pads || !_isAEDS) exitWith {
        ctrlSetText [IDC_AEDS_HR_VALUE, "---"];
        ctrlSetText [IDC_AEDS_SHOCKS_VALUE, "0"];
        [0] call aeds_main_fnc_changeEnergy;
    };

    private _hr = 0;
    if !(isNull (_patient getVariable ["ace_medical_CPR_provider", objNull])) then {
        private _rhythmHR = if ((_patient getVariable ["kat_circulation_cardiacArrestType", 0]) > 0) then {
            _patient call kat_circulation_fnc_getCardiacArrestHeartRate
        } else {
            _patient getVariable ["ace_medical_heartRate", 0]
        };
        _hr = random [100, 100 + (_rhythmHR / 2), _rhythmHR max 100];
    } else {
        if !(_patient getVariable ["kat_circulation_heartRestart", false]) then {
            if ((_patient getVariable ["kat_circulation_cardiacArrestType", 0]) > 0) then {
                _hr = _patient call kat_circulation_fnc_getCardiacArrestHeartRate;
            } else {
                _hr = _patient getVariable ["ace_medical_heartRate", 0];
            };
        };
    };

    ctrlSetText [IDC_AEDS_HR_VALUE, format ["%1", round _hr]];
    ctrlSetText [IDC_AEDS_SHOCKS_VALUE, format ["%1", _patient getVariable ["kat_circulation_Defibrillator_ShockAmount", 0]]];
    [0] call aeds_main_fnc_changeEnergy;
}, 1, [_dlg]] call CBA_fnc_addPerFrameHandler;

if (!(isNull _patient) && {_patient getVariable ["kat_circulation_Defibrillator_Charged", false]}) then {
    [true] call aeds_main_fnc_viewMonitorCharging;
};
