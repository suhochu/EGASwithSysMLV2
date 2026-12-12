library package SystemArchitectureSemanticLibrary {
    doc
    /* What: Domain-independent Systems Engineering and System Architecture SysML v2 Semantic Library aligned with ISO/IEC/IEEE 15288 and 42010.
     * Why: Provides reusable traceability, stakeholder, objective, requirement, scenario contract, and interface/allocation primitives decoupled from any safety standard, methodology, or product domain.
     * Traceability: Imported across all EGAS project layers (00_Common through 06_Views) and extended by domain/methodology libraries; has no upward project dependencies.
     * Tooling: Supplies semantic metadata tags (`#obj`, `#shr`, `#syr`, `#nominalUC`, `@SourceRef`, `@ArchitecturalDecision`) for SysIDE views, LLM extraction, and reasoner provenance/coverage queries.
     * Limitations: Defines structural and semantic schemas only; does not enforce process workflows, quantitative trade-off scoring, or domain-specific safety integrity rules.
     */
    public import Traceability::*;
    public import StakeholdersAndObjectives::*;
    public import Requirements::*;
    public import ScenariosAndContracts::*;
    public import ArchitecturePrimitives::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. Traceability: Provenance & Architectural Decision Metadata
    // =========================================================================
    package Traceability {
        doc
        /* What: Provenance and Architecture Decision Record (ADR) metadata package.
         * Why: Anchors model elements to authoritative external documents and records design rationale directly in the AST.
         * Links: Applied to catalogs, requirements, logical/physical components, and V&V cases across all project packages.
         * Limitations: Relies on string document/item identifiers without live external URL or version-control validation.
         */
        private import ScalarValues::*;

        metadata def SourceRef {
            doc
            /* What: Provenance metadata linking a model element to an external specification, standard clause, interview record, or baseline document.
             * Why: Enables safety auditors, engineers, and AI agents to verify where a requirement, threshold, or mechanism originates.
             * Links: Attached across `00_Common` catalogs, `01_Requirements`, `03_Logical`, `04_Physical`, and `05_VandV`.
             * Tooling: Queried by audit matrices and documentation generators to build compliance traceability tables.
             * Limitations: Document names and item IDs are unvalidated free-text strings; semantic equivalence across document revisions is not checked automatically.
             */
            attribute document : String;
            attribute itemId : String [0..*];
            attribute page : Integer [0..1];
        }

        enum def DecisionStatusKind {
            doc
            /* What: Lifecycle status enumeration for an Architecture Decision Record (`proposed`, `accepted`, `deprecated`, `superseded`).
             * Role: Tracks whether an architectural choice is active or replaced during model evolution.
             * Limitations: Status transitions are not enforced by an automated governance state machine.
             */
            enum proposed;
            enum accepted;
            enum deprecated;
            enum superseded;
        }

        metadata def ArchitecturalDecision {
            doc
            /* What: Lightweight Architecture Decision Record (ADR) metadata capturing key design choices, status, and rationale on model elements.
             * Why: Preserves non-obvious engineering trade-offs inside the SysML v2 AST so future reviewers and AI tools do not revert intentional decisions.
             * Links: Can annotate any package, component, interface, or requirement element.
             * Tooling: Extractable into ADR summary tables via SysML v2 API or view queries.
             * Limitations: Does not model rejected alternatives or quantitative trade-study matrices as first-class elements.
             */
            attribute adrId : String;
            attribute status : DecisionStatusKind default DecisionStatusKind::accepted;
            attribute rationale : String;
        }
    } // package Traceability

    // =========================================================================
    // 2. StakeholdersAndObjectives: Stakeholder Roles & Top-Level Objectives
    // =========================================================================
    package StakeholdersAndObjectives {
        doc
        /* What: Base definitions for stakeholder roles, prioritization ranks, and top-level system objectives.
         * Why: Establishes problem-space intent and stakeholder authority before requirements decomposition.
         * Links: Specialized by `01_Requirements/01_EgasArch_Obj_Objective` and `02_2_EgasArch_Needs_Stakeholder`.
         * Limitations: Captures qualitative priority tiers rather than quantitative utility weights.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def StakeholderPriorityKind {
            doc
            /* What: Qualitative priority ranking (`Critical`, `High`, `Medium`, `Low`) for stakeholder groups.
             * Role: Guides conflict resolution when stakeholder concerns or soft goals compete.
             * Limitations: Ordinal classification only; cannot be used directly in numerical optimization.
             */
            enum Critical;
            enum High;
            enum Medium;
            enum Low;
        }

        abstract part def Stakeholder {
            doc
            /* What: Abstract base definition for any external or internal stakeholder role with an explicit `priority` attribute.
             * Why: Standardizes stakeholder modeling so concerns, viewpoints, and requirements can reference typed stakeholder roles.
             * Links: Specialized by concrete stakeholders (`Driver`, `SafetyRegulator`, `PlatformEngineer`) and referenced in `01_Requirements` and `06_Views`.
             * Tooling: Supports ISO/IEC/IEEE 42010 viewpoint framing audits to confirm 100% stakeholder coverage.
             * Limitations: Does not model organizational hierarchy, regulatory jurisdiction, or dynamic stakeholder roles across lifecycle phases.
             */
            attribute priority : StakeholderPriorityKind;
        }

        abstract requirement def SystemObjective {
            doc
            /* What: Abstract top-level system objective expressing high-level mission intent before decomposition into concerns or requirements.
             * Why: Separates strategic system purpose from verifiable stakeholder/system requirements.
             * Links: Applied via `#obj` in `01_EgasArch_Obj_Objective` and refined into concerns via `#derivation`.
             * Tooling: Serves as the root node of top-down goal and requirement derivation graphs.
             * Limitations: Intentionally non-verifiable at the objective level; must be refined into SHR/SYSR for V&V.
             */
        }

        abstract requirement systemObjective : SystemObjective [*];

        metadata def <obj> SystemObjectiveMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#obj` typing a `RequirementUsage` as a `SystemObjective`.
             * Role: Enables concise objective declarations while preserving `SystemObjective` typing in the AST.
             * Limitations: Restricted to `SysML::RequirementUsage` elements.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemObjective meta SysML::Usage;
        }
    } // package StakeholdersAndObjectives

    // =========================================================================
    // 3. Requirements: Stakeholder & System Requirements and Reusable Templates
    // =========================================================================
    package Requirements {
        doc
        /* What: Problem-space (`StakeholderRequirement`) and solution-space (`SystemRequirement`) requirement base definitions and timing templates.
         * Why: Enforces clean separation between stakeholder expectations and verifiable system specifications, and promotes formal `assume`/`require` constraints.
         * Links: Used via `#shr` in `03_1_EgasArch_Shr_Requirement` and `#syr` / `ResponseTimeRequirementTemplate` in `04_1_EgasArch_Sysr_Requirement`.
         * Limitations: Safety-specific requirement levels (FSR/TSR/SSR/HSR) are intentionally delegated to `FunctionalSafetySemanticLibrary`.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        abstract requirement def StakeholderRequirement {
            doc
            /* What: Abstract base definition for a stakeholder-level requirement capturing an externally observable need or expectation in the problem space.
             * Why: Distinguishes validation-level stakeholder requirements (SHR) from solution-level system requirements (SYSR) and safety requirements (FSR).
             * Links: Typed via `#shr` in `03_1_EgasArch_Shr_Requirement`; validated in `05_1_EgasArch_Validation`.
             * Tooling: Filtered in V-Model compliance views (`VW-13`) to ensure validation-only coverage without verification overlap.
             * Limitations: Does not prescribe formal constraint structure; quantitative formalization occurs in derived SYSRs.
             */
        }

        abstract requirement stakeholderRequirement : StakeholderRequirement [*];

        metadata def <shr> StakeholderRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#shr` typing a `RequirementUsage` as a `StakeholderRequirement`.
             * Role: Identifies nominal and process stakeholder requirements for traceability and V-Model filtering.
             * Limitations: Restricted to `SysML::RequirementUsage`; functional safety requirements use `#fsr` instead.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = stakeholderRequirement meta SysML::Usage;
        }

        abstract requirement def SystemRequirement {
            doc
            /* What: Abstract base definition for a solution-space system requirement specifying verifiable black-box or subsystem behavior, performance, or interfaces.
             * Why: Provides a uniform AST supertype for nominal and arbitration system requirements (`#syr`) distinct from ISO 26262 technical safety requirements (`#tsr`).
             * Links: Typed via `#syr` in `04_1_EgasArch_Sysr_Requirement`; satisfied in `03_Logical` and verified in `05_2_EgasArch_Verification`.
             * Tooling: Enables automated separation of nominal vs. safety requirements in traceability matrices and reasoner queries.
             * Limitations: Does not include ASIL or FTTI attributes; safety-critical system requirements must use `TechnicalSafetyRequirement`.
             */
        }

        abstract requirement systemRequirement : SystemRequirement [*];

        metadata def <syr> SystemRequirementMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#syr` typing a `RequirementUsage` as a `SystemRequirement`.
             * Role: Classifies nominal/arbitration system requirements for downstream satisfaction and verification queries.
             * Limitations: Restricted to `SysML::RequirementUsage`.
             */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemRequirement meta SysML::Usage;
        }

        requirement def ResponseTimeRequirementTemplate :> SystemRequirement {
            doc
            /* What: Reusable formal timing requirement template specifying that under `preconditionActive`, `measuredResponseTime` shall not exceed `maxResponseTime`.
             * Why: Eliminates boilerplate latency constraints across nominal and arbitration SYSRs while remaining compatible with `#syr` under SysML v2's single-requirement-definition rule.
             * Links: Specialized by latency-bounded nominal requirements (`SYSR-10`, `SYSR-12`, `SYSR-14`) in `04_1_EgasArch_Sysr_Requirement`.
             * Tooling: Exposes uniform `measuredResponseTime <= maxResponseTime` bounds for Simulink Test assertions and reasoner checks.
             * Limitations: Models a single end-to-end latency bound only; does not distinguish jitter, percentile latency, or multi-stage FDTI/FRTI budgets.
             */
            attribute preconditionActive : Boolean;
            attribute measuredResponseTime : DurationValue;
            attribute maxResponseTime : DurationValue;

            assume constraint {
                preconditionActive
            }
            require constraint {
                measuredResponseTime <= maxResponseTime
            }
        }
    } // package Requirements

    // =========================================================================
    // 4. ScenariosAndContracts: Use Case Classification & Behavioral Contracts
    // =========================================================================
    package ScenariosAndContracts {
        doc
        /* What: Behavioral contract constraint definitions (`Precondition`, `Postcondition`, `Invariant`) and nominal use case classification (`#nominalUC`).
         * Why: Gives operational scenarios explicit Design-by-Contract semantics readable by both engineers and formal analysis tools.
         * Links: Imported by `01_Requirements/03_3_EgasArch_Scn_Scenario` to formalize UC1–UC5 and UC_Common objectives.
         * Limitations: Safety-critical use cases governed by FTTI/FDTI/FRTI use `#safeUC` in `FunctionalSafetySemanticLibrary`.
         */
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        constraint def Precondition {
            doc
            /* What: Behavioral contract constraint specifying a condition that must hold prior to executing a scenario or operation.
             * Role: Typed inside scenario `objective` blocks as `assume constraint` to define valid activation context.
             * Limitations: Purely declarative predicate container; concrete boolean expression must be provided by each usage.
             */
        }

        constraint def Postcondition {
            doc
            /* What: Behavioral contract constraint specifying a condition guaranteed upon completion of a scenario or operation.
             * Role: Typed inside scenario `objective` blocks as `require constraint` to define verifiable acceptance outcomes.
             * Limitations: Evaluates completion state/timing only; intermediate trajectory constraints require temporal logic or simulation.
             */
        }

        constraint def Invariant {
            doc
            /* What: Behavioral contract constraint specifying a condition that must remain true throughout a scenario or state execution.
             * Role: Used as `assume constraint` in safety scenarios to state operational-readiness assumptions without over-asserting axioms.
             * Limitations: SysML v2 static expressions check point-in-time truth; continuous-time invariance requires Simulink/model checking.
             */
        }

        abstract use case def NominalUseCaseDef {
            doc
            /* What: Abstract base definition for nominal operational use cases describing intended black-box capabilities under fault-free conditions.
             * Why: Separates normal-operation scenarios (UC1–UC3) from fault-handling safety scenarios (`#safeUC`, UC4–UC5, UC_Common).
             * Links: Applied via `#nominalUC` in `03_3_EgasArch_Scn_Scenario` and verified by `VER-NOM-01`.
             * Tooling: Enables automated filtering between nominal regression scenarios and safety fault-injection scenarios.
             * Limitations: Carries no built-in timing attributes; nominal response budgets are bound in scenario objectives from `Catalog_RequirementTargets`.
             */
        }

        abstract use case nominalUseCase : NominalUseCaseDef [*];

        metadata def <nominalUC> NominalUseCaseMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#nominalUC` typing a `UseCaseUsage` as a `NominalUseCaseDef`.
             * Role: Tags fault-free operational use cases for scenario views and nominal verification filtering.
             * Limitations: Restricted to `SysML::UseCaseUsage`.
             */
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = nominalUseCase meta SysML::Usage;
        }
    } // package ScenariosAndContracts

    // =========================================================================
    // 5. ArchitecturePrimitives: General Interface & Allocation Classifications
    // =========================================================================
    package ArchitecturePrimitives {
        doc
        /* What: General-purpose interface medium and cross-layer allocation classification enumerations and metadata.
         * Why: Provides lightweight, domain-neutral tagging for ports, connections, and allocations when methodology-specific tags are not required.
         * Links: Available for use across Functional, Logical, and Technical architecture models.
         * Limitations: Descriptive classification only; does not enforce electrical compatibility or protocol framing rules.
         */
        private import ScalarValues::*;

        enum def InterfaceKind {
            doc
            /* What: General classification of interface media (`physical`, `logical`, `electrical`, `dataBus`, `softwareApi`).
             * Role: Distinguishes boundary and internal interface domains for architectural reviews and dependency analysis.
             * Limitations: High-level taxonomy only; specific bus protocols (e.g., CAN, SPI) are modeled in Technical Viewpoint.
             */
            enum physical;
            enum logical;
            enum electrical;
            enum dataBus;
            enum softwareApi;
        }

        enum def AllocationKind {
            doc
            /* What: Classification of cross-layer architectural allocations (`requirementToFunction`, `functionToLogical`, `logicalToPhysical`, `softwareToHardware`).
             * Role: Clarifies the direction and semantic layer boundary of an allocation relationship.
             * Limitations: Does not enforce cardinality or completeness of allocations on its own.
             */
            enum requirementToFunction;
            enum functionToLogical;
            enum logicalToPhysical;
            enum softwareToHardware;
        }

        metadata def InterfaceClassification {
            doc
            /* What: Metadata annotating a port or connection with its `InterfaceKind`.
             * Role: Supports automated interface inventory and physical-vs-logical boundary separation queries.
             * Limitations: Advisory metadata; not automatically inferred from port item types.
             */
            attribute kind : InterfaceKind;
        }

        metadata def AllocationData {
            doc
            /* What: Metadata annotating an allocation or dependency with its `AllocationKind`.
             * Role: Facilitates layer-by-layer traceability audits across SPES viewpoints.
             * Limitations: Requires manual tagging; allocation endpoint types are not validated by this metadata alone.
             */
            attribute kind : AllocationKind;
        }
    } // package ArchitecturePrimitives
} // library package SystemArchitectureSemanticLibrary
