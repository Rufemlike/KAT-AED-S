/*
 * Gets ACE actions for units next to a placed AED S.
 */
params ["_medic", "_defibObject"];

private _actions = [];
private _limit = missionNamespace getVariable ["kat_circulation_Defibrillator_DistanceLimit", 6];

{
    if (_x isNotEqualTo _medic) then {
        _actions pushBack [
            [
                format ["AEDS_PlacePads_%1", _x],
                [_x, true] call ace_common_fnc_getName,
                "",
                {
                    params ["_medic", "", "_args"];
                    _args params ["_patient", "_defibObject"];
                    [_medic, _patient, "body", "AEDSStationPlacePads", [_defibObject]] call kat_misc_fnc_treatment;
                },
                {
                    params ["_medic", "", "_args"];
                    _args params ["_patient", "_defibObject"];
                    [_medic, _patient, "body", "AEDSStationPlacePads", [_defibObject]] call ace_medical_treatment_fnc_canTreat;
                },
                {},
                [_x, _defibObject]
            ] call ace_interact_menu_fnc_createAction,
            [],
            _medic
        ];
    };
} forEach (_defibObject nearEntities ["Man", _limit]);

_actions
