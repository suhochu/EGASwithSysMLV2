package EgasArch_Val_Validation {
    doc
    /* What: ISO 26262-4 Clause 8 / SPES 2020 Validation package containing 6 vehicle/HILS
     *       validation cases (`val-Sg-01` and `val-Shr-01` through `val-Shr-05`) that validate
     *       the top-level Safety Goal (`SG-01`) and all 5 Stakeholder Requirements (`Shr-01`..`05`).
     * Why: Enforces strict ISO 26262 V-Model separation by validating top-level vehicle/stakeholder
     *      needs in operational environments while delegating FSR/SYSR/SUD verification exclusively
     *      to `EgasArch_Ver_Verification` (zero V&V overlap).
     * Traceability:
     *   - Upstream: Verifies `EgasArch_Safety_Goal::sg01` and `EgasArch_Shr_Requirement`
     *               (`Shr-01`..`05`); binds faults/failures from `EgasArch_Common_Faults` and
     *               acceptance limits from `EgasArch_Common_Catalog_*`.
     *   - Downstream: Exposed in `VW-13` (`vModelComplianceMatrix`) to satisfy `VP-06`
     *                 (`vp06_vandVCoverage`) for ISO 26262 safety-case audits.
     * Tooling: Uses standard SysML v2 `VerificationCases::PassIf`, `@VerificationMethod`, and
     *          typed output metrics for automated V-Model coverage matrices and HILS test planning.
     * Limitations: Action steps declare measurement outputs without bound runtime plant-simulator
     *              values (populated during vehicle/HILS/dynamometer test execution).
     */
    private import VerificationCases::*;
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::Types::SafeState;
    private import FunctionalSafetySemanticLibrary::FaultOntology::SafetyFault;
    private import FunctionalSafetySemanticLibrary::FaultOntology::SafetyFailure;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Safety_Goal::*;
    private import EgasArch_Shr_Requirement::*;

    // =========================================================================
    // 1. Safety Goal Validation (ISO 26262-4 Clause 8: SG-01)
    // =========================================================================
    verification <'val-Sg-01'> unintendedAccelerationGoalValidation {
        doc
        /* What: Vehicle/HILS safety-goal validation case (`val-Sg-01`) injecting representative
         *       sensor, actuator, external torque request, torque excess, and controller faults
         *       to validate `SG-01` via test and safety analysis.
         * Why: Proves at the complete vehicle level that no sustained unintended acceleration
         *      occurs and that the applicable safe state plus optical driver warning are reached
         *      within `sg01Ftti` (`EGAS-e83`, `EGAS-e87`).
         * Links: Validates `sg01`; covers all 6 `SafetyFault`s (`FLT-01`..`06`) and 3 `SafetyFailure`s
         *        (`FAIL-01`..`03`); aligns with `UC4`, `UC5`, and `UC_Common`.
         * Tooling: Evaluates `PassIf` over four safety-response outputs (`sustainedUnintendedAccel`,
         *          `safeStateEntered`, `opticalWarningIssued`, `measuredFtti <= sg01Ftti`).
         * Limitations: Requires physical vehicle or HILS testbench execution to populate measured outputs.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify sg01;
        }

        ref targetFaults : SafetyFault [1..*] = (
            faultPvsDeviation, faultTorqueExcess, faultTpsPlausibility, faultThrottleActuatorStuck,
            faultExternalCan, faultControllerIntegrity,
        );
        ref preventedFailures : SafetyFailure [1..*] = (
            failUnintendedTorque, failLossOfThrottleControl, failControllerUnresponsive,
        );
        ref state expectedSafeState : SafeState [1];

        action setupDrivingCondition {
            doc
            /* Initialize vehicle / HILS in normalDriving.driverDemand. */
        }
        then action injectRepresentativeFaults {
            doc
            /* Inject sensor, actuator, external ECU request, torque excess, and controller faults. */
            @VerificationMethod {
                kind = (VerificationMethodKind::test, VerificationMethodKind::analyze,);
            }
        }
        then action measureSafetyResponse {
            doc
            /* Measure FTTI, safe-state entry, optical driver warning, and unintended acceleration. */
            out measuredFtti : DurationQuantity;
            out safeStateEntered : Boolean;
            out opticalWarningIssued : Boolean;
            out sustainedUnintendedAccel : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            not measureSafetyResponse.sustainedUnintendedAccel and
            measureSafetyResponse.safeStateEntered and
            measureSafetyResponse.opticalWarningIssued and
            measureSafetyResponse.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e83", "EGAS-e87",);
        }
    }

    // =========================================================================
    // 2. Nominal & Process Stakeholder Requirement Validations (Shr-01 ~ Shr-05)
    // =========================================================================
    verification <'val-Shr-01'> steadyStatePrecisionValidation {
        doc
        /* What: Dynamometer demonstration case (`val-Shr-01`) validating steady-state torque
         *       tracking precision against `steadyStateTrackingLimit` and agreed overshoot limits.
         * Why: Confirms that the integrated propulsion system satisfies driver torque accuracy
         *      expectations (`Shr-01`) across representative steady-state operating points.
         * Links: Validates `SteadyStatePrecisionRequirement`; aligns with `UC1` (`deliverDriverTorque`).
         * Limitations: Overshoot bound is checked as a Boolean flag rather than a numeric threshold.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify SteadyStatePrecisionRequirement;
        }

        action setupDynamometer {
            doc
            /* Stabilize engine/vehicle on dynamometer in normalDriving.driverDemand. */
        }
        then action applySteadyTorqueRequest {
            doc
            /* Apply constant accelerator pedal demand across representative operating points. */
            @VerificationMethod {
                kind = VerificationMethodKind::demo;
            }
        }
        then action measureTrackingError {
            doc
            /* Measure steady-state torque tracking error and overshoot. */
            out measuredTrackingError : PercentQuantity;
            out overshootWithinLimit : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            measureTrackingError.measuredTrackingError <= steadyStateTrackingLimit and
            measureTrackingError.overshootWithinLimit
        );

        @SourceRef { document = "Legacy DemonstrateSteadyStatePrecision"; }
    }

    verification <'val-Shr-02'> torqueInterventionValidation {
        doc
        /* What: Vehicle/track test case (`val-Shr-02`) sending and releasing a nominal external
         *       ECU torque-reduction request (ESP, TCU, AC) and checking reduction latency against
         *       `interventionResponseBudget` plus clean return to `driverDemand`.
         * Why: Validates seamless integration between EGAS and chassis/powertrain stability ECUs (`Shr-02`).
         * Links: Validates `TorqueInterventionRequirement`; aligns with `UC3` (`handleExternalTorqueIntervention`).
         * Limitations: Covers nominal torque-reduction requests only; faulty requests are verified in `VER-SM04`.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify TorqueInterventionRequirement;
        }

        action setupNormalDriving {
            doc
            /* Drive vehicle in normalDriving.driverDemand with steady pedal demand. */
        }
        then action sendAndReleaseTorqueReduction {
            doc
            /* Issue a valid external ECU torque reduction request and subsequently release it. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureInterventionResponse {
            doc
            /* Measure air/fuel/ignition reduction latency and return to driverDemand on release. */
            out commandsReduced : Boolean;
            out measuredResponseTime : DurationQuantity;
            out driverDemandRestored : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            measureInterventionResponse.commandsReduced and
            measureInterventionResponse.measuredResponseTime <= interventionResponseBudget and
            measureInterventionResponse.driverDemandRestored
        );

        @SourceRef {
            document = "Legacy TestInterventionViaAirflow, TestInterventionViaFuelIgnition";
        }
    }

    verification <'val-Shr-03'> pedalResponseValidation {
        doc
        /* What: Vehicle test case (`val-Shr-03`) applying step and ramp accelerator pedal inputs
         *       in normal driving and validating air/fuel output latency <= `pedalResponseBudget`
         *       while preserving safety-reaction priority.
         * Why: Confirms responsive nominal drivability (`Shr-03`) without compromising safety overrides.
         * Links: Validates `PedalResponseRequirement`; aligns with `UC1` (`deliverDriverTorque`).
         * Limitations: Evaluates ECU boundary output latency rather than subjective vehicle acceleration feel.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify PedalResponseRequirement;
        }

        action setupNormalDriving {
            doc
            /* Place vehicle in normalDriving.driverDemand with no active faults. */
        }
        then action applyPedalStepInput {
            doc
            /* Apply step and ramp accelerator pedal actuations. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measurePedalResponse {
            doc
            /* Measure elapsed time from pedal input to air/fuel command output and verify safety priority. */
            out measuredResponseTime : DurationQuantity;
            out safetyPriorityPreserved : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            measurePedalResponse.measuredResponseTime <= pedalResponseBudget and
            measurePedalResponse.safetyPriorityPreserved
        );

        @SourceRef { document = "Legacy TestDriverPedalResponsiveness"; }
    }

    verification <'val-Shr-04'> functionalSafetyComplianceValidation {
        doc
        /* What: Process inspection/audit case (`val-Shr-04`) verifying that all required ISO 26262
         *       ASIL B development work products (HARA, FSC, TSC, verification reports, confirmation
         *       reviews) exist and have been formally reviewed.
         * Why: Closes regulatory compliance for `Shr-04` (`EGAS-e90`), which is a lifecycle process
         *      requirement without a runtime software/hardware SYSR.
         * Links: Validates `FunctionalSafetyComplianceRequirement`; exposed in `VW-13`.
         * Limitations: Manual/documentary inspection verdict modeled via Boolean completeness flags.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify FunctionalSafetyComplianceRequirement;
        }

        action collectIso26262WorkProducts {
            doc
            /* Gather HARA, FSC, TSC, verification reports, and confirmation review records for ASIL B. */
        }
        then action auditWorkProducts {
            doc
            /* Inspect completeness and review status against ISO 26262 ASIL B requirements. */
            @VerificationMethod {
                kind = VerificationMethodKind::inspect;
            }
            out allWorkProductsPresent : Boolean;
            out allWorkProductsReviewed : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            auditWorkProducts.allWorkProductsPresent and auditWorkProducts.allWorkProductsReviewed
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = "EGAS-e90";
        }
    }

    verification <'val-Shr-05'> brakeOverrideValidation {
        doc
        /* What: Vehicle test case (`val-Shr-05`) applying overlapping service brake and accelerator/
         *       cruise demand in both input orders while moving, validating order-independent brake
         *       priority, propulsion limiting within `interventionResponseBudget`, and clean recovery.
         * Why: Validates EGAS 10.1.2.4 brake-override safety-drivability contract (`Shr-05`, `EGAS-e197`..`e247`).
         * Links: Validates `BrakeOverrideRequirement`; aligns with `UC2` (`overrideTorqueOnBrake`).
         * Limitations: Requires physical vehicle testing across speed thresholds to confirm pedal-force tuning.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify BrakeOverrideRequirement;
        }

        action setupMovingVehicle {
            doc
            /* Drive vehicle at test speed in normalDriving. */
        }
        then action applyBrakeAndPropulsionBothOrders {
            doc
            /* Apply (1) accelerator/CC then brake, and (2) brake then accelerator/CC, then release. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureBrakeOverride {
            doc
            /* Verify order-independent brake priority, response time, and return to driverDemand. */
            out brakePriorityBothOrders : Boolean;
            out propulsionLimited : Boolean;
            out measuredResponseTime : DurationQuantity;
            out driverDemandRestored : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            measureBrakeOverride.brakePriorityBothOrders and
            measureBrakeOverride.propulsionLimited and
            measureBrakeOverride.measuredResponseTime <= interventionResponseBudget and
            measureBrakeOverride.driverDemandRestored
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247",);
        }
    }
} // package EgasArch_Val_Validation
