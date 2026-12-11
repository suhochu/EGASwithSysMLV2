library package SystemArchitectureSemanticLibrary {
    doc
    /* Domain-independent Systems Engineering & System Architecture SysML v2 Semantic Library.
     * Provides reusable traceability, stakeholder, objective, requirement, scenario contract,
     * and general architecture classification concepts aligned with ISO/IEC/IEEE 15288 and 42010,
     * without coupling to any specific engineering methodology, safety standard, or product domain.
     *
     * Usage:
     *   - Import everything:  `private import SystemArchitectureSemanticLibrary::*;`
     *   - Import selectively: `private import SystemArchitectureSemanticLibrary::Requirements::*;`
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
        private import ScalarValues::*;

        metadata def SourceRef {
            doc
            /* Provenance metadata linking a model element to an external specification,
             * standard clause, interview record, or baseline document.
             */
            attribute document : String;
            attribute itemId : String [0..*];
            attribute page : Integer [0..1];
        }

        enum def DecisionStatusKind {
            doc
            /* Lifecycle status of an Architecture Decision Record (ADR). */
            enum proposed;
            enum accepted;
            enum deprecated;
            enum superseded;
        }

        metadata def ArchitecturalDecision {
            doc
            /* Lightweight Architecture Decision Record (ADR) metadata capturing key
             * design choices and rationale directly on architectural elements.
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
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def StakeholderPriorityKind {
            doc
            /* Relative priority ranking of a stakeholder group for trade-off resolution. */
            enum Critical;
            enum High;
            enum Medium;
            enum Low;
        }

        abstract part def Stakeholder {
            doc
            /* Base definition for an external or internal stakeholder with an explicit
             * priority attribute used in concern and requirement prioritization.
             */
            attribute priority : StakeholderPriorityKind;
        }

        abstract requirement def SystemObjective {
            doc
            /* Top-level system objective expressing high-level mission intent before
             * decomposition into stakeholder and system requirements.
             */
        }

        abstract requirement systemObjective : SystemObjective [*];

        metadata def <obj> SystemObjectiveMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#obj` typing a RequirementUsage as a SystemObjective. */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemObjective meta SysML::Usage;
        }
    } // package StakeholdersAndObjectives

    // =========================================================================
    // 3. Requirements: Stakeholder & System Requirements and Reusable Templates
    // =========================================================================
    package Requirements {
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        abstract requirement def StakeholderRequirement {
            doc
            /* Stakeholder-level requirement capturing an externally observable need,
             * operational expectation, or constraint in the problem space.
             */
        }

        abstract requirement stakeholderRequirement : StakeholderRequirement [*];

        metadata def <shr> StakeholderRequirementMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#shr` typing a RequirementUsage as a StakeholderRequirement. */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = stakeholderRequirement meta SysML::Usage;
        }

        abstract requirement def SystemRequirement {
            doc
            /* System-level requirement specifying verifiable black-box or subsystem
             * behavior, performance, or interface properties in the solution space.
             */
        }

        abstract requirement systemRequirement : SystemRequirement [*];

        metadata def <syr> SystemRequirementMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#syr` typing a RequirementUsage as a SystemRequirement. */
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = systemRequirement meta SysML::Usage;
        }

        requirement def ResponseTimeRequirementTemplate :> SystemRequirement {
            doc
            /* Reusable timing requirement template specializing `SystemRequirement`
             * (compatible with `#syr`): under {preconditionActive}, {measuredResponseTime}
             * shall not exceed {maxResponseTime}.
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
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        constraint def Precondition {
            doc
            /* Condition that must hold true prior to executing a scenario or operation. */
        }

        constraint def Postcondition {
            doc
            /* Condition guaranteed to hold true upon completion of a scenario or operation. */
        }

        constraint def Invariant {
            doc
            /* Condition that must remain true throughout the execution of a scenario or state. */
        }

        abstract use case def NominalUseCaseDef {
            doc
            /* Base definition for nominal operational use cases describing intended
             * black-box system capabilities under normal operating conditions.
             */
        }

        abstract use case nominalUseCase : NominalUseCaseDef [*];

        metadata def <nominalUC> NominalUseCaseMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#nominalUC` typing a UseCaseUsage as a NominalUseCaseDef. */
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = nominalUseCase meta SysML::Usage;
        }
    } // package ScenariosAndContracts

    // =========================================================================
    // 5. ArchitecturePrimitives: General Interface & Allocation Classifications
    // =========================================================================
    package ArchitecturePrimitives {
        private import ScalarValues::*;

        enum def InterfaceKind {
            doc
            /* General architectural classification of system and component interfaces. */
            enum physical;
            enum logical;
            enum electrical;
            enum dataBus;
            enum softwareApi;
        }

        enum def AllocationKind {
            doc
            /* Classification of architectural allocation relationships across design layers. */
            enum requirementToFunction;
            enum functionToLogical;
            enum logicalToPhysical;
            enum softwareToHardware;
        }

        metadata def InterfaceClassification {
            doc
            /* Classifies a port or connection by its physical or logical interface medium. */
            attribute kind : InterfaceKind;
        }

        metadata def AllocationData {
            doc
            /* Classifies an allocation or dependency relationship between architecture layers. */
            attribute kind : AllocationKind;
        }
    } // package ArchitecturePrimitives
} // library package SystemArchitectureSemanticLibrary
