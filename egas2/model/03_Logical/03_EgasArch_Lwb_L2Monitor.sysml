package EgasArch_Lwb_L2Monitor {
    doc
    /* What: SPES 2020 Logical Viewpoint — Abstraction Layer 1 decomposition of the `l2Monitor`
     *       System Under Development (`SUD-L2` / `l2MonitorSud`) into 6 cohesive internal units,
     *       with full Layer-1 function allocations (`FN-01`..`05`, `FN-14`, `FN-21`, `FN-22`),
     *       `SUD-L2-01`..`06` requirement satisfactions, and refinement links to `LSM-02`..`04`.
     * Why: Demonstrates SPES 2020 vertical granularity refinement inside the Level 2 Functional
     *      Monitor, separating torque calculation, debounce confirmation, external request
     *      guarding, throttle/actuator diagnostics, and safe-state coordination.
     * Traceability:
     *   - Upstream: Subsets `EgasArch_Lwb_Logical::logicalEgasWb.ecu.l2Monitor`; allocates 8
     *               atomic functions from `EgasArch_Fwb_Function`; satisfies 6/6 SUD requirements
     *               in `EgasArch_Sysr_L2Monitor`; refines `LSM-02`, `LSM-03`, `LSM-04`.
     *   - Downstream: Exhibits `ExcessJudgeStateMachine` from `EgasArch_Lwb_Behavior`; deployed
     *                 onto Level 2 OS tasks in `04_Physical`; verified in `EgasArch_Verification`.
     * Tooling: Annotated with `@AbstractionLayer { layer = 1; }` and `AsilAllocatedComponent`
     *          for SPES engineering-matrix filtering and Simulink L2-monitor subsystem mapping.
     * Limitations: Inherits ASIL B uniformly across all 6 units without ASIL decomposition;
     *              intra-SUD FFI, FIT budgets, and diagnostic coverage are not modeled at Layer 1.
     */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::AsilAllocatedComponent;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::EngineeringMatrix::AbstractionLayer;
    private import EgasArch_Common_Units::TorqueQuantity;
    private import EgasArch_Common_Signals::TorqueMonitorStatus;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Asil;
    private import EgasArch_Lwb_Behavior::ExcessJudgeStateMachine;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Sysr_L2Monitor::*;
    private import EgasArch_Fwb_Function::*;
    private import EgasArch_Lwb_Logical::SafeStateRequestPort;
    private import EgasArch_Lwb_Logical::ExternalRequestFaultPort;
    private import EgasArch_Lwb_Logical::ThrottleFaultPort;
    private import EgasArch_Lwb_Logical::InjectionCutOffPort;
    private import EgasArch_Lwb_Logical::ThrottleFeedbackTapPort;
    private import EgasArch_Lwb_Logical::ThrottleCommandTapPort;
    private import EgasArch_Lwb_Logical::logicalEgasWb;
    private import EgasArch_Lwb_Logical::lsm02_TorqueMonitoringSafeState;
    private import EgasArch_Lwb_Logical::lsm03_ThrottleActuatorIcoEscalation;
    private import EgasArch_Lwb_Logical::lsm04_ExternalAndInputProtection;

    // Internal value channel reused across permissibleTorqueUnit, actualTorqueUnit, and excessJudgeUnit.
    port def TorqueValuePort {
        doc
        /* What: Internal Layer-1 value port transferring a scalar `TorqueQuantity`.
         * Contract: Connects `permissibleTorqueUnit` and `actualTorqueUnit` outputs to conjugated
         *           `~TorqueValuePort` inputs on `excessJudgeUnit`.
         * Limitations: Carries physical torque magnitude only without validity/timestamp metadata.
         */
        out attribute torque : TorqueQuantity;
    }

    // Reused 6 times across the Layer-1 SUD units inside `l2MonitorSud`.
    part def L2MonitorUnitComponent :> AsilAllocatedComponent {
        doc
        /* What: Reusable Layer-1 logical unit base type (`ASIL B`, `@AbstractionLayer 1`)
         *       instantiated by all 6 internal units of `l2MonitorSud`.
         * Role: Standardizes ASIL B inheritance, SPES Layer-1 tagging, and EGAS v6.0 source
         *       references across the `l2Monitor` SUD without ASIL decomposition.
         * Limitations: Does not model intra-SUD FFI, hardware FIT budgets, or diagnostic coverage.
         */
        :>> asil = sg01Asil;
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e121", "EGAS-e122", "EGAS-e123", "EGAS-e204", "EGAS-e205");
        }
    }

    // Layer-1 SUD usage directly subsetting `logicalEgasWb.ecu.l2Monitor` (eliminating single-use `L2MonitorSudComponent`).
    part <'SUD-L2'> l2MonitorSud :> logicalEgasWb.ecu.l2Monitor {
        doc
        /* What: Abstraction Layer 1 System Under Development (`SUD-L2`) refining
         *       `logicalEgasWb.ecu.l2Monitor` into 6 specialized internal monitoring units
         *       with complete boundary-port delegation and internal channel connections.
         * Why: Makes the internal Level 2 monitoring architecture explicit so each `SUD-L2-01`..`06`
         *      requirement and L2 white-box function maps to a dedicated, auditable unit.
         * Links: Subsets `logicalEgasWb.ecu.l2Monitor`; satisfies `SUD-L2-01`..`06`; refines
         *        `LSM-02`, `LSM-03`, and `LSM-04`.
         * Limitations: Intra-SUD execution order and shared-RAM synchronization are deferred to
         *              Level 2 OS task scheduling in `04_Physical`.
         */
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e123", "EGAS-e127");
        }

        // 1. Torque Monitoring Units (SUD-L2-01, SUD-L2-02; FN-01 ~ FN-05)
        part permissibleTorqueUnit : L2MonitorUnitComponent {
            doc
            /* What: Computes permissible engine torque from raw pedal, cruise, brake, and
             *       external torque intervention inputs (`FN-01`, EGAS Fig 5).
             * Why: Independently bounds maximum allowable engine torque using raw driver/bus
             *      inputs without relying on Level 1 torque arbitration outputs.
             * Links: Allocated `FN-01` (`sudFn01`); refines `SUD-L2-01` and `LSM-02`; feeds
             *        `excessJudgeUnit.permissibleIn`.
             * Limitations: Abstracts specific calibration maps and brake-override torque curves.
             */
            port accelerationInput : AccelerationInputPort;
            port cruiseControlInput : CruiseControlPort;
            port brakeInput : BrakeInputPort;
            port torqueIntervention : TorqueInterventionPort;
            port permissibleOut : TorqueValuePort;
        }

        part actualTorqueUnit : L2MonitorUnitComponent {
            doc
            /* What: Estimates actual engine torque from raw engine sensor data (`FN-02`).
             * Why: Provides an independent Level 2 actual-torque estimate against which
             *      `permissibleTorqueUnit` is continuously compared.
             * Links: Allocated `FN-02` (`sudFn02`); refines `SUD-L2-01` and `LSM-02`; feeds
             *        `excessJudgeUnit.actualIn`.
             * Limitations: Abstracts physical air-charge, RPM, and ignition-efficiency equations.
             */
            port sensorInput : SensorInputPort;
            port actualOut : TorqueValuePort;
        }

        part excessJudgeUnit : L2MonitorUnitComponent {
            doc
            /* What: Compares actual vs. permissible torque (`FN-03`), debounces persistent
             *       excess over `sudConfirmationTime` (`FN-04`), and issues a safe-state request (`FN-05`).
             * Why: Eliminates false-positive safe-state trips on transient torque spikes while
             *      guaranteeing confirmed torque-excess detection within `p1Fdti`.
             * Links: Allocated `FN-03`, `FN-04`, `FN-05`; exhibits `ExcessJudgeStateMachine`
             *        (`SM-SUD02`); refines `SUD-L2-01`, `SUD-L2-02`, and `LSM-02`; feeds
             *        `safeStateCoordinatorUnit` and external `torqueMonitor` status port.
             * Limitations: Uses a single confirmation timer (`sudConfirmationTime`); adaptive
             *              fault-integral debounce curves are outside this model.
             */
            port permissibleIn : ~TorqueValuePort;
            port actualIn : ~TorqueValuePort;
            port torqueMonitor {
                out item monitorStatus : TorqueMonitorStatus;
            }
            port excessSafeStateOut : SafeStateRequestPort;
            exhibit state excessJudgeBehavior : ExcessJudgeStateMachine;
        }

        // 2. External Torque Request Protection Unit (SUD-L2-05; FN-21)
        part externalRequestGuardUnit : L2MonitorUnitComponent {
            doc
            /* What: Validates transmission path (checksum) and actuality (alive counter) of
             *       external ECU torque-increasing and cruise requests (`UF-11` / `FN-21`).
             * Why: Independently detects corrupted or stale bus requests so Level 1 inhibits
             *      them (`externalFaultOut`) and Level 2 triggers Stage 1 safe state (`extSafeStateOut`).
             * Links: Allocated `FN-21` (`sudFn21`); refines `SUD-L2-05` and `LSM-04`; feeds
             *        `safeStateCoordinatorUnit` and boundary `externalFaultOut`.
             * Limitations: Abstracts specific AUTOSAR E2E profile polynomials and timeout counters.
             */
            port torqueIntervention : TorqueInterventionPort;
            port cruiseControlInput : CruiseControlPort;
            port externalFaultOut : ExternalRequestFaultPort;
            port extSafeStateOut : SafeStateRequestPort;
        }

        // 3. Throttle Sensor & Actuator Diagnostics Unit (SUD-L2-04, SUD-L2-06; FN-14, FN-22)
        part throttleActuatorDiagUnit : L2MonitorUnitComponent {
            doc
            /* What: Performs `TPS1`/`TPS2` cross-channel and engine-load plausibility checks
             *       (`FN-14`) and compares commanded vs. actual throttle actuation to detect
             *       actuator errors and request irreversible ICO (`FN-22`).
             * Why: Consolidates air-path sensor and actuator supervision inside Level 2 so
             *      compromised throttle control triggers immediate Stage 2 `FuelCutOff`.
             * Links: Allocated `FN-14` (`sudFn14`) and `FN-22` (`sudFn22`); refines `SUD-L2-04`,
             *        `SUD-L2-06`, and `LSM-03`; drives `throttleFaultOut`, `icoRequestOut`, and
             *        `tpsSafeStateOut`.
             * Limitations: Relies on tapped signals (`tpsFeedbackIn`, `throttleCmdIn`) from `l2Output`.
             */
            port sensorInput : SensorInputPort;
            port tpsFeedbackIn : ~ThrottleFeedbackTapPort;
            port throttleCmdIn : ~ThrottleCommandTapPort;
            port throttleFaultOut : ThrottleFaultPort;
            port icoRequestOut : InjectionCutOffPort;
            port tpsSafeStateOut : SafeStateRequestPort;
        }

        // 4. L2 Safe-State Reaction Coordinator Unit (SUD-L2-03)
        part safeStateCoordinatorUnit : L2MonitorUnitComponent {
            doc
            /* What: Consolidates confirmed Level 2 fault triggers from torque excess, external
             *       request protection, and TPS/actuator diagnostics into the unified
             *       `safeStateRequestOut` channel independent of Level 1 control.
             * Why: Provides a single fan-in arbitration point inside `l2MonitorSud` so any
             *      confirmed L2 fault deterministically activates `l2Reaction` (`SUD-L2-03`).
             * Links: Refines `SUD-L2-03` and `LSM-02`, `LSM-03`, `LSM-04`; consumes `excessReqIn`,
             *        `extReqIn`, `tpsReqIn` and drives boundary `safeStateRequestOut`.
             * Limitations: Pure OR-consolidation of safe-state requests; stage escalation
             *              (`TorqueLimited` -> `FuelCutOff`) is governed by `LC-04` (`SM-LC04`).
             */
            port excessReqIn : ~SafeStateRequestPort;
            port extReqIn : ~SafeStateRequestPort;
            port tpsReqIn : ~SafeStateRequestPort;
            port safeStateRequestOut : SafeStateRequestPort;
        }

        // Boundary Port Delegations (Parent l2Monitor -> Child Units)
        bind accelerationInput = permissibleTorqueUnit.accelerationInput;
        bind cruiseControlInput = permissibleTorqueUnit.cruiseControlInput;
        bind cruiseControlInput = externalRequestGuardUnit.cruiseControlInput;
        bind brakeInput = permissibleTorqueUnit.brakeInput;
        bind torqueIntervention = permissibleTorqueUnit.torqueIntervention;
        bind torqueIntervention = externalRequestGuardUnit.torqueIntervention;
        bind sensorInput = actualTorqueUnit.sensorInput;
        bind sensorInput = throttleActuatorDiagUnit.sensorInput;
        bind tpsFeedbackIn = throttleActuatorDiagUnit.tpsFeedbackIn;
        bind throttleCmdIn = throttleActuatorDiagUnit.throttleCmdIn;

        bind torqueMonitor = excessJudgeUnit.torqueMonitor;
        bind externalFaultOut = externalRequestGuardUnit.externalFaultOut;
        bind throttleFaultOut = throttleActuatorDiagUnit.throttleFaultOut;
        bind icoRequestOut = throttleActuatorDiagUnit.icoRequestOut;
        bind safeStateRequestOut = safeStateCoordinatorUnit.safeStateRequestOut;

        // Internal Unit Interconnections
        connect permissibleTorqueUnit.permissibleOut to excessJudgeUnit.permissibleIn;
        connect actualTorqueUnit.actualOut to excessJudgeUnit.actualIn;
        connect excessJudgeUnit.excessSafeStateOut to safeStateCoordinatorUnit.excessReqIn;
        connect externalRequestGuardUnit.extSafeStateOut to safeStateCoordinatorUnit.extReqIn;
        connect throttleActuatorDiagUnit.tpsSafeStateOut to safeStateCoordinatorUnit.tpsReqIn;
    }

    // =========================================================================
    // Layer-1 Function Allocations (FN-01~05, FN-14, FN-21, FN-22 -> SUD Units)
    // =========================================================================
    allocation sudFn01 : Allocation
        allocate egasUfWb.torqueComparison.derivePermissibleTorque
        to l2MonitorSud.permissibleTorqueUnit;
    allocation sudFn02 : Allocation
        allocate egasUfWb.torqueComparison.estimateActualTorque to l2MonitorSud.actualTorqueUnit;
    allocation sudFn03 : Allocation
        allocate egasUfWb.torqueComparison.compareTorque to l2MonitorSud.excessJudgeUnit;
    allocation sudFn04 : Allocation
        allocate egasUfWb.excessConfirmation.confirmExcessPersistence
        to l2MonitorSud.excessJudgeUnit;
    allocation sudFn05 : Allocation
        allocate egasUfWb.excessConfirmation.issueSafeStateRequest to l2MonitorSud.excessJudgeUnit;
    allocation sudFn14 : Allocation
        allocate egasUfWb.throttleSensorFaultDetection.checkThrottleSensor
        to l2MonitorSud.throttleActuatorDiagUnit;
    allocation sudFn21 : Allocation
        allocate egasUfWb.externalTorqueRequestProtection.validateExternalTorqueRequest
        to l2MonitorSud.externalRequestGuardUnit;
    allocation sudFn22 : Allocation
        allocate egasUfWb.actuatorErrorDetection.detectThrottleAndFuelActuatorError
        to l2MonitorSud.throttleActuatorDiagUnit;

    // =========================================================================
    // Layer-1 Requirement Satisfaction (Subject-Type-Safe) & Unit Traceability
    // =========================================================================
    satisfy sudTorqueComparison by l2MonitorSud;
    satisfy sudExcessConfirmation by l2MonitorSud;
    satisfy sudSafeStateEnforcement by l2MonitorSud;
    satisfy sudThrottleSensorFaultDetection by l2MonitorSud;
    satisfy sudExternalTorqueRequestProtection by l2MonitorSud;
    satisfy sudActuatorErrorDetection by l2MonitorSud;

    #refinement dependency sudTorqueUnitsRefineSud01
        from
            l2MonitorSud::permissibleTorqueUnit,
            l2MonitorSud::actualTorqueUnit,
            l2MonitorSud::excessJudgeUnit
        to sudTorqueComparison;

    #refinement dependency sudExcessJudgeRefinesSud02
        from l2MonitorSud::excessJudgeUnit
        to sudExcessConfirmation;

    #refinement dependency sudCoordinatorRefinesSud03
        from l2MonitorSud::safeStateCoordinatorUnit
        to sudSafeStateEnforcement;

    #refinement dependency sudThrottleDiagRefinesSud04And06
        from l2MonitorSud::throttleActuatorDiagUnit
        to sudThrottleSensorFaultDetection, sudActuatorErrorDetection;

    #refinement dependency sudExternalGuardRefinesSud05
        from l2MonitorSud::externalRequestGuardUnit
        to sudExternalTorqueRequestProtection;

    // =========================================================================
    // Layer-1 Safety Mechanism Refinement (SUD Units -> Layer-0 LSM-02 / LSM-03 / LSM-04)
    // =========================================================================
    #refinement dependency sudUnitsRefineSm02
        from
            l2MonitorSud::permissibleTorqueUnit,
            l2MonitorSud::actualTorqueUnit,
            l2MonitorSud::excessJudgeUnit,
            l2MonitorSud::safeStateCoordinatorUnit
        to lsm02_TorqueMonitoringSafeState;

    #refinement dependency sudUnitsRefineSm03
        from l2MonitorSud::throttleActuatorDiagUnit, l2MonitorSud::safeStateCoordinatorUnit
        to lsm03_ThrottleActuatorIcoEscalation;

    #refinement dependency sudUnitsRefineSm04
        from l2MonitorSud::externalRequestGuardUnit, l2MonitorSud::safeStateCoordinatorUnit
        to lsm04_ExternalAndInputProtection;
} // package EgasArch_Lwb_L2Monitor
