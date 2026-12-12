package EgasArch_Shr_Requirement {
    doc
    /* What: Stakeholder Requirements (SHR) package defining 5 nominal, arbitration, and process compliance requirements (`Shr-01`–`05`) derived from stakeholder concerns.
     * Why: Separates non-safety stakeholder needs and ISO 26262 process compliance (`#shr`) from functional safety requirements (`#fsr` in `03_2_Shr_Fsr`) for clean V-Model validation.
     * Traceability: Derived from `02_1_Needs_Concern`; subject is `egasContext.egas`; refined by `03_3_Scn_Scenario` (`UC1`–`UC3`), `03_4_Beh_Behavior`, and `04_1_Sysr_Requirement` (`SYSR-10`–`15`); validated 1:1 by `val-Shr-01`–`05` in `05_1_Validation`.
     * Tooling: Forms the nominal stakeholder validation baseline in `VW-13` V-Model Compliance Matrix.
     * Limitations: `Shr-04` is a development-process compliance requirement with no runtime SYSR refinement; quantitative numeric bounds are kept in `Catalog_RequirementTargets` and derived SYSRs.
     */
    private import RequirementDerivation::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SystemArchitectureSemanticLibrary::Requirements::*;
    private import SPES2020SemanticLibrary::RequirementsViewpoint::*;
    private import EgasArch_Needs_Concern::*;
    private import EgasArch_Ctx_Context::*;

    // Nominal & Process Stakeholder Requirements (#shr from SystemArchitectureSemanticLibrary;
    // Functional Safety Requirements are separated in EgasArch_Shr_Fsr)

    #shr requirement <'Shr-01'> SteadyStatePrecisionRequirement {
        doc
        /* What: Stakeholder requirement mandating that delivered engine torque track requested torque in steady state with small error and small overshoot (legacy SHR-02, SHR-02-1).
         * Why: Captures driver expectations for accurate, smooth propulsion control during nominal driving.
         * Links: Derived from `Concern-05`; refined by `UC1` and `SYSR-15`; validated by `val-Shr-01`.
         * Limitations: Soft goal (`GoalKind::soft`); numeric steady-state tracking limit is bound at SYSR/validation level (`steadyStateTrackingLimit`).
         */
        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::soft;
        }
        @SourceRef {
            document = "Legacy SHR-02-1 (Tier 1 supplier interview)";
        }
    }

    #shr requirement <'Shr-02'> TorqueInterventionRequirement {
        doc
        /* What: Stakeholder requirement mandating that valid external ECU torque-reduction requests reduce air, fuel, and ignition commands within `interventionResponseBudget` and restore driver demand on release (legacy SHR-04).
         * Why: Ensures vehicle stability and transmission systems (ESP, TCU, AC) can safely coordinate torque reductions with EGAS.
         * Links: Derived from `Concern-04`; refined by `UC3`, `SYSR-12`, and `SYSR-13`; validated by `val-Shr-02`.
         * Limitations: Covers nominal torque-reduction interventions only; faulty torque-increasing external requests are governed by `FSR-04`.
         */

        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::hard;
            refinement = GoalRefinementKind::AND;
        }
        @SourceRef {
            document = "Legacy SHR-04 (chassis control meeting minutes)";
        }
    }

    #shr requirement <'Shr-03'> PedalResponseRequirement {
        doc
        /* What: Stakeholder requirement mandating that air and fuel commands respond to accelerator pedal input within `pedalResponseBudget`, while yielding to safety reactions in `EgasArch_Shr_Fsr` (legacy SHR-08).
         * Why: Ensures responsive, predictable longitudinal drivability without compromising safety priority.
         * Links: Derived from `Concern-06`; refined by `UC1`, `SYSR-11`, and `SYSR-14`; validated by `val-Shr-03`.
         * Limitations: Soft goal (`GoalKind::soft`) explicitly subordinated to safety reactions and brake override.
         */

        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::soft;
        }
        @SourceRef {
            document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)";
        }
    }

    #shr requirement <'Shr-04'> FunctionalSafetyComplianceRequirement {
        doc
        /* What: Process stakeholder requirement mandating that EGAS system development conform to ISO 26262 for the ASIL of `SG-01` (ASIL B; `EGAS-e90`, legacy SHR-P01).
         * Why: Establishes the regulatory lifecycle compliance obligation audited via work-product inspection.
         * Links: Frames and derives from `functionalSafetyConcern`; validated by `val-Shr-04` (`inspect`).
         * Limitations: Process-level requirement only; intentionally has no runtime SYSR, FV, or LV behavioral refinement.
         */
        subject egasSystem :> egasContext.egas;

        frame functionalSafetyConcern;

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e90";
        }
    }

    #shr requirement <'Shr-05'> BrakeOverrideRequirement {
        doc
        /* What: Hard stakeholder requirement mandating order-independent brake priority over accelerator/cruise propulsion demand while moving, limiting propulsion to a controllable maximum (EGAS 10.1.2.4).
         * Why: Guarantees driver braking authority overrides conflicting propulsion inputs regardless of actuation sequence.
         * Links: Derived from `Concern-04`; refined by `UC2`, `SYSR-10`, `SYSR-11`, and `SYSR-13`; validated by `val-Shr-05`.
         * Limitations: Minimum brake pedal force threshold is referenced qualitatively; exact hydraulic pressure threshold is calibration-specific.
         */
        subject egasSystem :> egasContext.egas;

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
    }

    // Derivation traceability: Concerns -> Stakeholder Requirements
    #derivation connection precisionShrFromConcern {
        end #original requirement ::> preciseControlConcern;
        end #derive requirement ::> SteadyStatePrecisionRequirement;
    }

    #derivation connection interventionShrFromConcern {
        end #original requirement ::> torqueArbitrationConcern;
        end #derive requirement ::> TorqueInterventionRequirement;
    }

    #derivation connection pedalResponseShrFromConcern {
        end #original requirement ::> drivabilityAndResponseConcern;
        end #derive requirement ::> PedalResponseRequirement;
    }

    #derivation connection complianceShrFromConcern {
        end #original requirement ::> functionalSafetyConcern;
        end #derive requirement ::> FunctionalSafetyComplianceRequirement;
    }

    #derivation connection brakeOverrideShrFromConcern {
        end #original requirement ::> torqueArbitrationConcern;
        end #derive requirement ::> BrakeOverrideRequirement;
    }
} // package EgasArch_Shr_Requirement
