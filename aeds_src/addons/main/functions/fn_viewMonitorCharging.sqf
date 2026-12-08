#include "..\defines.hpp"
/*
 * Handle displaying manual charging visuals on HeartSave 6 screen.
 */
params [["_skip", false]];

private _dlg = findDisplay IDC_AEDS_MONITOR;
if (isNull _dlg) exitWith {};

aeds_main_monitorCharging = true;
aeds_main_monitorCharged = false;
aeds_main_monitorShockAdministered = false;

private _energy = aeds_main_energyLevels select aeds_main_energyIndex;
private _top = _dlg displayCtrl IDC_AEDS_FEEDBACK_TOP;
private _barFill = _dlg displayCtrl IDC_AEDS_CHARGE_BAR_FILL;

private _fnc_showCharging = {
    params ["_show"];
    ctrlShow [IDC_AEDS_FEEDBACK_BG, _show];
    ctrlShow [IDC_AEDS_FEEDBACK_TOP, _show];
    ctrlShow [IDC_AEDS_FEEDBACK_MSG, _show];
    ctrlShow [IDC_AEDS_CHARGE_BAR_BG, _show];
    ctrlShow [IDC_AEDS_CHARGE_BAR_FILL, _show];
};

[true] call _fnc_showCharging;

if (_skip) then {
    _top ctrlSetTextColor [0, 0, 0, 1];
    _top ctrlSetBackgroundColor [1, 0.35, 0.05, 1];
    ctrlSetText [IDC_AEDS_FEEDBACK_TOP, format ["%1 (%2 J)", localize "STR_AEDS_UI_Charged", _energy]];
    ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushShock"];

    _barFill ctrlSetPosition [AEDS_pxToScreen_X(830), AEDS_pxToScreen_Y(1154), AEDS_pxToScreen_W(246), AEDS_pxToScreen_H(22)];
    _barFill ctrlSetBackgroundColor [1, 0.35, 0.05, 1];
    _barFill ctrlCommit 0;

    aeds_main_monitorCharging = false;
    aeds_main_monitorCharged = true;
} else {
    _top ctrlSetTextColor [0, 0, 0, 1];
    _top ctrlSetBackgroundColor [1, 0.65, 0.10, 1];
    ctrlSetText [IDC_AEDS_FEEDBACK_TOP, format ["%1 (%2 J)", localize "STR_AEDS_UI_Charging", _energy]];
    ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_StandClear"];

    _barFill ctrlSetPosition [AEDS_pxToScreen_X(830), AEDS_pxToScreen_Y(1154), AEDS_pxToScreen_W(4), AEDS_pxToScreen_H(22)];
    _barFill ctrlSetBackgroundColor [1, 0.65, 0.10, 1];
    _barFill ctrlCommit 0;

    _barFill ctrlSetPosition [AEDS_pxToScreen_X(830), AEDS_pxToScreen_Y(1154), AEDS_pxToScreen_W(246), AEDS_pxToScreen_H(22)];
    _barFill ctrlCommit 4;

    [{
        isNull (findDisplay IDC_AEDS_MONITOR) || {isNull aeds_main_monitorTarget} || {aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Charged", false]}
    }, {
        params ["_dlg", "_top", "_barFill", "_energy"];
        if (isNull _dlg) exitWith {};

        aeds_main_monitorCharging = false;
        aeds_main_monitorCharged = true;

        _top ctrlSetBackgroundColor [1, 0.35, 0.05, 1];
        ctrlSetText [IDC_AEDS_FEEDBACK_TOP, format ["%1 (%2 J)", localize "STR_AEDS_UI_Charged", _energy]];
        ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushShock"];
        _barFill ctrlSetBackgroundColor [1, 0.35, 0.05, 1];
    }, [_dlg, _top, _barFill, _energy], 6] call CBA_fnc_waitUntilAndExecute;
};

// Clear overlay after shock or disarm
[{
    isNull (findDisplay IDC_AEDS_MONITOR) || {isNull aeds_main_monitorTarget} || {!(aeds_main_monitorCharging) && !(aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Charged", false]) && !(aeds_main_monitorTarget getVariable ["kat_circulation_DefibrillatorInUse", false])}
}, {
    params ["_dlg", "_top", "_fnc_showCharging"];
    if (isNull _dlg) exitWith {};

    aeds_main_monitorCharged = false;

    if (aeds_main_monitorShockAdministered) then {
        _top ctrlSetBackgroundColor [0.15, 0.85, 0.40, 1];
        ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_EnergyDelivered"];
        ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_PushAnalyze"];
    } else {
        _top ctrlSetBackgroundColor [0.95, 0.85, 0.10, 1];
        ctrlSetText [IDC_AEDS_FEEDBACK_TOP, localize "STR_AEDS_UI_Disarmed"];
        ctrlSetText [IDC_AEDS_FEEDBACK_MSG, localize "STR_AEDS_UI_Standby"];
    };

    [{
        params ["_dlg", "_fnc_showCharging"];
        if !(isNull _dlg) then {
            [false] call _fnc_showCharging;
        };
    }, [_dlg, _fnc_showCharging], 2.5] call CBA_fnc_waitAndExecute;
}, [_dlg, _top, _fnc_showCharging], 30] call CBA_fnc_waitUntilAndExecute;
