package EgasArch_Obj_Objective {
    doc
    /* What: Top-level SPES 2020 Requirements Viewpoint (RV) goal model defining the strategic system objectives (`SafeTorqueObjective`, `ResponsiveTorqueObjective`) of the EGAS system.
     * Why: Establishes problem-space mission intent—centralized safety-first arbitration of conflicting torque requests—before stakeholder concerns, safety goals, or technical requirements are derived.
     * Traceability: Uses `#obj` (`SystemArchitectureSemanticLibrary`) and `@GoalData` (`SPES2020SemanticLibrary`); refined into 6 stakeholder concerns in `02_1_EgasArch_Needs_Concern` via `#derivation`.
     * Tooling: Serves as the root layer of top-down goal/requirement derivation graphs and trade-off analysis (`hard` vs. `soft` goals).
     * Limitations: Intentionally high-level and non-verifiable; quantitative acceptance criteria and V&V links begin at `SG-01` and `Shr-01`–`05`.
     */
    private import SystemArchitectureSemanticLibrary::StakeholdersAndObjectives::*;
    private import SPES2020SemanticLibrary::RequirementsViewpoint::*;

    #obj requirement SafeTorqueObjective {
        doc
        /* What: Hard top-level system objective requiring EGAS torque control to deliver requested torque without unintended vehicle acceleration.
         * Why: Anchors the primary safety mission addressing conflicting torque demands and hardware/software faults.
         * Links: Refined via `#derivation` into `Concern-01` through `Concern-04` in `02_1_EgasArch_Needs_Concern`, which in turn derive `SG-01`, `Shr-02`, `Shr-04`, and `Shr-05`.
         * Tooling: Tagged `@GoalData { kind = hard; refinement = AND; }` so trade-off rules prioritize this objective over soft drivability goals.
         * Limitations: Qualitative mission statement; concrete ASIL, FTTI, and safe states are formalized in `02_3_EgasArch_Safety_Goal`.
         */
        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
    }

    #obj requirement ResponsiveTorqueObjective {
        doc
        /* What: Soft top-level system objective requiring EGAS torque control to deliver requested torque precisely with a predictable accelerator pedal response.
         * Why: Captures nominal drivability and control-quality expectations that must be balanced against safety overrides.
         * Links: Refined via `#derivation` into `Concern-05` and `Concern-06` in `02_1_EgasArch_Needs_Concern`, which derive `Shr-01` and `Shr-03`.
         * Tooling: Tagged `@GoalData { kind = soft; refinement = AND; }`; explicitly subordinated to `SafeTorqueObjective` during `#GoalConflict` events.
         * Limitations: Qualitative goal; numeric steady-state tracking and pedal response bounds live in `Catalog_RequirementTargets`.
         */
        @GoalData {
            kind = GoalKind::soft;
            refinement = GoalRefinementKind::AND;
        }
    }
} // package EgasArch_Obj_Objective
