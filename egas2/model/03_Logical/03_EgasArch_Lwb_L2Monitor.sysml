package EgasArch_Lwb_L2Monitor {
    doc
    /* SPES 2020 Logical Viewpoint - Abstraction Layer 1 (SUD: l2Monitor).
     * Refines L2MonitorComponent into cohesive internal units covering all 6 Layer-1
     * SUD requirements (SUD-L2-01 ~ SUD-L2-06) in EgasArch_Sysr_L2Monitor and all
     * L2 white-box functions (FN-01 ~ FN-05, FN-14, FN-21, FN-22) in EgasArch_Fwb_Function.
     */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Units::TorqueQuantity;
    private import EgasArch_Lwb_Behavior::ExcessJudgeStateMachine;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Sysr_L2Monitor::*;
    private import EgasArch_Fwb_Function::*;
    private import EgasArch_Lwb_Logical::L2MonitorComponent;
    private import EgasArch_Lwb_Logical::AsilAllocatedComponent;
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

    // Internal value channel between L2 torque calculation units.
    port def TorqueValuePort {
        out attribute torque : TorqueQuantity;
    }

    part def L2MonitorUnitComponent :> AsilAllocatedComponent {
        doc
        /* Layer-1 LC unit inside the l2Monitor SUD. Inherits ASIL B without
         * decomposition; intra-SUD FFI, FIT, and DC are not modeled.
         */
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e121", "EGAS-e122", "EGAS-e123", "EGAS-e204", "EGAS-e205");
        }
        @ValueStatus {
            status = ValueStatusKind::reviewed;
            rationale =
                "Layer-1 decomposition of L2MonitorComponent inheriting ASIL B (aligned with A-18 and SUD-L2-01~06).";
        }
    }

    part def <'SUD-L2'> L2MonitorSudComponent :> L2MonitorComponent {
        doc
        /* SUD l2Monitor (Abstraction Layer 1):
         * Adopts the black-box interface of L2MonitorComponent and delegates all
         * boundary ports to 6 specialized monitoring units realizing SUD-L2-01~06
         * and FN-01~05, FN-14, FN-21, FN-22.
         */
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e123", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "SPES 3.4.1 abstraction step refined to cover all 6 SUD-L2 requirements (SUD-L2-01~06).";
        }

        // 1. Torque Monitoring Units (SUD-L2-01, SUD-L2-02; FN-01 ~ FN-05)
        part permissibleTorqueUnit : L2MonitorUnitComponent {
            doc
            /* Calculates permissible engine torque from raw pedal, cruise, brake, and
             * validated external torque requests (FN-01, EGAS Fig 5).
             */
            port accelerationInput : AccelerationInputPort;
            port cruiseControlInput : CruiseControlPort;
            port brakeInput : BrakeInputPort;
            port torqueIntervention : TorqueInterventionPort;
            port permissibleOut : TorqueValuePort;
        }

        part actualTorqueUnit : L2MonitorUnitComponent {
            doc
            /* Estimates actual engine torque from raw engine sensor data (FN-02). */
            port sensorInput : SensorInputPort;
            port actualOut : TorqueValuePort;
        }

        part excessJudgeUnit : L2MonitorUnitComponent {
            doc
            /* Compares actual vs. permissible torque (FN-03), debounces/confirms
             * persistent excess (FN-04, sudConfirmationTime), and issues safe-state
             * request (FN-05).
             */
            port permissibleIn : ~TorqueValuePort;
            port actualIn : ~TorqueValuePort;
            port torqueMonitor : TorqueMonitorPort;
            port excessSafeStateOut : SafeStateRequestPort;
            exhibit state excessJudgeBehavior : ExcessJudgeStateMachine;
        }

        // 2. External Torque Request Protection Unit (SUD-L2-05; FN-21)
        part externalRequestGuardUnit : L2MonitorUnitComponent {
            doc
            /* Validates transmission path (checksum) and actuality (alive counter) of
             * external ECU torque-increasing and cruise requests and flags faults for
             * inhibition (UF-11 / FN-21).
             */
            port torqueIntervention : TorqueInterventionPort;
            port cruiseControlInput : CruiseControlPort;
            port externalFaultOut : ExternalRequestFaultPort;
            port extSafeStateOut : SafeStateRequestPort;
        }

        // 3. Throttle Sensor & Actuator Diagnostics Unit (SUD-L2-04, SUD-L2-06; FN-14, FN-22)
        part throttleActuatorDiagUnit : L2MonitorUnitComponent {
            doc
            /* Performs TPS1/TPS2 cross-channel and engine-load plausibility checks
             * (FN-14, SUD-L2-04) and compares commanded vs. actual throttle actuation
             * to detect actuator errors and trigger ICO (FN-22, SUD-L2-06).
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
            /* Consolidates confirmed L2 fault triggers from torque excess, external
             * request protection, and TPS/actuator diagnostics into the unified L2
             * safeStateRequestOut channel independent of L1 control (SUD-L2-03).
             */
            port excessReqIn : ~SafeStateRequestPort;
            port extReqIn : ~SafeStateRequestPort;
            port tpsReqIn : ~SafeStateRequestPort;
            port safeStateRequestOut : SafeStateRequestPort;
        }

        // Boundary Port Delegations (Parent L2MonitorComponent -> Child Units)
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

    // Layer-1 SUD instance refining logicalEgasWb.ecu.l2Monitor one abstraction layer down.
    part l2MonitorSud : L2MonitorSudComponent;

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
    // SUD-L2-01 ~ SUD-L2-06 have `subject : EngineControlUnit` in 04_2_EgasArch_Sysr_L2Monitor,
    // so `satisfy` binds to logicalEgasWb.ecu while `#refinement dependency` traces each
    // SUD unit to its specific SUD-L2 requirement.
    // =========================================================================
    satisfy sudTorqueComparison by logicalEgasWb.ecu;
    satisfy sudExcessConfirmation by logicalEgasWb.ecu;
    satisfy sudSafeStateEnforcement by logicalEgasWb.ecu;
    satisfy sudThrottleSensorFaultDetection by logicalEgasWb.ecu;
    satisfy sudExternalTorqueRequestProtection by logicalEgasWb.ecu;
    satisfy sudActuatorErrorDetection by logicalEgasWb.ecu;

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
    // Layer-1 Safety Mechanism Refinement (SUD Units -> Layer-0 SM-02 / SM-03 / SM-04)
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
