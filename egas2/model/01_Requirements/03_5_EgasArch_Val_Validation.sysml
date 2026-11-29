package EgasArch_Val_Validation {
    private import VerificationCases::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Safety_Goal::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;

    // -------------------------------------------------------------------------
    // Safety Goal Validation (02_3_EgasArch_Safety_Goal)
    // -------------------------------------------------------------------------
    verification def UnintendedAccelerationGoalValidation {
        doc
        /* Method: test (vehicle & HILS fault injection) and safety analysis.
         * Safety goal validation (SG-01, UC4 / UC5 + UC_Common): inject representative
         * sensor, actuator, external torque request, torque excess, and controller faults
         * during driving. Acceptance criterion: no sustained unintended acceleration;
         * the system reaches the applicable safe state (torqueLimited, fuelCutOff, or
         * fullCutOff) and issues the optical driver warning within sg01Ftti.
         */
        subject egas : EgasSystem;
        objective {
            verify sg01;
        }

        action setupDrivingCondition {
            doc
            /* Initialize vehicle / HILS in normalDriving.driverDemand. */
        }
        then action injectRepresentativeFaults {
            doc
            /* Inject sensor, actuator, external ECU request, torque excess, and controller faults. */
            @VerificationMethod {
                kind = (VerificationMethodKind::test, VerificationMethodKind::analyze);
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
            itemId = ("EGAS-e83", "EGAS-e87");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Validates SG-01 (ASIL B). FTTI (catalog sg01Ftti) and safeState stage selection (TorqueLimited) are pilotAssumed and pending user approval.";
        }
    }

    // -------------------------------------------------------------------------
    // Nominal & Process Stakeholder Requirement Validations (03_1_EgasArch_Shr_Requirement)
    // -------------------------------------------------------------------------
    verification def <'val-Shr-01'> SteadyStatePrecisionValidation {
        doc
        /* Method: demonstration (dynamometer). Aligns with UC1 (deliverDriverTorque).
         * Track a torque request in steady state. Acceptance criterion: steady-state
         * tracking error stays within steadyStateTrackingLimit and overshoot remains
         * within the agreed limit (overshoot limit not set yet).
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

    verification def <'val-Shr-02'> TorqueInterventionValidation {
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

    verification def <'val-Shr-03'> PedalResponseValidation {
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

    verification def <'val-Shr-04'> FunctionalSafetyComplianceValidation {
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

    verification def <'val-Shr-05'> BrakeOverrideValidation {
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
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Brake priority over acceleration is given by EGAS (10.1.2.4); interventionResponseBudget is pilotAssumed. Pending user approval.";
        }
    }

    // -------------------------------------------------------------------------
    // Functional Safety Requirement Validations (03_2_EgasArch_Shr_Fsr: FSR-01 ~ FSR-07)
    // -------------------------------------------------------------------------
    verification def <'val-Fsr-01'> PedalSensorPlausibilityValidation {
        doc
        /* Method: test (component / HILS fault injection) and inspection. Aligns with UC5.
         * Inject single-channel electrical and mechanical faults into the accelerator
         * pedal sensor assembly (PVS1/PVS2). Acceptance criterion: the assembly provides
         * redundant, plausibility-checkable signals that allow reliable fault detection
         * of driver demand.
         */
        subject pedal : AccelerationPedal;
        objective {
            verify fsr01_PedalSensorPlausibility;
        }

        action setupPedalTestBench {
            doc
            /* Mount AccelerationPedal assembly on component / HILS bench and sweep pedal travel. */
        }
        then action injectSingleChannelPedalFaults {
            doc
            /* Inject open-circuit, short-to-ground/supply, and offset faults on PVS1 or PVS2. */
            @VerificationMethod {
                kind = (VerificationMethodKind::test, VerificationMethodKind::inspect);
            }
        }
        then action observeRedundantPedalSignals {
            doc
            /* Verify independent dual-channel PVS1/PVS2 signal relationship enables plausibility detection. */
            out redundantSignalsProvided : Boolean;
            out plausibilityDetectable : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            observeRedundantPedalSignals.redundantSignalsProvided and
            observeRedundantPedalSignals.plausibilityDetectable
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Redundant plausibility-checkable pedal signals and ASIL B allocation are directly given by EGAS (SReq-01).";
        }
    }

    verification def <'val-Fsr-02'> ThrottleSensorPlausibilityValidation {
        doc
        /* Method: test (component / HILS fault injection) and inspection. Aligns with UC5.
         * Inject single-channel position faults into the throttle valve sensor assembly
         * (TPS1/TPS2) for gasoline air-measured systems. Acceptance criterion: the
         * assembly provides redundant, plausibility-checkable position signals enabling
         * reliable fault detection.
         */
        subject throttle : ThrottleValve;
        objective {
            verify fsr02_ThrottleSensorPlausibility;
        }

        action setupThrottleTestBench {
            doc
            /* Mount ThrottleValve assembly on component / HILS bench across opening range. */
        }
        then action injectSingleChannelThrottleFaults {
            doc
            /* Inject single-channel electrical and drift faults on TPS1 or TPS2. */
            @VerificationMethod {
                kind = (VerificationMethodKind::test, VerificationMethodKind::inspect);
            }
        }
        then action observeRedundantThrottleSignals {
            doc
            /* Verify dual-channel TPS1/TPS2 feedback supports cross-channel plausibility checks. */
            out redundantSignalsProvided : Boolean;
            out plausibilityDetectable : Boolean;
        }

        return verdict : VerdictKind = PassIf(
            observeRedundantThrottleSignals.redundantSignalsProvided and
            observeRedundantThrottleSignals.plausibilityDetectable
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Redundant plausibility-checkable throttle position signals and ASIL B allocation are directly given by EGAS (SReq-02).";
        }
    }

    verification def <'val-Fsr-03'> SensorSystemFaultDetectionValidation {
        doc
        /* Method: test (HILS fault injection). Aligns with UC5 + UC_Common.
         * Inject faults into torque-affecting sensors (PVS, TPS, brake switch, cruise
         * control lever). Acceptance criterion: the ECU detects and confirms each fault
         * via plausibility checks within FDTI, enters the applicable safe state
         * (torqueLimited within limpHomeTorqueLimit, or fuelCutOff/ICO) and warns the
         * driver within sg01Ftti.
         */
        subject ecu : EngineControlUnit;
        objective {
            verify fsr03_SensorSystemFaultDetection;
        }

        action setupHilsNormalDriving {
            doc
            /* Run ECU on HILS in normalDriving with nominal sensor signals. */
        }
        then action injectTorqueSensorFaults {
            doc
            /* Inject PVS, TPS, brake switch, and cruise lever plausibility faults one by one. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureSensorFaultReaction {
            doc
            /* Record fault confirmation, safe-state entry, torque limit, optical warning, and FTTI. */
            out faultConfirmed : Boolean;
            out safeStateEntered : Boolean;
            out limitedTorque : TorqueQuantity;
            out opticalWarningIssued : Boolean;
            out measuredFtti : DurationQuantity;
        }

        return verdict : VerdictKind = PassIf(
            measureSensorFaultReaction.faultConfirmed and
            measureSensorFaultReaction.safeStateEntered and
            measureSensorFaultReaction.limitedTorque <= limpHomeTorqueLimit and
            measureSensorFaultReaction.opticalWarningIssued and
            measureSensorFaultReaction.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e107", "EGAS-e445", "EGAS-e468", "EGAS-e504");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Sensor plausibility fault reactions are given by EGAS (SReq-03); limpHomeTorqueLimit and sg01Ftti are pilotAssumed (OI-07, OI-10). Pending user approval.";
        }
    }

    verification def <'val-Fsr-04'> ExternalTorqueRequestProtectionValidation {
        doc
        /* Method: test (HILS fault injection / bus manipulation). Aligns with UC4 + UC_Common.
         * Inject faulty, corrupted, or missing torque-increasing requests from external
         * ECUs (cruise control, ESP, AC, TCU). Acceptance criterion: the ECU detects the
         * fault via transmission-path and actuality checks within FDTI, inhibits the
         * request, warns the driver, and enters safeState.torqueLimited within sg01Ftti.
         */
        subject ecu : EngineControlUnit;
        objective {
            verify fsr04_ExternalTorqueRequestProtection;
        }

        action setupHilsNormalDriving {
            doc
            /* Run ECU on HILS in normalDriving with active external ECU bus communication. */
        }
        then action injectFaultyExternalTorqueRequest {
            doc
            /* Manipulate bus frames (CRC/counter error, timeout, or invalid torque-increase request). */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureExternalFaultReaction {
            doc
            /* Verify fault detection, request inhibition, torqueLimited entry, warning, and FTTI. */
            out faultDetected : Boolean;
            out requestInhibited : Boolean;
            out torqueLimitedEntered : Boolean;
            out opticalWarningIssued : Boolean;
            out measuredFtti : DurationQuantity;
        }

        return verdict : VerdictKind = PassIf(
            measureExternalFaultReaction.faultDetected and
            measureExternalFaultReaction.requestInhibited and
            measureExternalFaultReaction.torqueLimitedEntered and
            measureExternalFaultReaction.opticalWarningIssued and
            measureExternalFaultReaction.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                "EGAS-e508", "EGAS-e509"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "External torque request protection is given by EGAS (SReq-04, 11.1.3, 11.2); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    verification def <'val-Fsr-05'> ActuatorErrorDetectionValidation {
        doc
        /* Method: test (HILS fault injection). Aligns with UC5 + UC_Common.
         * Inject actuator faults (throttle-valve regulator/clamping/output-stage faults,
         * fuel quantity errors). Acceptance criterion: the ECU detects the error via
         * plausibility checks within FDTI, transitions to safeState.fuelCutOff
         * (irreversible ICO and currentless throttle actuator), and warns the driver
         * within sg01Ftti.
         */
        subject ecu : EngineControlUnit;
        objective {
            verify fsr05_ActuatorErrorDetection;
        }

        action setupHilsNormalDriving {
            doc
            /* Run ECU on HILS in normalDriving with closed-loop throttle and fuel actuation. */
        }
        then action injectActuatorFaults {
            doc
            /* Inject throttle clamping, regulator deviation, output-stage fault, and fuel quantity error. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureActuatorFaultReaction {
            doc
            /* Verify fault detection, irreversible ICO (fuelCutOff), currentless throttle, warning, and FTTI. */
            out errorDetected : Boolean;
            out fuelCutOffEntered : Boolean;
            out throttleCurrentless : Boolean;
            out opticalWarningIssued : Boolean;
            out measuredFtti : DurationQuantity;
        }

        return verdict : VerdictKind = PassIf(
            measureActuatorFaultReaction.errorDetected and
            measureActuatorFaultReaction.fuelCutOffEntered and
            measureActuatorFaultReaction.throttleCurrentless and
            measureActuatorFaultReaction.opticalWarningIssued and
            measureActuatorFaultReaction.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                "EGAS-e492", "EGAS-e493"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Actuator fault detection and irreversible ICO / currentless throttle reaction are given by EGAS (SReq-05, 11.1.2); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    verification def <'val-Fsr-06'> TorqueExcessSafeStateValidation {
        doc
        /* Method: test (HILS fault injection & vehicle). Aligns with UC5 + UC_Common.
         * Inject impermissible driving torque excess, programming/power-supply faults,
         * and ignition-off (T15=off) events. Acceptance criterion: independent central
         * functional monitoring detects and confirms the fault within FDTI, supports
         * independent safe engine stop on T15=off, transitions to the applicable safe
         * state within sg01Ftti, and issues an optical driver warning (EGAS-e52).
         */
        subject ecu : EngineControlUnit;
        objective {
            verify fsr06_TorqueExcessSafeState;
        }

        action setupHilsAndVehicleTest {
            doc
            /* Run ECU in normalDriving with L2 independent functional monitoring active. */
        }
        then action injectTorqueExcessAndT15Off {
            doc
            /* Inject impermissible torque excess, power/programming faults, and T15=off command. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureMonitoringReaction {
            doc
            /* Verify excess confirmation, independent T15=off stop, safe-state entry, warning, and FTTI. */
            out excessConfirmed : Boolean;
            out safeStopOnT15Off : Boolean;
            out safeStateEntered : Boolean;
            out opticalWarningIssued : Boolean;
            out measuredFtti : DurationQuantity;
        }

        return verdict : VerdictKind = PassIf(
            measureMonitoringReaction.excessConfirmed and
            measureMonitoringReaction.safeStopOnT15Off and
            measureMonitoringReaction.safeStateEntered and
            measureMonitoringReaction.opticalWarningIssued and
            measureMonitoringReaction.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440",
                "EGAS-e441", "EGAS-e497", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501",
                "EGAS-e502", "EGAS-e503"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Independent functional monitoring and staged fault reactions are given by EGAS (SReq-06); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    verification def <'val-Fsr-07'> FunctionControllerMonitoringValidation {
        doc
        /* Method: test (HILS fault injection). Aligns with UC5 + UC_Common.
         * Inject function controller integrity faults (e.g., corrupted Q&A responses,
         * execution freeze). Acceptance criterion: Level 3 monitoring detects the fault
         * within FDTI and triggers reset or irreversible power-output-stage shut-off
         * (safeState.fullCutOff) independently of the function controller within sg01Ftti.
         */
        subject ecu : EngineControlUnit;
        objective {
            verify fsr07_FunctionControllerMonitoring;
        }

        action setupHilsNormalDriving {
            doc
            /* Run ECU on HILS in normalDriving with L3 Q&A monitoring active. */
        }
        then action injectControllerIntegrityFault {
            doc
            /* Inject wrong Q&A answers and function-controller execution freeze. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }
        then action measureL3Reaction {
            doc
            /* Verify L3 fault detection, independent reset or FullCutOff shut-off, and FTTI. */
            out faultDetectedByL3 : Boolean;
            out independentFullCutOff : Boolean;
            out measuredFtti : DurationQuantity;
        }

        return verdict : VerdictKind = PassIf(
            measureL3Reaction.faultDetectedByL3 and
            measureL3Reaction.independentFullCutOff and
            measureL3Reaction.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                "EGAS-e128"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Independent L3 controller monitoring and FullCutOff reaction are given by EGAS (SReq-07, 10.1.5, 11.3); sg01Ftti is pilotAssumed (OI-24). Pending user approval.";
        }
    }
} // package EgasArch_Val_Validation
