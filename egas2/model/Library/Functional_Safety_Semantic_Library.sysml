library package FunctionalSafetySemanticLibrary {
    doc
    /* Domain-independent ISO 26262 Functional Safety SysML v2 Semantic Library.
     * Provides reusable classifications, HARA/Safety Goal, Safety Requirement,
     * Fault Ontology, Timing Constraint, Safety Mechanism, and DFA (CCF/FFI)
     * definitions without coupling to any specific vehicle system or architecture.
     *
     * Usage:
     *   - Import everything:  `private import FunctionalSafetySemanticLibrary::*;`
     *   - Import selectively: `private import FunctionalSafetySemanticLibrary::SafetyRequirements::*;`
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
        enum def AsilLevel {
            doc
            /* ISO 26262-3 Automotive Safety Integrity Level (QM through ASIL D). */
            enum QM;
            enum A;
            enum B;
            enum C;
            enum D;
        }

        enum def SeverityClass {
            doc
            /* ISO 26262-3 HARA Severity classification (S0: no injuries ~ S3: life-threatening). */
            enum S0;
            enum S1;
            enum S2;
            enum S3;
        }

        enum def ExposureClass {
            doc
            /* ISO 26262-3 HARA Probability of Exposure classification (E0 ~ E4). */
            enum E0;
            enum E1;
            enum E2;
            enum E3;
            enum E4;
        }

        enum def ControllabilityClass {
            doc
            /* ISO 26262-3 HARA Controllability classification (C0 ~ C3). */
            enum C0;
            enum C1;
            enum C2;
            enum C3;
        }

        enum def SafetyRequirementLevel {
            doc
            /* ISO 26262 V-Model safety requirement hierarchy levels. */
            enum FSR; // Functional Safety Requirement (Part 3)
            enum TSR; // Technical Safety Requirement (Part 4)
            enum SSR; // Software Safety Requirement (Part 6)
            enum HSR; // Hardware Safety Requirement (Part 5)
        }

        enum def AsilOrigin {
            doc
            /* ISO 26262-9 ASIL assignment origin (direct inheritance vs. ASIL decomposition). */
            enum inherited;
            enum decomposed;
        }

        enum def FaultClass {
            doc
            /* ISO 26262-5 hardware/system fault classification for FMEDA & safety analysis. */
            enum singlePoint;
            enum residual;
            enum dualPointDetected;
            enum dualPointLatent;
            enum safe;
        }

        enum def DefectState {
            doc
            /* Confirmation status of a detected fault or error during debouncing. */
            enum assumed;
            enum confirmed;
        }

        enum def MechanismKind {
            doc
            /* Domain-independent ISO 26262 safety mechanism categories.
             * Project models may extend or map system-specific safety mechanism variants.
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
            /* Domain-independent fault reaction categories transitioning to a SafeState. */
            enum degradedOperation;
            enum limpHome;
            enum safeShutOff;
            enum softwareReset;
            enum hardwareReset;
        }

        enum def SmScopeKind {
            doc
            /* Functional role of a safety mechanism element along the fault-handling chain. */
            enum detection;
            enum reaction;
            enum endToEnd;
        }

        enum def SmElementKind {
            doc
            /* Architectural realization type of a safety mechanism element. */
            enum hwElement;
            enum swTask;
            enum physicalPort;
            enum physicalChannel;
            enum logicalChain;
            enum deploymentChain;
        }

        enum def SmAbstractionLevel {
            doc
            /* Architecture viewpoint abstraction level of a safety mechanism element. */
            enum logical;
            enum physical;
            enum deployment;
        }

        abstract state def SafeState {
            doc
            /* ISO 26262-1 abstract Safe State base definition.
             * Domain models specialize this state (e.g., `state def DegradedSafeState :> SafeState;`)
             * so SafetyGoals, FSRs, TSRs, and SafetyMechanisms remain strongly typed.
             */
        }
    } // package Types

    // =========================================================================
    // 2. HARA: Hazard Analysis, Risk Assessment & Safety Goals (Part 3 Clause 6)
    // =========================================================================
    package HARA {
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;

        attribute def SecRating {
            doc
            /* ISO 26262-3 HARA S/E/C risk assessment tuple determining ASIL. */
            attribute severity : SeverityClass;
            attribute exposure : ExposureClass;
            attribute controllability : ControllabilityClass;
        }

        item def HazardousEvent {
            doc
            /* One ISO 26262-3 HARA entry. `rating` may be omitted when the event is
             * excluded from safety-goal derivation with an explicit `exclusionReason`.
             */
            attribute hazard : String [1];
            attribute asil : AsilLevel [1];
            attribute rating : SecRating [0..1];
            attribute exclusionReason : String [0..1];
        }

        requirement def SafetyGoal {
            doc
            /* Top-level ISO 26262-3 Safety Goal derived from a HazardousEvent. */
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
            :> annotatedElement : SysML::ItemUsage;
            :>> baseType = hazardousEvent meta SysML::Usage;
        }

        metadata def <sg> SafetyGoalMetadata :> SemanticMetadata {
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = safetyGoal meta SysML::Usage;
        }
    } // package HARA

    // =========================================================================
    // 3. SafetyRequirements: FSC (FSR, Part 3 Cl.7) & TSC (TSR, Part 4)
    // =========================================================================
    package SafetyRequirements {
        private import SysML::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import HARA::SafetyGoal;

        requirement def FunctionalSafetyRequirement {
            doc
            /* ISO 26262-3 Functional Safety Requirement (FSR) derived from a SafetyGoal. */
            ref requirement safetyGoal : SafetyGoal [1];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def TechnicalSafetyRequirement {
            doc
            /* ISO 26262-4 Technical Safety Requirement (TSR) refining one or more FSRs. */
            ref requirement functionalSafetyRequirement : FunctionalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def SoftwareSafetyRequirement {
            doc
            /* ISO 26262-6 Software Safety Requirement (SSR) refining one or more TSRs. */
            ref requirement technicalSafetyRequirement : TechnicalSafetyRequirement [1..*];
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin = AsilOrigin::inherited;
            attribute ftti : DurationValue [0..1];
            ref state safeState : SafeState [0..*];
        }

        requirement def HardwareSafetyRequirement {
            doc
            /* ISO 26262-5 Hardware Safety Requirement (HSR) refining one or more TSRs. */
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
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = functionalSafetyRequirement meta SysML::Usage;
        }

        metadata def <tsr> TechnicalSafetyRequirementMetadata :> SemanticMetadata {
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = technicalSafetyRequirement meta SysML::Usage;
        }

        metadata def <ssr> SoftwareSafetyRequirementMetadata :> SemanticMetadata {
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = softwareSafetyRequirement meta SysML::Usage;
        }

        metadata def <hsr> HardwareSafetyRequirementMetadata :> SemanticMetadata {
            :> annotatedElement : SysML::RequirementUsage;
            :>> baseType = hardwareSafetyRequirement meta SysML::Usage;
        }
    } // package SafetyRequirements

    // =========================================================================
    // 4. FaultOntology: ISO 26262-1 Causal Chain (Decoupled Nodes & Connections)
    // =========================================================================
    package FaultOntology {
        private import SysML::*;
        private import ScalarValues::*;
        private import Types::*;
        private import HARA::SafetyGoal;

        // Independent Causal Occurrence Definitions (zero mutual references)
        occurrence def SafetyFault {
            doc
            /* Root physical or logical defect (independent leaf element with no upward
             * dependency). Domain models may redefine `faultMode` or specialize
             * `SafetyFault` with a project-specific fault-mode enum.
             */
            attribute faultMode : String;
            attribute faultClass : FaultClass;
            attribute isPermanent : Boolean;
            attribute causeDescription : String;
        }

        occurrence def SafetyError {
            doc
            /* Internal abnormal state inside an element (independent of specific Fault
             * or Failure instances so it can participate in N:M causal chains).
             */
            attribute errorState : String;
        }

        occurrence def SafetyFailure {
            doc
            /* System or element boundary failure mode (independent of specific Error
             * or SafetyGoal instances).
             */
            attribute failureMode : String;
        }

        // Decoupled Causal Propagation Connections (supports both FMEA and FTA)
        connection def FaultManifestation {
            doc
            /* Causal connection from a root SafetyFault to the internal SafetyError it activates. */
            end fault : SafetyFault;
            end error : SafetyError;
        }

        connection def ErrorPropagation {
            doc
            /* Causal connection from an internal SafetyError to the boundary SafetyFailure it causes. */
            end error : SafetyError;
            end failure : SafetyFailure;
        }

        connection def FailureViolation {
            doc
            /* Causal connection from a boundary SafetyFailure to the SafetyGoal it violates. */
            end failure : SafetyFailure;
            end violatedGoal : SafetyGoal;
        }

        metadata def MitigatesFault {
            doc
            /* Dependency stereotype (`#MitigatesFault dependency`) restricted to
             * `SysML::Dependency`, linking a SafetyMechanism or deployment chain
             * to the SafetyFault(s) it detects or mitigates.
             */
            :> annotatedElement : SysML::Dependency;
        }
    } // package FaultOntology

    // =========================================================================
    // 5. TimingAndTemplates: ISO 26262-1 Timing Constraints & Reusable Templates
    // =========================================================================
    package TimingAndTemplates {
        private import SysML::*;
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Types::*;
        private import SafetyRequirements::TechnicalSafetyRequirement;

        constraint def FdtiConstraint {
            doc
            /* Fault Detection Time Interval (FDTI): elapsed time from fault onset to
             * confirmed fault detection shall not exceed the allocated FDTI budget.
             */
            in measuredFdti : DurationValue;
            in maxFdti : DurationValue;
            measuredFdti <= maxFdti
        }

        constraint def FrtiConstraint {
            doc
            /* Fault Reaction Time Interval (FRTI): elapsed time from confirmed fault
             * until safe-state transition completes shall not exceed the FRTI budget.
             */
            in measuredFrti : DurationValue;
            in maxFrti : DurationValue;
            measuredFrti <= maxFrti
        }

        constraint def FttiConstraint {
            doc
            /* Fault Tolerant Time Interval (FTTI): combined FDTI + FRTI shall not
             * exceed the Safety Goal FTTI (ISO 26262-1).
             */
            in measuredFdti : DurationValue;
            in measuredFrti : DurationValue;
            in maxFtti : DurationValue;
            measuredFdti + measuredFrti <= maxFtti
        }

        abstract use case def SafetyUseCaseDef {
            doc
            /* Domain-independent template for black-box safety-critical operational
             * use cases governed by ISO 26262 FTTI/FDTI/FRTI timing budgets.
             */
            attribute ftti : DurationValue;
            attribute fdtiBudget : DurationValue [0..1];
            attribute frtiBudget : DurationValue [0..1];
        }

        abstract use case safetyUseCaseUsage : SafetyUseCaseDef [*];
        metadata def <safeUC> SafetyUseCaseMetadata :> SemanticMetadata {
            :> annotatedElement : SysML::UseCaseUsage;
            :>> baseType = safetyUseCaseUsage meta SysML::Usage;
        }

        requirement def FttiSafetyReactionRequirementTemplate :> TechnicalSafetyRequirement {
            doc
            /* Formal ISO 26262 FTTI requirement template: when {faultPresent} holds,
             * {faultDetected} and {safeStateEntered} shall be achieved with
             * {measuredFdti} + {measuredFrti} <= {ftti}.
             * Specializes `TechnicalSafetyRequirement` and reuses its inherited `ftti`
             * and `safeState` features so `#tsr` requirements satisfy SysML v2's
             * single-requirement-definition rule with zero duplicated features.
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
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Parts::Part;
        private import Ports::Port;
        private import Actions::Action;
        private import Connections::Connection;
        private import Types::*;
        private import FaultOntology::SafetyFault;
        private import TimingAndTemplates::FdtiConstraint;
        private import TimingAndTemplates::FrtiConstraint;
        private import TimingAndTemplates::FttiConstraint;

        metadata def SafetyMechanism {
            doc
            /* Domain-independent ISO 26262 Safety Mechanism metadata for active detection,
             * reaction, or end-to-end elements across heterogeneous SysML v2 kinds
             * (part, port, connection, action). Domain models can specialize this metadata
             * to add project-specific classification or fault-mode fields.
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
            /* Base definition for any logical or physical element carrying an ISO 26262
             * ASIL allocation (inherited or decomposed).
             */
            attribute asil : AsilLevel;
            attribute asilOrigin : AsilOrigin default AsilOrigin::inherited;
        }

        occurrence def LogicalSafetyMechanism {
            doc
            /* End-to-end logical Safety Mechanism chain (Detection -> Reaction -> SafeState)
             * with explicit interconnecting channels and timing budgets.
             * Mitigated faults are linked externally via `#MitigatesFault dependency`.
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
            /* Unified physical Safety Mechanism deployment & fault-handling execution flow
             * (Fault -> Detection -> Reaction -> SafeState).
             * Combines physical element references (tasks, HW, ports, channels) with
             * an executable ActionFlowView succession and formal FDTI/FRTI/FTTI
             * timing assertions (consolidates former PhysicalSafetyMechanismDeployment
             * and SafetyMechanismScenario into one white-box action def).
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
                /* Onset or injection of the target SafetyFault(s). */
                out attribute faultActive : Boolean;
            }
            then action detectAndConfirmFault {
                doc
                /* Fault detection & debouncing via detectionTasks / safetyChannels (FDTI scope). */
                in attribute faultActive : Boolean;
                out attribute confirmed : Boolean;
                out attribute fdti : DurationValue;
            }
            then action executeFaultReaction {
                doc
                /* Fault reaction via reactionTasks / safetyHwMechanisms / safetyPorts. */
                in attribute confirmed : Boolean;
                out attribute reactionTriggered : Boolean;
                out attribute reactionTime : DurationValue;
            }
            then action transitionToSafeState {
                doc
                /* Completion of transition into targetSafeState (completes FRTI scope). */
                in attribute reactionTriggered : Boolean;
                out attribute entered : Boolean;
                out attribute transitionTime : DurationValue;
            }

            // Explicit Data Flows between Stages
            flow injectFault.faultActive to detectAndConfirmFault.faultActive;
            flow detectAndConfirmFault.confirmed to executeFaultReaction.confirmed;
            flow executeFaultReaction.reactionTriggered to transitionToSafeState.reactionTriggered;

            // 4. Formal ISO 26262 Timing Assertions (FDTI, FRTI, FTTI)
            assert constraint fdtiWithinBudget : FdtiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> maxFdti = fdtiBudget;
            }

            assert constraint frtiWithinBudget : FrtiConstraint {
                in :>> measuredFrti = actualFrti;
                in :>> maxFrti = frtiBudget;
            }

            assert constraint fttiWithinLimit : FttiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> measuredFrti = actualFrti;
                in :>> maxFtti = fttiLimit;
            }
        }

        occurrence def <CCF> CommonCauseFailure {
            doc
            /* ISO 26262-9 Dependent Failure Analysis (DFA): Common-Cause Failure (CCF).
             * Consolidates failure mode/effect attributes and strongly-typed affected /
             * detecting component references into a single first-class occurrence
             * (removes redundant string-based FailureMode metadata).
             */
            attribute mode : String;
            attribute effect : String;
            ref part affectedComponents : AsilAllocatedComponent [1..*];
            ref part detectedByComponents : AsilAllocatedComponent [0..*];
        }

        requirement def <FFI> FreedomFromInterference {
            doc
            /* ISO 26262-9 Freedom-From-Interference (FFI) and independence requirement
             * between a protected safety path and isolated elements.
             * Mapped as a `requirement def` (instead of `occurrence def` + string metadata)
             * to eliminate duplication and enable direct `satisfy` / `verify` traceability.
             */
            ref part protectedPath : AsilAllocatedComponent [1..*];
            ref part isolatedFrom : AsilAllocatedComponent [1..*];
            ref part sharedResources : Part [0..*];
            ref ffiChannels : Connection [0..*];
            attribute demonstrated : Boolean default false;
        }
    } // package ArchitectureAndAnalysis
} // library package FunctionalSafetySemanticLibrary
