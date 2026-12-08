#include "..\defines.hpp"
/*
 * Cycles selected shock energy on the AED S monitor (50, 100, 200, 300, 360 J).
 */
params [["_delta", 0]];

private _dlg = findDisplay IDC_AEDS_MONITOR;
if (isNull _dlg) exitWith {};

if (_delta != 0) then {
    aeds_main_energyIndex = ((aeds_main_energyIndex + _delta) max 0) min ((count aeds_main_energyLevels) - 1);
};

private _energyIDCs = [
    IDC_AEDS_ENERGY_50,
    IDC_AEDS_ENERGY_100,
    IDC_AEDS_ENERGY_200,
    IDC_AEDS_ENERGY_300,
    IDC_AEDS_ENERGY_360
];

{
    private _ctrl = _dlg displayCtrl _x;
    if (_forEachIndex isEqualTo aeds_main_energyIndex) then {
        _ctrl ctrlSetBackgroundColor [0.82, 0.95, 0.99, 1];
        _ctrl ctrlSetTextColor [0.26, 0.43, 0.60, 1];
    } else {
        _ctrl ctrlSetBackgroundColor [0.408, 0.596, 0.776, 1];
        _ctrl ctrlSetTextColor [1, 1, 1, 1];
    };
} forEach _energyIDCs;

private _energy = aeds_main_energyLevels select aeds_main_energyIndex;
private _stateText = if !(isNull aeds_main_monitorTarget) then {
    if (aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Charged", false]) then {
        localize "STR_AEDS_UI_Charged"
    } else {
        localize "STR_AEDS_UI_Standby"
    };
} else {
    localize "STR_AEDS_UI_Standby"
};

ctrlSetText [IDC_AEDS_STATUS_BAR, format ["%1 J  |  %2", _energy, _stateText]];
