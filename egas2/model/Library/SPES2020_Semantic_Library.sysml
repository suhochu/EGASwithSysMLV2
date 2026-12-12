library package SPES2020SemanticLibrary {
    doc
    /* What: Domain-independent SPES 2020 Methodology SysML v2 Semantic Library grounded in Pohl et al. (Springer, 2012).
     * Why: Encodes the 2D SPES Engineering Matrix (Viewpoints x Abstraction Layers) as formal SysML v2 types and metadata so architecture layers remain cleanly separated and machine-queryable.
     * Traceability: Imported across `01_Requirements`, `02_Functional`, `03_Logical`, and `04_Physical`; independent of safety standards and vehicle-specific domains.
     * Tooling: Provides semantic tags (`@AbstractionLayer`, `@GoalData`, `#FunctionalBlackBox`, `#FunctionalWhiteBox`, `ComputingResource`, `SoftwareTask`) consumed by SPES consistency views (`VW-01`–`VW-05`), Simulink sample-time mapping, and reasoner layer-isolation checks.
     * Limitations: Captures the structural/behavioral modeling vocabulary of SPES 2020 only; does not encode SPES quality-assurance process workflows or tool-specific M2M transformations.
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
        doc
        /* What: Core 2D SPES Engineering Matrix concepts defining orthogonal viewpoints, abstraction layers, System under Development (SUD), and cross-viewpoint mappings.
         * Why: Enables explicit tracking of granularity (Layer 0 system vs. Layer 1 subsystem SUD) and black-box/white-box perspective shifts.
         * Links: Used via `@AbstractionLayer` in `04_2_EgasArch_Sysr_L2Monitor` and `03_EgasArch_Lwb_L2Monitor` to separate Layer-1 SUD artifacts from Layer-0 system artifacts.
         * Limitations: Layer numbering is an integer convention (`0` = top-level SoI, `1+` = decomposed SUD); parent-child layer consistency must be verified by external queries.
         */
        private import ScalarValues::*;

        enum def SpesViewpointKind {
            doc
            /* What: Enumeration of the four orthogonal SPES 2020 engineering viewpoints (`requirements`, `functional`, `logical`, `technical`).
             * Role: Classifies packages and cross-viewpoint mappings according to SPES 2020 Ch. 3.5.
             * Limitations: Does not include V&V or ISO 42010 stakeholder views as separate SPES viewpoints.
             */
            enum requirements; // Requirements Viewpoint (RV)
            enum functional; // Functional Viewpoint (FV)
            enum logical; // Logical Viewpoint (LV)
            enum technical; // Technical Viewpoint (TV)
        }

        enum def ViewPerspectiveKind {
            doc
            /* What: Binary perspective classification (`blackBox` external interface behavior vs. `whiteBox` internal decomposition).
             * Role: Distinguishes FBB/LBB boundary models from FWB/LWB internal refinement models within a viewpoint.
             * Limitations: Does not represent grey-box or partial decomposition states.
             */
            enum blackBox;
            enum whiteBox;
        }

        metadata def AbstractionLayer {
            doc
            /* What: Metadata identifying the SPES 2020 granularity/abstraction layer (`layer`, optional `layerName`) of a System under Development (SUD).
             * Why: Prevents conflating Layer-0 system-level requirements/components with Layer-1 subsystem-internal SUD models (`l2MonitorSud`, `SUD-L2-01`–`06`).
             * Links: Attached to Layer-1 SUD requirements in `04_2_EgasArch_Sysr_L2Monitor` and Layer-1 SUD units in `03_EgasArch_Lwb_L2Monitor`.
             * Tooling: Allows views (`VW-04-3`, `VW-06`) and reasoners to filter or stratify elements by abstraction layer.
             * Limitations: Does not automatically enforce that all dependencies cross at most one abstraction layer.
             */
            attribute layer : Integer;
            attribute layerName : String [0..1];
        }

        metadata def ViewpointAssignment {
            doc
            /* What: Metadata annotating a package or element with its SPES viewpoint (`spesviewpoint`) and optional `perspective`.
             * Why: Makes viewpoint ownership machine-readable independent of directory or package naming conventions.
             * Links: Applicable to any package or architectural element across RV, FV, LV, and TV.
             * Tooling: Supports automated viewpoint partitioning and dependency-direction linting.
             * Limitations: Uses `spesviewpoint` (instead of `viewpoint`) to avoid colliding with the SysML v2 reserved keyword `viewpoint`.
             */
            attribute spesviewpoint : SpesViewpointKind;
            attribute perspective : ViewPerspectiveKind [0..1];
        }

        metadata def SystemUnderDevelopment {
            doc
            /* What: Metadata marking the System under Development (SUD) at the current SPES abstraction layer.
             * Why: Clarifies which structural element defines the problem/solution boundary being engineered at a given layer.
             * Links: Applies to the Layer-0 SoI (`egas`) or Layer-1 decomposed SUD (`l2MonitorSud`).
             * Limitations: Declarative marker only; does not automatically bind requirement `subject` scopes.
             */
            attribute layer : Integer [0..1];
        }

        metadata def OperationalContext {
            doc
            /* What: Metadata marking elements that belong to the Operational System Context interacting with the SUD during runtime.
             * Role: Separates external actors and environment systems from internal SUD components (SPES 2020 Ch. 4.2.1).
             * Limitations: Covers runtime operational context only, not development/manufacturing/maintenance enabling systems.
             */
        }

        metadata def CrossViewpointMapping {
            doc
            /* What: Metadata documenting a traceability mapping between adjacent SPES viewpoints (`sourceViewpoint` -> `targetViewpoint`).
             * Why: Makes inter-viewpoint allocation and refinement links explicitly queryable for completeness audits.
             * Links: Can annotate allocations or dependencies bridging RV→FV, FV→LV, or LV→TV.
             * Limitations: Does not validate that source and target elements actually belong to the declared viewpoints.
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
        doc
        /* What: SPES 2020 Requirements Viewpoint (RV) vocabulary for Goal Modeling, Scenario Modeling, and Solution-Oriented Requirements.
         * Why: Formalizes hard vs. soft goals, goal conflicts/contributions, and scenario classifications in `01_Requirements`.
         * Links: Used extensively in `01_Obj_Objective`, `02_1_Needs_Concern`, `03_1_Shr_Requirement`, and `03_2_Shr_Fsr`.
         * Limitations: Qualitative goal relationships (`GoalConflict`, `GoalContribution`) do not compute numerical trade-off scores.
         */
        private import ScalarValues::*;

        enum def GoalKind {
            doc
            /* What: SPES 2020 Goal classification (`hard` with binary satisfaction criteria vs. `soft` quality trade-off goals).
             * Role: Distinguishes mandatory safety/arbitration obligations from optimizable drivability/precision goals.
             * Limitations: Does not encode priority ordering among multiple `hard` goals.
             */
            enum hard;
            enum soft;
        }

        enum def GoalRefinementKind {
            doc
            /* What: SPES 2020 Goal decomposition logic (`AND` requires all sub-goals; `OR` requires at least one).
             * Role: Clarifies logical satisfaction semantics of refined objectives and stakeholder requirements.
             * Limitations: Evaluated qualitatively unless mapped to an external goal-tree reasoner.
             */
            enum AND;
            enum OR;
        }

        enum def GoalContributionKind {
            doc
            /* What: Qualitative polarity (`positive` or `negative`) of one goal's impact on another.
             * Role: Annotates `GoalContribution` dependencies in concern/goal models.
             * Limitations: Does not distinguish weak (`+`/`-`) vs. strong (`++`/`--`) contribution degrees.
             */
            enum positive;
            enum negative;
        }

        enum def ScenarioKind {
            doc
            /* What: SPES 2020 Scenario classification (`main`, `alternative`, `exception`).
             * Role: Categorizes operational use cases by nominal vs. exceptional execution flow.
             * Limitations: Complements, but does not replace, `#nominalUC`/`#safeUC` safety classification.
             */
            enum main;
            enum alternative;
            enum exception;
        }

        enum def SolutionReqModelKind {
            doc
            /* What: SPES 2020 Solution-Oriented Requirements sub-model types (`structural`, `operational`, `behavioral`).
             * Role: Classifies RV artifacts into context structure, operational scenarios, or state-based behavior.
             * Limitations: Advisory classification metadata only.
             */
            enum structural;
            enum operational;
            enum behavioral;
        }

        metadata def GoalData {
            doc
            /* What: Metadata annotating an objective or requirement with its SPES `GoalKind` (`hard`/`soft`) and optional `GoalRefinementKind`.
             * Role: Applied in `01_Obj_Objective`, `03_1_Shr_Requirement`, and `03_2_Shr_Fsr` to drive trade-off prioritization.
             * Limitations: Does not automatically constrain child requirements to inherit `hard` status.
             */
            attribute kind : GoalKind;
            attribute refinement : GoalRefinementKind [0..1];
        }

        metadata def GoalConflict {
            doc
            /* What: Dependency stereotype marking a conflict between competing concerns or goals (SPES 2020 Ch. 4.2.2).
             * Role: Explicitly captures safety-vs-drivability trade-offs in `02_1_Needs_Concern` so priority rules are auditable.
             * Limitations: Resolution policy (which goal wins) is documented in `doc` rather than encoded as a formal precedence attribute.
             */
        }

        metadata def GoalContribution {
            doc
            /* What: Dependency stereotype marking a positive or negative contribution between concerns or goals.
             * Role: Captures synergistic effects (e.g., precise torque tracking supporting drivability) in `02_1_Needs_Concern`.
             * Limitations: Polarity is optional and qualitative only.
             */
            attribute polarity : GoalContributionKind [0..1];
        }

        metadata def ScenarioData {
            doc
            /* What: Metadata classifying a scenario or use case by `ScenarioKind` (`main`, `alternative`, `exception`).
             * Role: Supports scenario coverage reviews across nominal and exception paths.
             * Limitations: Descriptive classification only.
             */
            attribute kind : ScenarioKind;
        }

        metadata def SolutionRequirementData {
            doc
            /* What: Metadata classifying a solution-oriented requirement artifact by `SolutionReqModelKind`.
             * Role: Groups RV artifacts into structural context, operational scenarios, or behavioral state models.
             * Limitations: Descriptive classification only.
             */
            attribute modelKind : SolutionReqModelKind;
        }
    } // package RequirementsViewpoint

    // =========================================================================
    // 3. FunctionalViewpoint (FV): Black-Box / White-Box Functions & Modes
    //    (SPES 2020 Ch. 5)
    // =========================================================================
    package FunctionalViewpoint {
        doc
        /* What: SPES 2020 Functional Viewpoint (FV) vocabulary for black-box user functions, white-box functional decomposition, and operational modes.
         * Why: Keeps platform-independent functional behavior strictly decoupled from logical component allocation and hardware deployment.
         * Links: Used via `#FunctionalBlackBox` in `01_EgasArch_Fbb_Function` and `#FunctionalWhiteBox` in `02_EgasArch_Fwb_Function`.
         * Limitations: Functional actions represent logical data-flow transformations without execution timing or scheduling semantics.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;
        private import EngineeringMatrix::ViewPerspectiveKind;

        abstract part def SystemFunction {
            doc
            /* What: Abstract SPES 2020 System Function mapping inputs to outputs for a specific usage purpose (`blackBox` or `whiteBox` perspective).
             * Why: Supports part-based functional modeling styles when functions are represented as structural blocks rather than SysML v2 actions.
             * Links: Available alongside `#FunctionalBlackBox` / `#FunctionalWhiteBox` action annotations.
             * Tooling: Typed via `#spesFunc` for part-based functional architecture views.
             * Limitations: In the EGAS model, user functions (`UF-01`–`15`, `FN-01`–`26`) are modeled as `ActionUsage`s rather than `PartUsage`s to leverage native `ActionFlowView` semantics.
             */
            attribute perspective : ViewPerspectiveKind default ViewPerspectiveKind::blackBox;
        }

        abstract part systemFunction : SystemFunction [*];

        metadata def <spesFunc> SystemFunctionMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#spesFunc` typing a `PartUsage` as a SPES `SystemFunction`.
             * Role: Alternative part-based functional stereotype for projects modeling functions as parts.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = systemFunction meta SysML::Usage;
        }

        metadata def FunctionalBlackBox {
            doc
            /* What: Metadata marking a functional model element belonging to the Functional Black-Box Model (SPES Ch. 5.3).
             * Role: Annotates `egasUf` (`UF-G1`) in `01_EgasArch_Fbb_Function` to denote boundary-aligned user functions.
             * Limitations: Does not automatically validate 1:1 port alignment with the RV Context boundary.
             */
        }

        metadata def FunctionalWhiteBox {
            doc
            /* What: Metadata marking a functional decomposition belonging to the Functional White-Box Model (SPES Ch. 5.4).
             * Role: Annotates `egasUfWb` (`UF-G1-WB`) in `02_EgasArch_Fwb_Function` decomposing user functions into atomic functions (`FN-01`–`26`).
             * Limitations: Does not enforce complete allocation of all child functions to Logical Components by itself.
             */
        }

        metadata def OperationalMode {
            doc
            /* What: Metadata marking a state or mode governing which system functions are active in the Functional Viewpoint.
             * Role: Links behavioral states to functional activation contexts (SPES Ch. 5.3).
             * Limitations: Mode-to-function activation tables require explicit `activeStates` bindings on each function.
             */
        }
    } // package FunctionalViewpoint

    // =========================================================================
    // 4. LogicalViewpoint (LV): Logical Component Architecture
    //    (SPES 2020 Ch. 6)
    // =========================================================================
    package LogicalViewpoint {
        doc
        /* What: SPES 2020 Logical Viewpoint (LV) vocabulary for platform-independent Logical Components and Logical Channels.
         * Why: Bridges functional decomposition (FV) to hardware/task deployment (TV) without prematurely binding to MCU/ASIC specifics.
         * Links: Available across `03_Logical`; in the EGAS model, safety-critical LCs specialize `AsilAllocatedComponent` / EGAS role types.
         * Limitations: Logical channels abstract away physical bus arbitration, transport delay, and electrical wiring.
         */
        private import ScalarValues::*;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        abstract part def LogicalComponent {
            doc
            /* What: Abstract SPES 2020 Logical Component encapsulating internal logical behavior behind well-defined logical interfaces (Ch. 6.3).
             * Why: Establishes a reusable, hardware-agnostic architectural building block for logical decomposition.
             * Links: Can be specialized directly or applied via `#logComp` in Logical Viewpoint packages.
             * Tooling: Supports logical interconnection views and FV-to-LV / LV-to-TV allocation tracking.
             * Limitations: Carries no safety integrity (`asil`) or execution timing attributes; safety-relevant LCs use `AsilAllocatedComponent` or EGAS role definitions.
             */
        }

        abstract part logicalComponent : LogicalComponent [*];

        metadata def <logComp> LogicalComponentMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#logComp` typing a `PartUsage` as a SPES `LogicalComponent`.
             * Role: Classifies platform-independent logical components in LV architectures.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = logicalComponent meta SysML::Usage;
        }

        metadata def LogicalChannel {
            doc
            /* What: Metadata marking a connection or flow as a platform-independent logical communication channel (SPES Ch. 6.3).
             * Role: Distinguishes logical signal paths from physical buses prior to TV deployment mapping.
             * Limitations: Does not model bandwidth, latency, or E2E protocol protection.
             */
        }
    } // package LogicalViewpoint

    // =========================================================================
    // 5. TechnicalViewpoint (TV): Resources, Schedulers, Tasks & Deployment
    //    (SPES 2020 Ch. 7 & Ch. 9.4)
    // =========================================================================
    package TechnicalViewpoint {
        doc
        /* What: SPES 2020 Technical Viewpoint (TV) vocabulary for hardware/communication resources, schedulers, real-time software tasks, and deployment mappings.
         * Why: Formalizes concrete execution platforms and timing parameters required for schedulability analysis, FFI verification, and Simulink code/model parameterization.
         * Links: Specialized by `EgasComputingResource` in `01_egasarch_Tv_hardware` and `ExecutionTask` / `Scheduler` in `02_egasArch_Tv_Tasks`.
         * Limitations: Represents static worst-case timing parameters (`period`, `deadline`, `wcet`); does not model dynamic cache effects, bus contention, or OS jitter.
         */
        private import ScalarValues::*;
        private import ISQ::DurationValue;
        private import Metaobjects::SemanticMetadata;
        private import SysML::*;

        enum def TechnicalResourceKind {
            doc
            /* What: Classification of physical platform resources (`computingResource`, `communicationResource`, `memoryResource`, `sensorHardware`, `actuatorHardware`, `powerSupply`).
             * Role: Categorizes technical components by hardware role for platform topology and FFI/CCF analysis.
             * Limitations: High-level categories only; does not capture specific silicon families or electrical ratings.
             */
            enum computingResource;
            enum communicationResource;
            enum memoryResource;
            enum sensorHardware;
            enum actuatorHardware;
            enum powerSupply;
        }

        enum def SchedulingPolicyKind {
            doc
            /* What: Real-time scheduler execution policies (`fixedPriorityPreemptive`, `timeTriggered`, `roundRobin`, `nonPreemptive`).
             * Role: Parameterizes `Scheduler` usages (`mcuScheduler`, `l3AsicScheduler`) in `02_egasArch_Tv_Tasks`.
             * Limitations: Names the scheduling policy only; does not encode priority-inheritance protocols or exact time-slot tables.
             */
            enum fixedPriorityPreemptive;
            enum timeTriggered;
            enum roundRobin;
            enum nonPreemptive;
        }

        abstract part def TechnicalComponent {
            doc
            /* What: Abstract SPES 2020 Technical Component representing a concrete hardware or platform resource implementing logical components (Ch. 7.2).
             * Why: Provides a typed root for computing, communication, sensor, actuator, and power resources in TV.
             * Links: Specialized by `ComputingResource` and `CommunicationResource`.
             * Tooling: Enables hardware inventory queries and LV-to-TV deployment completeness checks.
             * Limitations: Does not include reliability metrics (FIT, thermal derating) or mechanical packaging attributes.
             */
            attribute resourceKind : TechnicalResourceKind;
        }

        abstract part technicalComponent : TechnicalComponent [*];

        metadata def <techComp> TechnicalComponentMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#techComp` typing a `PartUsage` as a SPES `TechnicalComponent`.
             * Role: Classifies physical hardware nodes in Technical Viewpoint models.
             * Limitations: Restricted to `SysML::PartUsage`.
             */
            :> annotatedElement : SysML::PartUsage;
            :>> baseType = technicalComponent meta SysML::Usage;
        }

        abstract part def ComputingResource :> TechnicalComponent {
            doc
            /* What: Abstract processing unit (e.g., microcontroller, core, ASIC) executing scheduled software tasks (SPES Ch. 7.2.3).
             * Why: Separates active execution hosts from passive buses, sensors, and actuators for scheduling and physical-isolation reasoning.
             * Links: Specialized by `EgasComputingResource` in `01_egasarch_Tv_hardware` (`mcu`, `l3Asic`).
             * Tooling: Serves as the host-node target for `Scheduler.hostNode` and L3-vs-MCU node-independence checks in `VER-ARCH-02`.
             * Limitations: Abstracts multi-core topology, memory hierarchy, and hardware peripherals unless added by project specializations.
             */
            :>> resourceKind = TechnicalResourceKind::computingResource;
        }

        abstract part def CommunicationResource :> TechnicalComponent {
            doc
            /* What: Abstract physical communication medium (bus, network, serial link) carrying messages between technical components (SPES Ch. 7.2.4).
             * Why: Provides a part-based representation of physical buses for deployment and transport-delay modeling.
             * Links: Available for part-based bus modeling; in the EGAS model, buses are modeled as typed `connection def`s (`PhysicalCommunicationChannel`) to bind endpoints natively.
             * Limitations: Does not model arbitration frames, bitrates, or bus-load utilization equations directly.
             */
            :>> resourceKind = TechnicalResourceKind::communicationResource;
        }

        abstract action def SoftwareTask {
            doc
            /* What: Abstract platform-specific schedulable software task carrying real-time timing attributes (`period`, `deadline`, `wcet`, `priority`).
             * Why: Bridges logical functions to timed platform execution so schedulability and end-to-end FDTI/FRTI latencies can be formally verified.
             * Links: Specialized by `ExecutionTask` in `02_egasArch_Tv_Tasks` (`l1ControlTask`, `l2MonitorTask`, `l2ReactionOutputTask`, `l3QnaTask`).
             * Tooling: Maps `period` directly to Simulink discrete Sample Time (`Ts`) and `wcet`/`deadline` to `VER-ARCH-01` schedulability reasoning.
             * Limitations: Assumes periodic release with static WCET; does not model sporadic/event-triggered interrupts, blocking times, or context-switch overhead.
             */
            attribute period : DurationValue [0..1];
            attribute deadline : DurationValue [0..1];
            attribute wcet : DurationValue [0..1];
            attribute priority : Integer [0..1];
        }

        abstract action softwareTask : SoftwareTask [*];

        metadata def <swTask> SoftwareTaskMetadata :> SemanticMetadata {
            doc
            /* What: Semantic metadata tag `#swTask` typing an `ActionUsage` as a SPES `SoftwareTask`.
             * Role: Identifies schedulable real-time software tasks in Technical Viewpoint models.
             * Limitations: Restricted to `SysML::ActionUsage`.
             */
            :> annotatedElement : SysML::ActionUsage;
            :>> baseType = softwareTask meta SysML::Usage;
        }

        metadata def SchedulerConfig {
            doc
            /* What: Metadata specifying the `SchedulingPolicyKind` governing a computing or communication resource.
             * Role: Lightweight alternative when scheduling policy is attached directly to a node rather than a dedicated `Scheduler` part.
             * Limitations: Advisory metadata; does not bind task lists to the scheduler.
             */
            attribute policy : SchedulingPolicyKind;
        }

        metadata def DeploymentMapping {
            doc
            /* What: Metadata marking an allocation mapping logical components or software tasks onto technical resources (SPES Ch. 7.3).
             * Role: Highlights LV-to-TV deployment allocations for traceability and FFI audits.
             * Limitations: Does not verify resource capacity or ASIL compatibility automatically.
             */
        }
    } // package TechnicalViewpoint
} // library package SPES2020SemanticLibrary
