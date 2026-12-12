package EgasArch_Fbb_Function {
    doc
    /* What: SPES 2020 Functional Viewpoint — Functional Black-Box (FBB) specification defining
     *       the complete General User Function hierarchy (`UF-G1` / `egasUf` containing `UF-01`
     *       through `UF-15`), boundary parameter bindings, inter-UF signal flows, and refinement
     *       traceability to requirements and black-box behavior.
     * Why: Bridges the Requirements Viewpoint (FSR-01..07, SYSR-01..21, EgasBehavior) to
     *      architecture-independent user functions before decomposing into atomic white-box
     *      functions (FWB) or allocating to logical components (LWB).
     * Traceability:
     *   - Upstream: Refines EgasArch_Shr_Fsr (7/7 FSRs), EgasArch_Sysr_Requirement (21/21 SYSRs),
     *               and EgasArch_Beh_Behavior (8 black-box actions) via #refinement dependencies;
     *               aligns 1:1 with the 8 boundary signals of EgasArch_Ctx_Context::egasContext.egas.
     *   - Downstream: Refined by EgasArch_Fwb_Function::egasUfWb (`UF-G1-WB`) via usage subsetting
     *                 and allocated 15/15 to logical components in EgasArch_Lwb_Logical.
     * Tooling: Uses #FunctionalBlackBox stereotype, zero-dangling-pin `bind`/`flow` topology, and
     *          typed `activeStates` references (zero String literals) for automated dataflow
     *          reachability, Simulink subsystem framing, and coverage reasoning.
     * Limitations: Expresses black-box functional dataflow only; execution order, task scheduling,
     *              debounce timers, and hardware/software partitioning are deferred to FWB, LWB,
     *              and Technical Viewpoint layers.
     */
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
        /* What: Complete General User Function hierarchy (`UF-G1`) of the EGAS Functional
         *       Black-Box comprising 15 user functions (`UF-01`..`UF-15`), 5 boundary inputs,
         *       3 boundary outputs, and all inter-function signal flows.
         * Why: Establishes a closed, verifiable functional network covering 100% of EGAS
         *      propulsion, arbitration, Level 2 monitoring, and Level 3 supervision capabilities
         *      with zero dangling boundary pins.
         * Links: Aligns 1:1 with `egasContext.egas` boundary ports; refines 7/7 FSRs, 21/21 SYSRs,
         *        and 8 black-box actions; refined by `egasUfWb` (`UF-G1-WB`) in `EgasArch_Fwb_Function`.
         * Tooling: Inlines single-use UFs directly as usages inside `egasUf` to avoid redundant
         *          action defs while preserving full SysML v2 qualified-name traceability.
         * Limitations: `activeStates` reference slots are declared per UF but not individually
         *              bound to state instances here; functional timing budgets are inherited from
         *              requirements rather than computed in FBB.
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
            /* What: Compares estimated actual engine torque against permissible torque derived
             *       from pedal, cruise control, brake, and external torque intervention inputs,
             *       flagging any excess (`SYSR-01`, `FSR-06`).
             * Role: Primary Level 2 continuous torque-comparison function feeding `UF-02`;
             *       decomposed into `FN-01`..`FN-03` in FWB and allocated to `LC-03` (`l2Monitor`).
             * Limitations: Does not perform temporal debouncing (delegated to `UF-02`).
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
            /* What: Confirms a flagged torque excess over the debounce confirmation period
             *       before issuing a safe-state request (`SYSR-02`, `FSR-06`).
             * Role: Filters transient torque spikes between `UF-01` and `UF-03`/`UF-05`/`UF-06`;
             *       decomposed into `FN-04`..`FN-05` and allocated to `LC-03` (`l2Monitor`).
             * Limitations: Confirmation duration (`sudConfirmationTime`) is bound in LWB/Behavior.
             */
            in excessFlag : TorqueExcessFlag;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-03'> safeStateEnforcement {
            doc
            /* What: Forces torque demand to the safe state on a confirmed safe-state request,
             *       escalates to injection cut-off (`SYSR-21`) or safe engine stop (`SYSR-19`)
             *       independently of driver demand, and raises the optical dashboard warning (`SYSR-03`).
             * Role: Sole arbitration gate between nominal/limp-home demand and `UF-07` output;
             *       decomposed into `FN-06`..`FN-07` and allocated to `LC-04` (`l2Reaction`).
             * Limitations: Does not execute hardware Level 3 power-stage shut-off (handled by `UF-08` -> `UF-07`).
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
            /* What: Detects faults across redundant accelerator pedal channels (`PVS1`/`PVS2`)
             *       via plausibility checks and reports confirmed pedal fault status (`SYSR-05`, `FSR-01`).
             * Role: Feeds `UF-05` (limp-home limit) and `UF-06` (arbitration); decomposed into
             *       `FN-08`..`FN-09` and allocated to `LC-01` (`l1InputDiagnostics`).
             * Limitations: Abstracts specific voltage-ratio tolerances and electrical open/short diagnostics.
             */
            in pedalPosition : AccelerationPedalPosition;
            out pedalFault : PedalFaultStatus;
            ref state activeStates [1..*];
        }

        action <'UF-05'> limpHomeTorqueLimit {
            doc
            /* What: Caps torque demand to `limpHomeTorqueLimit` in Stage 1 safe state (`torqueLimited`)
             *       following a confirmed pedal sensor fault while yielding to higher-priority safe-state
             *       requests (`SYSR-06`, `FSR-01`).
             * Role: Provides degraded controllable propulsion between `UF-06` and `UF-03`; decomposed
             *       into `FN-10`..`FN-11` and allocated to `LC-02` (`l1Control`).
             * Limitations: Applies a single scalar torque ceiling without gear-dependent shaping.
             */
            in pedalFault : PedalFaultStatus;
            in safeStateRequest : SafeStateRequest;
            in demand : TorqueDemand;
            out limitedDemand : TorqueDemand;
            ref state activeStates [1..*];
        }

        action <'UF-06'> torqueArbitration {
            doc
            /* What: Arbitrates driver pedal, cruise control, brake override, and external torque
             *       intervention into a unified torque demand with strict priority for safety
             *       reactions, brake override, and limp-home (`SYSR-10`..`13`, `SYSR-15`).
             * Role: Core Level 1 torque coordination function; decomposed into `FN-15`..`FN-17`
             *       and allocated to `LC-02` (`l1Control`).
             * Limitations: Does not execute final actuator command generation (delegated to `UF-07`).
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
            /* What: Generates throttle control and fuel/ignition commands from the safe torque
             *       demand, enforces injection cut-off (`SYSR-21`) and T15=off safe stop (`SYSR-19`),
             *       and latches power-stage shut-off on L3 `shutOffRequest` (`SYSR-14`, `SYSR-15`).
             * Role: Final ECU output function bridging `UF-03` and `UF-08` to `UF-15` and the
             *       external fuel system; decomposed into `FN-18`..`FN-19` and allocated to `LC-05` (`l2Output`).
             * Limitations: Latch persistence (`shutOffLatched = true`, OI-24) is modeled as a static
             *              Boolean attribute; next-cycle reset behavior is detailed in `SM-LC05`.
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
            /* What: Independently monitors the function controller via cyclic Q&A sequences
             *       (`SYSR-04`) and power/programming integrity checks (`SYSR-20`), requesting
             *       immediate latched shut-off on fault detection (`FSR-07`).
             * Role: Level 3 supervision function communicating exclusively with `UF-09` (Q&A) and
             *       `UF-07` (shut-off); decomposed into `FN-12`, `FN-13`, `FN-24` and allocated to `LC-06`.
             * Limitations: Abstracts Q&A error-counter state transitions (modeled in `SM-LC06`).
             */
            in qnaAnswer : QnaAnswer;
            out qnaQuestion : QnaQuestion;
            out shutOffRequest : ShutOffRequest;
            ref state activeStates [1..*];
        }

        action <'UF-09'> qnaAnswering {
            doc
            /* What: Executes the `L3_SW` diagnostic partner role inside the function controller,
             *       answering Q&A challenges issued by `UF-08` (`SYSR-04`, `FSR-07`).
             * Role: Proves main-controller program-flow and arithmetic integrity to `UF-08`;
             *       decomposed into `FN-20` and allocated to `LC-02` (`l1Control`).
             * Limitations: Does not specify concrete challenge-response calculation tables.
             */
            in qnaQuestion : QnaQuestion;
            out qnaAnswer : QnaAnswer;
            ref state activeStates [1..*];
        }

        action <'UF-10'> throttleSensorFaultDetection {
            doc
            /* What: Detects throttle position sensor (`TPS1`/`TPS2`) plausibility faults using
             *       throttle feedback and engine sensor data, reporting throttle fault status and
             *       requesting the safe state (`SYSR-07`, `FSR-02`, `FSR-03`).
             * Role: Level 2 throttle-sensor diagnostic feeding `UF-03`/`UF-05`/`UF-06`; decomposed
             *       into `FN-14` and allocated to `LC-03` (`l2Monitor`).
             * Limitations: Abstracts cross-channel tolerance bands and sensor-supply monitoring.
             */
            in engineSensor : EngineSensorData;
            in throttleFeedback : ThrottlePositionFeedback;
            out throttleFault : ThrottleFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-11'> externalTorqueRequestProtection {
            doc
            /* What: Validates external ECU torque-increasing and cruise requests for transmission
             *       path and actuality, flagging external faults and requesting the safe state
             *       (`SYSR-08`, `FSR-04`).
             * Role: Level 2 bus-protection gate protecting `UF-06` and triggering `UF-03`;
             *       decomposed into `FN-21` and allocated to `LC-03` (`l2Monitor`).
             * Limitations: Abstracts specific E2E CRC/alive-counter protocol mechanics.
             */
            in torqueRequest : TorqueInterventionRequest;
            in cruiseControl : CruiseControlRequest;
            out externalRequestFault : ExternalRequestFaultStatus;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-12'> actuatorErrorDetection {
            doc
            /* What: Detects throttle regulator, clamping, output-stage, or fuel-quantity actuator
             *       errors by comparing commanded throttle actuation against feedback and engine
             *       sensors, triggering injection cut-off (ICO) and safe-state escalation (`SYSR-09`, `FSR-05`).
             * Role: Level 2 actuator diagnostic feeding `UF-03` ICO escalation; decomposed into
             *       `FN-22` and allocated to `LC-03` (`l2Monitor`).
             * Limitations: Abstracts closed-loop position-tracking error thresholds and debounce timers.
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
            /* What: Detects brake switch/pedal sensor and cruise control lever interface faults
             *       via plausibility checks and requests safe degradation (`SYSR-18`, `FSR-03`).
             * Role: Level 1 input-sensor diagnostic protecting brake-override integrity; decomposed
             *       into `FN-23` and allocated to `LC-01` (`l1InputDiagnostics`).
             * Limitations: Does not separate individual BLS/BTS switch fault codes.
             */
            in brakePosition : BrakePedalPosition;
            in cruiseControl : CruiseControlRequest;
            out safeStateRequest : SafeStateRequest;
            ref state activeStates [1..*];
        }

        action <'UF-14'> pedalSensing {
            doc
            /* What: Transduces mechanical driver accelerator pedal actuation at the EGAS system
             *       boundary into redundant dual-channel pedal position signals (`PVS1`/`PVS2`)
             *       (`SYSR-16`, `FSR-01`).
             * Role: Entry-point sensing function supplying `UF-01`, `UF-04`, and `UF-06`; decomposed
             *       into `FN-25` and allocated to `LC-PED` (`accelerationPedal`).
             * Limitations: Abstracts analog sensor physics, return-spring hysteresis, and ADC sampling.
             */
            in driverPedal : DriverPedalActuation;
            out pedalPosition : AccelerationPedalPosition;
            ref state activeStates [1..*];
        }

        action <'UF-15'> throttleActuationAndSensing {
            doc
            /* What: Actuates the electronic throttle valve per ECU throttle command to regulate
             *       intake air flow and returns redundant dual-channel throttle position feedback
             *       (`TPS1`/`TPS2`) (`SYSR-17`, `FSR-02`).
             * Role: Boundary air-path actuator/sensor function fed by `UF-07` and monitored by
             *       `UF-10`/`UF-12`; decomposed into `FN-26` and allocated to `LC-THR` (`throttleValve`).
             * Limitations: Abstracts DC motor dynamics, mechanical limp-home spring return, and airflow equations.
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
