/*
 * Charge up AED S in manual mode.
 */
params ["_medic", "_patient"];

private _soundSource = _patient;
private _defibProvider = _patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, 0, ""]];

if ((_defibProvider select 1) isEqualTo 1 && {!isNull (_defibProvider select 0)}) then {
    _soundSource = _defibProvider select 0;
};

_patient setVariable ["kat_circulation_DefibrillatorInUse", true, true];

playSound3D ["x\kat\addons\circulation\sounds\charging.wav", _soundSource, false, getPosASL _soundSource, 5, 1, 15];

[{
    params ["_medic", "_patient", "_soundSource"];

    if (!(_patient getVariable ["kat_circulation_DefibrillatorPads_Connected", false])) exitWith {
        _patient setVariable ["kat_circulation_DefibrillatorInUse", false, true];
    };

    _patient setVariable ["kat_circulation_Defibrillator_Charged", true, true];

    [{
        params ["_medic", "_patient", "_soundSource"];
        !(_patient getVariable ["kat_circulation_Defibrillator_Charged", false])
    }, {
        params ["_medic", "_patient", "_soundSource"];

        if (_patient getVariable ["kat_circulation_DefibrillatorInUse", false]) then {
            [_medic, _patient, "AED"] call kat_circulation_fnc_AED_Shock;
            playSound3D ["x\kat\addons\circulation\sounds\bump.wav", _patient, false, getPosASL _patient, 6, 1, 15];
        } else {
            playSound3D ["x\kat\addons\circulation\sounds\3beep.wav", _soundSource, false, getPosASL _soundSource, 6, 1, 15];
        };
    }, [_medic, _patient, _soundSource], 20, {
        params ["_medic", "_patient", "_soundSource"];

        _patient setVariable ["kat_circulation_Defibrillator_Charged", false, true];
        [{
            params ["_soundSource", "_patient"];
            playSound3D ["x\kat\addons\circulation\sounds\3beep.wav", _soundSource, false, getPosASL _soundSource, 6, 1, 15];
            _patient setVariable ["kat_circulation_DefibrillatorInUse", false, true];
        }, [_soundSource, _patient], 0.5] call CBA_fnc_waitAndExecute;
    }] call CBA_fnc_waitUntilAndExecute;

    [{
        params ["_args", "_idPFH"];
        _args params ["_patient", "_soundSource"];

        if (!(_patient getVariable ["kat_circulation_Defibrillator_Charged", false])) exitWith {
            [_idPFH] call CBA_fnc_removePerFrameHandler;
        };

        playSound3D ["x\kat\addons\circulation\sounds\alarm.wav", _soundSource, false, getPosASL _soundSource, 6, 1, 15];
    }, 0.528, [_patient, _soundSource]] call CBA_fnc_addPerFrameHandler;
}, [_medic, _patient, _soundSource], 4.1] call CBA_fnc_waitAndExecute;
