package EgasArch_Lwb_Logical {
    doc
    /* What: SPES 2020 Logical Viewpoint — Logical White-Box (LWB, Abstraction Layer 0)
     *       decomposing `logicalEgasBb` into 8 logical components (`LC-PED`, `LC-THR`, and
     *       6 ECU components `LC-01`..`LC-06`), 9 internal logical port definitions, 15 named
     *       channels, 100% UF/FN function allocations, 100% SYSR satisfactions, 5 end-to-end
     *       Logical Safety Mechanisms (`LSM-01`..`LSM-05`), and Dependent Failure Analysis
     *       (4 CCFs and 2 FFI requirements).
     * Why: Realizes the EGAS v6.0 3-level monitoring concept (Level 1 function, Level 2
     *      functional monitoring/reaction, Level 3 independent controller monitoring) in a
     *      hardware-independent logical architecture prior to physical ECU/task deployment.
     * Traceability:
     *   - Upstream: Subsets `EgasArch_Lbb_Logical::logicalEgasBb`; allocates 15/15 UFs from
     *               `EgasArch_Fbb_Function` and 26/26 FNs from `EgasArch_Fwb_Function`;
     *               satisfies 21/21 SYSRs from `EgasArch_Sysr_Requirement`; mitigates 6/6 faults
     *               from `EgasArch_Common_Faults` via `#MitigatesFault`.
     *   - Downstream: `ecu.l2Monitor` refined to Layer 1 in `EgasArch_Lwb_L2Monitor`; leaf
     *                 behaviors imported from `EgasArch_Lwb_Behavior`; deployed to hardware
     *                 and OS tasks in `04_Physical` (`03_egasArch_Tv_Deployment`); verified
     *                 in `EgasArch_Verification`.
     * Tooling: Reuses `AsilAllocatedComponent`, `LogicalSafetyMechanism`, `CommonCauseFailure`,
     *          `FreedomFromInterference`, and `@EgasItemSafetyMechanism` for automated ISO 26262
     *          allocation, fault-mitigation, FFI, and Simulink subsystem architecture queries.
     * Limitations: Hardware independence (`indepL2FromL1`, `indepL3FromL1L2`) is marked
     *              `demonstrated = false` at the logical layer and must be closed in the
     *              Technical Viewpoint (`04_Physical`); execution timing/WCET are not modeled here.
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
        /* What: Internal port carrying confirmed accelerator pedal fault status (`PVS1`/`PVS2`).
         * Contract: Outbound `PedalFaultStatus` from `LC-01` (`l1InputDiagnostics`) to conjugated
         *           `~PedalFaultPort` on `LC-02` (`l1Control`).
         * Limitations: Carries logical status only; no bus/memory-protection attributes.
         */
        out item pedalFault : PedalFaultStatus;
    }

    port def ThrottleFaultPort {
        doc
        /* What: Internal port carrying confirmed throttle position sensor fault status (`TPS1`/`TPS2`).
         * Contract: Outbound `ThrottleFaultStatus` from `LC-03` (`l2Monitor`) to conjugated
         *           `~ThrottleFaultPort` on `LC-04` (`l2Reaction`).
         * Limitations: Abstracts sensor-channel diagnostic trouble code details.
         */
        out item throttleFault : ThrottleFaultStatus;
    }

    port def ExternalRequestFaultPort {
        doc
        /* What: Internal port carrying faulty/corrupted/missing external ECU torque-request status (`FSR-04`).
         * Contract: Outbound `ExternalRequestFaultStatus` from `LC-03` (`l2Monitor`) to conjugated
         *           `~ExternalRequestFaultPort` on `LC-02` (`l1Control`).
         * Limitations: Binary/status flag abstraction; E2E error counters are omitted.
         */
        out item externalFault : ExternalRequestFaultStatus;
    }

    port def SafeStateRequestPort {
        doc
        /* What: Internal port carrying a request to enter or hold a safe state (Stage 1 `TorqueLimited` or higher).
         * Contract: Outbound `SafeStateRequest` from `LC-01`/`LC-03` to `LC-02`/`LC-04` (conjugated `~`).
         * Limitations: Reused across L1 diagnostics and L2 monitoring; arbitration priority is enforced in `LC-04`.
         */
        out item safeStateRequest : SafeStateRequest;
    }

    port def InjectionCutOffPort {
        doc
        /* What: Internal port carrying Stage 2 Safe State (`FuelCutOff`) irreversible ICO request (`EGAS_e34`, `FSR-05`).
         * Contract: Outbound `InjectionCutOffRequest` from `LC-03` -> `LC-04` -> `LC-05` (`l2Output`).
         * Limitations: Logical trigger only; physical injector driver disable lines are modeled in `04_Physical`.
         */
        out item icoRequest : InjectionCutOffRequest;
    }

    port def ShutOffPort {
        doc
        /* What: Internal port carrying Stage 3 Safe State (`FullCutOff`) independent shut-off request (`FSR-07`).
         * Contract: Outbound `ShutOffRequest` directly from `LC-06` (`l3Monitor`) to `LC-05` (`l2Output`),
         *           bypassing Level 1 and Level 2 components.
         * Limitations: Logical channel only; physical hardware reset/enable pins are specified in `04_Physical`.
         */
        out item shutOffRequest : ShutOffRequest;
    }

    port def TorqueDemandPort {
        doc
        /* What: Internal ECU channel carrying absolute torque demand (`TorqueDemand`).
         * Contract: Connects `LC-02` (`l1Control`) -> `LC-04` (`l2Reaction`) -> `LC-05` (`l2Output`).
         * Limitations: Single scalar torque demand without fast-path vs. slow-path split.
         */
        out item demand : TorqueDemand;
    }

    port def ThrottleFeedbackTapPort {
        doc
        /* What: Internal tap forwarding raw `TPS1`/`TPS2` feedback from `LC-05` (`l2Output`) to `LC-03` (`l2Monitor`).
         * Contract: Outbound `ThrottlePositionFeedback` consumed by `~ThrottleFeedbackTapPort` in `l2Monitor`.
         * Limitations: Introduces a shared-path CCF risk tracked by `ccfSharedThrottleFeedbackPath`.
         */
        out item feedback : ThrottlePositionFeedback;
    }

    port def ThrottleCommandTapPort {
        doc
        /* What: Internal tap forwarding commanded `ThrottleControlCommand` from `LC-05` to `LC-03` actuator diagnostics (`UF-12`).
         * Contract: Outbound `ThrottleControlCommand` consumed by `~ThrottleCommandTapPort` in `l2Monitor`.
         * Limitations: Shares `l2Output` tap path; integrity relies on L2/L3 monitoring and DFA mitigation.
         */
        out item command : ThrottleControlCommand;
    }

    // =========================================================================
    // Root Logical White Box Instance (Preserving 3-Subsystem Structure)
    // All single-use LC `part def`s are inlined directly as usages inside `logicalEgasWb`,
    // reusing `AsilAllocatedComponent` (FSL) and EGAS role types (EgasSemanticLibrary).
    // =========================================================================
    part logicalEgasWb :> logicalEgasBb {
        doc
        /* What: Root logical white-box component architecture of the EGAS system, redefining
         *       the three inherited subsystems (`LC-PED`, `LC-THR`, `LC-ECU`) with full internal
         *       ECU decomposition (`LC-01`..`LC-06`) and 15 named logical channels.
         * Why: Preserves all 8 external boundary ports and inter-subsystem connections from
         *      `logicalEgasBb` while establishing the allocatable logical structure for `04_Physical`.
         * Links: Subsets `EgasArch_Lbb_Logical::logicalEgasBb`; satisfies `SYSR-10`, `SYSR-12`,
         *        `SYSR-14`, `SYSR-15` at system scope; refined into `04_Physical/03_egasArch_Tv_Deployment`.
         * Limitations: Hardware-agnostic logical topology; shared-ECU CCFs and FFI proofs are
         *              deferred to the Technical Viewpoint.
         */

        part <'LC-PED'> accelerationPedal :>> accelerationPedal : AsilAllocatedComponent {
            doc
            /* What: Accelerator pedal logical subsystem (`LC-PED`, ASIL B) providing redundant,
             *       plausibility-checkable dual-channel pedal signals (`PVS1`/`PVS2`) to the ECU.
             * Why: Eliminates single-point pedal-sensing failures upstream of ECU torque calculation.
             * Links: Allocated `UF-14` (`FN-25`); satisfies `SYSR-16` (`FSR-01`); detection component
             *        in `LSM-01` (`lsm01_PedalPlausibilityLimpHome`).
             * Limitations: Does not decompose into individual Hall/potentiometer sensor elements.
             */
            :>> asil = sg01Asil;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e105", "EGAS-e168");
            }
        }

        part <'LC-THR'> throttleValve :>> throttleValve : AsilAllocatedComponent {
            doc
            /* What: Electronic throttle valve logical subsystem (`LC-THR`, ASIL B) actuating
             *       intake airflow per ECU command, returning dual-channel `TPS1`/`TPS2` feedback,
             *       and reverting to mechanical default position when `powerStageEnabled` is false.
             * Why: Provides closed-loop air-path control with fail-safe mechanical spring return
             *      and redundant position sensing for Level 2 monitoring.
             * Links: Allocated `UF-15` (`FN-26`); satisfies `SYSR-17` (`FSR-02`); detection component
             *        in `LSM-03` (`lsm03_ThrottleActuatorIcoEscalation`).
             * Limitations: Mechanical return-spring dynamics and DC motor electrical parameters
             *              are deferred to physical/Simulink plant models.
             */
            :>> asil = sg01Asil;
            @SourceRef {
                document = "EGAS v6.0";
                itemId = ("EGAS-e77", "EGAS-e96", "EGAS-e106", "EGAS-e154");
            }
        }

        part <'LC-ECU'> ecu :>> ecu {
            doc
            /* What: White-box logical decomposition of the Engine Control Unit (`LC-ECU`) into
             *       6 logical components (`LC-01`..`LC-06`) implementing EGAS Level 1, Level 2,
             *       Output Stage, and Level 3 controller monitoring, connected via 15 named channels.
             * Why: Enforces clear architectural separation between nominal propulsion control (L1),
             *      independent functional monitoring/reaction (L2), actuator output (Output Stage),
             *      and independent hardware controller supervision (L3).
             * Links: Satisfies 15 ECU-scoped SYSRs (`SYSR-01`..`09`, `SYSR-11`, `SYSR-13`, `SYSR-18`..`21`);
             *        deployed across main MCU cores and independent L3 ASIC in `04_Physical`.
             * Limitations: All 6 LCs share the `ecu` logical boundary; physical isolation and FFI
             *              evidence (`indepL2FromL1`, `indepL3FromL1L2`) are established in TV.
             */

            part <'LC-01'> l1InputDiagnostics : Level1FunctionUnit {
                doc
                /* What: Level 1 input signal diagnostics component (`LC-01`, ASIL B) performing
                 *       dual-channel `PVS1`/`PVS2` plausibility (`UF-04`) and brake/cruise sensor
                 *       plausibility checks (`UF-13`).
                 * Why: Isolates raw sensor fault detection from torque arbitration so confirmed
                 *      input faults trigger limp-home or safe-state requests deterministically.
                 * Links: Allocated `UF-04` (`FN-08`, `FN-09`) and `UF-13` (`FN-23`); refines
                 *        `SYSR-05` and `SYSR-18`; participates in `LSM-01` and `LSM-04`.
                 * Limitations: Shares `accelerationInput` with `LC-02`/`LC-03` (`ccfSharedAccelerationInput`).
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
                /* What: Level 1 propulsion control and torque arbitration component (`LC-02`, ASIL B)
                 *       arbitrating driver pedal, cruise control, brake override, external torque
                 *       reduction, and limp-home limiting, plus hosting `L3_SW` Q&A answering.
                 * Why: Centralizes nominal torque coordination with strict safety priority while
                 *      providing the main-MCU diagnostic partner (`UF-09`) for Level 3 supervision.
                 * Links: Allocated `UF-05` (`FN-10`, `FN-11`), `UF-06` (`FN-15`..`17`), and `UF-09`
                 *        (`FN-20`); refines `SYSR-04`, `SYSR-06`, `SYSR-10`..`13`, `SYSR-15`;
                 *        participates in `LSM-01`, `LSM-04`, `LSM-05`.
                 * Limitations: Must remain strictly isolated from `LC-03`/`LC-04` (`indepL2FromL1`)
                 *              and `LC-06` (`indepL3FromL1L2`); isolation is proven in `04_Physical`.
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
                /* What: Level 2 independent central functional monitoring component (`LC-03`, ASIL B)
                 *       realizing torque comparison (`UF-01`), excess confirmation (`UF-02`),
                 *       `TPS1`/`TPS2` plausibility (`UF-10`), external request protection (`UF-11`),
                 *       and throttle/fuel actuator error detection (`UF-12`).
                 * Why: Serves as the independent safety monitor detecting Level 1 control errors,
                 *      external bus corruption, and throttle/actuator failures within `p1Fdti`.
                 * Links: Allocated `UF-01`, `UF-02`, `UF-10`, `UF-11`, `UF-12` (`FN-01`..`05`,
                 *        `FN-14`, `FN-21`, `FN-22`); refines `SYSR-01`, `SYSR-02`, `SYSR-07`..`09`;
                 *        refined to Layer 1 by `l2MonitorSud` in `EgasArch_Lwb_L2Monitor`;
                 *        participates in `LSM-02`, `LSM-03`, `LSM-04`.
                 * Limitations: Relies on `l2Output` tap channels for TPS feedback and commanded
                 *              throttle (`ccfSharedThrottleFeedbackPath`); internal units are in Layer 1.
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
                /* What: Level 2 independent safe-state reaction arbiter (`LC-04`, ASIL B) enforcing
                 *       Stage 1 (`TorqueLimited`) demand override, escalating actuator faults to
                 *       Stage 2 irreversible ICO (`SYSR-09`, `SYSR-21`), and driving optical driver
                 *       warning on `dashboardOutput` (`EGAS-e52`, `SYSR-03`).
                 * Why: Guarantees a single independent override gate between Level 1 torque demand
                 *      and `l2Output` so faulty Level 1 control cannot suppress safety reactions.
                 * Links: Allocated `UF-03` (`FN-06`, `FN-07`); exhibits `L2ReactionStateMachine`
                 *        (`SM-LC04`); refines `SYSR-03`, `SYSR-08`, `SYSR-09`, `SYSR-21`;
                 *        reaction component in `LSM-02`, `LSM-03`, `LSM-04`.
                 * Limitations: Cannot execute Stage 3 hardware power-stage shut-off (handled directly
                 *              by `LC-06` -> `LC-05`).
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
                /* What: ECU actuator output stage (`LC-05`, ASIL B) driving throttle control and
                 *       fuel/ignition commands, enforcing Stage 2 ICO and T15=off safe engine stop,
                 *       executing independent Stage 3 latched shut-off from `LC-06`, and tapping
                 *       TPS feedback and throttle commands back to `LC-03`.
                 * Why: Provides the converged actuation barrier where Level 3 shut-off unconditionally
                 *      overrides all Level 1/Level 2 demands (`EGAS-e127`, `SYSR-04`).
                 * Links: Allocated `UF-07` (`FN-18`, `FN-19`); exhibits `L2OutputStateMachine`
                 *        (`SM-LC05`); refines `SYSR-03`, `SYSR-04`, `SYSR-09`, `SYSR-14`, `SYSR-15`,
                 *        `SYSR-19`, `SYSR-21`; reaction component in `LSM-02`, `LSM-03`, `LSM-05`.
                 * Limitations: Shared by L2 and L3 shut-off paths (`indepL3FromL1L2.sharedResources`);
                 *              hardware dual-path shut-off independence is realized in `04_Physical`.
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
                /* What: Level 3 independent monitoring module (`LC-06` / `L3_MM`, ASIL B) executing
                 *       cyclic Q&A checks with `L3_SW` in `l1Control`, monitoring ECU power/programming
                 *       integrity, supporting T15=off safe stop, and triggering Stage 3 (`FullCutOff`)
                 *       reset or latched power-stage shut-off directly at `l2Output`.
                 * Why: Protects against systematic or random hardware faults in the main function
                 *      controller affecting both Level 1 and Level 2 software (`EGAS SReq-07`).
                 * Links: Allocated `UF-08` (`FN-12`, `FN-13`, `FN-24`); exhibits `L3MonitorStateMachine`
                 *        (`SM-LC06`); refines `SYSR-04`, `SYSR-19`, `SYSR-20`, `SYSR-21`; primary
                 *        detector in `LSM-05` and `ccfSharedEcu`.
                 * Limitations: Physical separation onto a dedicated monitoring IC/ASIC and independent
                 *              clock/power supply are realized in `04_Physical/01_egasarch_Tv_hardware`.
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
        doc
        /* What: End-to-end Level 1 Logical Safety Mechanism (`LSM-01`) detecting `PVS1`/`PVS2`
         *       pedal channel deviation and enforcing Stage 1 `TorqueLimited` limp-home within `sg01Ftti`.
         * Why: Contains accelerator pedal sensor faults at the input stage so erroneous driver
         *      demand cannot cause unintended acceleration.
         * Links: Detection via `accelerationPedal` and `l1InputDiagnostics`; reaction via `l1Control`
         *        over `pedalFaultChannel`; mitigates `faultPvsDeviation`; refines `FSR-01`, `SYSR-05`,
         *        `SYSR-06`, `SYSR-16`.
         * Tooling: Annotated with `@EgasItemSafetyMechanism` (`MonitoringLevel::L1`, `plausibility`).
         * Limitations: Does not bind explicit `fdtiBudget`/`frtiBudget` separately from `fttiLimit`.
         */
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
        doc
        /* What: End-to-end Level 2 Logical Safety Mechanism (`LSM-02`) continuously comparing
         *       actual vs. permissible torque and forcing Stage 1 `TorqueLimited` within `p1Fdti` + `p1Frti` <= `sg01Ftti`.
         * Why: Provides the primary EGAS Level 2 functional monitoring barrier against excessive
         *      driving torque caused by Level 1 software or calculation faults.
         * Links: Detection via `l2Monitor`; reaction via `l2Reaction` and `l2Output`; mitigates
         *        `faultTorqueExcess`; refines `FSR-06`, `SYSR-01`..`03`; refined by `SUD-L2` units
         *        in `EgasArch_Lwb_L2Monitor`.
         * Tooling: Annotated with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `continuousFunctionalMonitoring`).
         * Limitations: Relies on physical FFI (`indepL2FromL1`) proven in `04_Physical`.
         */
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
        doc
        /* What: End-to-end Level 2 Logical Safety Mechanism (`LSM-03`) detecting `TPS1`/`TPS2`
         *       drift and stuck/faulty throttle actuators and escalating to Stage 2 `FuelCutOff` (ICO)
         *       within `p1Fdti` + `p1Frti` <= `sg01Ftti`.
         * Why: Guarantees immediate fuel cut-off when air-path throttle control or feedback is lost
         *      and Stage 1 torque limitation is no longer sufficient.
         * Links: Detection via `throttleValve`, `l2Output`, and `l2Monitor`; reaction via `l2Reaction`
         *        and `l2Output`; mitigates `faultTpsPlausibility` and `faultThrottleActuatorStuck`;
         *        refines `FSR-02`, `FSR-05`, `SYSR-07`, `SYSR-09`, `SYSR-17`, `SYSR-21`.
         * Tooling: Annotated with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `actuatorPlausibility`).
         * Limitations: Subject to `ccfSharedThrottleFeedbackPath`; physical diagnostic coverage is evaluated in TV.
         */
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
        doc
        /* What: End-to-end Level 2/L1 Logical Safety Mechanism (`LSM-04`) validating external ECU
         *       torque-increasing requests and brake/cruise inputs, inhibiting faulty requests and
         *       entering Stage 1 `TorqueLimited` within `p1Fdti` + `p1Frti` <= `sg01Ftti`.
         * Why: Prevents corrupted bus frames or faulty brake/cruise switches from injecting
         *      unintended torque or disabling brake override.
         * Links: Detection via `l2Monitor` and `l1InputDiagnostics`; reaction via `l1Control` and
         *        `l2Reaction`; mitigates `faultExternalCan`; refines `FSR-03`, `FSR-04`, `SYSR-08`, `SYSR-18`.
         * Tooling: Annotated with `@EgasItemSafetyMechanism` (`MonitoringLevel::L2`, `externalRequestProtection`).
         * Limitations: Abstracts underlying CAN E2E protection profile parameters.
         */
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
        doc
        /* What: End-to-end Level 3 Logical Safety Mechanism (`LSM-05`) executing cyclic Q&A
         *       supervision between `l3Monitor` and `l1Control` and forcing Stage 3 `FullCutOff`
         *       at `l2Output` within `l3Fdti` + `l3Frti` <= `sg01Ftti`.
         * Why: Provides an independent hardware-level safety net when the main function controller
         *      suffers systematic, clock, power, or memory corruption affecting L1 and L2.
         * Links: Detection via `l3Monitor` and `l1Control`; reaction via `l2Output` over `l3QnaChannel`
         *        and `l3ShutOffChannel`; mitigates `faultControllerIntegrity`; refines `FSR-07`,
         *        `SYSR-04`, `SYSR-19`, `SYSR-20`.
         * Tooling: Annotated with `@EgasItemSafetyMechanism` (`MonitoringLevel::L3`, `watchdog`).
         * Limitations: Hardware independence (`indepL3FromL1L2`) is demonstrated in `04_Physical`.
         */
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
        doc
        /* What: Common-cause failure on the shared `ecu.accelerationInput` (`PVS1`/`PVS2`) path.
         * Role: Flags shared input exposure across `l1InputDiagnostics`, `l1Control`, and `l2Monitor`
         *       requiring dual-channel plausibility and physical ADC separation in TV.
         * Limitations: Qualitative DFA marker; physical ADC/power-rail separation is modeled in `04_Physical`.
         */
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
        doc
        /* What: Common-cause failure on the shared `ecu.sensorInput` (engine speed / air mass flow).
         * Role: Identifies shared engine-sensor dependency between `l2Monitor` and `l2Output`.
         * Limitations: Requires physical sensor cross-plausibility evidence in hardware/calibration layers.
         */
        :>> mode = "Corrupted value on shared ecu.sensorInput (engine speed / air mass flow)";
        :>> effect = "L2 actual-torque estimate and L2 output stage use the same wrong sensor data";
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Monitor, logicalEgasWb.ecu.l2Output);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = "EGAS-e101"; }
    }

    occurrence ccfSharedThrottleFeedbackPath : CommonCauseFailure {
        doc
        /* What: Common-cause failure in the `l2Output` TPS feedback/command tap forwarded to `l2Monitor`.
         * Role: Captures coupling between `l2Output` and `l2Monitor` for actuator/TPS monitoring.
         * Limitations: Hardware bypass or independent ADC readback mitigation is deferred to `04_Physical`.
         */
        :>> mode =
            "Fault in l2Output TPS feedback/command tap corrupting signals forwarded to l2Monitor";
        :>> effect =
            "L2 actuator/TPS monitoring receives altered or stale throttle feedback or command";
        ref part :>> affectedComponents = (logicalEgasWb.ecu.l2Output, logicalEgasWb.ecu.l2Monitor);
        ref part :>> detectedByComponents = logicalEgasWb.ecu.l2Monitor;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e101", "EGAS-e109"); }
    }

    occurrence ccfSharedEcu : CommonCauseFailure {
        doc
        /* What: Common-cause failure of shared ECU hardware resources (power supply, clock, memory).
         * Role: Justifies the independent Level 3 monitoring module (`l3Monitor`) as the external
         *       detector for whole-ECU hardware failures.
         * Limitations: Hardware independence of `l3Monitor` supply/clock is realized in `04_Physical`.
         */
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
        /* What: Freedom-From-Interference (FFI) requirement isolating Level 2 (`l2Monitor`,
         *       `l2Reaction`) from Level 1 (`l1InputDiagnostics`, `l1Control`) on the shared ECU.
         * Role: Tracks the four cross-level channels requiring memory/timing partitioning in TV.
         * Limitations: `demonstrated = false` at Logical level; closed by physical MPU/OS partitioning in TV.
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
        /* What: Freedom-From-Interference (FFI) requirement isolating Level 3 (`l3Monitor`)
         *       physically from Level 1 and Level 2 components across `l3QnaChannel` and `l3ShutOffChannel`.
         * Role: Mandates dedicated monitoring hardware and an independent power-stage shut-off path.
         * Limitations: `demonstrated = false` at Logical level; closed by separate monitoring ASIC in TV.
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
