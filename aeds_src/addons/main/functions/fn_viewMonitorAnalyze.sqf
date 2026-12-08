#include "..\defines.hpp"
/*
 * Handle displaying automated AED analysis feedback on HeartSave 6 screen.
 */
params [["_hide", false]];

private _dlg = findDisplay IDC_AEDS_MONITOR;
if (isNull _dlg) exitWith {};

aeds_main_monitorShockAdministered = false;

private _fnc_showFeedback = {
    params ["_show"];
    ctrlShow [IDC_AEDS_FEEDBACK_BG, _show];
    ctrlShow [IDC_AEDS_FEEDBACK_TOP, _show];
    ctrlShow [IDC_AEDS_FEEDBACK_MSG, _show];
    ctrlShow [IDC_AEDS_CHARGE_BAR_BG, false];
    ctrlShow [IDC_AEDS_CHARGE_BAR_FILL, false];
};

if (_hide) exitWith {
    [false] call _fnc_showFeedback;
};

private _fnc_setMsg = {
    params ["_dlg", "_state"];

    private _top = _dlg displayCtrl IDC_AEDS_FEEDBACK_TOP;
    switch (_state) do {
        case 0: {
            _top ctrlSetTextColor [1, 1, 1, 1];
            _top ctrlSetBackgroundColor [0.16, 0.44, 0.72, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_Analyzing"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_StandClear"];
        };
        case 1: {
            _top ctrlSetTextColor [0, 0, 0, 1];
            _top ctrlSetBackgroundColor [0.15, 0.72, 0.92, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_NoShock"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PerformCPR"];
        };
        case 2: {
            _top ctrlSetTextColor [0, 0, 0, 1];
            _top ctrlSetBackgroundColor [1, 0.55, 0.10, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_ShockAdvised"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_Charging"];
        };
        case 3: {
            _top ctrlSetTextColor [0, 0, 0, 1];
            _top ctrlSetBackgroundColor [1, 0.35, 0.05, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_ShockAdvised"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushShock"];
        };
        case 4: {
            _top ctrlSetTextColor [0, 0, 0, 1];
            _top ctrlSetBackgroundColor [0.15, 0.85, 0.40, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_EnergyDelivered"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushAnalyze"];
        };
        case 5: {
            _top ctrlSetTextColor [0, 0, 0, 1];
            _top ctrlSetBackgroundColor [0.95, 0.85, 0.10, 1];
            ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_Disarmed"];
            ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushAnalyze"];
        };
    };
};

[true] call _fnc_showFeedback;
[_dlg, 0] call _fnc_setMsg;

[{
    isNull (findDisplay IDC_AEDS_MONITOR) || {isNull aeds_main_monitorTarget} || {aeds_main_monitorTarget getVariable ["kat_circulation_RhythmAnalyzed", false]}
}, {
    params ["_dlg", "_fnc_setMsg", "_fnc_showFeedback"];
    if (isNull _dlg || {isNull aeds_main_monitorTarget}) exitWith {};

    private _advRhythm = missionNamespace getVariable ["kat_circulation_AdvRhythm", true];
    private _shockable = if (_advRhythm) then {
        (aeds_main_monitorTarget getVariable ["kat_circulation_cardiacArrestType", 0]) > 2
    } else {
        (aeds_main_monitorTarget getVariable ["ace_medical_heartRate", 0]) isEqualTo 0
    };

    if (_shockable) then {
        [_dlg, 2] call _fnc_setMsg;

        [{
            isNull (findDisplay IDC_AEDS_MONITOR) || {isNull aeds_main_monitorTarget} || {aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Charged", false]}
        }, {
            params ["_dlg", "_fnc_setMsg", "_fnc_showFeedback"];
            if (isNull _dlg || {isNull aeds_main_monitorTarget}) exitWith {};

            [_dlg, 3] call _fnc_setMsg;

            [{
                isNull (findDisplay IDC_AEDS_MONITOR) || {isNull aeds_main_monitorTarget} || {!(aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Charged", false])}
            }, {
                params ["_dlg", "_fnc_setMsg", "_fnc_showFeedback"];
                if (isNull _dlg) exitWith {};

                if (aeds_main_monitorShockAdministered) then {
                    [_dlg, 4] call _fnc_setMsg;
                } else {
                    [_dlg, 5] call _fnc_setMsg;
                };

                [{
                    params ["_dlg", "_fnc_showFeedback"];
                    if !(isNull _dlg) then {
                        [false] call _fnc_showFeedback;
                    };
                }, [_dlg, _fnc_showFeedback], 3.5] call CBA_fnc_waitAndExecute;
            }, [_dlg, _fnc_setMsg, _fnc_showFeedback], 22, {
                params ["_dlg", "_fnc_setMsg", "_fnc_showFeedback"];
                if !(isNull _dlg) then {
                    [_dlg, 5] call _fnc_setMsg;
                };
            }] call CBA_fnc_waitUntilAndExecute;
        }, [_dlg, _fnc_setMsg, _fnc_showFeedback], 8] call CBA_fnc_waitUntilAndExecute;
    } else {
        [_dlg, 1] call _fnc_setMsg;
        [{
            params ["_dlg", "_fnc_showFeedback"];
            if !(isNull _dlg) then {
                [false] call _fnc_showFeedback;
            };
        }, [_dlg, _fnc_showFeedback], 4] call CBA_fnc_waitAndExecute;
    };
}, [_dlg, _fnc_setMsg, _fnc_showFeedback], 15] call CBA_fnc_waitUntilAndExecute;
