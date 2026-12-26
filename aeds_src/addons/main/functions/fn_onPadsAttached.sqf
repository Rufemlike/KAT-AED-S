/*
 * Lightweight HR-only monitoring and optional HR audio beep for AED S
 * (intentionally excludes SpO2, NIBP blood pressure, and EtCO2).
 */
params ["_medic", "_patient"];

if (isNull _patient) exitWith {};

private _providerArr = _patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, 0, ""]];
private _providerObj = _providerArr select 0;
if (!isNull _providerObj) then {
    _patient setVariable [
        "kat_circulation_AED_X_VitalsMonitor_VolumePatient",
        (_providerObj getVariable ["kat_circulation_AED_X_VitalsMonitor_Volume", false]),
        true
    ];
};

if ((_patient getVariable ["aeds_main_patientPFH", -1]) isEqualTo -1) then {
    private _pfh = [{
        params ["_args", "_idPFH"];
        _args params ["_patient"];

        if (isNull _patient) exitWith {
            [_idPFH] call CBA_fnc_removePerFrameHandler;
        };

        private _pads = _patient getVariable ["kat_circulation_DefibrillatorPads_Connected", false];
        private _prov = _patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, -1, ""]];
        private _isAEDS = (_prov select 2) isEqualTo "aeds_AED_S";

        if (!_pads || !_isAEDS) then {
            private _misses = (_patient getVariable ["aeds_main_disconnectMisses", 0]) + 1;
            _patient setVariable ["aeds_main_disconnectMisses", _misses];
            if (_misses >= 2) exitWith {
                [_idPFH] call CBA_fnc_removePerFrameHandler;
                _patient setVariable ["aeds_main_patientPFH", nil, true];
                _patient setVariable ["aeds_main_disconnectMisses", nil];
                [_patient, "quick_view", "STR_AEDS_QuickView_StatusLog"] call kat_circulation_fnc_removeLog;
            };
        } else {
            _patient setVariable ["aeds_main_disconnectMisses", 0];

            if !(_patient getVariable ["kat_circulation_DefibrillatorInUse", false]) then {
                [_patient, "quick_view", "STR_AEDS_QuickView_StatusLog"] call kat_circulation_fnc_removeLog;

                private _hr = 0;
                if !(_patient getVariable ["kat_circulation_heartRestart", false]) then {
                    if ((_patient getVariable ["kat_circulation_cardiacArrestType", 0]) > 0 && {isNull (_patient getVariable ["ace_medical_CPR_provider", objNull])}) then {
                        _hr = _patient call kat_circulation_fnc_getCardiacArrestHeartRate;
                    } else {
                        _hr = _patient getVariable ["ace_medical_heartRate", 0];
                    };
                };

                [_patient, "quick_view", "STR_AEDS_QuickView_StatusLog", [round _hr]] call ace_medical_treatment_fnc_addToLog;
            };
        };
    }, 1, [_patient]] call CBA_fnc_addPerFrameHandler;

    _patient setVariable ["aeds_main_patientPFH", _pfh, true];
};

if ((_patient getVariable ["aeds_main_hrBeepPFH", -1]) isEqualTo -1) then {
    aeds_main_beepPlaying = false;

    private _beepPfh = [{
        params ["_args", "_idPFH"];
        _args params ["_patient"];

        if (isNull _patient) exitWith {
            [_idPFH] call CBA_fnc_removePerFrameHandler;
        };

        private _pads = _patient getVariable ["kat_circulation_DefibrillatorPads_Connected", false];
        private _prov = _patient getVariable ["kat_circulation_Defibrillator_Provider", [objNull, -1, ""]];
        if (!_pads || {(_prov select 2) isNotEqualTo "aeds_AED_S"}) exitWith {
            if ((_patient getVariable ["aeds_main_disconnectMisses", 0]) >= 2) then {
                [_idPFH] call CBA_fnc_removePerFrameHandler;
                _patient setVariable ["aeds_main_hrBeepPFH", nil, true];
            };
        };

        if (!(_patient getVariable ["kat_circulation_AED_X_VitalsMonitor_VolumePatient", false])
            || {_patient getVariable ["kat_circulation_DefibrillatorInUse", false]}
            || {_patient getVariable ["kat_circulation_heartRestart", false]}) exitWith {};

        if (aeds_main_beepPlaying) exitWith {};

        private _soundSource = [_patient, _prov select 0] select ((_prov select 1) isEqualTo 1 && {!isNull (_prov select 0)});
        private _hr = _patient getVariable ["ace_medical_heartRate", 0];
        private _advRhythm = missionNamespace getVariable ["kat_circulation_AdvRhythm", true];
        private _cardiacState = _patient getVariable ["kat_circulation_cardiacArrestType", 0];

        if (_advRhythm && {_cardiacState in [2, 4]}) then {
            _hr = _patient call kat_circulation_fnc_getCardiacArrestHeartRate;
        };

        aeds_main_beepPlaying = true;
        private _delay = 1.46;

        if (alive _patient && {_hr > 0} && {!_advRhythm || {_cardiacState in [0, 2, 4]}}) then {
            _delay = (60 / (_hr max 20)) max 0.25;
            playSound3D ["x\kat\addons\circulation\sounds\heartrate_AED.wav", _soundSource, false, getPosASL _soundSource, 5, 1, 15];
        } else {
            _delay = 1.6;
            playSound3D ["x\kat\addons\circulation\sounds\noheartrate.wav", _soundSource, false, getPosASL _soundSource, 2, 1, 15];
        };

        [{
            aeds_main_beepPlaying = false;
        }, [], _delay] call CBA_fnc_waitAndExecute;
    }, 0.1, [_patient]] call CBA_fnc_addPerFrameHandler;

    _patient setVariable ["aeds_main_hrBeepPFH", _beepPfh, true];
};
