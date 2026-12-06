package EgasArch_Val_Validation {
    doc
    /* 05_VandV - Validation Package (ISO 26262-4 Clause 8 / SPES 2020 Validation).
     * Validates top-level Safety Goal (SG-01) and Stakeholder Requirements
     * (Shr-01 ~ Shr-05) in vehicle / HILS operational environments.
     * Per the ISO 26262 V-Model, FSR-01 ~ FSR-07, SYSR-01 ~ SYSR-21, and
     * SUD-L2-01 ~ SUD-L2-06 are verified exclusively in EgasArch_Ver_Verification
     * (zero V&V overlap, single responsibility per requirement level).
     */
    private import VerificationCases::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Enums::*;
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
        /* Method: test (vehicle & HILS fault injection) and safety analysis.
         * Safety goal validation (SG-01, UC4 / UC5 + UC_Common): inject representative
         * sensor, actuator, external torque request, torque excess, and controller faults
         * during driving. Acceptance criterion: no sustained unintended acceleration;
         * the system reaches the applicable safe state (TorqueLimited, FuelCutOff, or
         * FullCutOff) and issues the optical driver warning within sg01Ftti.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Validates SG-01 (ASIL B). FTTI (catalog sg01Ftti) and safeState stage selection are pilotAssumed and pending user approval.";
        }
    }

    // =========================================================================
    // 2. Nominal & Process Stakeholder Requirement Validations (Shr-01 ~ Shr-05)
    // =========================================================================
    verification <'val-Shr-01'> steadyStatePrecisionValidation {
        doc
        /* Method: demonstration (dynamometer). Aligns with UC1 (deliverDriverTorque).
         * Track a torque request in steady state. Acceptance criterion: steady-state
         * tracking error stays within steadyStateTrackingLimit and overshoot remains
         * within the agreed limit.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The limit follows SteadyStatePrecisionRequirement (catalog steadyStateTrackingLimit, pilotAssumed); the overshoot limit is not set.";
        }
    }

    verification <'val-Shr-02'> torqueInterventionValidation {
        doc
        /* Method: test (track / vehicle). Aligns with UC3 (handleExternalTorqueIntervention).
         * Send a nominal torque reduction request from another ECU (e.g., ESP, TCU, AC)
         * and release it. Acceptance criterion: air, fuel, and ignition commands are
         * reduced within interventionResponseBudget, and driver-request control
         * (driverDemand) returns after the release.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The budget follows TorqueInterventionRequirement (catalog interventionResponseBudget, pilotAssumed).";
        }
    }

    verification <'val-Shr-03'> pedalResponseValidation {
        doc
        /* Method: test (vehicle). Aligns with UC1 (deliverDriverTorque).
         * Apply an accelerator pedal input in normal driving. Acceptance criterion:
         * air and fuel commands are output within pedalResponseBudget; safety reactions
         * defined in EgasArch_Shr_Fsr keep priority.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The budget follows PedalResponseRequirement (catalog pedalResponseBudget, pilotAssumed).";
        }
    }

    verification <'val-Shr-04'> functionalSafetyComplianceValidation {
        doc
        /* Method: inspection (audit). Review the development work products against
         * ISO 26262 for the ASIL of the safety goal (ASIL B). Acceptance criterion:
         * every required work product exists and is reviewed.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "ISO 26262 compliance for the safety goal ASIL (ASIL B) is directly required by EGAS (EGAS-e90).";
        }
    }

    verification <'val-Shr-05'> brakeOverrideValidation {
        doc
        /* Method: test (vehicle). Aligns with UC2 (overrideTorqueOnBrake).
         * While moving, apply accelerator pedal (or cruise control) propulsion demand
         * and service brake with minimum pedal force together, in both input orders.
         * Acceptance criterion: brake takes priority over propulsion demand, propulsion
         * power is reduced to a controllable maximum limit within interventionResponseBudget
         * independent of input order, and driverDemand resumes upon release.
         */
        subject egas : EgasSystem;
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
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Brake priority over acceleration is given by EGAS (10.1.2.4); interventionResponseBudget is pilotAssumed. Pending user approval.";
        }
    }
} // package EgasArch_Val_Validation
