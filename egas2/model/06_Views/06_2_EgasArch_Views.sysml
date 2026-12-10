package EgasArch_Views {
    doc
    /* 06_Views - Concrete Views Mapped 1:1 to EgasArch_Viewpoints (VP-01 ~ VP-06).
     * Exposes all architectural, behavioral, catalog, and V&V model packages
     * (00_Common ~ 05_VandV) through 13 purpose-built views supporting SPES 2020
     * review, ISO 26262 safety audits, MathWorks System Composer / Simulink /
     * Stateflow integration, and SysML v2 Reasoner formal verification.
     */
    private import StandardViewDefinitions::*;
    private import EgasArch_Common_Metadata::SafetyMechanism;
    private import EgasArch_Viewpoints::*;
    private import SysideViews::*;

    // =========================================================================
    // Views Satisfying VP-01: SPES 2020 4-Viewpoint Architecture Consistency
    // =========================================================================
    view <'VW-01'> egasContextBoundaryView : InterconnectionView {
        doc
        /* System boundary, stakeholders, and external actor interconnections (EGAS Fig 1). */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Ctx_Context::EgasContext::*;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02'> operationalScenarioView : GeneralView {
        doc
        /* Black-box operational scenarios (UC1 ~ UC5, UC_Common usages with internals). */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::deliverDriverTorque;
        expose EgasArch_Scn_Scenario::overrideTorqueOnBrake;
        expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention;
        expose EgasArch_Scn_Scenario::protectExternalTorqueRequest;
        expose EgasArch_Scn_Scenario::monitorAndProtectTorque;
        expose EgasArch_Scn_Scenario::transitionToSafeState;
    }

    // 개별 Usecase Sequence Diagram
    view <'VW-02a'> uc1SequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::deliverDriverTorque::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02b'> uc2SequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::overrideTorqueOnBrake::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02c'> uc3SequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::handleExternalTorqueIntervention::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02d'> uc4SequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::protectExternalTorqueRequest::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02e'> uc5SequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::monitorAndProtectTorque::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-02f'> ucCommonSequenceView : SequenceView {
        satisfy vp01_spesArchitecture;
        expose EgasArch_Scn_Scenario::transitionToSafeState::**;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-03-1'> FbbDecompositionView : ActionFlowView {
        doc
        /* Functional Black-Box (UF-01~15) data flows with boundary bindings. */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Fbb_Function::EgasUserFunctions;
        expose EgasArch_Fbb_Function::EgasUserFunctions::*;
        filter not (hastype SysML::ItemUsage);
    }

    view <'VW-03-2'> FwbDecompositionView : ActionFlowView {
        doc
        /* White-Box (FN-01~26) data flows. */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Fwb_Function::EgasUserFunctionsWb::**;
        filter not (hastype SysML::ItemUsage);
    }

    // 1) Layer-0 시스템 레벨: Pedal <-> ECU <-> ThrottleValve + 8개 시스템 경계 포트
    view <'VW-04-1'> logicalSystemView : InterconnectionView {
        doc
        /* Layer-0 Logical System Architecture: AccelerationPedal <-> ECU <-> ThrottleValve. */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_Logical::logicalEgasWb;
        expose EgasArch_Lwb_Logical::logicalEgasWb::*;
        filter not (hastype SysML::ItemUsage);
    }

    // 2) Layer-0 ECU 내부: EGAS 3-Level 아키텍처 (LC-01 ~ LC-06 + 15개 내부 채널)
    view <'VW-04-2'> logicalEcuInternalView : InterconnectionView {
        doc
        /* Layer-0 ECU Internal 3-Level Monitoring Architecture (LC-01 ~ LC-06, EGAS Fig 3). */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_Logical::logicalEgasWb::ecu;
        expose EgasArch_Lwb_Logical::logicalEgasWb::ecu::*;
        filter not (hastype SysML::ItemUsage);
    }

    // 3) Layer-1 SUD-L2 내부: L2 Monitor 6개 세부 모니터링 유닛 연결
    view <'VW-04-3'> l2MonitorSudView : InterconnectionView {
        doc
        /* Layer-1 SUD-L2 Decomposition: 6 monitoring units realizing SUD-L2-01 ~ SUD-L2-06. */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Lwb_L2Monitor::l2MonitorSud;
        expose EgasArch_Lwb_L2Monitor::l2MonitorSud::*;
        filter not (hastype SysML::ItemUsage);
        filter not (hastype SysML::AttributeUsage);
    }

    view <'VW-05'> hardwareTopologyView : InterconnectionView {
        doc
        /* Physical hardware nodes (MCU, L3 ASIC, PowerStage, Pedal, Throttle) and 10 typed buses. */
        satisfy vp01_spesArchitecture;
        expose EgasArch_Tv_Hardware::technicalEgasPlatform;
        expose EgasArch_Tv_Hardware::technicalEgasPlatform::*;
        filter not (hastype SysML::ItemUsage);
        //  filter not (hastype SysML::AttributeUsage);
    }

    // =========================================================================
    // Views Satisfying VP-02: Functional Safety Concept & Fault Ontology
    // =========================================================================
    view <'VW-06'> safetyRequirementsTraceMatrix : MVD::MatrixView {
        doc
        /* End-to-end derivation matrix: Concerns -> SG-01 -> FSR-01~07 -> SYSR-01~21 -> SUD-L2-01~06. */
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
        /* ISO 26262-1 causal ontology view: FLT-01~06 -> ERR-01~06 -> FAIL-01~03 -> SZ-01
         * alongside quantitative safety and standard catalog targets.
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
        /* Filtered catalog of all 22 @SafetyMechanism-tagged elements across LV and TV:
         * LSM-01~05, SM-CH-01~04, SM-PT-01~02 (via recursive ::**), SM-HW-01~02,
         * SM-TK-01~04, and PSM-01~05.
         */
        satisfy vp03_safetyMechanismChain;
        expose EgasArch_Lwb_Logical::*;
        expose EgasArch_Tv_Hardware::**;
        expose EgasArch_Tv_Tasks::*;
        expose EgasArch_Tv_Deployment::*;
        // filter @ SafetyMechanism;
    }

    view <'VW-09'> smDeploymentAllocationView : GeneralView {
        doc
        /* Logical-to-Task-to-Hardware allocations, PSM-01~05 active chains, and
         * #MitigatesFault links to FLT-01~06.
         */
        satisfy vp03_safetyMechanismChain;
        expose EgasArch_Tv_Deployment::*;
    }

    // =========================================================================
    // Views Satisfying VP-04: MathWorks System Composer & Simulink/Stateflow
    // =========================================================================
    view <'VW-10'> stateflowBehaviorView : StateTransitionView {
        doc
        /* System-level EgasBehavior and 4 Leaf Component FSMs (SM-LC04/05/06, SM-SUD02)
         * targeted for MathWorks Stateflow implementation.
         */
        satisfy vp04_simulinkSimulation;
        expose EgasArch_Beh_Behavior::EgasBehavior::*;
        expose EgasArch_Lwb_Behavior::*;
    }

    view <'VW-11'> simulinkFaultInjectionView : ActionFlowView {
        doc
        /* Complete Simulink / Simulink Test parameter & scenario bundle: periodic
         * execution tasks (Ts), all catalog thresholds/budgets, fault-injection
         * scenarios (SCN-SM01~05), and executable test cases (VER-SM01~05, VER-NOM-01).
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
        /* Static formal reasoning scope: 9 timing/schedulability assertions, all 4 CCF
         * + 2 FFI occurrences, hardware/MPU independence assertions, #MitigatesFault
         * coverage, and static analysis cases VER-ARCH-01 / VER-ARCH-02.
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
        expose EgasArch_Tv_Hardware::l3HardwareDomainIndependence;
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
        /* Complete V-Model traceability matrix proving zero overlap and 100% coverage:
         * Validation (SG-01, Shr-01~05) vs. Verification (FSR-01~07, SYSR-01~21, SUD-L2-01~06).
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
