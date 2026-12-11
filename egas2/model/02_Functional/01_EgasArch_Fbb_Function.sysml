package EgasArch_Fbb_Function {
    private import ScalarValues::Boolean;
    private import ModelingMetadata::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::FunctionalViewpoint::FunctionalBlackBox;
    private import EgasSemanticLibrary::ControllerMonitoring::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;

    // Single-use UF-01 ~ UF-15 and UF-G1 definitions are inlined directly as usages inside
    // `#FunctionalBlackBox action <'UF-G1'> egasUf` (eliminating 16 single-use action defs).
    // `activeStates` strongly references the authoritative operating states of
    // `EgasArch_Beh_Behavior::l2Behavior` (zero String literals -> Reasoner-ready).
    #FunctionalBlackBox action <'UF-G1'> egasUf {
        doc
        /* UF-G1: Complete General User Function hierarchy of the EGAS Functional
         * Black-Box (UF-01 ~ UF-15), covering all 8 EgasSystem boundary signals,
         * FSR-01 ~ FSR-07 (7/7), and SYSR-01 ~ SYSR-21 (21/21). Refined via usage subsetting by
         * egasUfWb in EgasArch_Fwb_Function.
         */
        // System Boundary Inputs (5) & Outputs (3) aligned 1:1 with EgasSystem
        in driverPedal : DriverPedalActuation;
        in cruiseControl : CruiseControlRequest;
        in brakePosition : BrakePedalPosition;
        in torqueRequest : TorqueInterventionRequest;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        out warning : DashboardWarning;
        action <'UF-01'> torqueComparison {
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
            ref state activeStates [1..*];
        }

        action <'UF-02'> excessConfirmation {
            doc
            /* UF-02: confirm a flagged torque excess over the debouncing time before
             * requesting the safe state (SYSR-02, FSR-06).
             */
            in excessFlag : TorqueExcessFlag;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-03'> safeStateEnforcement {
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
            ref state activeStates [1..*];
        }

        action <'UF-04'> pedalSensorFaultDetection {
            doc
            /* UF-04: detect faults of the redundant pedal value sensor channels (PVS1/PVS2)
             * by plausibility check and report the confirmed pedal fault status (SYSR-05, FSR-01).
             */
            in pedalPosition : AccelerationPedalPosition;
            out pedalFault : PedalFaultStatus;
            ref state activeStates [1..*];
        }

        action <'UF-05'> limpHomeTorqueLimit {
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
            ref state activeStates [1..*];
        }

        action <'UF-06'> torqueArbitration {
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
            ref state activeStates [1..*];
        }

        action <'UF-07'> pedalOutputResponse {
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
                @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e403", "EGAS-e404"); }
            }
            ref state activeStates [1..*];
        }

        action <'UF-08'> controllerMonitoring {
            doc
            /* UF-08: independently monitor the function controller via Q&A sequences
             * (SYSR-04) and power-supply / programming integrity checks (SYSR-20), and
             * request an immediate shut-off on fault detection, independent of L1 and L2
             * functions except the Q&A partner UF-09 (FSR-07).
             */
            in qnaAnswer : QnaAnswer;
            out qnaQuestion : QnaQuestion;
            out shutOffRequest : ShutOffRequest;
            ref state activeStates [1..*];
        }

        action <'UF-09'> qnaAnswering {
            doc
            /* UF-09: the L3_SW role in the function controller; answer the Q&A challenges
             * of UF-08 (SYSR-04, FSR-07).
             */
            in qnaQuestion : QnaQuestion;
            out qnaAnswer : QnaAnswer;
            ref state activeStates [1..*];
        }

        action <'UF-10'> throttleSensorFaultDetection {
            doc
            /* UF-10: detect throttle position sensor (TPS1/TPS2) plausibility faults using
             * throttle position feedback and engine sensor data, reporting throttle fault
             * status and requesting the safe state on confirmed fault (SYSR-07, FSR-02, FSR-03).
             */
            in engineSensor : EngineSensorData;
            in throttleFeedback : ThrottlePositionFeedback;
            out throttleFault : ThrottleFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-11'> externalTorqueRequestProtection {
            doc
            /* UF-11: protect against faulty, unplausible, or missing external ECU
             * torque-increasing requests (e.g., ESP, ACC, transmission, cruise), flagging
             * external request faults and requesting the safe state (SYSR-08, FSR-04).
             */
            in torqueRequest : TorqueInterventionRequest;
            in cruiseControl : CruiseControlRequest;
            out externalRequestFault : ExternalRequestFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-12'> actuatorErrorDetection {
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
            ref state activeStates [1..*];
        }

        action <'UF-13'> brakeAndCruiseSensorFaultDetection {
            doc
            /* UF-13: detect brake switch/pedal sensor and cruise control lever interface
             * faults via plausibility monitoring and request safe degradation on fault
             * confirmation (SYSR-18, FSR-03).
             */
            in brakePosition : BrakePedalPosition;
            in cruiseControl : CruiseControlRequest;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-14'> pedalSensing {
            doc
            /* UF-14: transduce the driver's mechanical accelerator pedal actuation at the
             * EGAS system boundary into redundant dual-channel pedal position signals
             * (PVS1/PVS2) for the ECU (SYSR-16, FSR-01).
             */
            in driverPedal : DriverPedalActuation;
            out pedalPosition : AccelerationPedalPosition;
            ref state activeStates [1..*];
        }

        action <'UF-15'> throttleActuationAndSensing {
            doc
            /* UF-15: actuate the electronic throttle valve per the ECU throttle control
             * command to regulate intake air flow to the engine, and provide redundant
             * dual-channel throttle position feedback (TPS1/TPS2) (SYSR-17, FSR-02).
             */
            in throttleCommand : ThrottleControlCommand;
            out airFlow : IntakeAirFlow;
            out throttleFeedback : ThrottlePositionFeedback;
            ref state activeStates [1..*];
        }

        // System Boundary Parameter Bindings (zero dangling pins across UF-01 ~ UF-15)
        bind driverPedal = pedalSensing.driverPedal;

        bind cruiseControl = torqueComparison.cruiseControl;
        bind cruiseControl = torqueArbitration.cruiseControl;
        bind cruiseControl = externalTorqueRequestProtection.cruiseControl;
        bind cruiseControl = brakeAndCruiseSensorFaultDetection.cruiseControl;

        bind brakePosition = torqueComparison.brakePosition;
        bind brakePosition = torqueArbitration.brakePosition;
        bind brakePosition = brakeAndCruiseSensorFaultDetection.brakePosition;

        bind torqueRequest = torqueComparison.torqueRequest;
        bind torqueRequest = torqueArbitration.torqueRequest;
        bind torqueRequest = externalTorqueRequestProtection.torqueRequest;

        bind engineSensor = torqueComparison.engineSensor;
        bind engineSensor = pedalOutputResponse.engineSensor;
        bind engineSensor = throttleSensorFaultDetection.engineSensor;
        bind engineSensor = actuatorErrorDetection.engineSensor;

        bind throttleActuationAndSensing.airFlow = airFlow;
        bind pedalOutputResponse.fuelCommand = fuelCommand;
        bind safeStateEnforcement.warning = warning;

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

    // =========================================================================
    // Refinement Traceability: User Functions -> FSR-01 ~ FSR-07 (7/7)
    //                          & SYSR-01 ~ SYSR-21 (21/21)
    // In SysML v2, `satisfy ... by ...` binds to a requirement's structural
    // `subject` (Part in 03_Logical); functional Actions trace via
    // `#refinement dependency` (consistent with 03_4_EgasArch_Beh_Behavior).
    // =========================================================================
    #refinement dependency uf01RefinesReqs
        from egasUf::torqueComparison
        to fsr06_TorqueExcessSafeState, sysrTorqueComparison;

    #refinement dependency uf02RefinesReqs
        from egasUf::excessConfirmation
        to fsr06_TorqueExcessSafeState, sysrExcessConfirmation;

    #refinement dependency uf03RefinesReqs
        from egasUf::safeStateEnforcement
        to
            fsr02_ThrottleSensorPlausibility,
            fsr04_ExternalTorqueRequestProtection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            sysrSafeStateEnforcement,
            sysrIgnitionOffSafeEngineStop,
            sysrSafeStateEscalation;

    #refinement dependency uf04RefinesReqs
        from egasUf::pedalSensorFaultDetection
        to
            fsr01_PedalSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrPedalSensorFaultDetection;

    #refinement dependency uf05RefinesReqs
        from egasUf::limpHomeTorqueLimit
        to fsr01_PedalSensorPlausibility, sysrLimpHomeTorqueLimit;

    #refinement dependency uf06RefinesReqs
        from egasUf::torqueArbitration
        to
            fsr04_ExternalTorqueRequestProtection,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrSteadyStateTracking;

    #refinement dependency uf07RefinesReqs
        from egasUf::pedalOutputResponse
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
        from egasUf::controllerMonitoring
        to
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrPowerAndProgrammingMonitoring;

    #refinement dependency uf09RefinesReqs
        from egasUf::qnaAnswering
        to fsr07_FunctionControllerMonitoring, sysrControllerMonitoring;

    #refinement dependency uf10RefinesReqs
        from egasUf::throttleSensorFaultDetection
        to
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            sysrThrottleSensorFaultDetection;

    #refinement dependency uf11RefinesReqs
        from egasUf::externalTorqueRequestProtection
        to fsr04_ExternalTorqueRequestProtection, sysrExternalTorqueRequestProtection;

    #refinement dependency uf12RefinesReqs
        from egasUf::actuatorErrorDetection
        to fsr05_ActuatorErrorDetection, sysrActuatorErrorDetection;

    #refinement dependency uf13RefinesReqs
        from egasUf::brakeAndCruiseSensorFaultDetection
        to fsr03_SensorSystemFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency uf14RefinesReqs
        from egasUf::pedalSensing
        to fsr01_PedalSensorPlausibility, sysrPedalRedundantSignals;

    #refinement dependency uf15RefinesReqs
        from egasUf::throttleActuationAndSensing
        to fsr02_ThrottleSensorPlausibility, sysrThrottleRedundantSignals;

    // =========================================================================
    // Direct Behavior Refinement Traceability: UFs -> EgasArch_Beh_Behavior (8 Actions)
    // =========================================================================
    #refinement dependency ufsRefineDeliverPropulsion
        from
            egasUf::pedalSensing,
            egasUf::torqueArbitration,
            egasUf::pedalOutputResponse,
            egasUf::throttleActuationAndSensing
        to DeliverRequestedPropulsion;

    #refinement dependency ufsRefineExternalReduction
        from egasUf::torqueArbitration, egasUf::pedalOutputResponse
        to ApplyExternalTorqueReduction;

    #refinement dependency ufsRefineBrakeOverride
        from egasUf::torqueArbitration, egasUf::pedalOutputResponse
        to ApplyBrakeOverride;

    #refinement dependency ufsRefineRejectExternal
        from egasUf::externalTorqueRequestProtection, egasUf::torqueArbitration
        to RejectFaultyExternalRequest;

    #refinement dependency ufsRefineLimitPower
        from egasUf::limpHomeTorqueLimit, egasUf::safeStateEnforcement, egasUf::pedalOutputResponse
        to LimitPropulsionPower;

    #refinement dependency ufsRefineCutOffPropulsion
        from egasUf::safeStateEnforcement, egasUf::controllerMonitoring, egasUf::pedalOutputResponse
        to CutOffPropulsion;

    #refinement dependency ufsRefineDetectAndConfirmFault
        from
            egasUf::torqueComparison,
            egasUf::excessConfirmation,
            egasUf::pedalSensorFaultDetection,
            egasUf::controllerMonitoring,
            egasUf::qnaAnswering,
            egasUf::throttleSensorFaultDetection,
            egasUf::externalTorqueRequestProtection,
            egasUf::actuatorErrorDetection,
            egasUf::brakeAndCruiseSensorFaultDetection
        to DetectAndConfirmFault;

    #refinement dependency uf03RefinesWarnDriver from egasUf::safeStateEnforcement to WarnDriver;
} // package EgasArch_Fbb_Function
