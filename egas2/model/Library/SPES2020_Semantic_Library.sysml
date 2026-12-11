library package SPES2020SemanticLibrary {
    doc
    /* Domain-independent SPES 2020 Methodology SysML v2 Semantic Library.
     * Grounded in "Model-Based Engineering of Embedded Systems: The SPES 2020 Methodology"
     * (Pohl et al., Springer, 2012). Provides reusable concepts across the 2D SPES
     * Engineering Matrix (Viewpoints x Abstraction Layers):
     *   - EngineeringMatrix: Abstraction Layers, Viewpoints, SUD, Operational Context, Mapping
     *   - RequirementsViewpoint (RV): Goal Modeling, Scenario Modeling, Solution-Oriented Reqs
     *   - FunctionalViewpoint (FV): Functional Black-Box & White-Box Functions, Modes
     *   - LogicalViewpoint (LV): Logical Components & Logical Channels
     *   - TechnicalViewpoint (TV): Technical Resources, Schedulers, Tasks, Deployment
     *
     * Usage:
     *   - Import everything:  `private import SPES2020SemanticLibrary::*;`
     *   - Import selectively: `private import SPES2020SemanticLibrary::RequirementsViewpoint::*;`
     */
    public import EngineeringMatrix::*;
    public import RequirementsViewpoint::*;
    public import FunctionalViewpoint::*;
    public import LogicalViewpoint::*;
    public import TechnicalViewpoint::*;
    private import Metaobjects::SemanticMetadata;

    // =========================================================================
    // 1. EngineeringMatrix: Viewpoints, Abstraction Layers, SUD & Mappings
    //    (SPES 2020 Ch. 3.4 & 3.5)
    // =========================================================================
    package EngineeringMatrix {
        private import ScalarValues::*;

        enum def SpesViewpointKind {
            doc
            /* The four orthogonal SPES 2020 engineering viewpoints (Ch. 3.5). */
            enum requirements; // Requirements Viewpoint (RV)
            enum functional; // Functional Viewpoint (FV)
            enum logical; // Logical Viewpoint (LV)
            enum technical; // Technical Viewpoint (TV)
        }

        enum def ViewPerspectiveKind {
            doc
            /* Black-box (external interface behavior) vs. white-box (internal decomposition)
             * perspective within a SPES viewpoint (Ch. 3.4, Ch. 5.3-5.4).
             */
            enum blackBox;
            enum whiteBox;
        }

        metadata def AbstractionLayer {
            doc
            /* Identifies the SPES 2020 granularity/abstraction layer at which the
             * System under Development (SUD) is examined (Ch. 3.4.1).
             * Layer 0 typically denotes the top-level system; Layer N denotes decomposed subsystems.
             */
            attribute layer : Integer;
            attribute layerName : String [0..1];
        }

        metadata def ViewpointAssignment {
            doc
            /* Annotates a package or model element with its SPES 2020 viewpoint and
             * optional black-box / white-box perspective.
             */
            attribute spesviewpoint : SpesViewpointKind;
            attribute perspective : ViewPerspectiveKind [0..1];
        }

        metadata def SystemUnderDevelopment {
            doc
            /* Marks the System under Development (SUD) at the current abstraction layer
             * (SPES 2020 Ch. 3.4.1, Glossary).
             */
            attribute layer : Integer [0..1];
        }

        metadata def OperationalContext {
            doc
            /* Marks an element belonging to the Operational System Context that interacts
             * with the SUD during execution (SPES 2020 Ch. 4.2.1, Glossary).
             */
        }

        metadata def CrossViewpointMapping {
            doc
            /* Documents a traceability mapping between models of adjacent SPES viewpoints
             * or between adjacent abstraction layers (SPES 2020 Ch. 3.5.5, 4.3, 7.3).
             */
            attribute sourceViewpoint : SpesViewpointKind;
            attribute targetViewpoint : SpesViewpointKind;
        }
    } // package EngineeringMatrix

    // =========================================================================
    // 2. RequirementsViewpoint (RV): Goal, Scenario & Solution-Oriented Models
    //    (SPES 2020 Ch. 4.2)
    // =========================================================================
    package RequirementsViewpoint {
        private import ScalarValues::*;

        enum def GoalKind {
            doc
            /* SPES 2020 Goal Model classification (Ch. 4.2.2):
             * hard goals have clear satisfaction criteria; soft goals express quality trade-offs.
             */
            enum hard;
            enum soft;
        }

        enum def GoalRefinementKind {
            doc
            /* SPES 2020 Goal decomposition operator (Ch. 4.2.2): AND vs. OR refinement. */
            enum AND;
            enum OR;
        }

        enum def GoalContributionKind {
            doc
            /* Qualitative contribution polarity between goals in a SPES Goal Model (Ch. 4.2.2). */
            enum positive;
            enum negative;
        }

        enum def ScenarioKind {
            doc
            /* SPES 2020 Scenario Model classification (Ch. 4.2.3). */
            enum main;
            enum alternative;
            enum exception;
        }

        enum def SolutionReqModelKind {
            doc
            /* SPES 2020 Solution-Oriented Requirements sub-model types (Ch. 4.2.4). */
            enum structural;
            enum operational;
            enum behavioral;
        }

        metadata def GoalData {
            doc
            /* Annotates a requirement or objective with its SPES 2020 Goal Model properties. */
            attribute kind : GoalKind;
            attribute refinement : GoalRefinementKind [0..1];
        }

        metadata def GoalConflict {
            doc
            /* Marks a dependency representing a conflict between competing goals (Ch. 4.2.2). */
        }

        metadata def GoalContribution {
            doc
            /* Marks a dependency representing a goal contribution relationship (Ch. 4.2.2). */
            attribute polarity : GoalContributionKind [0..1];
        }

        metadata def ScenarioData {
            doc
            /* Classifies a scenario or use case according to SPES 2020 Scenario Models (Ch. 4.2.3). */
            attribute kind : ScenarioKind;
        }

        metadata def SolutionRequirementData {
            doc
            /* Classifies a solution-oriented requirement artifact (Ch. 4.2.4). */
            attribute modelKind : SolutionReqModelKind;
        }
    } // package RequirementsViewpoint

    // =========================================================================
    // 3. FunctionalViewpoint (FV): Black-Box / White-Box Functions & Modes
    //    (SPES 2020 Ch. 5)
    // =========================================================================
    package FunctionalViewpoint {
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import EngineeringMatrix::ViewPerspectiveKind;

        abstract part def SystemFunction {
            doc
            /* SPES 2020 System Function: a projection of system behavior mapping inputs
             * to outputs for a specific usage purpose (Ch. 5.3-5.4, Glossary).
             */
            attribute perspective : ViewPerspectiveKind default ViewPerspectiveKind::blackBox;
        }

        abstract part systemFunction : SystemFunction [*];

        metadata def <spesFunc> SystemFunctionMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#spesFunc` typing a PartUsage as a SPES SystemFunction. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = systemFunction meta SysML::Usage;
        }

        metadata def FunctionalBlackBox {
            doc
            /* Marks a functional model element belonging to the Functional Black-Box Model (Ch. 5.3). */
        }

        metadata def FunctionalWhiteBox {
            doc
            /* Marks a functional decomposition belonging to the Functional White-Box Model (Ch. 5.4). */
        }

        metadata def OperationalMode {
            doc
            /* Marks a state or mode governing active system functions in the Functional Viewpoint (Ch. 5.3). */
        }
    } // package FunctionalViewpoint

    // =========================================================================
    // 4. LogicalViewpoint (LV): Logical Component Architecture
    //    (SPES 2020 Ch. 6)
    // =========================================================================
    package LogicalViewpoint {
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        abstract part def LogicalComponent {
            doc
            /* SPES 2020 Logical Component: encapsulates internal logical behavior realizing
             * one or more system functions behind well-defined logical interfaces (Ch. 6.3).
             */
        }

        abstract part logicalComponent : LogicalComponent [*];

        metadata def <logComp> LogicalComponentMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#logComp` typing a PartUsage as a SPES LogicalComponent. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = logicalComponent meta SysML::Usage;
        }

        metadata def LogicalChannel {
            doc
            /* Marks a connection or flow representing a platform-independent logical
             * communication channel between logical components (Ch. 6.3).
             */
        }
    } // package LogicalViewpoint

    // =========================================================================
    // 5. TechnicalViewpoint (TV): Resources, Schedulers, Tasks & Deployment
    //    (SPES 2020 Ch. 7 & Ch. 9.4)
    // =========================================================================
    package TechnicalViewpoint {
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def TechnicalResourceKind {
            doc
            /* Classification of technical hardware/platform resources (SPES 2020 Ch. 7.2). */
            enum computingResource;
            enum communicationResource;
            enum memoryResource;
            enum sensorHardware;
            enum actuatorHardware;
            enum powerSupply;
        }

        enum def SchedulingPolicyKind {
            doc
            /* Scheduler execution policy for technical computing/communication resources (Ch. 7.2.2). */
            enum fixedPriorityPreemptive;
            enum timeTriggered;
            enum roundRobin;
            enum nonPreemptive;
        }

        abstract part def TechnicalComponent {
            doc
            /* SPES 2020 Technical Component: a concrete platform resource implementing
             * one or more logical components fully or in part (Ch. 7.2, Glossary).
             */
            attribute resourceKind : TechnicalResourceKind;
        }

        abstract part technicalComponent : TechnicalComponent [*];

        metadata def <techComp> TechnicalComponentMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#techComp` typing a PartUsage as a SPES TechnicalComponent. */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = technicalComponent meta SysML::Usage;
        }

        abstract part def ComputingResource :> TechnicalComponent {
            doc
            /* Processing unit (e.g., microcontroller, core, ASIC) executing software tasks (Ch. 7.2.3). */
            :>> resourceKind = TechnicalResourceKind::computingResource;
        }

        abstract part def CommunicationResource :> TechnicalComponent {
            doc
            /* Physical communication medium (e.g., bus, network, serial link) carrying messages (Ch. 7.2.4). */
            :>> resourceKind = TechnicalResourceKind::communicationResource;
        }

        abstract action def SoftwareTask {
            doc
            /* Platform-specific schedulable software task with real-time timing attributes
             * (SPES 2020 Ch. 7.2.6 & Ch. 9.4.1).
             */
            attribute period : DurationValue [0..1];
            attribute deadline : DurationValue [0..1];
            attribute wcet : DurationValue [0..1];
            attribute priority : Integer [0..1];
        }

        abstract action softwareTask : SoftwareTask [*];

        metadata def <swTask> SoftwareTaskMetadata :> SemanticMetadata {
            doc
            /* Semantic metadata tag `#swTask` typing an ActionUsage as a SPES SoftwareTask. */
            :> annotatedElement : SysML::ActionUsage;
            :>> baseType = softwareTask meta SysML::Usage;
        }

        metadata def SchedulerConfig {
            doc
            /* Specifies the scheduling policy governing a computing or communication resource (Ch. 7.2.2). */
            attribute policy : SchedulingPolicyKind;
        }

        metadata def DeploymentMapping {
            doc
            /* Marks an allocation mapping logical components or software tasks onto
             * technical computing/communication resources (SPES 2020 Ch. 7.3).
             */
        }
    } // package TechnicalViewpoint
} // library package SPES2020SemanticLibrary
