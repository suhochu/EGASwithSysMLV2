package EgasArch_Viewpoints {
    doc
    /* 06_Views - Viewpoint Definitions & Usages (ISO/IEC/IEEE 42010 & SPES 2020).
     * Defines 6 stakeholder-oriented Viewpoints (VP-01 ~ VP-06) framing 100% of
     * stakeholders (3/3) and concerns (6/6) and directly aligned with the 4 project
     * objectives:
     *   1. SPES 2020 4-viewpoint EGAS v6.0 architecture validation (VP-01, VP-02)
     *   2. End-to-End Safety Mechanisms & MathWorks Simulink/Stateflow integration (VP-03, VP-04)
     *   3. Ontology-based semantic reasoning for timing, CCF/FFI, and fault coverage (VP-05)
     *   4. Clean ISO 26262 V-Model V&V compliance & technical documentation (VP-06).
     */
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Needs_Concern::*;
    private import EgasArch_Ctx_Context::EgasSystem;
    private import EgasArch_Tv_Hardware::TechnicalEgasPlatform;

    // =========================================================================
    // VP-01: SPES 2020 4-Viewpoint Architecture Consistency (Goal 1)
    // =========================================================================
    viewpoint <'VP-01'> vp01_spesArchitecture {
        doc
        /* Frames end-to-end SPES 2020 decomposition across Requirements (Context &
         * Operational Scenarios UC1~UC5/UC_Common), Functional (UF-01~15 / FN-01~26),
         * Logical (LBB -> LWB LC-01~06 / SUD-L2), and Technical Hardware Topology
         * (TechnicalEgasPlatform).
         */
        subject egasSystem : EgasSystem;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame concern arbitration : TorqueArbitrationConcern;
        frame concern precision : PreciseControlConcern;
        frame concern drivability : DrivabilityAndResponseConcern;
    }

    // =========================================================================
    // VP-02: ISO 26262 Functional Safety Concept & Fault Ontology (Goals 1 & 3)
    // =========================================================================
    viewpoint <'VP-02'> vp02_functionalSafetyConcept {
        doc
        /* Frames ISO 26262 safety traceability from HARA (SZ-01~04) and Safety Goal
         * (SG-01) through FSR-01~07, SYSR-01~21, and SUD-L2-01~06, together with
         * first-class Fault -> Error -> Failure -> SZ-01 causal propagation.
         */
        subject egasSystem : EgasSystem;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame concern unintendedAccel : UnintendedAccelerationConcern;
        frame concern safetyCompliance : FunctionalSafetyConcern;
    }

    // =========================================================================
    // VP-03: End-to-End Safety Mechanism Chain & Deployment (Goal 2)
    // =========================================================================
    viewpoint <'VP-03'> vp03_safetyMechanismChain {
        doc
        /* Isolates the 5 End-to-End Safety Mechanisms (LSM-01~05 -> PSM-01~05) and
         * all 22 @SafetyMechanism-tagged active elements (SM-HW, SM-PT, SM-CH,
         * SM-TK, LSM, PSM), excluding generic host containers and fault targets.
         */
        subject platform : TechnicalEgasPlatform;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        frame concern hwFailure : HardwareFailureConcern;
        frame concern unintendedAccel : UnintendedAccelerationConcern;
    }

    // =========================================================================
    // VP-04: MathWorks System Composer & Simulink/Stateflow Integration (Goal 2)
    // =========================================================================
    viewpoint <'VP-04'> vp04_simulinkSimulation {
        doc
        /* Frames executable simulation artifacts mapped 1:1 to MathWorks tools:
         *   - Stateflow: EgasBehavior & Leaf FSMs (SM-LC04/05/06, SM-SUD02)
         *   - Simulink Sample Times & Parameters: ExecutionTasks & Catalog Targets
         *   - Simulink Test Sequences: SCN-SM01~05, VER-SM01~05, and VER-NOM-01.
         */
        subject egasSystem : EgasSystem;
        stakeholder architect : PlatformEngineer;
        frame concern hwFailure : HardwareFailureConcern;
        frame concern arbitration : TorqueArbitrationConcern;
    }

    // =========================================================================
    // VP-05: Ontology & Formal Semantic Reasoning (Goal 3)
    // =========================================================================
    viewpoint <'VP-05'> vp05_ontologyReasoning {
        doc
        /* Frames formal constraints and strongly-typed ontology graphs evaluated by
         * a SysML v2 Reasoner prior to simulation: MCU schedulability, L3 Q&A cycle,
         * analytical FDTI/FRTI budgets, all 4 CCF + 2 FFI independence assertions,
         * and 100% SafetyFault mitigation coverage (#MitigatesFault).
         */
        subject platform : TechnicalEgasPlatform;
        stakeholder regulator : SafetyRegulator;
        stakeholder architect : PlatformEngineer;
        frame concern safetyCompliance : FunctionalSafetyConcern;
        frame concern hwFailure : HardwareFailureConcern;
    }

    // =========================================================================
    // VP-06: ISO 26262 V-Model V&V Coverage & Compliance (Goals 1, 2, 3, 4)
    // =========================================================================

    viewpoint <'VP-06'> vp06_vandVCoverage {
        doc
        /* Frames strict V-Model separation with zero requirement overlap:
         *   - Validation (Clause 8): SG-01 + Shr-01~05 (6 cases)
         *   - Verification (Clause 7): FSR-01~07 + SYSR-01~21 + SUD-L2-01~06 (8 cases).
         */
        subject egasSystem : EgasSystem;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame concern safetyCompliance : FunctionalSafetyConcern;
        frame concern unintendedAccel : UnintendedAccelerationConcern;
    }
} // package EgasArch_Viewpoints
