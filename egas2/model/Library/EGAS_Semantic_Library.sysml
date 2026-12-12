library package EgasSemanticLibrary {
    doc
    /* What: Item-independent EGAS 3-Level Safety Monitoring Architecture SysML v2 Semantic Library grounded in "Standardized E-Gas Monitoring Concept" (Version 6.0).
     * Why: Captures the reusable EGAS 3-Level Monitoring pattern (L1 Function, L2 Function Monitoring, L3 Controller Monitoring, Q&A protocol, independent shutoff path, and EGAS mechanism taxonomy) without coupling to any specific powertrain, sensor/actuator hardware, or project safe states.
     * Traceability: Extends `FunctionalSafetySemanticLibrary` (`AsilAllocatedComponent`, `SafetyMechanism`); imported by `EgasArch_Common_Metadata`, `02_Functional`, `03_Logical`, and `04_Physical`.
     * Tooling: Provides typed EGAS architectural roles (`Level1FunctionUnit`, `Level2MonitorUnit`, `MonitoringModule`), Q&A interface primitives (`QnaCommunicationPort`), and `@EgasSafetyMechanism` metadata for `VW-04-2`, `VW-08`, and reasoner L1/L2/L3 separation checks.
     * Limitations: Covers the standardized EGAS architectural monitoring pattern only; engine-specific torque models, gasoline/diesel/EV plant dynamics, and numeric project thresholds belong in project packages.
     */
    public import MonitoringLevels::*;
    public import ArchitectureRoles::*;
    public import ControllerMonitoring::*;
    public import SafetyMechanisms::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. MonitoringLevels: EGAS 3-Level Monitoring & Error Confirmation Concepts
    //    (EGAS v6.0 Sections 3, 5, 10.1.1)
    // =========================================================================
    package MonitoringLevels {
        doc
        /* What: Core EGAS v6.0 enumerations for the 3-Level Monitoring hierarchy, fault debouncing confirmation states, and error multiplicity classes.
         * Why: Standardizes EGAS-specific monitoring terminology so L1/L2/L3 separation and fault-confirmation concepts are strongly typed across models.
         * Links: Used by `ArchitectureRoles`, `SafetyMechanisms`, and `@EgasItemSafetyMechanism` annotations across LV and TV.
         * Limitations: Enumerates classification values only; debounce timers and error-multiplicity probability rules are defined in project catalogs/scenarios.
         */

        enum def MonitoringLevel {
            doc
            /* What: Standardized EGAS 3-Level Monitoring hierarchy (`L1` Function, `L2` Function Monitoring, `L3` Controller Monitoring; EGAS v6.0 Sec. 10.1.1).
             * Role: Tags logical components and `@EgasSafetyMechanism` elements to verify architectural independence between L1, L2, and L3.
             * Limitations: Does not subdivide L3 into `L3_SW` vs. `L3_MM`; that split is modeled via `Level3MonitorSoftware` and `MonitoringModule`.
             */
            enum L1;
            enum L2;
            enum L3;
        }

        enum def EgasFaultConfirmationState {
            doc
            /* What: EGAS 3-state fault debouncing progression (`faultFree`, `assumedDefected`, `confirmedDefected`; EGAS v6.0 Sec. 5, EGAS_e-47–48).
             * Role: Defines the semantic confirmation lifecycle prior to activating irreversible safety reactions.
             * Limitations: Does not specify healing/recovery counters or debounce durations.
             */
            enum faultFree;
            enum assumedDefected;
            enum confirmedDefected;
        }

        enum def EgasErrorMultiplicityKind {
            doc
            /* What: EGAS error multiplicity classification (`singleError`, `latentError`, `doubleError`, `dualError`; EGAS v6.0 Sec. 3, EGAS_e-18–21).
             * Role: Supports fault-tolerance and latent-fault exposure discussions in safety analyses.
             * Limitations: Qualitative taxonomy only; the "short period" boundary distinguishing `doubleError` from `dualError` is not quantified here.
             */
            enum singleError;
            enum latentError;
            enum doubleError; // Two causally independent errors within a short period
            enum dualError; // Two causally independent errors beyond a short period
        }
    } // package MonitoringLevels

    // =========================================================================
    // 2. ArchitectureRoles: Item-Independent 3-Level Logical & Technical Roles
    //    (EGAS v6.0 Sections 9 & 10.1 — reusable across FLV / LV / TV)
    // =========================================================================
    package ArchitectureRoles {
        doc
        /* What: Item-independent EGAS architectural role definitions (`FunctionController`, `MonitoringModule`, `Level1FunctionUnit`, `Level2MonitorUnit`, `Level3MonitorSoftware`, `IndependentShutdownPath`) and semantic metadata tags.
         * Why: Embeds EGAS 3-level role semantics directly into SysML v2 part typing so logical components carry verifiable `monitoringLevel` and `asil` attributes.
         * Links: Used to type ECU logical components (`LC-01`–`06`) in `02_EgasArch_Lwb_Logical`.
         * Limitations: Defines logical/functional monitoring roles only; physical MCU/ASIC hardware separation and MPU configuration are modeled in `04_Physical`.
         */
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis
                ::AsilAllocatedComponent;
        private import MonitoringLevels::MonitoringLevel;

        abstract part def FunctionController :> AsilAllocatedComponent {
            doc
            /* What: Abstract main processing unit (FC) hosting Level 1 functional software, Level 2 functional monitoring software, and Level 3 monitoring software (`L3_SW`).
             * Why: Distinguishes the supervised primary controller from the physically independent `MonitoringModule` (`L3_MM`).
             * Links: Conceptual counterpart to the ECU main microcontroller (`mcu`) in `01_egasarch_Tv_hardware`.
             * Tooling: Supports architectural queries checking that `FunctionController` and `MonitoringModule` reside on separate hardware/power/clock domains.
             * Limitations: Does not model internal core partitioning or MPU memory protection attributes directly.
             */
        }

        abstract part def MonitoringModule :> AsilAllocatedComponent {
            doc
            /* What: Abstract physically independent hardware monitoring module (`L3_MM`, e.g., watchdog ASIC or secondary controller) supervising the Function Controller via Q&A and driving an independent shutoff path (EGAS v6.0 Sec. 10.1.5).
             * Why: Enforces hardware-level independence required to mitigate common-cause ECU failures (`ccfSharedEcu`).
             * Links: Types `l3Monitor` (`LC-06`) in `02_EgasArch_Lwb_Logical`, deployed onto `l3Asic` in `03_egasArch_Tv_Deployment`.
             * Tooling: Anchor type for L3 physical-independence checks in `VER-ARCH-02`.
             * Limitations: Power and clock domain independence must be proven in the Technical Viewpoint (`EgasComputingResource`).
             */
        }

        abstract part def Level1FunctionUnit :> AsilAllocatedComponent {
            doc
            /* What: Abstract Level 1 functional component executing nominal control, I/O component diagnostics, and fault reaction commands (EGAS v6.0 Sec. 10.1.1).
             * Why: Clearly identifies supervised L1 components that must remain isolated from L2 monitoring paths (`indepL2FromL1`).
             * Links: Types `l1InputDiagnostics` (`LC-01`) and `l1Control` (`LC-02`) in `02_EgasArch_Lwb_Logical`.
             * Tooling: Sets `monitoringLevel = L1` by default for automated L1-vs-L2 FFI separation checks.
             * Limitations: Does not separate QM nominal sub-functions from ASIL-rated L1 diagnostics unless further decomposed.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L1;
        }

        abstract part def Level2MonitorUnit :> AsilAllocatedComponent {
            doc
            /* What: Abstract Level 2 central functional monitoring unit independently verifying Level 1 behavior and triggering safe-state reactions upon confirmed fault (EGAS v6.0 Sec. 9, 10.1.3).
             * Why: Identifies independent functional monitoring and reaction components that form the core P1 safety path.
             * Links: Types `l2Monitor` (`LC-03`) and `l2Reaction` (`LC-04`) in `02_EgasArch_Lwb_Logical`; refined by `l2MonitorSud` in Layer 1.
             * Tooling: Sets `monitoringLevel = L2` by default for L1-vs-L2 FFI audits and `VW-04-2`/`VW-04-3` views.
             * Limitations: Sharing the same MCU as L1 requires MPU spatial/temporal partitioning verified in `04_Physical` and `VER-ARCH-02`.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L2;
        }

        abstract part def Level3MonitorSoftware :> AsilAllocatedComponent {
            doc
            /* What: Abstract Level 3 monitoring software (`L3_SW`) executing on the Function Controller to compute Q&A test-path partial results and verify `L3_MM` integrity (EGAS v6.0 Sec. 10.1.5).
             * Why: Distinguishes the on-MCU Q&A responder role from both L1 nominal control and the external `MonitoringModule` (`L3_MM`).
             * Links: Available as a standalone part type; in the current EGAS model, `L3_SW` Q&A answering (`UF-09`/`FN-20`) is hosted inside `l1Control` (`LC-02`).
             * Limitations: Cannot independently guarantee shut-off if the host MCU locks up; relies on `MonitoringModule` timeout/error counter.
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
        }

        abstract part def IndependentShutdownPath :> AsilAllocatedComponent {
            doc
            /* What: Abstract independent actuator output-stage shutoff path operable by L2/FC or `L3_MM` and cyclically verified via shutoff path test (EGAS v6.0 Sec. 10.1.5.8).
             * Why: Represents the physical/logical hardware override path that unconditionally removes propulsion power regardless of L1 software faults.
             * Links: Conceptual pattern realized by `l2Output` (LV) and `powerStage` / `HardwiredShutOffLine` (TV).
             * Limitations: Does not model electrical AND-gate circuit topology or pre-start shutoff-path test sequencing directly.
             */
        }

        // Semantic metadata tags for concise annotation in Functional/Logical/Technical views
        abstract part level1Unit : Level1FunctionUnit [*];
        abstract part level2Unit : Level2MonitorUnit [*];
        abstract part level3SwUnit : Level3MonitorSoftware [*];
        abstract part monitoringModuleUnit : MonitoringModule [*];
        abstract part shutdownPathUnit : IndependentShutdownPath [*];

        metadata def <egasL1> Level1Metadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#egasL1` typing a `PartUsage` as a `Level1FunctionUnit`.
             * Role: Concise stereotype alternative to explicit `: Level1FunctionUnit` typing.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level1Unit meta SysML::Usage;
        }

        metadata def <egasL2> Level2Metadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#egasL2` typing a `PartUsage` as a `Level2MonitorUnit`.
             * Role: Concise stereotype alternative to explicit `: Level2MonitorUnit` typing.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level2Unit meta SysML::Usage;
        }

        metadata def <egasL3Sw> Level3SwMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#egasL3Sw` typing a `PartUsage` as a `Level3MonitorSoftware`.
             * Role: Marks Function-Controller-hosted `L3_SW` units when modeled as separate parts.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level3SwUnit meta SysML::Usage;
        }

        metadata def <egasL3Mm> Level3MmMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#egasL3Mm` typing a `PartUsage` as a `MonitoringModule` (`L3_MM`).
             * Role: Marks physically independent Level 3 hardware monitoring modules.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = monitoringModuleUnit meta SysML::Usage;
        }

        metadata def <egasShutoff> IndependentShutdownPathMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#egasShutoff` typing a `PartUsage` as an `IndependentShutdownPath`.
             * Role: Marks independent actuator output-stage shutoff path elements.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = shutdownPathUnit meta SysML::Usage;
        }
    } // package ArchitectureRoles

    // =========================================================================
    // 3. ControllerMonitoring: Level 3 Q&A Protocol, Test Paths & Reactions
    //    (EGAS v6.0 Section 10.1.5)
    // =========================================================================
    package ControllerMonitoring {
        doc
        /* What: Reusable EGAS Level 3 Question-and-Answer (Q&A) controller monitoring protocol items, port interface, test-path taxonomy, and protocol configuration metadata (EGAS v6.0 Sec. 10.1.5).
         * Why: Keeps the standardized L3 Q&A supervision loop reusable across any EGAS-compliant ECU model instead of redefining it per project.
         * Links: Imported by `01_Fbb_Function`, `02_Fwb_Function`, `02_Lwb_Logical`, and `04_Lwb_Behavior` (`L3MonitorStateMachine`).
         * Limitations: Abstracts cryptographic/arithmetic Q&A seed-key algorithms and SPI bit-level framing.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;

        enum def L3TestPathKind {
            doc
            /* What: Diagnostic test paths verified under EGAS Level 3 controller monitoring (`programFlowCheck`, `commandSetTest`, `adcTest`, `ramRomCyclicTest`, `shutoffPathTest`).
             * Role: Enumerates EGAS v6.0 Sec. 10.1.5 test coverage categories combined into Q&A partial results.
             * Limitations: Taxonomy only; individual test-path execution schedules are not modeled here.
             */
            enum programFlowCheck;
            enum commandSetTest;
            enum adcTest;
            enum ramRomCyclicTest;
            enum shutoffPathTest;
        }

        enum def L3FaultReactionKind {
            doc
            /* What: Escalation actions executed by `L3_MM` or `L3_SW` as the Q&A error counter progresses (`incrementErrorCounter`, `disableOutputStages`, `triggerControlledReset`, `permanentShutoffLockout`).
             * Role: Categorizes staged Level 3 error-counter reactions (EGAS v6.0 Sec. 10.1.5).
             * Limitations: Does not prescribe exact counter thresholds for each escalation step; those are project catalog parameters.
             */
            enum incrementErrorCounter;
            enum disableOutputStages;
            enum triggerControlledReset;
            enum permanentShutoffLockout;
        }

        item def QnaQuestion {
            doc
            /* What: Cyclic challenge payload transmitted from `L3_MM` to `L3_SW` carrying `questionId` and current `errorCounterStatus`.
             * Why: Models the standardized Level 3 supervision stimulus across FV flows and LV ports.
             * Links: Sent by `UF-08` (`controllerMonitoring`) / `l3Monitor` to `UF-09` (`qnaAnswering`) / `l1Control`.
             * Tooling: Typed payload for `QnaCommunicationPort` and `l3QnaChannel`.
             * Limitations: Abstracts bit width, SPI checksum, and challenge-table lookup structure.
             */
            attribute questionId : Integer;
            attribute errorCounterStatus : Integer;
        }

        item def QnaAnswer {
            doc
            /* What: Combined numerical diagnostic response returned from `L3_SW` to `L3_MM`, including `isIntentionalFaultCheck` for periodic `L3_MM` self-testing.
             * Why: Models the return channel allowing `L3_MM` to detect CPU instruction, program-flow, or hang faults within `l3Fdti`.
             * Links: Produced by `UF-09` (`qnaAnswering`) / `l1Control` and evaluated by `L3MonitorStateMachine` in `04_Lwb_Behavior`.
             * Tooling: Input trigger for `L3MonitorStateMachine` fault-counting transitions in Stateflow (`VW-10`).
             * Limitations: Does not encode the exact arithmetic formula combining individual test-path partial results.
             */
            attribute combinedTestResult : Integer;
            attribute isIntentionalFaultCheck : Boolean default false;
        }

        port def QnaCommunicationPort {
            doc
            /* What: Bidirectional Q&A interface between `L3_MM` (provider: `out question`, `in answer`) and `L3_SW` (conjugated `~QnaCommunicationPort` on the Function Controller).
             * Why: Enforces directional port symmetry across the L3 supervision boundary in LV models.
             * Links: Connects `l3Monitor.qnaPort` to `l1Control.qnaPartnerPort` via `l3QnaChannel`, deployed onto `spiQnaBus`.
             * Tooling: Verified for port-direction consistency by SysIDE and mapped to SPI transport delay in TV.
             * Limitations: Logical message interface only; physical SPI clock, chip-select, and timing jitter live in `01_egasarch_Tv_hardware`.
             */
            out item question : QnaQuestion;
            in item answer : QnaAnswer;
        }

        metadata def QnaProtocolConfig {
            doc
            /* What: Metadata specifying normative Level 3 Q&A supervision bounds (`maxIterationPeriod`, `minQuestionCount`; EGAS v6.0 Sec. 10.1.5).
             * Why: Allows attaching EGAS Q&A protocol constraints directly to monitoring modules or channels.
             * Links: Complements `EgasArch_Common_Catalog_EgasStandard` (`qnaCycleMax`, `qnaQuestionCountMin`).
             * Limitations: Descriptive configuration metadata; runtime compliance is verified by `VER-ARCH-01` and `SYSR-04`.
             */
            attribute maxIterationPeriod : DurationValue;
            attribute minQuestionCount : Integer;
        }
    } // package ControllerMonitoring

    // =========================================================================
    // 4. SafetyMechanisms: EGAS Specialization of ISO 26262 SafetyMechanism
    // =========================================================================
    package SafetyMechanisms {
        doc
        /* What: EGAS-specific specialization of ISO 26262 `SafetyMechanism` adding `monitoringLevel` (L1/L2/L3) and item-independent `EgasMechanismCategory`.
         * Why: Bridges domain-independent ISO 26262 mechanism types (`MechanismKind`) to EGAS v6.0 architectural mechanism categories without coupling to project-specific fault modes.
         * Links: Extended by `EgasItemSafetyMechanism` in `EgasArch_Common_Metadata` to bind project `FaultModeKind`.
         * Limitations: Does not prescribe diagnostic coverage percentages or FMEDA fault-metric allocations.
         */
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::SafetyMechanism;
        private import MonitoringLevels::MonitoringLevel;

        enum def EgasMechanismCategory {
            doc
            /* What: Item-independent EGAS safety mechanism architectural categories across Levels 1, 2, and 3 (EGAS v6.0 Sec. 9 & 10.1).
             * Role: Provides finer EGAS-specific classification (e.g., `qnaControllerMonitoring`, `independentShutoffPath`) alongside generic ISO 26262 `MechanismKind`.
             * Limitations: Covers standardized EGAS v6.0 mechanism classes only; powertrain-specific diagnostics require project extensions.
             */
            enum signalRangeCheck;
            enum redundantSensorPlausibility;
            enum actuatorPlausibility;
            enum externalRequestProtection;
            enum continuousFunctionalMonitoring;
            enum qnaControllerMonitoring;
            enum independentShutoffPath;
            enum shutoffPathSelfTest;
            enum adcSelfTest;
            enum memoryIntegrityTest;
        }

        metadata def EgasSafetyMechanism :> SafetyMechanism {
            doc
            /* What: EGAS 3-level specialization of ISO 26262 `SafetyMechanism` binding each mechanism to its `monitoringLevel` (`L1`/`L2`/`L3`) and optional `egasCategory`.
             * Why: Allows automated safety audits to slice mechanisms simultaneously by ISO 26262 `kind`/`scope` and EGAS monitoring level.
             * Links: Specialized by `EgasItemSafetyMechanism` in `EgasArch_Common_Metadata`, which tags all 22 active SM elements across LV and TV.
             * Tooling: Consumed by `VW-08` Safety Mechanism Catalog Matrix and reasoner coverage queries.
             * Limitations: Keeps `targetFaultModes` as strings from `SafetyMechanism`; strongly-typed fault enums must be added by project specializations.
             */
            attribute monitoringLevel : MonitoringLevel;
            attribute egasCategory : EgasMechanismCategory [0..1];
        }
    } // package SafetyMechanisms
} // library package EgasSemanticLibrary
