library package EgasSemanticLibrary {
    doc
    /* Item-independent EGAS 3-Level Safety Monitoring Architecture SysML v2 Semantic Library.
     * Grounded in "Standardized E-Gas Monitoring Concept" (Version 6.0), capturing strictly
     * the reusable safety monitoring architecture pattern (3-Level Monitoring, Function Controller
     * vs. physically independent Monitoring Module, Level 3 Q&A communication, independent
     * shutoff path, and EGAS-classified safety mechanisms) without coupling to any specific
     * vehicle item, powertrain type, sensor/actuator hardware, or project-specific safe states.
     *
     * Dependency:
     *   - Extends `FunctionalSafetySemanticLibrary` (`SafetyMechanism`, `AsilAllocatedComponent`).
     *
     * Usage:
     *   - Import everything:  `private import EgasSemanticLibrary::*;`
     *   - Import selectively: `private import EgasSemanticLibrary::MonitoringLevels::*;`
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
        enum def MonitoringLevel {
            doc
            /* Standardized EGAS 3-Level Monitoring Concept hierarchy (EGAS v6.0 Sec. 10.1.1):
             *   - L1: Function Level (nominal control functions, I/O diagnostics, reaction execution)
             *   - L2: Function Monitoring Level (independent continuous monitoring of L1 functions)
             *   - L3: Controller Monitoring Level (independent HW/SW execution monitoring via Q&A)
             */
            enum L1;
            enum L2;
            enum L3;
        }

        enum def EgasFaultConfirmationState {
            doc
            /* EGAS fault debouncing classification before reaction activation
             * (EGAS v6.0 Sec. 5, EGAS_e-47 ~ EGAS_e-48).
             */
            enum faultFree;
            enum assumedDefected;
            enum confirmedDefected;
        }

        enum def EgasErrorMultiplicityKind {
            doc
            /* EGAS error multiplicity definitions for fault tolerance analysis
             * (EGAS v6.0 Sec. 3, EGAS_e-18 ~ EGAS_e-21).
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
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis
                ::AsilAllocatedComponent;
        private import MonitoringLevels::MonitoringLevel;

        abstract part def FunctionController :> AsilAllocatedComponent {
            doc
            /* Main processing unit (FC) hosting Level 1 functional software, Level 2
             * functional monitoring software, and Level 3 monitoring software (L3_SW).
             */
        }

        abstract part def MonitoringModule :> AsilAllocatedComponent {
            doc
            /* Physically independent hardware monitoring module (L3_MM, e.g., ASIC or
             * secondary controller) with a separate clock source, supervising the Function
             * Controller via Q&A and driving an independent shutoff path (EGAS v6.0 Sec. 10.1.5).
             */
        }

        abstract part def Level1FunctionUnit :> AsilAllocatedComponent {
            doc
            /* Level 1 functional software/component unit executing nominal control,
             * component diagnostics, and fault reaction commands (EGAS v6.0 Sec. 10.1.1).
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L1;
        }

        abstract part def Level2MonitorUnit :> AsilAllocatedComponent {
            doc
            /* Level 2 central functional monitoring unit independently verifying Level 1
             * behavior and triggering safe-state reactions upon confirmed fault (Sec. 9, 10.1.3).
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L2;
        }

        abstract part def Level3MonitorSoftware :> AsilAllocatedComponent {
            doc
            /* Level 3 monitoring software (L3_SW) executing on the Function Controller,
             * computing test-path partial results and checking L3_MM integrity (Sec. 10.1.5).
             */
            attribute monitoringLevel : MonitoringLevel default MonitoringLevel::L3;
        }

        abstract part def IndependentShutdownPath :> AsilAllocatedComponent {
            doc
            /* Independent actuator output-stage shutoff path operable by L2/FC or L3_MM
             * and cyclically verified via shutoff path test (EGAS v6.0 Sec. 10.1.5.8).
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
            /* Semantic metadata tag `#egasL1` typing a PartUsage as a Level1FunctionUnit. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level1Unit meta SysML::Usage;
        }

        metadata def <egasL2> Level2Metadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#egasL2` typing a PartUsage as a Level2MonitorUnit. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level2Unit meta SysML::Usage;
        }

        metadata def <egasL3Sw> Level3SwMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#egasL3Sw` typing a PartUsage as a Level3MonitorSoftware. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = level3SwUnit meta SysML::Usage;
        }

        metadata def <egasL3Mm> Level3MmMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#egasL3Mm` typing a PartUsage as a MonitoringModule (L3_MM). */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = monitoringModuleUnit meta SysML::Usage;
        }

        metadata def <egasShutoff> IndependentShutdownPathMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#egasShutoff` typing a PartUsage as an IndependentShutdownPath. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = shutdownPathUnit meta SysML::Usage;
        }
    } // package ArchitectureRoles

    // =========================================================================
    // 3. ControllerMonitoring: Level 3 Q&A Protocol, Test Paths & Reactions
    //    (EGAS v6.0 Section 10.1.5)
    // =========================================================================
    package ControllerMonitoring {
        private import ScalarValues::*;
        private import ISQ::DurationValue;

        enum def L3TestPathKind {
            doc
            /* Independent diagnostic test paths verified under EGAS Level 3 controller
             * monitoring (EGAS v6.0 Sec. 10.1.5.3, 10.1.5.8, 10.1.5.9).
             */
            enum programFlowCheck;
            enum commandSetTest;
            enum adcTest;
            enum ramRomCyclicTest;
            enum shutoffPathTest;
        }

        enum def L3FaultReactionKind {
            doc
            /* Escalation actions performed by L3_MM or L3_SW upon Q&A error counter progression
             * (EGAS v6.0 Sec. 10.1.5.1, 10.1.5.10, 10.1.5.11).
             */
            enum incrementErrorCounter;
            enum disableOutputStages;
            enum triggerControlledReset;
            enum permanentShutoffLockout;
        }

        item def QnaQuestion {
            doc
            /* Cyclic challenge transmitted from L3_MM to L3_SW in the Function Controller,
             * carrying the question identifier and current L3_MM error counter status.
             */
            attribute questionId : Integer;
            attribute errorCounterStatus : Integer;
        }

        item def QnaAnswer {
            doc
            /* Combined numerical test result returned from L3_SW to L3_MM, including an
             * optional flag for periodic intentional wrong answers used to test L3_MM.
             */
            attribute combinedTestResult : Integer;
            attribute isIntentionalFaultCheck : Boolean default false;
        }

        port def QnaCommunicationPort {
            doc
            /* Bidirectional question/answer interface between L3_MM (provider) and L3_SW
             * (conjugated `~QnaCommunicationPort` on the Function Controller).
             */
            out item question : QnaQuestion;
            in item answer : QnaAnswer;
        }

        metadata def QnaProtocolConfig {
            doc
            /* Normative timing and diversity parameters of the Level 3 Q&A supervision loop
             * (EGAS v6.0 Sec. 10.1.5: iteration period <= 80 ms, >= 10 distinct questions).
             */
            attribute maxIterationPeriod : DurationValue;
            attribute minQuestionCount : Integer;
        }
    } // package ControllerMonitoring

    // =========================================================================
    // 4. SafetyMechanisms: EGAS Specialization of ISO 26262 SafetyMechanism
    // =========================================================================
    package SafetyMechanisms {
        private import FunctionalSafetySemanticLibrary::ArchitectureAndAnalysis::SafetyMechanism;
        private import MonitoringLevels::MonitoringLevel;

        enum def EgasMechanismCategory {
            doc
            /* Item-independent EGAS safety mechanism architectural categories
             * across Levels 1, 2, and 3 (EGAS v6.0 Sec. 9 & 10.1).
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
            /* EGAS 3-level monitoring specialization of ISO 26262 `SafetyMechanism`.
             * Classifies each safety mechanism by its EGAS monitoring level (L1/L2/L3)
             * and optional item-independent EGAS mechanism category.
             * Project models may further specialize this metadata to bind project-specific
             * fault mode enumerations.
             */
            attribute monitoringLevel : MonitoringLevel;
            attribute egasCategory : EgasMechanismCategory [0..1];
        }
    } // package SafetyMechanisms
} // library package EgasSemanticLibrary
