package EgasArch_Fbb_Function {
    private import ScalarValues::Boolean;
    private import ScalarValues::String;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Enums::ValueStatusKind;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;

    // activeStates references the authoritative operating states defined in
    // EgasArch_Beh_Behavior::EgasBehavior (normalDriving.*, safeState.*).
    action def <'UF-01'> TorqueComparisonFunction {
        doc
        /* UF-01: compare the actual engine torque with the permissible torque derived
         * from pedal, cruise control, brake, and external torque intervention inputs,
         * and flag any torque excess (SYSR-01, FSR-06).
         */
        in pedalPosition : AccelerationPedalPosition;
        in cruiseControl : CruiseControlRequest;
        in brakePosition : BrakePedalPosition;
        in torqueRequest : TorqueInterventionRequest;
        in engineSensor : EngineSensorData;
        out excessFlag : TorqueExcessFlag;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-02'> ExcessConfirmationFunction {
        doc
        /* UF-02: confirm a flagged torque excess over the debouncing time before
         * requesting the safe state (SYSR-02, FSR-06).
         */
        in excessFlag : TorqueExcessFlag;
        out safeStateRequest : SafeStateRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-03'> SafeStateEnforcementFunction {
        doc
        /* UF-03: on a confirmed safe-state request, force the torque demand to the
         * safe state (or escalate to injection cut-off per SYSR-21 / safe engine stop
         * per SYSR-19), independent of the driver request, and raise the optical
         * dashboard warning. Otherwise it passes the demand on as the sole path to
         * the output function (SYSR-03).
         */
        in safeStateRequest : SafeStateRequest;
        in throttleFault : ThrottleFaultStatus;
        in injectionCutOff : InjectionCutOffRequest;
        in demand : TorqueDemand;
        out safeDemand : TorqueDemand;
        out injectionCutOffOut : InjectionCutOffRequest;
        out warning : DashboardWarning;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-04'> PedalSensorFaultDetectionFunction {
        doc
        /* UF-04: detect faults of the redundant pedal value sensor channels (PVS1/PVS2)
         * by plausibility check and report the confirmed pedal fault status (SYSR-05, FSR-01).
         */
        in pedalPosition : AccelerationPedalPosition;
        out pedalFault : PedalFaultStatus;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride",
        );
    }

    action def <'UF-05'> LimpHomeTorqueLimitFunction {
        doc
        /* UF-05: keep the torque demand limited in limp home (safeState.torqueLimited)
         * after a confirmed pedal sensor fault, while yielding to higher-priority
         * safe-state requests. The limit value is the catalog entry limpHomeTorqueLimit
         * (SYSR-06, FSR-01).
         */
        in pedalFault : PedalFaultStatus;
        in safeStateRequest : SafeStateRequest;
        in demand : TorqueDemand;
        out limitedDemand : TorqueDemand;
        attribute activeStates : String [1..*] = "safeState.torqueLimited";
    }

    action def <'UF-06'> TorqueArbitrationFunction {
        doc
        /* UF-06: arbitrate driver pedal, cruise control, brake override, and external
         * torque intervention requests into the torque demand, giving safety reactions
         * (safe-state request, brake override, limp-home) strict priority over propulsion
         * demands and guarding against faulty external torque requests
         * (SYSR-10, SYSR-11, SYSR-12, SYSR-13, SYSR-15).
         */
        in pedalPosition : AccelerationPedalPosition;
        in cruiseControl : CruiseControlRequest;
        in brakePosition : BrakePedalPosition;
        in torqueRequest : TorqueInterventionRequest;
        in pedalFault : PedalFaultStatus;
        in externalRequestFault : ExternalRequestFaultStatus;
        in safeStateRequest : SafeStateRequest;
        out demand : TorqueDemand;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-07'> PedalOutputResponseFunction {
        doc
        /* UF-07: output the throttle control command and fuel/ignition commands for the
         * arbitrated torque demand, enforce injection cut-off on actuator/escalation
         * requests and ignition-off safe engine stop (SYSR-19), and shut off power stages
         * on a shut-off request from independent L3 controller monitoring. The shut-off
         * takes priority over all demands and is latched until the next driving cycle
         * (pilot assumption, OI-24; SYSR-14, SYSR-15, SYSR-21).
         */
        in demand : TorqueDemand;
        in engineSensor : EngineSensorData;
        in injectionCutOff : InjectionCutOffRequest;
        in shutOffRequest : ShutOffRequest;
        out throttleCommand : ThrottleControlCommand;
        out fuelCommand : FuelIgnitionCommand;
        attribute shutOffLatched : Boolean = true {
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e403", "EGAS-e404",); }
            @ValueStatus {
                status = ValueStatusKind::pilotAssumed;
                rationale =
                    "EGAS tests the shut off path once per driving cycle (e403) and allows engine drive only after the test succeeds (e404) but gives no latch rule; the latch, its release by a new driving cycle and the Boolean default are pilot derivations, not a catalog value, and not approved (OI-24).";
            }
        }
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-08'> ControllerMonitoringFunction {
        doc
        /* UF-08: independently monitor the function controller via Q&A sequences
         * (SYSR-04) and power-supply / programming integrity checks (SYSR-20), and
         * request an immediate shut-off on fault detection, independent of L1 and L2
         * functions except the Q&A partner UF-09 (FSR-07).
         */
        in qnaAnswer : QnaAnswer;
        out qnaQuestion : QnaQuestion;
        out shutOffRequest : ShutOffRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-09'> QnaAnsweringFunction {
        doc
        /* UF-09: the L3_SW role in the function controller; answer the Q&A challenges
         * of UF-08 (SYSR-04, FSR-07).
         */
        in qnaQuestion : QnaQuestion;
        out qnaAnswer : QnaAnswer;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-10'> ThrottleSensorFaultDetectionFunction {
        doc
        /* UF-10: detect throttle position sensor (TPS1/TPS2) plausibility faults using
         * throttle position feedback and engine sensor data, reporting throttle fault
         * status and requesting the safe state on confirmed fault (SYSR-07, FSR-02, FSR-03).
         */
        in engineSensor : EngineSensorData;
        in throttleFeedback : ThrottlePositionFeedback;
        out throttleFault : ThrottleFaultStatus;
        out safeStateRequest : SafeStateRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-11'> ExternalTorqueRequestProtectionFunction {
        doc
        /* UF-11: protect against faulty, unplausible, or missing external ECU
         * torque-increasing requests (e.g., ESP, ACC, transmission, cruise), flagging
         * external request faults and requesting the safe state (SYSR-08, FSR-04).
         */
        in torqueRequest : TorqueInterventionRequest;
        in cruiseControl : CruiseControlRequest;
        out externalRequestFault : ExternalRequestFaultStatus;
        out safeStateRequest : SafeStateRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-12'> ActuatorErrorDetectionFunction {
        doc
        /* UF-12: detect throttle regulator, clamping, output-stage, or fuel-quantity
         * actuator errors by comparing commanded throttle actuation against feedback
         * and engine sensor data, requesting injection cut-off (ICO) and safe-state
         * escalation when actuator control is lost (SYSR-09, FSR-05).
         */
        in throttleCommand : ThrottleControlCommand;
        in throttleFeedback : ThrottlePositionFeedback;
        in engineSensor : EngineSensorData;
        out injectionCutOff : InjectionCutOffRequest;
        out safeStateRequest : SafeStateRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
        );
    }

    action def <'UF-13'> BrakeAndCruiseSensorFaultDetectionFunction {
        doc
        /* UF-13: detect brake switch/pedal sensor and cruise control lever interface
         * faults via plausibility monitoring and request safe degradation on fault
         * confirmation (SYSR-18, FSR-03).
         */
        in brakePosition : BrakePedalPosition;
        in cruiseControl : CruiseControlRequest;
        out safeStateRequest : SafeStateRequest;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-14'> PedalSensingFunction {
        doc
        /* UF-14: transduce the driver's mechanical accelerator pedal actuation at the
         * EGAS system boundary into redundant dual-channel pedal position signals
         * (PVS1/PVS2) for the ECU (SYSR-16, FSR-01).
         */
        in driverPedal : DriverPedalActuation;
        out pedalPosition : AccelerationPedalPosition;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited",
        );
    }

    action def <'UF-15'> ThrottleActuationAndSensingFunction {
        doc
        /* UF-15: actuate the electronic throttle valve per the ECU throttle control
         * command to regulate intake air flow to the engine, and provide redundant
         * dual-channel throttle position feedback (TPS1/TPS2) (SYSR-17, FSR-02).
         */
        in throttleCommand : ThrottleControlCommand;
        out airFlow : IntakeAirFlow;
        out throttleFeedback : ThrottlePositionFeedback;
        attribute activeStates : String [1..*] = (
            "normalDriving.driverDemand", "normalDriving.externalIntervention",
            "normalDriving.brakeOverride", "safeState.torqueLimited", "safeState.fuelCutOff",
            "safeState.fullCutOff",
        );
    }

    action def <'UF-G1'> EgasUserFunctions {
        doc
        /* UF-G1: Complete General User Function hierarchy of the EGAS Functional
         * Black-Box (UF-01 ~ UF-15), covering all 8 EgasSystem boundary signals,
         * FSR-01 ~ FSR-07 (7/7), and SYSR-01 ~ SYSR-21 (21/21). Specialized by
         * EgasUserFunctionsWb in EgasArch_Fwb_Function.
         */
        action torqueComparison : TorqueComparisonFunction;
        action excessConfirmation : ExcessConfirmationFunction;
        action safeStateEnforcement : SafeStateEnforcementFunction;
        action pedalSensorFaultDetection : PedalSensorFaultDetectionFunction;
        action limpHomeTorqueLimit : LimpHomeTorqueLimitFunction;
        action torqueArbitration : TorqueArbitrationFunction;
        action pedalOutputResponse : PedalOutputResponseFunction;
        action controllerMonitoring : ControllerMonitoringFunction;
        action qnaAnswering : QnaAnsweringFunction;
        action throttleSensorFaultDetection : ThrottleSensorFaultDetectionFunction;
        action externalTorqueRequestProtection : ExternalTorqueRequestProtectionFunction;
        action actuatorErrorDetection : ActuatorErrorDetectionFunction;
        action brakeAndCruiseSensorFaultDetection : BrakeAndCruiseSensorFaultDetectionFunction;
        action pedalSensing : PedalSensingFunction;
        action throttleActuationAndSensing : ThrottleActuationAndSensingFunction;

        // Pedal sensing (boundary DriverPedalActuation -> redundant PVS1/PVS2)
        flow pedalSensing.pedalPosition to torqueComparison.pedalPosition;
        flow pedalSensing.pedalPosition to pedalSensorFaultDetection.pedalPosition;
        flow pedalSensing.pedalPosition to torqueArbitration.pedalPosition;

        // Torque monitoring & safe-state request chain (L2)
        flow torqueComparison.excessFlag to excessConfirmation.excessFlag;
        flow excessConfirmation.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow excessConfirmation.safeStateRequest to torqueArbitration.safeStateRequest;
        flow excessConfirmation.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

        // External torque request protection chain (L2, FSR-04 / SYSR-08)
        flow
            externalTorqueRequestProtection.externalRequestFault
            to torqueArbitration.externalRequestFault;
        flow
            externalTorqueRequestProtection.safeStateRequest
            to safeStateEnforcement.safeStateRequest;
        flow externalTorqueRequestProtection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow
            externalTorqueRequestProtection.safeStateRequest
            to limpHomeTorqueLimit.safeStateRequest;

        // Throttle sensor & actuator fault monitoring chains (L2, FSR-02 / FSR-05)
        flow
            throttleActuationAndSensing.throttleFeedback
            to throttleSensorFaultDetection.throttleFeedback;
        flow
            throttleActuationAndSensing.throttleFeedback to actuatorErrorDetection.throttleFeedback;
        flow throttleSensorFaultDetection.throttleFault to safeStateEnforcement.throttleFault;
        flow throttleSensorFaultDetection.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow throttleSensorFaultDetection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow throttleSensorFaultDetection.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;
        flow actuatorErrorDetection.injectionCutOff to safeStateEnforcement.injectionCutOff;
        flow actuatorErrorDetection.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow actuatorErrorDetection.safeStateRequest to torqueArbitration.safeStateRequest;
        flow actuatorErrorDetection.safeStateRequest to limpHomeTorqueLimit.safeStateRequest;

        // Pedal, brake, and cruise sensor fault chains (L1, FSR-01 / FSR-03)
        flow pedalSensorFaultDetection.pedalFault to limpHomeTorqueLimit.pedalFault;
        flow pedalSensorFaultDetection.pedalFault to torqueArbitration.pedalFault;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to safeStateEnforcement.safeStateRequest;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to torqueArbitration.safeStateRequest;
        flow
            brakeAndCruiseSensorFaultDetection.safeStateRequest
            to limpHomeTorqueLimit.safeStateRequest;

        // Arbitrated demand -> safe-state enforcement -> output response -> throttle actuation
        flow torqueArbitration.demand to safeStateEnforcement.demand;
        flow torqueArbitration.demand to limpHomeTorqueLimit.demand;
        flow limpHomeTorqueLimit.limitedDemand to safeStateEnforcement.demand;
        flow safeStateEnforcement.safeDemand to pedalOutputResponse.demand;
        flow safeStateEnforcement.injectionCutOffOut to pedalOutputResponse.injectionCutOff;
        flow pedalOutputResponse.throttleCommand to throttleActuationAndSensing.throttleCommand;
        flow pedalOutputResponse.throttleCommand to actuatorErrorDetection.throttleCommand;

        // Independent L3 controller monitoring & shut-off path (bypasses L1 arbitration & L2 reaction)
        flow controllerMonitoring.shutOffRequest to pedalOutputResponse.shutOffRequest;
        flow controllerMonitoring.qnaQuestion to qnaAnswering.qnaQuestion;
        flow qnaAnswering.qnaAnswer to controllerMonitoring.qnaAnswer;
    }

    action egasUf : EgasUserFunctions;

    // =========================================================================
    // Refinement Traceability: User Functions -> FSR-01 ~ FSR-07 (7/7)
    //                          & SYSR-01 ~ SYSR-21 (21/21)
    // In SysML v2, `satisfy ... by ...` binds to a requirement's structural
    // `subject` (Part in 03_Logical); functional Actions trace via
    // `#refinement dependency` (consistent with 03_4_EgasArch_Beh_Behavior).
    // =========================================================================
    #refinement dependency uf01RefinesReqs
        from TorqueComparisonFunction
        to fsr06_TorqueExcessSafeState, sysrTorqueComparison;

    #refinement dependency uf02RefinesReqs
        from ExcessConfirmationFunction
        to fsr06_TorqueExcessSafeState, sysrExcessConfirmation;

    #refinement dependency uf03RefinesReqs
        from SafeStateEnforcementFunction
        to
            fsr02_ThrottleSensorPlausibility,
            fsr04_ExternalTorqueRequestProtection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            sysrSafeStateEnforcement,
            sysrIgnitionOffSafeEngineStop,
            sysrSafeStateEscalation;

    #refinement dependency uf04RefinesReqs
        from PedalSensorFaultDetectionFunction
        to
            fsr01_PedalSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrPedalSensorFaultDetection;

    #refinement dependency uf05RefinesReqs
        from LimpHomeTorqueLimitFunction
        to fsr01_PedalSensorPlausibility, sysrLimpHomeTorqueLimit;

    #refinement dependency uf06RefinesReqs
        from TorqueArbitrationFunction
        to
            fsr04_ExternalTorqueRequestProtection,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrSteadyStateTracking;

    #refinement dependency uf07RefinesReqs
        from PedalOutputResponseFunction
        to
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    #refinement dependency uf08RefinesReqs
        from ControllerMonitoringFunction
        to
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrPowerAndProgrammingMonitoring;

    #refinement dependency uf09RefinesReqs
        from QnaAnsweringFunction
        to fsr07_FunctionControllerMonitoring, sysrControllerMonitoring;

    #refinement dependency uf10RefinesReqs
        from ThrottleSensorFaultDetectionFunction
        to
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrThrottleSensorFaultDetection;

    #refinement dependency uf11RefinesReqs
        from ExternalTorqueRequestProtectionFunction
        to fsr04_ExternalTorqueRequestProtection, sysrExternalTorqueRequestProtection;

    #refinement dependency uf12RefinesReqs
        from ActuatorErrorDetectionFunction
        to fsr05_ActuatorErrorDetection, sysrActuatorErrorDetection;

    #refinement dependency uf13RefinesReqs
        from BrakeAndCruiseSensorFaultDetectionFunction
        to fsr03_SensorSystemFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency uf14RefinesReqs
        from PedalSensingFunction
        to fsr01_PedalSensorPlausibility, sysrPedalRedundantSignals;

    #refinement dependency uf15RefinesReqs
        from ThrottleActuationAndSensingFunction
        to fsr02_ThrottleSensorPlausibility, sysrThrottleRedundantSignals;

    // =========================================================================
    // Direct Behavior Refinement Traceability: UFs -> EgasArch_Beh_Behavior (8 Actions)
    // =========================================================================
    #refinement dependency ufsRefineDeliverPropulsion
        from
            PedalSensingFunction,
            TorqueArbitrationFunction,
            PedalOutputResponseFunction,
            ThrottleActuationAndSensingFunction
        to DeliverRequestedPropulsion;

    #refinement dependency ufsRefineExternalReduction
        from TorqueArbitrationFunction, PedalOutputResponseFunction
        to ApplyExternalTorqueReduction;

    #refinement dependency ufsRefineBrakeOverride
        from TorqueArbitrationFunction, PedalOutputResponseFunction
        to ApplyBrakeOverride;

    #refinement dependency ufsRefineRejectExternal
        from ExternalTorqueRequestProtectionFunction, TorqueArbitrationFunction
        to RejectFaultyExternalRequest;

    #refinement dependency ufsRefineLimitPower
        from LimpHomeTorqueLimitFunction, SafeStateEnforcementFunction, PedalOutputResponseFunction
        to LimitPropulsionPower;

    #refinement dependency ufsRefineCutOffPropulsion
        from SafeStateEnforcementFunction, ControllerMonitoringFunction, PedalOutputResponseFunction
        to CutOffPropulsion;

    #refinement dependency ufsRefineDetectAndConfirmFault
        from
            TorqueComparisonFunction,
            ExcessConfirmationFunction,
            PedalSensorFaultDetectionFunction,
            ControllerMonitoringFunction,
            QnaAnsweringFunction,
            ThrottleSensorFaultDetectionFunction,
            ExternalTorqueRequestProtectionFunction,
            ActuatorErrorDetectionFunction,
            BrakeAndCruiseSensorFaultDetectionFunction
        to DetectAndConfirmFault;

    #refinement dependency uf03RefinesWarnDriver from SafeStateEnforcementFunction to WarnDriver;
} // package EgasArch_Fbb_Function
