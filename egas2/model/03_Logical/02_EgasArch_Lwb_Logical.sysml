package EgasArch_Lwb_Logical {
    doc
    /* SPES 2020 Logical Viewpoint - Logical White Box (Abstraction Layer 0).
     * Decomposes LogicalEgasSystem consistently with:
     *   - RV Context (EgasArch_Ctx_Context: 3 subsystems, 8 external ports)
     *   - RV Requirements (EgasArch_Sysr_Requirement: SYSR-01 ~ SYSR-21)
     *   - FV Functions (EgasArch_Fbb_Function UF-01~15, EgasArch_Fwb_Function FN-01~26)
     *   - EGAS v6.0 3-Level Monitoring Concept (Fig 1 & Fig 3).
     */
    private import Allocations::*;
    private import Connections::Connection;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Faults::*;
    private import ScalarValues::Boolean;
    private import ScalarValues::String;
    private import EgasArch_Common_Units::DurationQuantity;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Asil;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Ftti;
    private import EgasArch_Common_Catalog_SafetyTargets::p1Fdti;
    private import EgasArch_Common_Catalog_SafetyTargets::p1Frti;
    private import EgasArch_Common_Catalog_SafetyTargets::l3Fdti;
    private import EgasArch_Common_Catalog_SafetyTargets::l3Frti;
    private import EgasArch_Lwb_Behavior::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Fbb_Function::*;
    private import EgasArch_Fwb_Function::*;
    private import EgasArch_Lbb_Logical::*;

    // =========================================================================
    // Internal Logical Channel Port Definitions (Receiver uses conjugate '~')
    // =========================================================================
    port def PedalFaultPort {
        doc
        /* Confirmed pedal value sensor fault status (PVS1/PVS2 plausibility). */
        out item pedalFault : PedalFaultStatus;
    }

    port def ThrottleFaultPort {
        doc
        /* Confirmed throttle position sensor fault status (TPS1/TPS2). */
        out item throttleFault : ThrottleFaultStatus;
    }

    port def ExternalRequestFaultPort {
        doc
        /* Faulty, corrupted, or missing external ECU torque-increasing request (FSR-04). */
        out item externalFault : ExternalRequestFaultStatus;
    }

    port def SafeStateRequestPort {
        doc
        /* Request to enter or maintain a safe state (Stage 1 TorqueLimited or higher). */
        out item safeStateRequest : SafeStateRequest;
    }

    port def InjectionCutOffPort {
        doc
        /* Stage 2 Safe State (FuelCutOff): irreversible ICO request (EGAS_e34, FSR-05). */
        out item icoRequest : InjectionCutOffRequest;
    }

    port def ShutOffPort {
        doc
        /* Stage 3 Safe State (FullCutOff): independent power-output-stage shutoff (FSR-07). */
        out item shutOffRequest : ShutOffRequest;
    }

    port def QnaPort {
        doc
        /* L3 Question & Answer channel between L3_MM (l3Monitor) and L3_SW (l1Control). */
        out item question : QnaQuestion;
        in item answer : QnaAnswer;
    }

    port def TorqueDemandPort {
        doc
        /* Internal absolute torque demand channel within ECU. */
        out item demand : TorqueDemand;
    }

    port def ThrottleFeedbackTapPort {
        doc
        /* Internal tap forwarding raw TPS1/TPS2 feedback from ThrottleControlPort to L2 monitoring. */
        out item feedback : ThrottlePositionFeedback;
    }

    port def ThrottleCommandTapPort {
        doc
        /* Internal tap forwarding commanded ThrottleControlCommand from l2Output to L2 actuator diagnostics (UF-12). */
        out item command : ThrottleControlCommand;
    }

    // =========================================================================
    // Safety-Allocated Logical Component Base Definition
    // =========================================================================
    part def AsilAllocatedComponent {
        doc
        /* Logical Component (LC) carrying inherited ASIL B from SG-01 (EGAS-e90).
         * No ASIL decomposition is claimed because L1/L2 independence is not yet demonstrated.
         */
        attribute asil : AsilLevel = sg01Asil;
        attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e90";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B follows SG-01 and FSR-01~07; LC allocation is pending user approval (OI-07).";
        }
    }

    // =========================================================================
    // EGAS Subsystem Logical Components (AccelerationPedal & ThrottleValve)
    // =========================================================================
    part def <'LC-PED'> LogicalAccelerationPedalComponent
        :> LogicalAccelerationPedal, AsilAllocatedComponent {
        doc
        /* LC (Subsystem): Realizes UF-14 (FN-25), providing redundant, plausibility-checkable
         * dual-channel accelerator pedal signals (PVS1/PVS2) to the ECU (FSR-01, SYSR-16).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e105", "EGAS-e168");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Dual-channel PVS assembly allocation and ASIL B are directly given by EGAS.";
        }
    }

    part def <'LC-THR'> LogicalThrottleValveComponent
        :> LogicalThrottleValve, AsilAllocatedComponent {
        doc
        /* LC (Subsystem): Realizes UF-15 (FN-26), actuating intake airflow per ECU
         * ThrottleControlCommand, returning dual-channel position feedback (TPS1/TPS2),
         * and falling back to mechanical default position when powerStageEnabled is false
         * (FSR-02, SYSR-17).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e77", "EGAS-e96", "EGAS-e106", "EGAS-e154");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Dual-channel TPS assembly allocation and ASIL B are directly given by EGAS.";
        }
    }

    // =========================================================================
    // ECU Internal Logical Components (EGAS 3-Level Monitoring Concept, Fig 3)
    // =========================================================================
    part def <'LC-01'> L1InputDiagnosticsComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-L1): Input signal diagnostics performing dual-channel PVS1/PVS2
         * plausibility (UF-04 / FN-08, FN-09) and brake/cruise sensor plausibility
         * checks (UF-13 / FN-23; SYSR-05, SYSR-18).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e105", "EGAS-e107", "EGAS-e120", "EGAS-e504");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "EGAS requires input plausibility checks (SReq-01, SReq-03); LC partitioning is a pilot design (OI-07).";
        }
        port accelerationInput : AccelerationInputPort;
        port brakeInput : BrakeInputPort;
        port cruiseControlInput : CruiseControlPort;
        port pedalFaultOut : PedalFaultPort;
        port safeStateRequestOut : SafeStateRequestPort;
    }

    part def <'LC-02'> L1ControlComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-L1): Function level torque arbitration and control (UF-05, UF-06, UF-09;
         * FN-10, FN-11, FN-15~17, FN-20). Arbitrates pedal, cruise control, brake override
         * (SYSR-10), and external ECU torque reduction (SYSR-12, SYSR-13), enforces limp-home
         * torque limit on pedal fault (SYSR-06), tracks steady-state torque (SYSR-15), and
         * hosts L3_SW Q&A partner answering.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e119", "EGAS-e120", "EGAS-e197", "EGAS-e344");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "Consolidates L1 control UFs (UF-05, UF-06, UF-09) into one cohesive LC.";
        }
        port accelerationInput : AccelerationInputPort;
        port cruiseControlInput : CruiseControlPort;
        port brakeInput : BrakeInputPort;
        port torqueIntervention : TorqueInterventionPort;
        port pedalFaultIn : ~PedalFaultPort;
        port externalFaultIn : ~ExternalRequestFaultPort;
        port safeStateRequestIn : ~SafeStateRequestPort;
        port demandOut : TorqueDemandPort;
        port qnaPartnerPort : ~QnaPort;
    }

    part def <'LC-03'> L2MonitorComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-L2): Independent central functional monitoring level.
         * Realizes torque comparison (UF-01), excess confirmation (UF-02), TPS1/TPS2
         * plausibility (UF-10), external torque request protection (UF-11), and throttle/
         * fuel actuator error detection (UF-12). Refined one abstraction layer down by
         * L2MonitorSudComponent (Layer 1).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e122", "EGAS-e123",
                "EGAS-e127", "EGAS-e204", "EGAS-e205"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "EGAS specifies L2 central functional monitoring; LC boundary aligns with SUD-L2-01~06 (OI-07).";
        }
        port accelerationInput : AccelerationInputPort;
        port cruiseControlInput : CruiseControlPort;
        port brakeInput : BrakeInputPort;
        port torqueIntervention : TorqueInterventionPort;
        port sensorInput : SensorInputPort;
        port tpsFeedbackIn : ~ThrottleFeedbackTapPort;
        port throttleCmdIn : ~ThrottleCommandTapPort;
        port torqueMonitor : TorqueMonitorPort;
        port safeStateRequestOut : SafeStateRequestPort;
        port externalFaultOut : ExternalRequestFaultPort;
        port throttleFaultOut : ThrottleFaultPort;
        port icoRequestOut : InjectionCutOffPort;
    }

    part def <'LC-04'> L2ReactionComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-L2): Independent safe-state reaction arbiter (UF-03 / FN-06, FN-07).
         * Enforces Stage 1 (TorqueLimited) demand override, escalates actuator faults to
         * Stage 2 irreversible ICO (SYSR-09, SYSR-21), and drives optical driver warning
         * on dashboardOutput (EGAS-e52, SYSR-03).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e127", "EGAS-e489");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Separates L2 fault reaction arbitration and driver warning from L1 control.";
        }
        port dashboardOutput : DashboardPort;
        port safeStateRequestIn : ~SafeStateRequestPort;
        port throttleFaultIn : ~ThrottleFaultPort;
        port icoRequestIn : ~InjectionCutOffPort;
        port demandIn : ~TorqueDemandPort;
        port safeDemandOut : TorqueDemandPort;
        port icoRequestOut : InjectionCutOffPort;
        exhibit state reactionBehavior : L2ReactionStateMachine;
    }

    part def <'LC-05'> L2OutputComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-OutputStage): Actuator output stage for throttle control (air path)
         * and fuel/ignition commands (UF-07 / FN-18, FN-19; SYSR-14). Receives safe torque
         * demand and Stage 2 ICO requests from L2Reaction, and receives independent Stage 3
         * shut-off requests directly from L3Monitor bypassing L1/L2 (EGAS-e127, SYSR-04).
         * Executes independent safe engine stop on ignition off (T15=off, SYSR-19) and
         * taps both TPS1/TPS2 feedback and commanded throttle actuation to L2Monitor.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e127", "EGAS-e403", "EGAS-e404", "EGAS-e441", "EGAS-e489");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Shared actuator output stage with independent L2 ICO and L3 shut-off paths (OI-21, OI-24).";
        }
        port sensorInput : SensorInputPort;
        port throttleControl : ThrottleControlPort;
        port tpsFeedbackOut : ThrottleFeedbackTapPort;
        port throttleCmdTapOut : ThrottleCommandTapPort;
        port fuelCommand : FuelCommandPort;
        port demandIn : ~TorqueDemandPort;
        port icoRequestIn : ~InjectionCutOffPort;
        port shutOffIn : ~ShutOffPort;
        exhibit state outputBehavior : L2OutputStateMachine;
    }

    part def <'LC-06'> L3MonitorComponent :> AsilAllocatedComponent {
        doc
        /* LC (ECU-L3): Independent monitoring module (L3_MM) executing cyclic Q&A
         * checks with L3_SW in l1Control (UF-08 / FN-12, FN-13), monitoring controller
         * memory/programming/power integrity (FN-24, SYSR-20), supporting independent
         * engine stop on T15=off (SYSR-19), and triggering Stage 3 (FullCutOff) reset
         * or irreversible power-stage shut-off directly at l2Output (SYSR-04, SYSR-21).
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127", "EGAS-e339",
                "EGAS-e340", "EGAS-e369", "EGAS-e383", "EGAS-e498"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "EGAS specifies physically independent L3_MM (SReq-07); LC assignment is a pilot design (OI-07).";
        }
        port qnaPort : QnaPort;
        port shutOffOut : ShutOffPort;
        exhibit state l3MonitorBehavior : L3MonitorStateMachine;
    }

    // =========================================================================
    // Composite Logical ECU (Decomposing LogicalEngineControlUnit)
    // =========================================================================
    part def <'LC-ECU'> LogicalEcuWbComponent :> LogicalEngineControlUnit {
        doc
        /* White-box logical decomposition of EngineControlUnit into the 6 LCs
         * realizing EGAS Level 1, Level 2, Output Stage, and Level 3 monitoring.
         */
        part l1InputDiagnostics : L1InputDiagnosticsComponent;
        part l1Control : L1ControlComponent;
        part l2Monitor : L2MonitorComponent;
        part l2Reaction : L2ReactionComponent;
        part l2Output : L2OutputComponent;
        part l3Monitor : L3MonitorComponent;

        // 1. ECU Boundary Port Delegations (using 'bind' to preserve port directions)
        bind accelerationInput = l1InputDiagnostics.accelerationInput;
        bind accelerationInput = l1Control.accelerationInput;
        bind accelerationInput = l2Monitor.accelerationInput;

        bind cruiseControlInput = l1InputDiagnostics.cruiseControlInput;
        bind cruiseControlInput = l1Control.cruiseControlInput;
        bind cruiseControlInput = l2Monitor.cruiseControlInput;

        bind brakeInput = l1InputDiagnostics.brakeInput;
        bind brakeInput = l1Control.brakeInput;
        bind brakeInput = l2Monitor.brakeInput;

        bind torqueIntervention = l1Control.torqueIntervention;
        bind torqueIntervention = l2Monitor.torqueIntervention;

        bind sensorInput = l2Output.sensorInput;
        bind sensorInput = l2Monitor.sensorInput;

        bind torqueMonitor = l2Monitor.torqueMonitor;

        bind throttleControl = l2Output.throttleControl;
        bind fuelCommand = l2Output.fuelCommand;
        bind dashboardOutput = l2Reaction.dashboardOutput;

        // 2. Named Internal Logical Channels between ECU LCs (referenced by SM-01 ~ SM-05)
        connection pedalFaultChannel
            connect l1InputDiagnostics.pedalFaultOut to l1Control.pedalFaultIn;
        connection l1DiagSafeReqToCtrlChannel
            connect l1InputDiagnostics.safeStateRequestOut to l1Control.safeStateRequestIn;
        connection l1DiagSafeReqToReactChannel
            connect l1InputDiagnostics.safeStateRequestOut to l2Reaction.safeStateRequestIn;

        connection tpsFeedbackTapChannel connect l2Output.tpsFeedbackOut to l2Monitor.tpsFeedbackIn;
        connection throttleCmdTapChannel
            connect l2Output.throttleCmdTapOut to l2Monitor.throttleCmdIn;

        connection l2SafeReqToCtrlChannel
            connect l2Monitor.safeStateRequestOut to l1Control.safeStateRequestIn;
        connection l2SafeReqToReactChannel
            connect l2Monitor.safeStateRequestOut to l2Reaction.safeStateRequestIn;
        connection externalFaultChannel
            connect l2Monitor.externalFaultOut to l1Control.externalFaultIn;
        connection throttleFaultChannel
            connect l2Monitor.throttleFaultOut to l2Reaction.throttleFaultIn;
        connection l2IcoToReactChannel connect l2Monitor.icoRequestOut to l2Reaction.icoRequestIn;

        connection l1DemandToReactChannel connect l1Control.demandOut to l2Reaction.demandIn;
        connection safeDemandToOutChannel connect l2Reaction.safeDemandOut to l2Output.demandIn;
        connection reactIcoToOutChannel connect l2Reaction.icoRequestOut to l2Output.icoRequestIn;

        connection l3ShutOffChannel connect l3Monitor.shutOffOut to l2Output.shutOffIn;
        connection l3QnaChannel connect l3Monitor.qnaPort to l1Control.qnaPartnerPort;
    }

    // =========================================================================
    // Root Logical White Box Instance (Preserving EgasSystem 3-Subsystem Structure)
    // =========================================================================
    part logicalEgasWb : LogicalEgasSystem {
        doc
        /* Root logical component architecture of the EGAS system.
         * Redefines the 3 subsystems inherited from EgasSystem with logical
         * components while preserving all 8 external boundary delegations and
         * inter-subsystem connections (Pedal <-> ECU <-> ThrottleValve).
         */
        part :>> accelerationPedal : LogicalAccelerationPedalComponent;
        part :>> ecu : LogicalEcuWbComponent;
        part :>> throttleValve : LogicalThrottleValveComponent;
    }

    // =========================================================================
    // Functional-to-Logical Allocations: FV Black Box (UF-01 ~ UF-15, 15/15)
    // =========================================================================
    allocation uf01 : Allocation allocate egasUf.torqueComparison to logicalEgasWb.ecu.l2Monitor;
    allocation uf02 : Allocation allocate egasUf.excessConfirmation to logicalEgasWb.ecu.l2Monitor;
    allocation uf03 : Allocation
        allocate egasUf.safeStateEnforcement to logicalEgasWb.ecu.l2Reaction;
    allocation uf04 : Allocation
        allocate egasUf.pedalSensorFaultDetection to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation uf05 : Allocation allocate egasUf.limpHomeTorqueLimit to logicalEgasWb.ecu.l1Control;
    allocation uf06 : Allocation allocate egasUf.torqueArbitration to logicalEgasWb.ecu.l1Control;
    allocation uf07 : Allocation allocate egasUf.pedalOutputResponse to logicalEgasWb.ecu.l2Output;
    allocation uf08 : Allocation
        allocate egasUf.controllerMonitoring to logicalEgasWb.ecu.l3Monitor;
    allocation uf09 : Allocation allocate egasUf.qnaAnswering to logicalEgasWb.ecu.l1Control;
    allocation uf10 : Allocation
        allocate egasUf.throttleSensorFaultDetection to logicalEgasWb.ecu.l2Monitor;
    allocation uf11 : Allocation
        allocate egasUf.externalTorqueRequestProtection to logicalEgasWb.ecu.l2Monitor;
    allocation uf12 : Allocation
        allocate egasUf.actuatorErrorDetection to logicalEgasWb.ecu.l2Monitor;
    allocation uf13 : Allocation
        allocate egasUf.brakeAndCruiseSensorFaultDetection to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation uf14 : Allocation allocate egasUf.pedalSensing to logicalEgasWb.accelerationPedal;
    allocation uf15 : Allocation
        allocate egasUf.throttleActuationAndSensing to logicalEgasWb.throttleValve;

    // =========================================================================
    // Functional-to-Logical Allocations: FV White Box (FN-01 ~ FN-26, 26/26)
    // =========================================================================
    allocation fn01 : Allocation
        allocate egasUfWb.torqueComparison.derivePermissibleTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn02 : Allocation
        allocate egasUfWb.torqueComparison.estimateActualTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn03 : Allocation
        allocate egasUfWb.torqueComparison.compareTorque to logicalEgasWb.ecu.l2Monitor;
    allocation fn04 : Allocation
        allocate egasUfWb.excessConfirmation.confirmExcessPersistence
        to logicalEgasWb.ecu.l2Monitor;
    allocation fn05 : Allocation
        allocate egasUfWb.excessConfirmation.issueSafeStateRequest to logicalEgasWb.ecu.l2Monitor;
    allocation fn06 : Allocation
        allocate egasUfWb.safeStateEnforcement.forceSafeStateDemand to logicalEgasWb.ecu.l2Reaction;
    allocation fn07 : Allocation
        allocate egasUfWb.safeStateEnforcement.raiseDriverWarning to logicalEgasWb.ecu.l2Reaction;
    allocation fn08 : Allocation
        allocate egasUfWb.pedalSensorFaultDetection.comparePedalChannels
        to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation fn09 : Allocation
        allocate egasUfWb.pedalSensorFaultDetection.confirmPedalFault
        to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation fn10 : Allocation
        allocate egasUfWb.limpHomeTorqueLimit.evaluateLimpHomeCondition
        to logicalEgasWb.ecu.l1Control;
    allocation fn11 : Allocation
        allocate egasUfWb.limpHomeTorqueLimit.limitTorqueDemand to logicalEgasWb.ecu.l1Control;
    allocation fn12 : Allocation
        allocate egasUfWb.controllerMonitoring.checkQnaAnswer to logicalEgasWb.ecu.l3Monitor;
    allocation fn13 : Allocation
        allocate egasUfWb.controllerMonitoring.requestShutOff to logicalEgasWb.ecu.l3Monitor;
    allocation fn14 : Allocation
        allocate egasUfWb.throttleSensorFaultDetection.checkThrottleSensor
        to logicalEgasWb.ecu.l2Monitor;
    allocation fn15 : Allocation
        allocate egasUfWb.torqueArbitration.interpretDriverAndCruiseRequest
        to logicalEgasWb.ecu.l1Control;
    allocation fn16 : Allocation
        allocate egasUfWb.torqueArbitration.filterExternalIntervention
        to logicalEgasWb.ecu.l1Control;
    allocation fn17 : Allocation
        allocate egasUfWb.torqueArbitration.arbitrateTorquePriority to logicalEgasWb.ecu.l1Control;
    allocation fn18 : Allocation
        allocate egasUfWb.pedalOutputResponse.controlThrottleCommandPath
        to logicalEgasWb.ecu.l2Output;
    allocation fn19 : Allocation
        allocate egasUfWb.pedalOutputResponse.controlFuelAndShutOffPath
        to logicalEgasWb.ecu.l2Output;
    allocation fn20 : Allocation
        allocate egasUfWb.qnaAnswering.computeQnaResponse to logicalEgasWb.ecu.l1Control;
    allocation fn21 : Allocation
        allocate egasUfWb.externalTorqueRequestProtection.validateExternalTorqueRequest
        to logicalEgasWb.ecu.l2Monitor;
    allocation fn22 : Allocation
        allocate egasUfWb.actuatorErrorDetection.detectThrottleAndFuelActuatorError
        to logicalEgasWb.ecu.l2Monitor;
    allocation fn23 : Allocation
        allocate egasUfWb.brakeAndCruiseSensorFaultDetection.checkBrakeAndCruisePlausibility
        to logicalEgasWb.ecu.l1InputDiagnostics;
    allocation fn24 : Allocation
        allocate egasUfWb.controllerMonitoring.monitorPowerAndProgramIntegrity
        to logicalEgasWb.ecu.l3Monitor;
    allocation fn25 : Allocation
        allocate egasUfWb.pedalSensing.acquireDualPedalChannels to logicalEgasWb.accelerationPedal;
    allocation fn26 : Allocation
        allocate egasUfWb.throttleActuationAndSensing.actuateThrottleAndAcquireFeedback
        to logicalEgasWb.throttleValve;

    // =========================================================================
    // Requirement Satisfaction (Subject-Type-Safe: 100% Coverage SYSR-01 ~ SYSR-21)
    // `satisfy ... by ...` binds strictly to the Part conforming to each requirement's
    // `subject` (EngineControlUnit, EgasSystem, AccelerationPedal, ThrottleValve).
    // =========================================================================
    // Subject = EngineControlUnit (logicalEgasWb.ecu :> LogicalEngineControlUnit :> EngineControlUnit)
    satisfy sysrTorqueComparison by logicalEgasWb.ecu;
    satisfy sysrExcessConfirmation by logicalEgasWb.ecu;
    satisfy sysrSafeStateEnforcement by logicalEgasWb.ecu;
    satisfy sysrControllerMonitoring by logicalEgasWb.ecu;
    satisfy sysrPedalSensorFaultDetection by logicalEgasWb.ecu;
    satisfy sysrLimpHomeTorqueLimit by logicalEgasWb.ecu;
    satisfy sysrThrottleSensorFaultDetection by logicalEgasWb.ecu;
    satisfy sysrExternalTorqueRequestProtection by logicalEgasWb.ecu;
    satisfy sysrActuatorErrorDetection by logicalEgasWb.ecu;
    satisfy sysrBrakeAndCruiseSensorFaultDetection by logicalEgasWb.ecu;
    satisfy sysrIgnitionOffSafeEngineStop by logicalEgasWb.ecu;
    satisfy sysrPowerAndProgrammingMonitoring by logicalEgasWb.ecu;
    satisfy sysrSafeStateEscalation by logicalEgasWb.ecu;

    // Subject = EgasSystem (logicalEgasWb :> LogicalEgasSystem :> EgasSystem)
    satisfy sysrBrakeOverrideTorque by logicalEgasWb;
    satisfy sysrArbitrationPriority by logicalEgasWb;
    satisfy sysrInterventionReduction by logicalEgasWb;
    satisfy sysrInterventionRelease by logicalEgasWb;
    satisfy sysrPedalOutputResponse by logicalEgasWb;
    satisfy sysrSteadyStateTracking by logicalEgasWb;

    // Subject = AccelerationPedal / ThrottleValve
    satisfy sysrPedalRedundantSignals by logicalEgasWb.accelerationPedal;
    satisfy sysrThrottleRedundantSignals by logicalEgasWb.throttleValve;

    // =========================================================================
    // Fine-Grained Sub-Component Responsibility Traceability (#refinement dependency)
    // =========================================================================
    #refinement dependency lc01RefinesSysrs
        from L1InputDiagnosticsComponent
        to sysrPedalSensorFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency lc02RefinesSysrs
        from L1ControlComponent
        to
            sysrLimpHomeTorqueLimit,
            sysrControllerMonitoring,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrSteadyStateTracking;

    #refinement dependency lc03RefinesSysrs
        from L2MonitorComponent
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrThrottleSensorFaultDetection,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection;

    #refinement dependency lc04RefinesSysrs
        from L2ReactionComponent
        to
            sysrSafeStateEnforcement,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection,
            sysrSafeStateEscalation;

    #refinement dependency lc05RefinesSysrs
        from L2OutputComponent
        to
            sysrSafeStateEnforcement,
            sysrControllerMonitoring,
            sysrActuatorErrorDetection,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrIgnitionOffSafeEngineStop,
            sysrSafeStateEscalation;

    #refinement dependency lc06RefinesSysrs
        from L3MonitorComponent
        to
            sysrControllerMonitoring,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    // =========================================================================
    // End-to-End Safety Mechanisms (ISO 26262: Detection -> Judgement -> Reaction
    // + Interconnecting Channels + Timing Budget; SM-01 ~ SM-05)
    // All participants (ref part), channels (ref connection), and target states
    // (ref state : TorqueLimited / FuelCutOff / FullCutOff) are strongly typed.
    // =========================================================================
    occurrence def LogicalSafetyMechanism {
        attribute lsmId : String;
        ref part detectionComponents : AsilAllocatedComponent [1..*];
        ref part reactionComponents : AsilAllocatedComponent [1..*];
        ref channels : Connection [1..*];
        ref mitigatedFaults : SafetyFault [1..*];
        ref state targetSafeState : SafeState [1..*];
        attribute fdtiBudget : DurationQuantity [0..1];
        attribute frtiBudget : DurationQuantity [0..1];
        attribute fttiLimit : DurationQuantity = sg01Ftti;
    }

    occurrence <'LSM-01'> lsm01_PedalPlausibilityLimpHome : LogicalSafetyMechanism {
        :>> lsmId = "LSM-01";
        ref :>> mitigatedFaults = faultPvsDeviation;
        ref part :>> detectionComponents = (
            logicalEgasWb.accelerationPedal, logicalEgasWb.ecu.l1InputDiagnostics
        );
        ref part :>> reactionComponents = logicalEgasWb.ecu.l1Control;
        ref :>> channels = logicalEgasWb.ecu.pedalFaultChannel;
        ref state :>> targetSafeState [1] : TorqueLimited;
        @SafetyMechanism {
            smId = "LSM-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            monitoringLevel = MonitoringLevel::L1;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e75", "EGAS-e105", "EGAS-e120", "EGAS-e168");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "End-to-end L1 pedal plausibility and limp-home chain; p2Fdti/p2Frti are TBD within sg01Ftti.";
        }
    }

    occurrence <'LSM-02'> lsm02_TorqueMonitoringSafeState : LogicalSafetyMechanism {
        :>> lsmId = "LSM-02";
        ref :>> mitigatedFaults = faultTorqueExcess;
        ref part :>> detectionComponents = logicalEgasWb.ecu.l2Monitor;
        ref part :>> reactionComponents = (
            logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output
        );
        ref :>> channels = (
            logicalEgasWb.ecu.l2SafeReqToReactChannel, logicalEgasWb.ecu.l2SafeReqToCtrlChannel,
            logicalEgasWb.ecu.l1DemandToReactChannel, logicalEgasWb.ecu.safeDemandToOutChannel
        );
        ref state :>> targetSafeState [1] : TorqueLimited;
        :>> fdtiBudget = p1Fdti;
        :>> frtiBudget = p1Frti;
        @SafetyMechanism {
            smId = "LSM-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = FaultModeKind::torqueExcess;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e108", "EGAS-e121", "EGAS-e122", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "End-to-end L2 torque comparison, confirmation, safe-state enforcement, and driver warning chain (p1Fdti + p1Frti <= sg01Ftti).";
        }
    }

    occurrence <'LSM-03'> lsm03_ThrottleActuatorIcoEscalation : LogicalSafetyMechanism {
        :>> lsmId = "LSM-03";
        ref :>> mitigatedFaults = (faultTpsPlausibility, faultThrottleActuatorStuck);
        ref part :>> detectionComponents = (
            logicalEgasWb.throttleValve, logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor
        );
        ref part :>> reactionComponents = (
            logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output
        );
        ref :>> channels = (
            logicalEgasWb.ecu.tpsFeedbackTapChannel, logicalEgasWb.ecu.throttleCmdTapChannel,
            logicalEgasWb.ecu.throttleFaultChannel, logicalEgasWb.ecu.l2IcoToReactChannel,
            logicalEgasWb.ecu.reactIcoToOutChannel
        );
        ref state :>> targetSafeState [1] : FuelCutOff;
        :>> fdtiBudget = p1Fdti;
        :>> frtiBudget = p1Frti;
        @SafetyMechanism {
            smId = "LSM-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = (
                FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck
            );
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e77", "EGAS-e106", "EGAS-e109", "EGAS-e123", "EGAS-e154");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "End-to-end TPS/actuator fault detection and Stage 2 ICO escalation chain within sg01Ftti.";
        }
    }

    occurrence <'LSM-04'> lsm04_ExternalAndInputProtection : LogicalSafetyMechanism {
        :>> lsmId = "LSM-04";
        ref :>> mitigatedFaults = faultExternalCan;
        ref part :>> detectionComponents = (
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l1InputDiagnostics
        );
        ref part :>> reactionComponents = (
            logicalEgasWb.ecu.l1Control, logicalEgasWb.ecu.l2Reaction
        );
        ref :>> channels = (
            logicalEgasWb.ecu.externalFaultChannel, logicalEgasWb.ecu.l2SafeReqToReactChannel,
            logicalEgasWb.ecu.l1DiagSafeReqToCtrlChannel,
            logicalEgasWb.ecu.l1DiagSafeReqToReactChannel
        );
        ref state :>> targetSafeState [1] : TorqueLimited;
        :>> fdtiBudget = p1Fdti;
        :>> frtiBudget = p1Frti;
        @SafetyMechanism {
            smId = "LSM-04";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = FaultModeKind::externalCanFault;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e107", "EGAS-e110", "EGAS-e204", "EGAS-e205", "EGAS-e504");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "End-to-end protection chain inhibiting faulty external torque requests and brake/cruise sensor faults.";
        }
    }

    occurrence <'LSM-05'> lsm05_L3ControllerMonitoringShutOff : LogicalSafetyMechanism {
        :>> lsmId = "LSM-05";
        ref :>> mitigatedFaults = faultControllerIntegrity;
        ref part :>> detectionComponents = (
            logicalEgasWb.ecu.l3Monitor, logicalEgasWb.ecu.l1Control
        );
        ref part :>> reactionComponents = logicalEgasWb.ecu.l2Output;
        ref :>> channels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel);
        ref state :>> targetSafeState [1] : FullCutOff;
        :>> fdtiBudget = l3Fdti;
        :>> frtiBudget = l3Frti;
        @SafetyMechanism {
            smId = "LSM-05";
            kind = MechanismKind::questionAnswer;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127", "EGAS-e339",
                "EGAS-e403", "EGAS-e404"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "End-to-end L3 independent monitoring and latched power-stage shut-off chain (l3Fdti + l3Frti <= sg01Ftti).";
        }
    }

    // =========================================================================
    // Safety Mechanism -> Requirement Traceability (#refinement dependency)
    // Closes the ontology chain: SG-01 -> FSR -> SYSR -> SM-01~05 -> LC -> HW
    // =========================================================================
    #refinement dependency lsm01RefinesReqs
        from lsm01_PedalPlausibilityLimpHome
        to
            fsr01_PedalSensorPlausibility,
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrPedalRedundantSignals;

    #refinement dependency lsm02RefinesReqs
        from lsm02_TorqueMonitoringSafeState
        to
            fsr06_TorqueExcessSafeState,
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrSafeStateEnforcement;

    #refinement dependency lsm03RefinesReqs
        from lsm03_ThrottleActuatorIcoEscalation
        to
            fsr02_ThrottleSensorPlausibility,
            fsr05_ActuatorErrorDetection,
            sysrThrottleSensorFaultDetection,
            sysrActuatorErrorDetection,
            sysrThrottleRedundantSignals,
            sysrSafeStateEscalation;

    #refinement dependency lsm04RefinesReqs
        from lsm04_ExternalAndInputProtection
        to
            fsr03_SensorSystemFaultDetection,
            fsr04_ExternalTorqueRequestProtection,
            sysrExternalTorqueRequestProtection,
            sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency lsm05RefinesReqs
        from lsm05_L3ControllerMonitoringShutOff
        to
            fsr07_FunctionControllerMonitoring,
            sysrControllerMonitoring,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring;

    // =========================================================================
    // Safety Architecture Analysis: Common Cause Failures & Independence (FFI)
    // Modeled as `occurrence` with strongly-typed `ref part` / `ref` channels so
    // SysML v2 Reasoners can semantically verify CCF/FFI against TV deployments.
    // =========================================================================
    occurrence def CommonCauseFailure {
        ref part affectedComponents : AsilAllocatedComponent [1..*];
        ref part detectedByComponents : AsilAllocatedComponent [0..*];
    }

    occurrence def IndependenceRequirement {
        ref part protectedPath : AsilAllocatedComponent [1..*];
        ref part isolatedFrom : AsilAllocatedComponent [1..*];
        ref ffiChannels : Connection [0..*];
        attribute demonstrated : Boolean default false;
    }

    occurrence ccfSharedAccelerationInput : CommonCauseFailure {
        ref part :>> affectedComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor
        );
        ref part :>> detectedByComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l2Monitor
        );
        @FailureMode {
            mode = "Common-cause corruption on shared ecu.accelerationInput (PVS1/PVS2)";
            effect =
                "L1 diagnostics, L1 control, and L2 monitor act on the same corrupted pedal value";
            propagatesTo = ("ecu.l1InputDiagnostics", "ecu.l1Control", "ecu.l2Monitor");
            detectedBy = (
                "ecu.l1InputDiagnostics (PVS1/PVS2 deviation only)",
                "ecu.l2Monitor (indirectly if engine torque diverges)"
            );
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e168"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Pilot CCF analysis for shared PVS input; physical dual-channel wiring mitigation belongs to Technical Viewpoint (OI-07).";
        }
    }

    occurrence ccfSharedSensorInput : CommonCauseFailure {
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Output);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @FailureMode {
            mode = "Corrupted value on shared ecu.sensorInput (engine speed / air mass flow)";
            effect = "L2 actual-torque estimate and L2 output stage use the same wrong sensor data";
            propagatesTo = ("ecu.l2Monitor", "ecu.l2Output");
            detectedBy = "ecu.l2Monitor (cross-plausibility with TPS1/TPS2 only)";
        }
        @SourceRef { document = "EGAS v6.0"; itemId = "EGAS-e101"; }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "Pilot analysis of shared engine sensor path; mitigation is open (OI-07).";
        }
    }

    occurrence ccfSharedThrottleFeedbackPath : CommonCauseFailure {
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @FailureMode {
            mode =
                "Fault in l2Output TPS feedback/command tap corrupting signals forwarded to l2Monitor";
            effect =
                "L2 actuator/TPS monitoring receives altered or stale throttle feedback or command";
            propagatesTo = ("ecu.l2Output", "ecu.l2Monitor");
            detectedBy = "ecu.l2Monitor (torque comparison and air-mass plausibility)";
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e109"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Logical tap models raw TPS/command signal routing; hardware-level ADC independence is deferred to Technical Viewpoint.";
        }
    }

    occurrence ccfSharedEcu : CommonCauseFailure {
        ref part :>> affectedComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output,
            logicalEgasWb.ecu.l3Monitor
        );
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l3Monitor;
        @FailureMode {
            mode = "Failure of shared ECU hardware (power supply, clock, memory)";
            effect = "All ECU logical components fail simultaneously";
            propagatesTo = (
                "ecu.l1InputDiagnostics", "ecu.l1Control", "ecu.l2Monitor", "ecu.l2Reaction",
                "ecu.l2Output", "ecu.l3Monitor"
            );
            detectedBy =
                "ecu.l3Monitor (separate HW ASIC/clock required in Technical Viewpoint; EGAS-e339, EGAS-e343)";
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e102", "EGAS-e339"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Hardware independence of L3_MM and ECU HW integrity checks are realized in Technical Viewpoint (OI-07).";
        }
    }

    occurrence indepL2FromL1 : IndependenceRequirement {
        ref part :>> protectedPath = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction);
        ref part :>> isolatedFrom = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control
        );
        ref :>> ffiChannels = (
            logicalEgasWb.ecu.l1DiagSafeReqToReactChannel, logicalEgasWb.ecu.l2SafeReqToCtrlChannel,
            logicalEgasWb.ecu.externalFaultChannel, logicalEgasWb.ecu.l1DemandToReactChannel
        );
        :>> demonstrated = false;
        @IndependenceConstraint {
            path = ("ecu.l2Monitor", "ecu.l2Reaction");
            isolatedFrom = ("ecu.l1InputDiagnostics", "ecu.l1Control");
            sharedResources = (
                "ecu.accelerationInput", "ecu.cruiseControlInput", "ecu.brakeInput",
                "ecu.torqueIntervention", "ECU hardware (ccfSharedEcu)"
            );
            ffiTargets = (
                "ecu.l1InputDiagnostics.safeStateRequestOut to ecu.l2Reaction.safeStateRequestIn",
                "ecu.l2Monitor.safeStateRequestOut to ecu.l1Control.safeStateRequestIn",
                "ecu.l2Monitor.externalFaultOut to ecu.l1Control.externalFaultIn",
                "ecu.l1Control.demandOut to ecu.l2Reaction.demandIn"
            );
            demonstrated = false;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e127"); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "EGAS requires independent L2 monitoring and reaction; FFI and ASIL decomposition remain undemonstrated (A-03, OI-07).";
        }
    }

    occurrence indepL3FromL1L2 : IndependenceRequirement {
        ref part :>> protectedPath = logicalEgasWb.ecu.l3Monitor;
        ref part :>> isolatedFrom = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction
        );
        ref :>> ffiChannels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel);
        :>> demonstrated = false;
        @IndependenceConstraint {
            path = "ecu.l3Monitor";
            isolatedFrom = (
                "ecu.l1InputDiagnostics", "ecu.l1Control", "ecu.l2Monitor", "ecu.l2Reaction"
            );
            sharedResources = (
                "ECU hardware (ccfSharedEcu)", "ecu.l2Output power-stage shutoff input",
                "Q&A channel to ecu.l1Control"
            );
            ffiTargets = (
                "ecu.l3Monitor.qnaPort to ecu.l1Control.qnaPartnerPort",
                "ecu.l3Monitor.shutOffOut to ecu.l2Output.shutOffIn"
            );
            demonstrated = false;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e126", "EGAS-e127", "EGAS-e339");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Shut-off path is independent up to ecu.l2Output (OI-21); Q&A channel faults are not modeled (OI-27).";
        }
    }
} // package EgasArch_Lwb_Logical
