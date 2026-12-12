package EgasArch_Viewpoints {
    doc
    /* What: ISO/IEC/IEEE 42010 & SPES 2020 Viewpoint definitions (`VP-01` through `VP-06`)
     *       framing 100% of project stakeholders (`Driver`, `PlatformEngineer`, `SafetyRegulator`)
     *       and 100% of stakeholder concerns (6/6) across four project goals: SPES 4-viewpoint
     *       consistency, end-to-end safety mechanisms / Simulink integration, ontology-based
     *       formal reasoning, and ISO 26262 V-Model V&V compliance.
     * Why: Establishes explicit stakeholder-to-concern contracts governing what every concrete
     *      diagram, matrix, and audit view in `EgasArch_Views` must answer.
     * Traceability:
     *   - Upstream: Imports stakeholders from `EgasArch_Needs_Stakeholder`, concerns from
     *               `EgasArch_Needs_Concern`, and subjects from `EgasArch_Ctx_Context` and
     *               `EgasArch_Tv_Hardware`.
     *   - Downstream: Satisfied 1:1 / 1:N by the concrete views (`VW-01`..`VW-13`) in
     *                 `EgasArch_Views` (`06_2_EgasArch_Views.sysml`).
     * Tooling: Uses standard SysML v2 `viewpoint`, `stakeholder`, and `frame` clauses so
     *          ISO 42010 completeness checkers can verify zero unframed concerns or orphaned views.
     * Limitations: Defines viewpoint governance contracts only; concrete rendering rules,
     *              filters, and exposed package scopes live in `EgasArch_Views`.
     */
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Needs_Concern::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Tv_Hardware::technicalEgasPlatform;

    // =========================================================================
    // VP-01: SPES 2020 4-Viewpoint Architecture Consistency (Goal 1)
    // =========================================================================
    viewpoint <'VP-01'> vp01_spesArchitecture {
        doc
        /* What: Architecture consistency viewpoint (`VP-01`) framing end-to-end SPES 2020
         *       decomposition across Requirements (`egasContext`, `UC1`..`UC5`/`UC_Common`),
         *       Functional (`UF-01`..`15`, `FN-01`..`26`), Logical (`LBB` -> `LWB` `LC-01`..`06`,
         *       `SUD-L2`), and Technical Hardware Topology (`technicalEgasPlatform`).
         * Why: Gives platform engineers, regulators, and driver representatives a coherent
         *      structural and behavioral baseline across all four SPES viewpoints.
         * Links: Frames `torqueArbitrationConcern`, `preciseControlConcern`, and
         *        `drivabilityAndResponseConcern`; satisfied by `VW-01` through `VW-05`.
         * Limitations: Focuses on structural/functional decomposition; quantitative safety
         *              reasoning and V&V verdicts are separated into `VP-05` and `VP-06`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame torqueArbitrationConcern;
        frame preciseControlConcern;
        frame drivabilityAndResponseConcern;
    }

    // =========================================================================
    // VP-02: ISO 26262 Functional Safety Concept & Fault Ontology (Goals 1 & 3)
    // =========================================================================
    viewpoint <'VP-02'> vp02_functionalSafetyConcept {
        doc
        /* What: Functional safety concept viewpoint (`VP-02`) framing ISO 26262 safety
         *       traceability from HARA (`SZ-01`..`04`) and Safety Goal (`SG-01`) through
         *       `FSR-01`..`07`, `SYSR-01`..`21`, and `SUD-L2-01`..`06`, alongside the
         *       `Fault -> Error -> Failure -> SZ-01` causal ontology.
         * Why: Enables safety regulators and driver-safety reviewers to audit complete top-down
         *      requirement derivation and fault-to-hazard causality.
         * Links: Frames `unintendedAccelerationConcern` and `functionalSafetyConcern`;
         *        satisfied by `VW-06` and `VW-07`.
         * Limitations: Does not expose physical deployment chains (covered by `VP-03`).
         */
        subject egasSystem :> egasContext.egas;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame unintendedAccelerationConcern;
        frame functionalSafetyConcern;
    }

    // =========================================================================
    // VP-03: End-to-End Safety Mechanism Chain & Deployment (Goal 2)
    // =========================================================================
    viewpoint <'VP-03'> vp03_safetyMechanismChain {
        doc
        /* What: Safety mechanism deployment viewpoint (`VP-03`) isolating the 5 end-to-end
         *       Safety Mechanisms (`LSM-01`..`05` -> `PSM-01`..`05`) and all 22
         *       `@EgasItemSafetyMechanism`-tagged active elements (`SM-HW`, `SM-PT`, `SM-CH`,
         *       `SM-TK`, `LSM`, `PSM`), excluding generic host containers and fault targets.
         * Why: Gives architects and assessors an uncluttered view of active detection-to-reaction
         *      hardware/software chains for ISO 26262 safety-mechanism audits.
         * Links: Subject is `technicalEgasPlatform`; frames `hardwareFailureConcern` and
         *        `unintendedAccelerationConcern`; satisfied by `VW-08` and `VW-09`.
         * Limitations: Excludes nominal control paths and non-safety host infrastructure.
         */
        subject platform :> technicalEgasPlatform;
        stakeholder architect : PlatformEngineer;
        stakeholder regulator : SafetyRegulator;
        frame hardwareFailureConcern;
        frame unintendedAccelerationConcern;
    }

    // =========================================================================
    // VP-04: MathWorks System Composer & Simulink/Stateflow Integration (Goal 2)
    // =========================================================================
    viewpoint <'VP-04'> vp04_simulinkSimulation {
        doc
        /* What: Simulation integration viewpoint (`VP-04`) framing executable model artifacts
         *       mapped 1:1 to MathWorks tools: Stateflow (`EgasBehavior`, `SM-LC04/05/06`,
         *       `SM-SUD02`), Simulink Sample Times/Parameters (`ExecutionTask`, Catalog Targets),
         *       and Simulink Test Sequences (`SCN-SM01`..`05`, `VER-SM01`..`05`, `VER-NOM-01`).
         * Why: Provides a single curated handoff contract for platform engineers bridging
         *      SysML v2 architecture models to MIL/SIL simulation and fault-injection testing.
         * Links: Frames `hardwareFailureConcern` and `torqueArbitrationConcern`; satisfied by
         *        `VW-10` and `VW-11`.
         * Limitations: Does not prescribe Simulink solver step size or continuous plant equations.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder architect : PlatformEngineer;
        frame hardwareFailureConcern;
        frame torqueArbitrationConcern;
    }

    // =========================================================================
    // VP-05: Ontology & Formal Semantic Reasoning (Goal 3)
    // =========================================================================
    viewpoint <'VP-05'> vp05_ontologyReasoning {
        doc
        /* What: Formal reasoning viewpoint (`VP-05`) framing static constraints and strongly-typed
         *       ontology graphs evaluated by a SysML v2 Reasoner before simulation: MCU
         *       schedulability, L3 Q&A cycle, analytical FDTI/FRTI budgets, 4 CCF + 2 FFI
         *       independence checks, and 100% `#MitigatesFault` coverage.
         * Why: Allows regulators and architects to audit machine-checked architectural soundness
         *      independently of dynamic test runs.
         * Links: Subject is `technicalEgasPlatform`; frames `functionalSafetyConcern` and
         *        `hardwareFailureConcern`; satisfied by `VW-12`.
         * Limitations: Covers static architectural invariants only; continuous dynamic transients
         *              remain in `VP-04`.
         */
        subject platform :> technicalEgasPlatform;
        stakeholder regulator : SafetyRegulator;
        stakeholder architect : PlatformEngineer;
        frame functionalSafetyConcern;
        frame hardwareFailureConcern;
    }

    // =========================================================================
    // VP-06: ISO 26262 V-Model V&V Coverage & Compliance (Goals 1, 2, 3, 4)
    // =========================================================================
    viewpoint <'VP-06'> vp06_vandVCoverage {
        doc
        /* What: V-Model V&V compliance viewpoint (`VP-06`) framing strict zero-overlap separation
         *       between Clause 8 Validation (`SG-01`, `Shr-01`..`05`, 6 cases) and Clause 7
         *       Verification (`FSR-01`..`07`, `SYSR-01`..`21`, `SUD-L2-01`..`06`, 8 cases).
         * Why: Provides regulators and driver-safety stakeholders with a single end-to-end
         *      evidence matrix proving 100% requirement-to-V&V closure.
         * Links: Frames `functionalSafetyConcern` and `unintendedAccelerationConcern`;
         *        satisfied by `VW-13`.
         * Limitations: Tracks model-level V&V traceability; physical test reports and sign-off
         *              records are maintained externally.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder regulator : SafetyRegulator;
        stakeholder driver : Driver;
        frame functionalSafetyConcern;
        frame unintendedAccelerationConcern;
    }
} // package EgasArch_Viewpoints
