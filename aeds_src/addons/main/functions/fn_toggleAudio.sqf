/*
 * Toggles audible heart rate beep for AED S.
 */
if (isNull aeds_main_monitorTarget) exitWith {
    private _vol = !(player getVariable ["kat_circulation_AED_X_VitalsMonitor_Volume", false]);
    player setVariable ["kat_circulation_AED_X_VitalsMonitor_Volume", _vol, true];
};

private _newVol = !(aeds_main_monitorTarget getVariable ["kat_circulation_AED_X_VitalsMonitor_VolumePatient", false]);
aeds_main_monitorTarget setVariable ["kat_circulation_AED_X_VitalsMonitor_VolumePatient", _newVol, true];

private _provider = aeds_main_monitorTarget getVariable ["kat_circulation_Defibrillator_Provider", [objNull, -1, ""]];
if ((_provider select 1) isEqualTo 1 && {!isNull (_provider select 0)}) then {
    [_provider select 0, _newVol] call kat_circulation_fnc_AEDXPlaced_VitalsMonitor_SetVolume;
};
if ((_provider select 1) isEqualTo 0 && {!isNull (_provider select 0)}) then {
    (_provider select 0) setVariable ["kat_circulation_AED_X_VitalsMonitor_Volume", _newVol, true];
};
