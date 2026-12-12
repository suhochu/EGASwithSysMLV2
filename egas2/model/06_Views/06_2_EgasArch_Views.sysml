package EgasArch_Views {
    doc
    /* What: Concrete ISO/IEC/IEEE 42010 & SysML v2 View usages (`VW-01` through `VW-13`,
     *       including sequence sub-views `VW-02a`..`VW-02f`, functional views `VW-03-1`/`03-2`,
     *       and logical views `VW-04-1`..`04-3`) mapped to `EgasArch_Viewpoints` (`VP-01`..`VP-06`).
     * Why: Exposes every architectural, behavioral, catalog, and V&V package (`00_Common` through
     *      `05_VandV`) through curated diagrams, sequence views, and traceability matrices tailored
     *      for SPES 2020 review, ISO 26262 audits, MathWorks integration, and formal reasoning.
     * Traceability:
     *   - Upstream: Satisfies `VP-01`..`VP-06` in `EgasArch_Viewpoints`; exposes elements across
     *               all 6 architecture layers (`00_Common`..`05_VandV`).
     *   - Downstream: Consumed directly by SysIDE diagram/matrix renderers (`SysideViews::*`,
     *                 `StandardViewDefinitions::*`) and automated documentation exporters.
     * Tooling: Uses `InterconnectionView`, `SequenceView`, `ActionFlowView`, `StateTransitionView`,
     *          `GeneralView`, `GridView`, and `MVD::MatrixView` with explicit `expose` and `filter`
     *          clauses to suppress visual clutter (`ItemUsage`, `AttributeUsage`).
     * Limitations: `VW-08` currently has `filter @ EgasItemSafetyMechanism` commented out pending
     *              full SysIDE metadata-filter support; `MVD::MatrixView` depends on `SysideViews`.
     */
    private import StandardViewDefinitions::*;
    private import EgasArch_Common_Metadata::EgasItemSafetyMechanism;
    private import EgasArch_Viewpoints::*;
    private import SysideViews::*;

    // =========================================================================
    // Views Satisfying VP-01: SPES 2020 4-Viewpoint Architecture Consistency
    // =========================================================================
    view <'VW-01'> egasContextBoundaryView : InterconnectionView {
        doc
        /* What: System context interconnection view showing the EGAS boundary, stakeholders,
         *       and external actor port connections (`EGAS Fig 1`).
         * Role: Satisfies `VP-01` by exposing `egasContext::*` while filtering out `ItemUsage` clutter.
         * Limitations: Hides internal ECU component decomposition (shown in `VW-04-2`).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Ctx_Context::egasContext::*;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02'> operationalScenarioView : GeneralView {
        doc
        /* What: Overview of all 6 black-box operational and safety use cases (`UC1`..`UC5`, `UC_Common`).
         * Role: Satisfies `VP-01` as the index view linking requirements to individual sequence views (`VW-02a`..`02f`).
         * Limitations: Shows high-level use-case structure; detailed message ordering is in `VW-02a`..`02f`.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::deliverDriverTorque;
        expose EgasArch_Scn_Scenario::overrideTorqueOnBrake;
        expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention;
        expose EgasArch_Scn_Scenario::protectExternalTorqueRequest;
        expose EgasArch_Scn_Scenario::monitorAndProtectTorque;
        expose EgasArch_Scn_Scenario::transitionToSafeState;
    }

    // Individual Use Case Sequence Diagrams
    view <'VW-02a'> uc1SequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC1` (`deliverDriverTorque`) boundary message exchanges.
         * Role: Visualizes nominal driver-demand timing contract (`pedalResponseBudget`) for `VP-01`.
         * Limitations: Excludes internal ECU message hops (black-box boundary only).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::deliverDriverTorque::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02b'> uc2SequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC2` (`overrideTorqueOnBrake`) boundary message exchanges.
         * Role: Visualizes nominal brake-override arbitration and release flow for `VP-01`.
         * Limitations: Covers nominal brake override only; brake-switch faults appear in `VW-02e`.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::overrideTorqueOnBrake::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02c'> uc3SequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC3` (`handleExternalTorqueIntervention`) boundary exchanges.
         * Role: Visualizes nominal external ECU torque reduction and release sequence for `VP-01`.
         * Limitations: Covers valid reduction requests only; faulty requests appear in `VW-02d`.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02d'> uc4SequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC4` (`protectExternalTorqueRequest`) fault detection and `UC_Common` call.
         * Role: Visualizes `FSR-04` external-request FDTI + FRTI boundary sequence for `VP-01`.
         * Limitations: Abstracts internal CAN E2E checking logic.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::protectExternalTorqueRequest::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02e'> uc5SequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC5` (`monitorAndProtectTorque`) fault onset, confirmation, and `UC_Common`.
         * Role: Visualizes core unintended-acceleration protection (`FSR-01`..`03`, `05`..`07`) for `VP-01`.
         * Limitations: Aggregates sensor, actuator, torque-excess, and controller faults into black-box events.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::monitorAndProtectTorque::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02f'> ucCommonSequenceView : SequenceView {
        doc
        /* What: Sequence view of `UC_Common` (`transitionToSafeState`) FRTI safe-output broadcast.
         * Role: Visualizes synchronized safe air/fuel outputs and optical driver warning for `VP-01`.
         * Limitations: FRTI scope only; fault detection precedes `faultConfirmed`.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::transitionToSafeState::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-03-1'> FbbDecompositionView : ActionFlowView {
        doc
        /* What: Functional Black-Box (`UF-01`..`15`) action-flow diagram with boundary bindings.
         * Role: Satisfies `VP-01` by showing end-to-end inter-UF signal flows across `egasUf`.
         * Limitations: Hides atomic white-box `FN-01`..`26` decomposition (shown in `VW-03-2`).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Fbb_Function::egasUf;
        expose EgasArch_Fbb_Function::egasUf::*;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-03-2'> FwbDecompositionView : ActionFlowView {
        doc
        /* What: Functional White-Box (`FN-01`..`26`) recursive action-flow diagram.
         * Role: Satisfies `VP-01` by exposing atomic function decomposition inside `egasUfWb`.
         * Limitations: Dense diagram due to recursive `::**` exposure; best inspected per UF sub-tree.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Fwb_Function::egasUfWb::**;
        filter not (hastype SysML::ItemUsage);
    }

    // 1) Layer-0 System Level: Pedal <-> ECU <-> ThrottleValve + 8 system boundary ports
    view <'VW-04-1'> logicalSystemView : InterconnectionView {
        doc
        /* What: Layer-0 Logical System Architecture showing `AccelerationPedal <-> ECU <-> ThrottleValve`
         *       and all 8 external system boundary ports.
         * Role: Satisfies `VP-01` as the top-level logical interconnection diagram.
         * Limitations: Hides internal ECU 3-level components (shown in `VW-04-2`).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_Logical::logicalEgasWb;
        expose EgasArch_Lwb_Logical::logicalEgasWb::*;
        filter not (hastype SysML::ItemUsage);
    }

    // 2) Layer-0 ECU Internal: EGAS 3-Level Architecture (LC-01 ~ LC-06 + 15 internal channels)
    view <'VW-04-2'> logicalEcuInternalView : InterconnectionView {
        doc
        /* What: Layer-0 ECU internal interconnection view showing the EGAS 3-level monitoring
         *       architecture (`LC-01`..`LC-06`) and all 15 named internal logical channels (`EGAS Fig 3`).
         * Role: Satisfies `VP-01` by clarifying L1/L2/L3 logical separation and shut-off bypass paths.
         * Limitations: Hides Layer-1 `l2MonitorSud` internal units (shown in `VW-04-3`).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_Logical::logicalEgasWb::ecu;
        expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::*;
        filter not (hastype SysML::ItemUsage);
    }

    // 3) Layer-1 SUD-L2 Internal: 6 detailed L2 Monitor unit interconnections
    view <'VW-04-3'> l2MonitorSudView : InterconnectionView {
        doc
        /* What: Layer-1 `SUD-L2` interconnection view exposing the 6 internal `l2MonitorSud`
         *       monitoring units realizing `SUD-L2-01`..`06`.
         * Role: Satisfies `VP-01` by demonstrating SPES 2020 vertical granularity refinement.
         * Limitations: Filters out `ItemUsage` and `AttributeUsage` to preserve port/channel readability.
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_L2Monitor::l2MonitorSud;
        expose EgasArch_Lwb_L2Monitor::l2MonitorSud::*;
        filter not (hastype SysML::ItemUsage);
        filter not (hastype SysML::AttributeUsage);
    }

    view <'VW-05'> hardwareTopologyView : InterconnectionView {
        doc
        /* What: Physical hardware topology view exposing all 5 hardware nodes (`HW-PED`, `HW-MCU`,
         *       `HW-L3`, `HW-PWR`, `HW-THR`) and 10 typed physical buses in `technicalEgasPlatform`.
         * Role: Satisfies `VP-01` by visualizing physical power/clock isolation and hardwired shut-off lines.
         * Limitations: Does not overlay software task allocations (shown in `VW-09`).
         */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Tv_Hardware::technicalEgasPlatform;
        expose EgasArch_Tv_Hardware::technicalEgasPlatform::*;
        filter not (hastype SysML::ItemUsage);
        // filter not (hastype SysML::AttributeUsage);
    }

    // =========================================================================
    // Views Satisfying VP-02: Functional Safety Concept & Fault Ontology
    // =========================================================================
    view <'VW-06'> safetyRequirementsTraceMatrix : MVD::MatrixView {
        doc
        /* What: End-to-end safety requirement derivation matrix tracing `Concerns -> SG-01 ->
         *       FSR-01..07 -> SYSR-01..21 -> SUD-L2-01..06` via `MVD::MatrixView`.
         * Why: Provides a single auditable ISO 26262 traceability matrix proving zero orphan
         *      safety requirements across abstraction layers.
         * Links: Satisfies `VP-02` (`vp02_functionalSafetyConcept`); exposes `02_1`, `02_3`,
         *        `03_2`, `04_1`, and `04_2`.
         * Tooling: Uses SysIDE `MVD::MatrixView` with `rowView`/`columnView`/`cellView` (`row2col`).
         * Limitations: Relies on `SysideViews` matrix rendering extension.
         */
        satisfy vp02_functionalSafetyConcept;

        view :>> rowView {
            attribute :>> includeReferenceElements = true;
            attribute :>> representation = Rep::combinedName;
            expose EgasArch_Needs_Concern::*;
            expose EgasArch_Safety_Goal::*;
            expose EgasArch_Shr_Fsr::*;
            expose EgasArch_Sysr_Requirement::*;
            filter @ SysML::RequirementUsage;
        }

        view :>> columnView {
            attribute :>> includeReferenceElements = true;
            attribute :>> representation = Rep::combinedName;
            attribute :>> verticalColumnNames = true;
            expose EgasArch_Safety_Goal::*;
            expose EgasArch_Shr_Fsr::*;
            expose EgasArch_Sysr_Requirement::*;
            expose EgasArch_Sysr_L2Monitor::*;
            filter @ SysML::RequirementUsage;
        }

        view :>> cellView {
            expose EgasArch_Safety_Goal::**;
            expose EgasArch_Shr_Fsr::**;
            expose EgasArch_Sysr_Requirement::**;
            expose EgasArch_Sysr_L2Monitor::**;
            attribute :>> direction = Dir::row2col;
        }
    }

    view <'VW-07'> faultPropagationOntologyView : GeneralView {
        doc
        /* What: ISO 26262-1 causal fault ontology view exposing `FLT-01..06 -> ERR-01..06 ->
         *       FAIL-01..03 -> SZ-01` alongside `sg01` and quantitative safety/EGAS catalogs.
         * Role: Satisfies `VP-02` by visualizing end-to-end fault-to-hazard propagation and targets.
         * Limitations: Does not display mitigating `LSM`/`PSM` chains (shown in `VW-09` and `VW-12`).
         */
        satisfy vp02_functionalSafetyConcept;
        expose EgasArch_Common_Faults::*;
        expose EgasArch_Safety_Goal::sg01;
        expose EgasArch_Common_Catalog_SafetyTargets::*;
        expose EgasArch_Common_Catalog_EgasStandard::*;
    }

    // =========================================================================
    // Views Satisfying VP-03: End-to-End Safety Mechanism Chain & Deployment
    // =========================================================================
    view <'VW-08'> safetyMechanismCatalogMatrix : GridView {
        doc
        /* What: Tabular catalog view of all 22 `@EgasItemSafetyMechanism`-tagged active safety
         *       elements across Logical and Technical layers (`LSM-01..05`, `SM-CH-01..04`,
         *       `SM-PT-01..02`, `SM-HW-01..02`, `SM-TK-01..04`, `PSM-01..05`).
         * Why: Gives safety assessors a unified inventory of active detection and reaction elements.
         * Links: Satisfies `VP-03`; exposes `EgasArch_Lwb_Logical`, `EgasArch_Tv_Hardware::**`,
         *        `EgasArch_Tv_Tasks`, and `EgasArch_Tv_Deployment`.
         * Limitations: Metadata filter `// filter @ EgasItemSafetyMechanism;` is currently commented
         *              out pending renderer support, so untagged siblings may appear in raw grid output.
         */
        satisfy vp03_safetyMechanismChain;
        expose EgasArch_Lwb_Logical::*;
        expose EgasArch_Tv_Hardware::**;
        expose EgasArch_Tv_Tasks::*;
        expose EgasArch_Tv_Deployment::*;
        // filter @ EgasItemSafetyMechanism;
    }

    view <'VW-09'> smDeploymentAllocationView : GeneralView {
        doc
        /* What: Deployment overview exposing LC-to-Task-to-Hardware allocations, `PSM-01..05`
         *       active safety chains, FFI satisfactions, and `#MitigatesFault` links to `FLT-01..06`.
         * Role: Satisfies `VP-03` by showing how each logical safety mechanism maps onto physical assets.
         * Limitations: Shows allocation/deployment graph without timing metrics (shown in `VW-11`/`VW-12`).
         */
        satisfy vp03_safetyMechanismChain;
        expose EgasArch_Tv_Deployment::*;
    }

    // =========================================================================
    // Views Satisfying VP-04: MathWorks System Composer & Simulink/Stateflow
    // =========================================================================
    view <'VW-10'> stateflowBehaviorView : StateTransitionView {
        doc
        /* What: State-transition view exposing system-level `EgasBehavior` and all 4 leaf-component
         *       state machines (`SM-LC04`, `SM-LC05`, `SM-LC06`, `SM-SUD02`).
         * Role: Satisfies `VP-04` as the direct behavioral specification for MathWorks Stateflow charts.
         * Limitations: Displays discrete mode/latching transitions without continuous plant equations.
         */
        satisfy vp04_simulinkSimulation;
        expose EgasArch_Beh_Behavior::EgasBehavior::*;
        expose EgasArch_Lwb_Behavior::*;
    }

    view <'VW-11'> simulinkFaultInjectionView : ActionFlowView {
        doc
        /* What: Complete Simulink / Simulink Test parameter and scenario bundle exposing periodic
         *       tasks (`Ts`), all quantitative catalogs, fault-injection scenarios (`SCN-SM01..05`),
         *       and executable verification tests (`VER-SM01..05`, `VER-NOM-01`).
         * Why: Consolidates every parameter and fault-injection test sequence required to drive
         *      automated MathWorks MIL/SIL verification without missing constants.
         * Links: Satisfies `VP-04`; exposes `00_Common` catalogs, `04_Physical` tasks/scenarios,
         *        and `05_2` Layer A/C verification cases.
         * Limitations: Excludes static formal-analysis cases (`VER-ARCH-01`, `VER-ARCH-02`).
         */
        satisfy vp04_simulinkSimulation;
        expose EgasArch_Common_Catalog_EgasStandard::*;
        expose EgasArch_Common_Catalog_RequirementTargets::*;
        expose EgasArch_Common_Catalog_SafetyTargets::*;
        expose EgasArch_Tv_Tasks::*;
        expose EgasArch_Tv_Scenarios::*;
        expose EgasArch_Ver_Verification::sm01PedalFaultVerification;
        expose EgasArch_Ver_Verification::sm02TorqueExcessVerification;
        expose EgasArch_Ver_Verification::sm03ThrottleActuatorVerification;
        expose EgasArch_Ver_Verification::sm04ExternalRequestVerification;
        expose EgasArch_Ver_Verification::sm05L3ShutOffVerification;
        expose EgasArch_Ver_Verification::nominalDrivingBaselineVerification;
    }

    // =========================================================================
    // Views Satisfying VP-05: Ontology & Formal Semantic Reasoning
    // =========================================================================
    view <'VW-12'> reasonerFormalAuditMatrix : GridView {
        doc
        /* What: Formal audit grid exposing the complete static-reasoning scope: `FLT-01..06`,
         *       timing catalogs, all 4 CCFs, 2 FFI requirements, tasks, deployment, and static
         *       verification cases `VER-ARCH-01` (timing/schedulability) and `VER-ARCH-02` (CCF/FFI).
         * Why: Gives SysML v2 reasoners and safety auditors a self-contained slice for verifying
         *      architectural soundness prior to dynamic simulation.
         * Links: Satisfies `VP-05` (`vp05_ontologyReasoning`).
         * Limitations: Static architectural audit scope only; dynamic test verdicts live in `VW-11`.
         */
        satisfy vp05_ontologyReasoning;
        expose EgasArch_Common_Faults::*;
        expose EgasArch_Common_Catalog_EgasStandard::*;
        expose EgasArch_Common_Catalog_SafetyTargets::*;
        expose EgasArch_Lwb_Logical::ccfSharedAccelerationInput;
        expose EgasArch_Lwb_Logical::ccfSharedSensorInput;
        expose EgasArch_Lwb_Logical::ccfSharedThrottleFeedbackPath;
        expose EgasArch_Lwb_Logical::ccfSharedEcu;
        expose EgasArch_Lwb_Logical::indepL2FromL1;
        expose EgasArch_Lwb_Logical::indepL3FromL1L2;
        expose EgasArch_Tv_Tasks::*;
        expose EgasArch_Tv_Deployment::*;
        expose EgasArch_Ver_Verification::timingAndSchedulabilityAnalysis;
        expose EgasArch_Ver_Verification::independenceAndFaultCoverageAnalysis;
    }

    // =========================================================================
    // Views Satisfying VP-06: ISO 26262 V-Model V&V Coverage & Compliance
    // =========================================================================
    view <'VW-13'> vModelComplianceMatrix : GridView {
        doc
        /* What: Complete ISO 26262 V-Model traceability grid proving 100% requirement coverage
         *       and zero overlap between Validation (`SG-01`, `Shr-01..05`) and Verification
         *       (`FSR-01..07`, `SYSR-01..21`, `SUD-L2-01..06`).
         * Why: Serves as the executive compliance dashboard for ISO 26262 functional safety audits.
         * Links: Satisfies `VP-06` (`vp06_vandVCoverage`); exposes all requirement and V&V packages.
         * Limitations: Tracks model-level verification links; external test logs are not embedded.
         */
        satisfy vp06_vandVCoverage;
        expose EgasArch_Safety_Goal::*;
        expose EgasArch_Shr_Requirement::*;
        expose EgasArch_Shr_Fsr::*;
        expose EgasArch_Sysr_Requirement::*;
        expose EgasArch_Sysr_L2Monitor::*;
        expose EgasArch_Val_Validation::*;
        expose EgasArch_Ver_Verification::*;
    }
} // package EgasArch_Views
