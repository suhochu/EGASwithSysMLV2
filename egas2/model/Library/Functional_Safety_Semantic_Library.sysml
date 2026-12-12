library package FunctionalSafetySemanticLibrary {
    doc
    /* What: Domain-independent ISO 26262 Functional Safety SysML v2 Semantic Library covering classifications, HARA/Safety Goals, Safety Requirements (FSR/TSR/SSR/HSR), Fault Ontology, Timing Constraints, Safety Mechanisms, and Dependent Failure Analysis (CCF/FFI).
     * Why: Provides a reusable, strongly-typed ISO 26262 metamodel decoupled from any specific vehicle item, powertrain, or monitoring architecture.
     * Traceability: Extended by `EgasSemanticLibrary` and imported across `00_Common`, `01_Requirements`, `03_Logical`, `04_Physical`, and `05_VandV`.
     * Tooling: Supplies formal types and stereotypes (`#hara`, `#sg`, `#fsr`, `#tsr`, `#safeUC`, `#MitigatesFault`, `FdtiConstraint`/`FrtiConstraint`/`FttiConstraint`, `<CCF>`, `<FFI>`) evaluated by SysML v2 reasoners (`VW-12`) and ISO 26262 audit matrices (`VW-06`–`VW-09`, `VW-13`).
     * Limitations: Models qualitative/structural ISO 26262 artifacts and deterministic timing inequalities only; quantitative hardware reliability metrics (SPFM, LFM, PMHF, FIT, DC) are out of scope.
     */
    public import Types::*;
    public import HARA::*;
    public import SafetyRequirements::*;
    public import FaultOntology::*;
    public import TimingAndTemplates::*;
    public import ArchitectureAndAnalysis::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. Types: ISO 26262 Core Classifications & Abstract Safe State
    // =========================================================================
    package Types {
        doc
        /* What: Core ISO 26262 enumerations (ASIL, HARA S/E/C, fault/mechanism/reaction taxonomies) and the abstract `SafeState` base type.
         * Why: Eliminates fragile string literals across safety models so reasoners and views can perform type-safe classification checks.
         * Links: Imported throughout `FunctionalSafetySemanticLibrary`, `EgasSemanticLibrary`, and all EGAS architecture layers.
         * Limitations: Covers domain-independent ISO 26262 categories; project-specific fault modes and concrete safe states must be defined in project packages.
         */

        enum def AsilLevel {
            doc
            /* What: ISO 26262-3 Automotive Safety Integrity Level (`QM`, `A`, `B`, `C`, `D`).
             * Role: Types safety goals, safety requirements, hardware capabilities, and ASIL-allocated components.
             * Limitations: Does not encode ASIL decomposition notation (e.g., `B(D)`) directly; decomposition origin is tracked separately via `AsilOrigin`.
             */
            enum QM;
            enum A;
            enum B;
            enum C;
            enum D;
        }

        enum def SeverityClass {
            doc
            /* What: ISO 26262-3 HARA Severity classification (`S0` no injuries through `S3` life-threatening/fatal).
             * Role: Input tuple element of `SecRating` for HARA ASIL determination.
             * Limitations: Qualitative class only; AIS injury mapping is external to the model.
             */
            enum S0;
            enum S1;
            enum S2;
            enum S3;
        }

        enum def ExposureClass {
            doc
            /* What: ISO 26262-3 HARA Probability of Exposure classification (`E0` incredible through `E4` high probability).
             * Role: Input tuple element of `SecRating` for HARA ASIL determination.
             * Limitations: Does not store operational-situation duration percentages.
             */
            enum E0;
            enum E1;
            enum E2;
            enum E3;
            enum E4;
        }

        enum def ControllabilityClass {
            doc
            /* What: ISO 26262-3 HARA Controllability classification (`C0` controllable in general through `C3` difficult/uncontrollable).
             * Role: Input tuple element of `SecRating` for HARA ASIL determination.
             * Limitations: Assumes typical driver capability per ISO 26262-3 without modeling specific driver demographics.
             */
            enum C0;
            enum C1;
            enum C2;
            enum C3;
        }

        enum def SafetyRequirementLevel {
            doc
            /* What: ISO 26262 V-Model safety requirement hierarchy levels (`FSR`, `TSR`, `SSR`, `HSR`).
             * Role: Classifies safety requirements across Parts 3, 4, 5, and 6 of ISO 26262.
             * Limitations: Informational enum; concrete typing is enforced via `#fsr`, `#tsr`, `#ssr`, `#hsr`.
             */
            enum FSR; // Functional Safety Requirement (Part 3)
            enum TSR; // Technical Safety Requirement (Part 4)
            enum SSR; // Software Safety Requirement (Part 6)
            enum HSR; // Hardware Safety Requirement (Part 5)
        }

        enum def AsilOrigin {
            doc
            /* What: ISO 26262-9 ASIL assignment origin (`inherited` vs. `decomposed`).
             * Role: Tracks whether an element's ASIL is directly inherited or reduced via ASIL decomposition.
             * Limitations: Does not automatically verify independence requirements when `decomposed` is selected.
             */
            enum inherited;
            enum decomposed;
        }

        enum def FaultClass {
            doc
            /* What: ISO 26262-5 fault classification (`singlePoint`, `residual`, `dualPointDetected`, `dualPointLatent`, `safe`).
             * Role: Classifies `SafetyFault` instances for FMEDA and fault-coverage reasoning.
             * Limitations: Static classification; does not compute quantitative diagnostic coverage percentages.
             */
            enum singlePoint;
            enum residual;
            enum dualPointDetected;
            enum dualPointLatent;
            enum safe;
        }

        enum def DefectState {
            doc
            /* What: Generic fault confirmation state during debouncing (`assumed` vs. `confirmed`).
             * Role: Distinguishes transient fault suspicion from confirmed fault triggering safety reactions.
             * Limitations: Binary state; EGAS-specific 3-state debouncing (`faultFree`/`assumedDefected`/`confirmedDefected`) is defined in `EgasSemanticLibrary`.
             */
            enum assumed;
            enum confirmed;
        }

        enum def MechanismKind {
            doc
            /* What: Domain-independent ISO 26262 safety mechanism categories (`plausibility`, `monitor`, `watchdog`, `redundancy`, `hardwareShutOff`, `selfTest`).
             * Role: Classifies `@SafetyMechanism` elements cleanly without leaking item-specific protocol names (e.g., Q&A maps to `watchdog` here and `qnaControllerMonitoring` in `EgasSemanticLibrary`).
             * Limitations: Coarse-grained taxonomy; protocol-specific variants belong in domain specializations.
             */
            enum plausibility;
            enum monitor;
            enum watchdog;
            enum redundancy;
            enum hardwareShutOff;
            enum selfTest;
        }

        enum def ReactionKind {
            doc
            /* What: Domain-independent fault reaction categories (`degradedOperation`, `limpHome`, `safeShutOff`, `softwareReset`, `hardwareReset`).
             * Role: Classifies how a system transitions toward a `SafeState` upon fault confirmation.
             * Limitations: Does not encode latching duration or driver-cycle recovery rules.
             */
            enum degradedOperation;
            enum limpHome;
            enum safeShutOff;
            enum softwareReset;
            enum hardwareReset;
        }

        enum def SmScopeKind {
            doc
            /* What: Role of a safety mechanism element along the fault-handling chain (`detection`, `reaction`, `endToEnd`).
             * Role: Distinguishes individual sensor/bus/task elements from complete end-to-end safety mechanism chains (`LSM`/`PSM`).
             * Limitations: Does not separate fault indication/warning from physical actuation reaction.
             */
            enum detection;
            enum reaction;
            enum endToEnd;
        }

        enum def SmElementKind {
            doc
            /* What: Architectural realization type of a safety mechanism element (`hwElement`, `swTask`, `physicalPort`, `physicalChannel`, `logicalChain`, `deploymentChain`).
             * Role: Enables `VW-08` catalog matrices to group heterogeneous SysML v2 elements tagged with `@SafetyMechanism`.
             * Limitations: Must be kept consistent manually with the annotated SysML v2 metaclass.
             */
            enum hwElement;
            enum swTask;
            enum physicalPort;
            enum physicalChannel;
            enum logicalChain;
            enum deploymentChain;
        }

        enum def SmAbstractionLevel {
            doc
            /* What: Architecture abstraction level of a safety mechanism element (`logical`, `physical`, `deployment`).
             * Role: Separates LV chains (`LSM-*`), TV hardware/task/channel primitives (`SM-*`), and TV deployment chains (`PSM-*`).
             * Limitations: Does not include functional-viewpoint (FV) abstraction level.
             */
            enum logical;
            enum physical;
            enum deployment;
        }

        abstract state def SafeState {
            doc
            /* What: ISO 26262-1 abstract Safe State base definition representing an operating mode without an unreasonable level of risk.
             * Why: Allows Safety Goals, FSRs, TSRs, and Safety Mechanisms in the library to reference `SafeState` strongly without coupling to project-specific state names.
             * Links: Specialized in `02_4_EgasArch_Ctx_Context` by `TorqueLimited`, `FuelCutOff`, and `FullCutOff`.
             * Tooling: Supports type-safe target safe-state verification across requirements, logical/physical SMs, and V&V cases.
             * Limitations: Does not enforce monotonic severity ordering across concrete safe-state specializations; escalation order is modeled in behavior state machines.
             */
        }
    } // package Types

    // =========================================================================
    // 2. HARA: Hazard Analysis, Risk Assessment & Safety Goals (Part 3 Clause 6)
    // =========================================================================
    package HARA {
        doc
        /* What: ISO 26262-3 Clause 6 HARA (`SecRating`, `HazardousEvent`) and top-level `SafetyGoal` definitions with `#hara` and `#sg` stereotypes.
         * Why: Captures hazard risk determination and safety goal targets as queryable first-class model elements.
         * Links: Instantiated in `01_Requirements/02_3_EgasArch_Safety_Goal` (`haraSz01`–`04`, `sg01`).
         * Limitations: Does not auto-compute `asil` from `SecRating` via ISO 26262-3 Table 4 lookup logic; consistency must be verified by review or external reasoner rules.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;

        attribute def SecRating {
            doc
            /* What: ISO 26262-3 HARA Severity / Exposure / Controllability risk tuple.
             * Role: Documents the rationale behind a `HazardousEvent`'s assigned `AsilLevel`.
             * Limitations: Does not embed the ISO 26262-3 Table 4 calculation function.
             */
            attribute severity : SeverityClass;
            attribute exposure : ExposureClass;
            attribute controllability : ControllabilityClass;
        }

        item def HazardousEvent {
            doc
            /* What: First-class ISO 26262-3 HARA entry binding a `hazard` description, resulting `asil`, optional `SecRating`, and optional `exclusionReason`.
             * Why: Preserves both safety-relevant hazards (`SG-01` source) and explicitly excluded QM hazards (`haraSz02`–`04`) for audit completeness.
             * Links: Typed via `#hara` in `02_3_EgasArch_Safety_Goal` and referenced by `SafetyGoal.hazardousEvent`.
             * Tooling: Exposed in safety concept audits to confirm every identified hazard is either covered by a Safety Goal or justified as excluded.
             * Limitations: Operational driving scenarios (e.g., highway vs. urban) are not decomposed as separate attributes inside `HazardousEvent`.
             */
            attribute hazard : String [1];
            attribute asil : AsilLevel [1];
            attribute rating : SecRating [0..1];
            attribute exclusionReason : String [0..1];
        }

        requirement def SafetyGoal {
            doc
            /* What: Top-level ISO 26262-3 Safety Goal requirement carrying `safetyGoalId`, `ftti`, `asil`, source `hazardousEvent`, and valid `safeState`s.
             * Why: Serves as the authoritative root of the functional safety concept, timing budget (FTTI), and validation scope.
             * Links: Typed via `#sg` in `02_3_EgasArch_Safety_Goal`; refined by `#fsr` requirements and validated in `05_1_EgasArch_Validation`.
             * Tooling: Anchors `VW-06` safety trace matrices, `VW-07` fault violation endpoints, and `VW-13` V-Model validation coverage.
             * Limitations: Assumes a single scalar `ftti` per Safety Goal rather than operating-mode-dependent FTTI tables.
             */
            attribute safetyGoalId : String [1];
            attribute ftti : DurationValue;
            attribute asil : AsilLevel;
            item hazardousEvent : HazardousEvent [1];
            ref state safeState : SafeState [1..*];
        }

        // Abstract usages & SemanticMetadata stereotypes (#hara, #sg)
        abstract item hazardousEvent : HazardousEvent [*];
        abstract requirement safetyGoal : SafetyGoal [*];

        metadata def <hara> HazardousEventMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#hara` typing an `ItemUsage` as a `HazardousEvent`.
             * Role: Marks HARA entries for safety-case traceability and exclusion audits.
             * Limitations: Restricted to `SysML::ItemUsage`.
             */
            :> annotatedElement : SysML::ItemUsage;
            :>> baseType = hazardousEvent meta SysML::Usage;
        }

        metadata def <sg> SafetyGoalMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#sg` typing a `RequirementUsage` as a `SafetyGoal`.
             * Role: Marks top-level ISO 26262 Safety Goals for derivation and validation queries.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = safetyGoal meta SysML::Usage;
        }
    } // package HARA

    // =========================================================================
    // 3. SafetyRequirements: FSC (FSR, Part 3 Cl.7) & TSC (TSR, Part 4)
    // =========================================================================
    package SafetyRequirements {
        doc
        /* What: ISO 26262 V-Model safety requirement hierarchy (`FSR`, `TSR`, `SSR`, `HSR`) and semantic stereotypes (`#fsr`, `#tsr`, `#ssr`, `#hsr`).
         * Why: Enforces typed upward traceability (HSR/SSR → TSR → FSR → SafetyGoal) alongside ASIL inheritance and optional FTTI/safe-state allocation.
         * Links: Used via `#fsr` in `03_2_EgasArch_Shr_Fsr` and `#tsr` in `04_1_EgasArch_Sysr_Requirement` and `04_2_EgasArch_Sysr_L2Monitor`.
         * Limitations: `SoftwareSafetyRequirement` and `HardwareSafetyRequirement` are provided for library completeness; the current EGAS model stops at Layer-1 TSR/SUD level.
         */
        private import SysML::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import HARA::SafetyGoal;

        requirement def FunctionalSafetyRequirement {
            doc
            /* What: ISO 26262-3 Functional Safety Requirement (FSR) derived from a `SafetyGoal`, carrying `asil`, `asilOrigin`, optional `ftti`, and `safeState`.
             * Why: Translates top-level Safety Goals into architectural safety measures allocated to preliminary system elements (Pedal, ECU, ThrottleValve).
             * Links: Typed via `#fsr` in `03_2_EgasArch_Shr_Fsr`; refined into `#tsr` requirements and verified in `05_2_EgasArch_Verification`.
             * Tooling: Forms the second tier of `VW-06` derivation matrices and `VW-13` V-Model verification coverage.
             * Limitations: Does not embed formal `assume`/`require` predicates; quantitative constraints are added at the TSR level.
             */
            ref requirement safetyGoal : SafetyGoal [1];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def TechnicalSafetyRequirement {
            doc
            /* What: ISO 26262-4 Technical Safety Requirement (TSR) refining one or more FSRs into verifiable technical behavior, timing, or interface constraints.
             * Why: Bridges the Functional Safety Concept to logical/technical architecture design and executable verification cases.
             * Links: Typed via `#tsr` in `04_1_EgasArch_Sysr_Requirement` and `04_2_EgasArch_Sysr_L2Monitor`; specialized by `FttiSafetyReactionRequirementTemplate`.
             * Tooling: Verified by `VER-SM01`–`05` and satisfied by `logicalEgasWb` / `l2MonitorSud` elements.
             * Limitations: Covers system/subsystem TSRs; detailed C-code or schematic-level constraints require SSR/HSR refinement.
             */
            ref requirement functionalSafetyRequirement : FunctionalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def SoftwareSafetyRequirement {
            doc
            /* What: ISO 26262-6 Software Safety Requirement (SSR) refining one or more TSRs for software-level design and unit/integration verification.
             * Why: Completes the ISO 26262 requirement metamodel for downstream software engineering phases.
             * Links: References parent `TechnicalSafetyRequirement` usages; typed via `#ssr`.
             * Limitations: Not yet instantiated in the current EGAS system/SUD-level repository.
             */
            ref requirement technicalSafetyRequirement : TechnicalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def HardwareSafetyRequirement {
            doc
            /* What: ISO 26262-5 Hardware Safety Requirement (HSR) refining one or more TSRs for hardware architectural and metric verification.
             * Why: Completes the ISO 26262 requirement metamodel for downstream hardware engineering phases.
             * Links: References parent `TechnicalSafetyRequirement` usages; typed via `#hsr`.
             * Limitations: Not yet instantiated in the current EGAS repository; does not include hardware FIT/SPFM/LFM target attributes.
             */
            ref requirement technicalSafetyRequirement : TechnicalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        // Abstract usages & SemanticMetadata stereotypes (#fsr, #tsr, #ssr, #hsr)
        abstract requirement functionalSafetyRequirement : FunctionalSafetyRequirement [*];
        abstract requirement technicalSafetyRequirement : TechnicalSafetyRequirement [*];
        abstract requirement softwareSafetyRequirement : SoftwareSafetyRequirement [*];
        abstract requirement hardwareSafetyRequirement : HardwareSafetyRequirement [*];

        metadata def <fsr> FunctionalSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#fsr` typing a `RequirementUsage` as a `FunctionalSafetyRequirement`.
             * Role: Marks ISO 26262-3 FSR usages across requirements and traceability views.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = functionalSafetyRequirement meta SysML::Usage;
        }

        metadata def <tsr> TechnicalSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#tsr` typing a `RequirementUsage` as a `TechnicalSafetyRequirement`.
             * Role: Marks ISO 26262-4 TSR and Layer-1 SUD safety requirement usages.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = technicalSafetyRequirement meta SysML::Usage;
        }

        metadata def <ssr> SoftwareSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#ssr` typing a `RequirementUsage` as a `SoftwareSafetyRequirement`.
             * Role: Reserved stereotype for ISO 26262-6 software-level safety requirements.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = softwareSafetyRequirement meta SysML::Usage;
        }

        metadata def <hsr> HardwareSafetyRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#hsr` typing a `RequirementUsage` as a `HardwareSafetyRequirement`.
             * Role: Reserved stereotype for ISO 26262-5 hardware-level safety requirements.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = hardwareSafetyRequirement meta SysML::Usage;
        }
    } // package SafetyRequirements

    // =========================================================================
    // 4. FaultOntology: ISO 26262-1 Causal Chain (Decoupled Nodes & Connections)
    // =========================================================================
    package FaultOntology {
        doc
        /* What: ISO 26262-1 first-class causal fault ontology decoupling nodes (`SafetyFault`, `SafetyError`, `SafetyFailure`) from directed propagation connections (`FaultManifestation`, `ErrorPropagation`, `FailureViolation`) and `#MitigatesFault`.
         * Why: Supports N:M causal graphs required by both bottom-up FMEA and top-down FTA without embedding brittle upward references inside fault nodes.
         * Links: Instantiated in `00_Common/EgasArch_Common_Faults` and connected to `LSM-01`–`05` and `PSM-01`–`05` via `#MitigatesFault`.
         * Tooling: Forms the core ontology graph for `VW-07`, `VW-12`, and `VER-ARCH-02` 100% fault-coverage reasoning.
         * Limitations: Models qualitative causal reachability only; probabilistic cut-set calculation (FTA AND/OR gates with failure rates) is not encoded.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import Types::*;
        private import HARA::SafetyGoal;

        // Independent Causal Occurrence Definitions (zero mutual references)
        occurrence def SafetyFault {
            doc
            /* What: Root physical or logical defect represented as an independent occurrence (`faultMode`, `faultClass`, `isPermanent`, `causeDescription`).
             * Why: Serves as the leaf source of causal fault propagation and the target of `#MitigatesFault` coverage checks and fault-injection scenarios.
             * Links: Instantiated as `FLT-01`–`06` in `EgasArch_Common_Faults`; injected in `04_egasArch_Tv_Scenarios` and `05_2_EgasArch_Verification`.
             * Tooling: Reasoners verify every `SafetyFault` instance has at least one incoming `#MitigatesFault` link from a deployed `PSM`.
             * Limitations: Uses string `faultMode` at library level for domain independence; strong enum typing is added via project metadata (`FaultModeKind`).
             */
            attribute faultMode : String;
            attribute faultClass : FaultClass;
            attribute isPermanent : Boolean;
            attribute causeDescription : String;
        }

        occurrence def SafetyError {
            doc
            /* What: Internal abnormal condition (`errorState`) activated inside a system element by one or more `SafetyFault`s.
             * Why: Separates root defects from observable internal deviations so multiple faults can manifest through shared error conditions.
             * Links: Instantiated as `ERR-01`–`06` in `EgasArch_Common_Faults`, linked via `FaultManifestation` and `ErrorPropagation`.
             * Tooling: Intermediate node in `VW-07` causal propagation graphs.
             * Limitations: `errorState` is descriptive text; formal detection thresholds live in `Catalog_SafetyTargets` and scenario actions.
             */
            attribute errorState : String;
        }

        occurrence def SafetyFailure {
            doc
            /* What: Element or system boundary failure mode (`failureMode`) resulting from propagated internal `SafetyError`s.
             * Why: Bridges internal errors to external hazard/Safety Goal violations at the SoI boundary.
             * Links: Instantiated as `FAIL-01`–`03` in `EgasArch_Common_Faults` and connected to `sg01` via `FailureViolation`.
             * Tooling: Referenced by `val-Sg-01` (`preventedFailures`) and `VW-07`.
             * Limitations: Does not quantify failure severity or exposure directly; those live on `HazardousEvent`.
             */
            attribute failureMode : String;
        }

        // Decoupled Causal Propagation Connections (supports both FMEA and FTA)
        connection def FaultManifestation {
            doc
            /* What: Directed causal connection from a root `SafetyFault` to the internal `SafetyError` it activates.
             * Role: First hop of the ISO 26262-1 Fault → Error → Failure → SafetyGoal chain.
             * Limitations: Deterministic reachability edge; does not model activation probability or latency.
             */
            end fault : SafetyFault;
            end error : SafetyError;
        }

        connection def ErrorPropagation {
            doc
            /* What: Directed causal connection from an internal `SafetyError` to the boundary `SafetyFailure` it causes.
             * Role: Second hop of the ISO 26262-1 causal chain supporting N:M error-to-failure fan-in.
             * Limitations: Does not model conditional propagation gates (AND/OR combinations).
             */
            end error : SafetyError;
            end failure : SafetyFailure;
        }

        connection def FailureViolation {
            doc
            /* What: Directed causal connection from a boundary `SafetyFailure` to the `SafetyGoal` it would violate if unmitigated.
             * Role: Final hop closing the causal ontology graph to `SafetyGoal` (`sg01`).
             * Limitations: Represents potential violation without safety mechanisms; residual risk reduction is tracked via `#MitigatesFault`.
             */
            end failure : SafetyFailure;
            end violatedGoal : SafetyGoal;
        }

        metadata def MitigatesFault {
            doc
            /* What: Dependency stereotype (`#MitigatesFault dependency`) linking a logical or physical Safety Mechanism to the `SafetyFault`(s) it detects or mitigates.
             * Role: Enables reasoners (`VER-ARCH-02`, `VW-12`) to prove 100% fault-mitigation coverage across `FLT-01`–`06`.
             * Limitations: Restricted to `SysML::Dependency`; coverage completeness assumes a closed-world list of modeled `SafetyFault`s.
             */
            :> annotatedElement : SysML::Dependency;
        }
    } // package FaultOntology

    // =========================================================================
    // 5. TimingAndTemplates: ISO 26262-1 Timing Constraints & Reusable Templates
    // =========================================================================
    package TimingAndTemplates {
        doc
        /* What: Reusable ISO 26262-1 timing constraint definitions (`FdtiConstraint`, `FrtiConstraint`, `FttiConstraint`), `#safeUC` use-case template, and `FttiSafetyReactionRequirementTemplate`.
         * Why: Standardizes formal fault-detection, fault-reaction, and fault-tolerant time inequalities across scenarios and TSRs without asserting design requirements as model axioms.
         * Links: Imported by `03_3_EgasArch_Scn_Scenario`, `04_1_EgasArch_Sysr_Requirement`, and `04_2_EgasArch_Sysr_L2Monitor`.
         * Tooling: Provides consistent algebraic timing expressions for SysML v2 reasoners and Simulink Test verdict checks.
         * Limitations: Models deterministic scalar worst-case time bounds (`<=`) only; does not capture stochastic latency distributions.
         */
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import SafetyRequirements::TechnicalSafetyRequirement;

        constraint def FdtiConstraint {
            doc
            /* What: Formal Fault Detection Time Interval constraint (`measuredFdti <= maxFdti`).
             * Why: Evaluates whether fault onset-to-confirmation latency stays within the allocated FDTI budget.
             * Links: Instantiated inside `require constraint` blocks of `#safeUC` scenarios (`UC4`, `UC5`).
             * Tooling: Evaluated as a requirement/objective predicate rather than an asserted axiom.
             * Limitations: Assumes fault onset and confirmation timestamps are well-defined discrete events.
             */
            in measuredFdti : DurationValue;
            in maxFdti : DurationValue;
            measuredFdti <= maxFdti
        }

        constraint def FrtiConstraint {
            doc
            /* What: Formal Fault Reaction Time Interval constraint (`measuredFrti <= maxFrti`).
             * Why: Evaluates whether fault confirmation-to-safe-state latency stays within the allocated FRTI budget.
             * Links: Instantiated inside `UC_Common` (`transitionToSafeState`) objective block.
             * Tooling: Evaluated as a requirement/objective predicate in scenario and V&V analyses.
             * Limitations: Does not model physical plant settling dynamics after actuator cut-off unless captured in `measuredFrti`.
             */
            in measuredFrti : DurationValue;
            in maxFrti : DurationValue;
            measuredFrti <= maxFrti
        }

        constraint def FttiConstraint {
            doc
            /* What: Formal Fault Tolerant Time Interval constraint (`measuredFdti + measuredFrti <= maxFtti`, ISO 26262-1).
             * Why: Verifies that combined detection and reaction latency prevents Safety Goal violation within FTTI.
             * Links: Instantiated inside `#safeUC` scenarios (`UC4`, `UC5`).
             * Tooling: Core timing inequality checked both analytically (`VER-ARCH-01`) and dynamically (`VER-SM01`–`05`).
             * Limitations: Assumes sequential non-overlapping FDTI and FRTI intervals without emergency-operation interval (EOTI) modeling.
             */
            in measuredFdti : DurationValue;
            in measuredFrti : DurationValue;
            in maxFtti : DurationValue;
            measuredFdti + measuredFrti <= maxFtti
        }

        abstract use case def SafetyUseCaseDef {
            doc
            /* What: Abstract template for black-box safety-critical operational use cases carrying `ftti`, optional `fdtiBudget`, and optional `frtiBudget`.
             * Why: Distinguishes safety-critical scenarios governed by ISO 26262 timing budgets from nominal driving use cases (`#nominalUC`).
             * Links: Applied via `#safeUC` to `UC_Common`, `UC4`, and `UC5` in `03_3_EgasArch_Scn_Scenario`.
             * Tooling: Enables scenario views and safety audits to isolate FTTI-governed use cases.
             * Limitations: `fdtiBudget` and `frtiBudget` are optional (`[0..1]`) so requirements-level use cases can defer budget splits until architecture allocation.
             */
            attribute ftti : DurationValue;
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
        }

        abstract use case safetyUseCaseUsage : SafetyUseCaseDef [*];
        metadata def <safeUC> SafetyUseCaseMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#safeUC` typing a `UseCaseUsage` as a `SafetyUseCaseDef`.
             * Role: Marks safety-critical operational use cases governed by FTTI/FDTI/FRTI budgets.
             * Limitations: Restricted to `SysML::UseCaseUsage`.
             */
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = safetyUseCaseUsage meta SysML::Usage;
        }

        requirement def FttiSafetyReactionRequirementTemplate :> TechnicalSafetyRequirement {
            doc
            /* What: Formal ISO 26262 FTTI TSR template requiring that when `faultPresent` holds, `faultDetected`, `safeStateEntered`, and `measuredFdti + measuredFrti <= ftti` are satisfied.
             * Why: Eliminates repetitive FTTI boilerplate across TSR/SUD usages while specializing `TechnicalSafetyRequirement` cleanly for SysML v2 single-definition compatibility.
             * Links: Specialized by safety-reaction TSRs (`SYSR-03`–`05`, `07`–`09`, `18`, `20`, `21`) and Layer-1 SUD requirements (`SUD-L2-03`–`06`).
             * Tooling: Provides uniform boolean and timing features for automated verification test-oracle generation.
             * Limitations: Captures a single worst-case FTTI sum; separate FDTI/FRTI sub-budget bounds must be added in specializing requirements if needed (e.g., `SYSR-04`).
             */
            attribute :>> ftti [1];
            attribute faultPresent : Boolean;
            attribute faultDetected : Boolean;
            attribute safeStateEntered : Boolean;
            attribute measuredFdti : DurationValue;
            attribute measuredFrti : DurationValue;

            assume constraint {
                faultPresent
            }
            require constraint {
                faultDetected and safeStateEntered and measuredFdti + measuredFrti <= ftti
            }
        }
    } // package TimingAndTemplates

    // =========================================================================
    // 6. ArchitectureAndAnalysis: Safety Mechanisms, Deployment Flow & DFA (CCF/FFI)
    // =========================================================================
    package ArchitectureAndAnalysis {
        doc
        /* What: Architectural safety constructs including `@SafetyMechanism` metadata, `AsilAllocatedComponent`, `LogicalSafetyMechanism`, `ExecutePhysicalSafetyMechanism`, and ISO 26262-9 DFA elements (`<CCF>`, `<FFI>`).
         * Why: Connects safety requirements and fault ontology directly to logical components, physical hardware/tasks, and independence/DFA verification.
         * Links: Extended by `EgasSemanticLibrary` and instantiated across `03_Logical`, `04_Physical`, and `05_2_EgasArch_Verification`.
         * Tooling: Drives `VW-08` SM catalog, `VW-09` deployment allocation, and `VW-12` / `VER-ARCH-02` CCF/FFI formal audits.
         * Limitations: Focuses on architectural structure and qualitative/timing verification; hardware FMEDA metrics (FIT, DC) are not modeled.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Parts::Part;
        private import Ports::Port;
        private import Actions::Action;
        private import Connections::Connection;
        private import Types::*;
        private import FaultOntology::SafetyFault;

        metadata def SafetyMechanism {
            doc
            /* What: Domain-independent ISO 26262 Safety Mechanism metadata annotating active detection, reaction, or end-to-end elements across heterogeneous SysML v2 kinds (parts, ports, channels, tasks, chains).
             * Why: Allows safety audits to query all active safety mechanisms uniformly while excluding passive host nodes and fault targets.
             * Links: Specialized by `EgasSafetyMechanism` (`EgasSemanticLibrary`) and `EgasItemSafetyMechanism` (`EgasArch_Common_Metadata`).
             * Tooling: Primary filter predicate for `VW-08` Safety Mechanism Catalog Matrix.
             * Limitations: `targetFaultModes` is string-typed at library level; strong enum binding is delegated to project specializations.
             */
            attribute smId : String;
            attribute kind : MechanismKind;
            attribute scope : SmScopeKind;
            attribute elementKind : SmElementKind;
            attribute abstractionLevel : SmAbstractionLevel;
            attribute targetFaultModes : String [1..*];
        }

        abstract part def AsilAllocatedComponent {
            doc
            /* What: Abstract base definition for any logical or physical component carrying an ISO 26262 `asil` allocation and `asilOrigin`.
             * Why: Ensures only ASIL-typed components participate in `LogicalSafetyMechanism`, `CommonCauseFailure`, and `FreedomFromInterference` references.
             * Links: Specialized by EGAS role types (`EgasSemanticLibrary`), `L2MonitorUnitComponent`, and `logicalEgasWb` subsystems.
             * Tooling: Enables automated ASIL consistency checks across allocated functions and hardware hosts.
             * Limitations: Does not model mixed-ASIL sub-partitioning inside a single component without further decomposition.
             */
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin default AsilOrigin::inherited;
        }

        occurrence def LogicalSafetyMechanism {
            doc
            /* What: End-to-end logical Safety Mechanism chain linking `detectionComponents`, `reactionComponents`, interconnecting `channels`, `targetSafeState`, and timing budgets (`fdtiBudget`, `frtiBudget`, `fttiLimit`).
             * Why: Captures safety mechanisms as coherent cross-component chains rather than isolated component tags, matching ISO 26262-4 architectural analysis.
             * Links: Instantiated as `LSM-01`–`05` in `02_EgasArch_Lwb_Logical`; refined by `PSM-01`–`05` in `03_egasArch_Tv_Deployment` and linked to faults via `#MitigatesFault`.
             * Tooling: Exposed in `VW-08` and traced across LV→TV deployment audits.
             * Limitations: Timing budgets are allocated targets only; actual worst-case execution delays are computed in TV tasks/scenarios.
             */
            attribute lsmId : String;
            ref part detectionComponents : AsilAllocatedComponent [1..*];
            ref part reactionComponents : AsilAllocatedComponent [1..*];
            ref channels : Connection [1..*];
            ref state targetSafeState : SafeState [1..*];
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
            attribute fttiLimit : DurationValue;
        }

        action def <PSM> ExecutePhysicalSafetyMechanism {
            doc
            /* What: Reusable white-box physical Safety Mechanism deployment and execution flow combining physical references (tasks, HW, ports, channels) with a 4-stage Fault → Detection → Reaction → SafeState action succession.
             * Why: Provides a library-standard pattern uniting physical SM deployment and measurable `actualFdti`/`actualFrti`/`actualFtti` outputs without asserting timing compliance as an axiom.
             * Links: Reusable template in `FunctionalSafetySemanticLibrary`; in the current EGAS project, deployment (`PhysicalSafetyMechanismDeployment` in `03_Tv_Deployment`) and scenarios (`SafetyMechanismScenario` in `04_Tv_Scenarios`) are kept as two separate packages for cleaner Simulink Test separation.
             * Tooling: Designed for `ActionFlowView` visualization and external `VerificationCase` evaluation.
             * Limitations: Models a single linear fault-handling chain; concurrent multi-fault escalation requires separate scenario composition.
             */

            // 1. Traceability & Physical Deployment References
            ref logicalSm : LogicalSafetyMechanism [1];
            ref injectedFault : SafetyFault [1..*];
            ref state targetSafeState : SafeState [1];
            ref action detectionTasks : Action [1..*];
            ref action reactionTasks : Action [0..*];
            ref part safetyHwMechanisms : Part [0..*];
            ref safetyPorts : Port [0..*];
            ref safetyChannels : Connection [1..*];

            // 2. Timing Budgets & Observable Flow Outputs
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
            attribute fttiLimit : DurationValue;

            out attribute faultConfirmed : Boolean = detectAndConfirmFault.confirmed;
            out attribute safeStateEntered : Boolean = transitionToSafeState.entered;
            out attribute actualFdti : DurationValue = detectAndConfirmFault.fdti;
            out attribute actualFrti : DurationValue =
                executeFaultReaction.reactionTime + transitionToSafeState.transitionTime;
            out attribute actualFtti : DurationValue = actualFdti + actualFrti;

            // 3. End-to-End Execution Flow (Fault -> Detection -> Reaction -> SafeState)
            action injectFault {
                doc
                /* What: Stage 1 action representing onset or injection of the target `SafetyFault`(s).
                 * Role: Initiates the fault-handling timeline and asserts `faultActive`.
                 */
                out attribute faultActive : Boolean;
            }
            then action detectAndConfirmFault {
                doc
                /* What: Stage 2 action representing fault detection and debouncing via `detectionTasks` and `safetyChannels`.
                 * Role: Produces `confirmed` status and elapsed `fdti` (FDTI scope).
                 */
                in attribute faultActive : Boolean;
                out attribute confirmed : Boolean;
                out attribute fdti : DurationValue;
            }
            then action executeFaultReaction {
                doc
                /* What: Stage 3 action representing fault reaction execution via `reactionTasks`, `safetyHwMechanisms`, and `safetyPorts`.
                 * Role: Produces `reactionTriggered` and hardware/software `reactionTime`.
                 */
                in attribute confirmed : Boolean;
                out attribute reactionTriggered : Boolean;
                out attribute reactionTime : DurationValue;
            }
            then action transitionToSafeState {
                doc
                /* What: Stage 4 action representing completion of transition into `targetSafeState`.
                 * Role: Produces `entered` confirmation and `transitionTime` completing the FRTI scope.
                 */
                in attribute reactionTriggered : Boolean;
                out attribute entered : Boolean;
                out attribute transitionTime : DurationValue;
            }

            // Explicit Data Flows between Stages
            flow injectFault.faultActive to detectAndConfirmFault.faultActive;
            flow detectAndConfirmFault.confirmed to executeFaultReaction.confirmed;
            flow executeFaultReaction.reactionTriggered to transitionToSafeState.reactionTriggered;
        }

        occurrence def <CCF> CommonCauseFailure {
            doc
            /* What: ISO 26262-9 Dependent Failure Analysis (DFA) Common-Cause Failure occurrence binding failure `mode`, `effect`, `affectedComponents`, and `detectedByComponents`.
             * Why: Makes shared-resource failure vulnerabilities first-class, strongly-typed model elements rather than free-text audit notes.
             * Links: Instantiated as 4 CCFs in `02_EgasArch_Lwb_Logical`; mitigated in `03_egasArch_Tv_Deployment` and audited in `VW-12`.
             * Tooling: Supports automated DFA impact queries checking whether every affected component group has an independent detector.
             * Limitations: Qualitative CCF modeling only; beta-factor quantification is out of scope.
             */
            attribute mode : String;
            attribute effect : String;
            ref part affectedComponents : AsilAllocatedComponent [1..*];
            ref part detectedByComponents : AsilAllocatedComponent [0..*];
        }

        requirement def <FFI> FreedomFromInterference {
            doc
            /* What: ISO 26262-9 Freedom-From-Interference (FFI) and independence requirement between a `protectedPath` and `isolatedFrom` elements across `sharedResources` and `ffiChannels`.
             * Why: Modeled as a `requirement def` so independence claims are formally satisfied in TV (`satisfy`) and verified in `VER-ARCH-02` (`verify`) instead of asserted as unverified axioms.
             * Links: Instantiated as `indepL2FromL1` and `indepL3FromL1L2` in `02_EgasArch_Lwb_Logical`; satisfied in `03_egasArch_Tv_Deployment` and verified in `VER-ARCH-02`.
             * Tooling: Evaluated by `VW-12` and `VER-ARCH-02` for power/clock/node separation and MPU protection.
             * Limitations: `demonstrated` is a summary status flag; detailed timing, memory, and execution-interference evidence (e.g., MPU region tables) must be verified at SW/HW implementation level.
             */
            ref part protectedPath : AsilAllocatedComponent [1..*];
            ref part isolatedFrom : AsilAllocatedComponent [1..*];
            ref part sharedResources : Part [0..*];
            ref ffiChannels : Connection [0..*];
            attribute demonstrated : Boolean default false;
        }
    } // package ArchitectureAndAnalysis
} // library package FunctionalSafetySemanticLibrary
