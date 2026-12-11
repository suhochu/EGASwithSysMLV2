package EgasArch_Lwb_Logical {
    doc
    /* SPES 2020 Logical Viewpoint - Logical White Box (Abstraction Layer 0).
     * Decomposes `logicalEgasBb` consistently with:
     *   - 4 Semantic Libraries (FunctionalSafety, SystemArchitecture, SPES2020, EGAS)
     *   - RV Context (`egasContext.egas`: 3 subsystems, 8 external ports)
     *   - RV Requirements (`SYSR-01` ~ `SYSR-21`)
     *   - FV Functions (`egasUf` UF-01~15, `egasUfWb` FN-01~26)
     *   - EGAS v6.0 3-Level Monitoring Concept (Fig 1 & Fig 3).
     * Single-use component `part def`s are inlined directly as usages inside `logicalEgasWb`.
     */
    private import Allocations::*;
    private import ModelingMetadata::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import EgasSemanticLibrary::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Common_Enums::FaultModeKind;
    private import EgasArch_Common_Metadata::EgasItemSafetyMechanism;
    private import EgasArch_Common_Faults::*;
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
    // Internal Logical Channel Port Definitions (Reused 2+ times; receiver uses '~')
    // Note: Q&A channel uses `QnaCommunicationPort` from `EgasSemanticLibrary::ControllerMonitoring`.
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
    // Root Logical White Box Instance (Preserving 3-Subsystem Structure)
    // All single-use LC `part def`s are inlined directly as usages inside `logicalEgasWb`,
    // reusing `AsilAllocatedComponent` (FSL) and EGAS role types (EgasSemanticLibrary).
    // =========================================================================
    part logicalEgasWb :> logicalEgasBb {
        doc
        /* Root logical component architecture of the EGAS system.
         * Redefines the 3 subsystems inherited from `logicalEgasBb` with logical
         * components while preserving all 8 external boundary delegations and
         * inter-subsystem connections (Pedal <-> ECU <-> ThrottleValve).
         */

        part <'LC-PED'> accelerationPedal :>> accelerationPedal : AsilAllocatedComponent {
            doc
            /* LC (Subsystem): Realizes UF-14 (FN-25), providing redundant, plausibility-checkable
             * dual-channel accelerator pedal signals (PVS1/PVS2) to the ECU (FSR-01, SYSR-16).
             */
            :>> asil = sg01Asil;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e105", "EGAS-e168");
            }
        }

        part <'LC-THR'> throttleValve :>> throttleValve : AsilAllocatedComponent {
            doc
            /* LC (Subsystem): Realizes UF-15 (FN-26), actuating intake airflow per ECU
             * ThrottleControlCommand, returning dual-channel position feedback (TPS1/TPS2),
             * and falling back to mechanical default position when powerStageEnabled is false
             * (FSR-02, SYSR-17).
             */
            :>> asil = sg01Asil;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e77", "EGAS-e96", "EGAS-e106", "EGAS-e154");
            }
        }

        part <'LC-ECU'> ecu :>> ecu {
            doc
            /* White-box logical decomposition of `ecu` into 6 logical components
             * realizing EGAS Level 1, Level 2, Output Stage, and Level 3 monitoring.
             */

            part <'LC-01'> l1InputDiagnostics : Level1FunctionUnit {
                doc
                /* LC (ECU-L1): Input signal diagnostics performing dual-channel PVS1/PVS2
                 * plausibility (UF-04 / FN-08, FN-09) and brake/cruise sensor plausibility
                 * checks (UF-13 / FN-23; SYSR-05, SYSR-18).
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e105", "EGAS-e107", "EGAS-e120", "EGAS-e504");
                }
                port accelerationInput : AccelerationInputPort;
                port brakeInput : BrakeInputPort;
                port cruiseControlInput : CruiseControlPort;
                port pedalFaultOut : PedalFaultPort;
                port safeStateRequestOut : SafeStateRequestPort;
            }

            part <'LC-02'> l1Control : Level1FunctionUnit {
                doc
                /* LC (ECU-L1): Function level torque arbitration and control (UF-05, UF-06, UF-09;
                 * FN-10, FN-11, FN-15~17, FN-20). Arbitrates pedal, cruise control, brake override
                 * (SYSR-10), and external ECU torque reduction (SYSR-12, SYSR-13), enforces limp-home
                 * torque limit on pedal fault (SYSR-06), tracks steady-state torque (SYSR-15), and
                 * hosts L3_SW Q&A partner answering.
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e119", "EGAS-e120", "EGAS-e197", "EGAS-e344");
                }
                port accelerationInput : AccelerationInputPort;
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort;
                port torqueIntervention : TorqueInterventionPort;
                port pedalFaultIn : ~PedalFaultPort;
                port externalFaultIn : ~ExternalRequestFaultPort;
                port safeStateRequestIn : ~SafeStateRequestPort;
                port demandOut : TorqueDemandPort;
                port qnaPartnerPort : ~QnaCommunicationPort;
            }

            part <'LC-03'> l2Monitor : Level2MonitorUnit {
                doc
                /* LC (ECU-L2): Independent central functional monitoring level.
                 * Realizes torque comparison (UF-01), excess confirmation (UF-02), TPS1/TPS2
                 * plausibility (UF-10), external torque request protection (UF-11), and throttle/
                 * fuel actuator error detection (UF-12). Refined one abstraction layer down by
                 * `l2MonitorSud` in `EgasArch_Lwb_L2Monitor` (Layer 1).
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = (
                        "EGAS-e108", "EGAS-e109", "EGAS-e110", "EGAS-e121", "EGAS-e122", "EGAS-e123",
                        "EGAS-e127", "EGAS-e204", "EGAS-e205"
                    );
                }
                port accelerationInput : AccelerationInputPort;
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort;
                port torqueIntervention : TorqueInterventionPort;
                port sensorInput : SensorInputPort;
                port tpsFeedbackIn : ~ThrottleFeedbackTapPort;
                port throttleCmdIn : ~ThrottleCommandTapPort;
                port torqueMonitor {
                    out item monitorStatus : TorqueMonitorStatus;
                }
                port safeStateRequestOut : SafeStateRequestPort;
                port externalFaultOut : ExternalRequestFaultPort;
                port throttleFaultOut : ThrottleFaultPort;
                port icoRequestOut : InjectionCutOffPort;
            }

            part <'LC-04'> l2Reaction : Level2MonitorUnit {
                doc
                /* LC (ECU-L2): Independent safe-state reaction arbiter (UF-03 / FN-06, FN-07).
                 * Enforces Stage 1 (TorqueLimited) demand override, escalates actuator faults to
                 * Stage 2 irreversible ICO (SYSR-09, SYSR-21), and drives optical driver warning
                 * on dashboardOutput (EGAS-e52, SYSR-03).
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e127", "EGAS-e489");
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

            part <'LC-05'> l2Output : AsilAllocatedComponent {
                doc
                /* LC (ECU-OutputStage): Actuator output stage for throttle control (air path)
                 * and fuel/ignition commands (UF-07 / FN-18, FN-19; SYSR-14). Receives safe torque
                 * demand and Stage 2 ICO requests from l2Reaction, and receives independent Stage 3
                 * shut-off requests directly from l3Monitor bypassing L1/L2 (EGAS-e127, SYSR-04).
                 * Executes independent safe engine stop on ignition off (T15=off, SYSR-19) and
                 * taps both TPS1/TPS2 feedback and commanded throttle actuation to l2Monitor.
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = ("EGAS-e127", "EGAS-e403", "EGAS-e404", "EGAS-e441", "EGAS-e489");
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

            part <'LC-06'> l3Monitor : MonitoringModule {
                doc
                /* LC (ECU-L3): Independent monitoring module (L3_MM) executing cyclic Q&A
                 * checks with L3_SW in l1Control (UF-08 / FN-12, FN-13), monitoring controller
                 * memory/programming/power integrity (FN-24, SYSR-20), supporting independent
                 * engine stop on T15=off (SYSR-19), and triggering Stage 3 (FullCutOff) reset
                 * or irreversible power-stage shut-off directly at l2Output (SYSR-04, SYSR-21).
                 */
                :>> asil = sg01Asil;
                @SourceRef {
                    document = "EGAS v6.0";
                    itemId = (
                        "EGAS-e111", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127", "EGAS-e339",
                        "EGAS-e340", "EGAS-e369", "EGAS-e383", "EGAS-e498"
                    );
                }
                port qnaPort : QnaCommunicationPort;
                port shutOffOut : ShutOffPort;
                exhibit state l3MonitorBehavior : L3MonitorStateMachine;
            }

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

            // 2. Named Internal Logical Channels between ECU LCs (referenced by LSM-01 ~ LSM-05)
            connection pedalFaultChannel
                connect l1InputDiagnostics.pedalFaultOut to l1Control.pedalFaultIn;
            connection l1DiagSafeReqToCtrlChannel
                connect l1InputDiagnostics.safeStateRequestOut to l1Control.safeStateRequestIn;
            connection l1DiagSafeReqToReactChannel
                connect l1InputDiagnostics.safeStateRequestOut to l2Reaction.safeStateRequestIn;

            connection tpsFeedbackTapChannel
                connect l2Output.tpsFeedbackOut to l2Monitor.tpsFeedbackIn;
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
            connection l2IcoToReactChannel
                connect l2Monitor.icoRequestOut to l2Reaction.icoRequestIn;

            connection l1DemandToReactChannel connect l1Control.demandOut to l2Reaction.demandIn;
            connection safeDemandToOutChannel connect l2Reaction.safeDemandOut to l2Output.demandIn;
            connection reactIcoToOutChannel
                connect l2Reaction.icoRequestOut to l2Output.icoRequestIn;

            connection l3ShutOffChannel connect l3Monitor.shutOffOut to l2Output.shutOffIn;
            connection l3QnaChannel connect l3Monitor.qnaPort to l1Control.qnaPartnerPort;
        }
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
    // =========================================================================
    // Subject = egasContext.egas.ecu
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
    satisfy sysrArbitrationPriority by logicalEgasWb.ecu;
    satisfy sysrInterventionRelease by logicalEgasWb.ecu;

    // Subject = egasContext.egas
    satisfy sysrBrakeOverrideTorque by logicalEgasWb;
    satisfy sysrInterventionReduction by logicalEgasWb;
    satisfy sysrPedalOutputResponse by logicalEgasWb;
    satisfy sysrSteadyStateTracking by logicalEgasWb;

    // Subject = egasContext.egas.accelerationPedal / throttleValve
    satisfy sysrPedalRedundantSignals by logicalEgasWb.accelerationPedal;
    satisfy sysrThrottleRedundantSignals by logicalEgasWb.throttleValve;

    // =========================================================================
    // Fine-Grained Sub-Component Responsibility Traceability (#refinement dependency)
    // Uses QualifiedName (`::`) per OMG SysML v2 BNF.
    // =========================================================================
    #refinement dependency lc01RefinesSysrs
        from logicalEgasWb::ecu::l1InputDiagnostics
        to sysrPedalSensorFaultDetection, sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency lc02RefinesSysrs
        from logicalEgasWb::ecu::l1Control
        to
            sysrLimpHomeTorqueLimit,
            sysrControllerMonitoring,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrSteadyStateTracking;

    #refinement dependency lc03RefinesSysrs
        from logicalEgasWb::ecu::l2Monitor
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrThrottleSensorFaultDetection,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection;

    #refinement dependency lc04RefinesSysrs
        from logicalEgasWb::ecu::l2Reaction
        to
            sysrSafeStateEnforcement,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection,
            sysrSafeStateEscalation;

    #refinement dependency lc05RefinesSysrs
        from logicalEgasWb::ecu::l2Output
        to
            sysrSafeStateEnforcement,
            sysrControllerMonitoring,
            sysrActuatorErrorDetection,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrIgnitionOffSafeEngineStop,
            sysrSafeStateEscalation;

    #refinement dependency lc06RefinesSysrs
        from logicalEgasWb::ecu::l3Monitor
        to
            sysrControllerMonitoring,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    // =========================================================================
    // End-to-End Logical Safety Mechanisms (LSM-01 ~ LSM-05)
    // Reuses `LogicalSafetyMechanism` from `FunctionalSafetySemanticLibrary`,
    // `@EgasItemSafetyMechanism` from `EgasArch_Common_Metadata`, and external
    // `#MitigatesFault dependency` links to `EgasArch_Common_Faults`.
    // =========================================================================
    occurrence <'LSM-01'> lsm01_PedalPlausibilityLimpHome : LogicalSafetyMechanism {
        :>> lsmId = "LSM-01";
        ref part :>> detectionComponents = (
            logicalEgasWb.accelerationPedal, logicalEgasWb.ecu.l1InputDiagnostics
        );
        ref part :>> reactionComponents = logicalEgasWb.ecu.l1Control;
        ref :>> channels = logicalEgasWb.ecu.pedalFaultChannel;
        ref state :>> targetSafeState [1] : TorqueLimited;
        :>> fttiLimit = sg01Ftti;
        @EgasItemSafetyMechanism {
            smId = "LSM-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            targetFaultModes = "pvsChannelDeviation";
            monitoringLevel = MonitoringLevel::L1;
            egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e75", "EGAS-e105", "EGAS-e120", "EGAS-e168");
        }
    }

    occurrence <'LSM-02'> lsm02_TorqueMonitoringSafeState : LogicalSafetyMechanism {
        :>> lsmId = "LSM-02";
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
        :>> fttiLimit = sg01Ftti;
        @EgasItemSafetyMechanism {
            smId = "LSM-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            targetFaultModes = "torqueExcess";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
            targetFaults = FaultModeKind::torqueExcess;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e108", "EGAS-e121", "EGAS-e122", "EGAS-e127");
        }
    }

    occurrence <'LSM-03'> lsm03_ThrottleActuatorIcoEscalation : LogicalSafetyMechanism {
        :>> lsmId = "LSM-03";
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
        :>> fttiLimit = sg01Ftti;
        @EgasItemSafetyMechanism {
            smId = "LSM-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            targetFaultModes = ("tpsPlausibilityDrift", "throttleActuatorStuck");
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::actuatorPlausibility;
            targetFaults = (
                FaultModeKind::tpsPlausibilityDrift, FaultModeKind::throttleActuatorStuck
            );
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e77", "EGAS-e106", "EGAS-e109", "EGAS-e123", "EGAS-e154");
        }
    }

    occurrence <'LSM-04'> lsm04_ExternalAndInputProtection : LogicalSafetyMechanism {
        :>> lsmId = "LSM-04";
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
        :>> fttiLimit = sg01Ftti;
        @EgasItemSafetyMechanism {
            smId = "LSM-04";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            targetFaultModes = "externalCanFault";
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::externalRequestProtection;
            targetFaults = FaultModeKind::externalCanFault;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e107", "EGAS-e110", "EGAS-e204", "EGAS-e205", "EGAS-e504");
        }
    }

    occurrence <'LSM-05'> lsm05_L3ControllerMonitoringShutOff : LogicalSafetyMechanism {
        :>> lsmId = "LSM-05";
        ref part :>> detectionComponents = (
            logicalEgasWb.ecu.l3Monitor, logicalEgasWb.ecu.l1Control
        );
        ref part :>> reactionComponents = logicalEgasWb.ecu.l2Output;
        ref :>> channels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel);
        ref state :>> targetSafeState [1] : FullCutOff;
        :>> fdtiBudget = l3Fdti;
        :>> frtiBudget = l3Frti;
        :>> fttiLimit = sg01Ftti;
        @EgasItemSafetyMechanism {
            smId = "LSM-05";
            kind = MechanismKind::watchdog;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::logicalChain;
            abstractionLevel = SmAbstractionLevel::logical;
            targetFaultModes = "controllerIntegrityFault";
            monitoringLevel = MonitoringLevel::L3;
            egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127", "EGAS-e339",
                "EGAS-e403", "EGAS-e404"
            );
        }
    }

    // =========================================================================
    // Fault Coverage Traceability (#MitigatesFault dependency: LSM-01~05 -> FLT-01~06)
    // =========================================================================
    #MitigatesFault dependency lsm01MitigatesFault
        from lsm01_PedalPlausibilityLimpHome
        to faultPvsDeviation;
    #MitigatesFault dependency lsm02MitigatesFault
        from lsm02_TorqueMonitoringSafeState
        to faultTorqueExcess;
    #MitigatesFault dependency lsm03MitigatesFault
        from lsm03_ThrottleActuatorIcoEscalation
        to faultTpsPlausibility, faultThrottleActuatorStuck;
    #MitigatesFault dependency lsm04MitigatesFault
        from lsm04_ExternalAndInputProtection
        to faultExternalCan;
    #MitigatesFault dependency lsm05MitigatesFault
        from lsm05_L3ControllerMonitoringShutOff
        to faultControllerIntegrity;

    // =========================================================================
    // Safety Mechanism -> Requirement Traceability (#refinement dependency)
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
    // Dependent Failure Analysis (DFA): Common-Cause Failures & FFI Requirements
    // Reuses `<CCF> CommonCauseFailure` and `<FFI> FreedomFromInterference`
    // directly from `FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis`.
    // =========================================================================
    occurrence ccfSharedAccelerationInput : CommonCauseFailure {
        :>> mode = "Common-cause corruption on shared ecu.accelerationInput (PVS1/PVS2)";
        :>> effect =
            "L1 diagnostics, L1 control, and L2 monitor act on the same corrupted pedal value";
        ref part :>> affectedComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor
        );
        ref part :>> detectedByComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l2Monitor
        );
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e168"); }
    }

    occurrence ccfSharedSensorInput : CommonCauseFailure {
        :>> mode = "Corrupted value on shared ecu.sensorInput (engine speed / air mass flow)";
        :>> effect = "L2 actual-torque estimate and L2 output stage use the same wrong sensor data";
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Output);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = "EGAS-e101"; }
    }

    occurrence ccfSharedThrottleFeedbackPath : CommonCauseFailure {
        :>> mode =
            "Fault in l2Output TPS feedback/command tap corrupting signals forwarded to l2Monitor";
        :>> effect =
            "L2 actuator/TPS monitoring receives altered or stale throttle feedback or command";
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e109"); }
    }

    occurrence ccfSharedEcu : CommonCauseFailure {
        :>> mode = "Failure of shared ECU hardware (power supply, clock, memory)";
        :>> effect = "All ECU logical components fail simultaneously";
        ref part :>> affectedComponents = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction, logicalEgasWb.ecu.l2Output,
            logicalEgasWb.ecu.l3Monitor
        );
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l3Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e102", "EGAS-e339"); }
    }

    requirement indepL2FromL1 : FreedomFromInterference {
        doc
        /* EGAS requires independent L2 monitoring and reaction isolated from L1
         * control and input diagnostics; FFI demonstration is completed in TV.
         */
        ref part :>> protectedPath = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction);
        ref part :>> isolatedFrom = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control
        );
        ref part :>> sharedResources = logicalEgasWb.ecu;
        ref :>> ffiChannels = (
            logicalEgasWb.ecu.l1DiagSafeReqToReactChannel, logicalEgasWb.ecu.l2SafeReqToCtrlChannel,
            logicalEgasWb.ecu.externalFaultChannel, logicalEgasWb.ecu.l1DemandToReactChannel
        );
        :>> demonstrated = false;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e127"); }
    }

    requirement indepL3FromL1L2 : FreedomFromInterference {
        doc
        /* EGAS requires physically independent L3 monitoring module (L3_MM) isolated
         * from L1 and L2 functions; HW independence is demonstrated in TV.
         */
        ref part :>> protectedPath = logicalEgasWb.ecu.l3Monitor;
        ref part :>> isolatedFrom = (
            logicalEgasWb.ecu.l1InputDiagnostics, logicalEgasWb.ecu.l1Control,
            logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Reaction
        );
        ref part :>> sharedResources = (logicalEgasWb.ecu, logicalEgasWb.ecu.l2Output);
        ref :>> ffiChannels = (logicalEgasWb.ecu.l3QnaChannel, logicalEgasWb.ecu.l3ShutOffChannel);
        :>> demonstrated = false;
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e126", "EGAS-e127", "EGAS-e339");
        }
    }
} // package EgasArch_Lwb_Logical
