package EgasArch_Sysr_Requirement {
    private import RequirementDerivation::*;
    private import ModelingMetadata::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Common_Catalog_EgasStandard::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Scn_Scenario::*;

    // =========================================================================
    // Reusable Formal Requirement Templates
    // (Pattern: Sensmetry Advent of SysML v2 Lesson 23 - assume/require + templates)
    // =========================================================================
    requirement def ResponseTimeRequirementTemplate {
        doc
        /* Template: under {preconditionActive}, {measuredResponseTime} shall not
         * exceed {maxResponseTime}.
         */
        attribute preconditionActive : Boolean;
        attribute measuredResponseTime : DurationQuantity;
        attribute maxResponseTime : DurationQuantity;

        assume constraint {
            preconditionActive
        }
        require constraint {
            measuredResponseTime <= maxResponseTime
        }
    }

    requirement def TrackingErrorRequirementTemplate {
        doc
        /* Template: under {inSteadyState}, {measuredError} shall not exceed {maxError}. */
        attribute inSteadyState : Boolean;
        attribute measuredError : PercentQuantity;
        attribute maxError : PercentQuantity;

        assume constraint {
            inSteadyState
        }
        require constraint {
            measuredError <= maxError
        }
    }

    requirement def TorqueLimitRequirementTemplate {
        doc
        /* Template: under {limitConditionActive}, {deliveredTorque} shall not exceed
         * {maxPermissibleTorque}.
         */
        attribute limitConditionActive : Boolean;
        attribute deliveredTorque : TorqueQuantity;
        attribute maxPermissibleTorque : TorqueQuantity;

        assume constraint {
            limitConditionActive
        }
        require constraint {
            deliveredTorque <= maxPermissibleTorque
        }
    }

    requirement def FttiSafetyReactionRequirementTemplate {
        doc
        /* Template (ISO 26262 FTTI): when {faultPresent} holds, {faultDetected} and
         * {safeStateEntered} into {safeState} shall be achieved with
         * {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        attribute faultPresent : Boolean;
        attribute faultDetected : Boolean;
        attribute safeStateEntered : Boolean;
        attribute measuredFdti : DurationQuantity;
        attribute measuredFrti : DurationQuantity;
        attribute maxFtti : DurationQuantity;
        ref state safeState : SafeState [1..*];

        assume constraint {
            faultPresent
        }
        require constraint {
            faultDetected and safeStateEntered and measuredFdti + measuredFrti <= maxFtti
        }
    }

    requirement def ControllerQnaMonitoringRequirementTemplate
        :> FttiSafetyReactionRequirementTemplate {
        doc
        /* Template (EGAS Level 3 Q&A monitoring): when {faultPresent} holds,
         * {faultDetected}, {safeStateEntered} into {safeState}, and {independentOfL1L2}
         * shall hold with {measuredFdti} <= {maxFdti}, {measuredFrti} <= {maxFrti},
         * {measuredFdti} + {measuredFrti} <= {maxFtti}, {measuredQnaCycle} <= {maxQnaCycle},
         * and {configuredQuestionCount} >= {minQuestionCount}.
         */
        attribute maxFdti : DurationQuantity;
        attribute maxFrti : DurationQuantity;
        attribute measuredQnaCycle : DurationQuantity;
        attribute maxQnaCycle : DurationQuantity;
        attribute configuredQuestionCount : Integer;
        attribute minQuestionCount : Integer;
        attribute independentOfL1L2 : Boolean;

        require constraint {
            independentOfL1L2 and
            measuredFdti <= maxFdti and
            measuredFrti <= maxFrti and
            measuredQnaCycle <= maxQnaCycle and
            configuredQuestionCount >= minQuestionCount
        }
    }

    requirement def BooleanConditionRequirementTemplate {
        doc
        /* Template: whenever {preconditionActive} holds, {conditionSatisfied} shall be true. */
        attribute preconditionActive : Boolean;
        attribute conditionSatisfied : Boolean;

        assume constraint {
            preconditionActive
        }
        require constraint {
            conditionSatisfied
        }
    }

    // =========================================================================
    // Technical Safety Requirements (TSR Usages) - Derived from FSR-01 ~ FSR-07
    // =========================================================================
    requirement <'SYSR-01'> sysrTorqueComparison : BooleanConditionRequirementTemplate {
        doc
        /* Under {preconditionActive}, the L2 monitor shall satisfy {conditionSatisfied}:
         * whenever {estimatedActualTorque} exceeds {permissibleTorque}, {excessReported}
         * shall be set true.
         */
        subject ecu : EngineControlUnit;
        attribute estimatedActualTorque : TorqueQuantity;
        attribute permissibleTorque : TorqueQuantity;
        attribute excessReported : Boolean;
        attribute :>> conditionSatisfied =
            estimatedActualTorque > permissibleTorque implies excessReported;

        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrTorqueComparison;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). Pilot derivation; underlying safety values are pending user approval (OI-07).";
        }
    }

    requirement <'SYSR-02'> sysrExcessConfirmation : BooleanConditionRequirementTemplate {
        doc
        /* Under {preconditionActive}, the L2 monitor shall satisfy {conditionSatisfied}:
         * {safeStateRequested} shall only be issued when {excessConfirmed} is true.
         */
        subject ecu : EngineControlUnit;
        attribute excessConfirmed : Boolean;
        attribute safeStateRequested : Boolean;
        attribute :>> conditionSatisfied = safeStateRequested implies excessConfirmed;

        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrExcessConfirmation;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). EGAS requires detection and confirmation (SReq-06) without fixing a numeric confirmation time (OI-07).";
        }
    }

    requirement <'SYSR-03'> sysrSafeStateEnforcement : FttiSafetyReactionRequirementTemplate {
        doc
        /* When {faultPresent} holds, the L2 reaction shall achieve {faultDetected} and
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti},
         * while ensuring {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;
        attribute opticalWarningIssued : Boolean;
        attribute independentOfL1 : Boolean;

        require constraint {
            opticalWarningIssued and independentOfL1
        }

        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrSafeStateEnforcement;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-06 (SG-01, EGAS-e83). SafeState selection and sg01Ftti are pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-04'> sysrControllerMonitoring : ControllerQnaMonitoringRequirementTemplate {
        doc
        /* When {faultPresent} holds, Level 3 monitoring shall achieve {faultDetected},
         * {safeStateEntered} into {safeState}, and {independentOfL1L2} with
         * {measuredFdti} <= {maxFdti}, {measuredFrti} <= {maxFrti},
         * {measuredFdti} + {measuredFrti} <= {maxFtti}, {measuredQnaCycle} <= {maxQnaCycle},
         * and {configuredQuestionCount} >= {minQuestionCount}.
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : FullCutOff;
        attribute :>> maxFtti = sg01Ftti;
        attribute :>> maxFdti = l3Fdti;
        attribute :>> maxFrti = l3Frti;
        attribute :>> maxQnaCycle = qnaCycleMax;
        attribute :>> minQuestionCount = qnaQuestionCountMin;

        #derivation connection {
            end #original requirement ::> fsr07_FunctionControllerMonitoring;
            end #derive requirement ::> sysrControllerMonitoring;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                "EGAS-e128", "EGAS-e340", "EGAS-e369", "EGAS-e383"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-07 (SG-01, EGAS-e83). Q&A parameters are standard catalog entries; sg01Ftti, l3Fdti, and l3Frti are pilotAssumed (OI-07, OI-23, OI-24, A-19).";
        }
    }

    requirement <'SYSR-05'> sysrPedalSensorFaultDetection : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a pedal sensor channel fault {faultPresent} occurs on PVS1/PVS2, the ECU
         * shall achieve {faultDetected} via channel plausibility and {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> maxFtti = sg01Ftti;

        #derivation connection {
            end #original requirement ::> fsr01_PedalSensorPlausibility;
            end #derive requirement ::> sysrPedalSensorFaultDetection;
        }
        #derivation connection {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrPedalSensorFaultDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e107", "EGAS-e445");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-01/FSR-03 (SG-01, EGAS-e83). Plausibility checking is required by EGAS (SReq-01, SReq-03); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-06'> sysrLimpHomeTorqueLimit : TorqueLimitRequirementTemplate {
        doc
        /* Under {limitConditionActive} (pedal fault status set and limp-home mode in
         * {safeState}), L1 control shall limit {deliveredTorque} so that
         * {deliveredTorque} <= {maxPermissibleTorque} (EGAS 11.1.1).
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxPermissibleTorque = limpHomeTorqueLimit;
        ref state safeState : TorqueLimited [1];

        #derivation connection {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrLimpHomeTorqueLimit;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                "EGAS-e463", "EGAS-e464", "EGAS-e465"
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-03 (SG-01, EGAS-e83). EGAS gives no numeric limp-home torque limit; limpHomeTorqueLimit is pilotAssumed (OI-10).";
        }
    }

    requirement <'SYSR-07'> sysrThrottleSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a throttle position sensor fault {faultPresent} occurs on TPS1/TPS2, the L2
         * monitor shall achieve {faultDetected} via engine sensor plausibility and
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;

        #derivation connection {
            end #original requirement ::> fsr02_ThrottleSensorPlausibility;
            end #derive requirement ::> sysrThrottleSensorFaultDetection;
        }
        #derivation connection {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrThrottleSensorFaultDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from FSR-02/FSR-03 (SG-01, EGAS-e83). TPS plausibility is required by EGAS (SReq-02, SReq-03); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-08'> sysrExternalTorqueRequestProtection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a faulty or missing external torque-increasing request {faultPresent} occurs,
         * the ECU shall achieve {faultDetected}, ensure {faultyRequestInhibited}, and reach
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> maxFtti = sg01Ftti;
        attribute faultyRequestInhibited : Boolean;

        require constraint {
            faultyRequestInhibited
        }

        #derivation connection {
            end #original requirement ::> fsr04_ExternalTorqueRequestProtection;
            end #derive requirement ::> sysrExternalTorqueRequestProtection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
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
                "ASIL B and external request inhibition are given by EGAS (SReq-04, 11.1.3, 11.2); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-09'> sysrActuatorErrorDetection : FttiSafetyReactionRequirementTemplate {
        doc
        /* When an actuator fault {faultPresent} (throttle regulator/clamping/output-stage
         * or fuel quantity error) occurs, the ECU shall achieve {faultDetected}, enforce
         * {irreversibleIcoActive} and {throttleCurrentless}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : FuelCutOff;
        attribute :>> maxFtti = sg01Ftti;
        attribute irreversibleIcoActive : Boolean;
        attribute throttleCurrentless : Boolean;

        require constraint {
            irreversibleIcoActive and throttleCurrentless
        }

        #derivation connection {
            end #original requirement ::> fsr05_ActuatorErrorDetection;
            end #derive requirement ::> sysrActuatorErrorDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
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
                "ASIL B and irreversible ICO / currentless throttle reaction are given by EGAS (SReq-05, 11.1.2); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    // =========================================================================
    // Nominal & Arbitration System Requirements (SYSR Usages) - From Shr-01~03, 05
    // (Note: Shr-04 is a process compliance requirement and has no runtime SYSR.)
    // =========================================================================
    requirement <'SYSR-10'> sysrBrakeOverrideTorque : ResponseTimeRequirementTemplate {
        doc
        /* Under {preconditionActive} (moving vehicle with overlapping brake and propulsion
         * demand), torque arbitration shall ensure {brakePriorityOrderIndependent} and
         * {propulsionLimited} with {measuredResponseTime} <= {maxResponseTime} (EGAS 10.1.2.4).
         */
        subject egas : EgasSystem;
        attribute :>> maxResponseTime = interventionResponseBudget;
        attribute brakePriorityOrderIndependent : Boolean;
        attribute propulsionLimited : Boolean;

        require constraint {
            brakePriorityOrderIndependent and propulsionLimited
        }

        #derivation connection {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrBrakeOverrideTorque;
        }

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199", "EGAS-e246", "EGAS-e247");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Aligned with Shr-05 (nominal arbitration requirement). Brake priority is given by EGAS (10.1.2.4); interventionResponseBudget is pilotAssumed.";
        }
    }

    requirement <'SYSR-11'> sysrArbitrationPriority : BooleanConditionRequirementTemplate {
        doc
        /* Whenever {preconditionActive} ({safetyOrBrakeActive}) holds, torque arbitration
         * shall ensure {conditionSatisfied} ({driverDemandOverridden}) so that safety
         * reactions and brake override take priority over nominal driver torque demand.
         */
        subject egas : EgasSystem;
        attribute safetyOrBrakeActive : Boolean;
        attribute driverDemandOverridden : Boolean;
        attribute :>> preconditionActive = safetyOrBrakeActive;
        attribute :>> conditionSatisfied = driverDemandOverridden;

        #derivation connection {
            end #original requirement ::> PedalResponseRequirement;
            end #derive requirement ::> sysrArbitrationPriority;
        }
        #derivation connection {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrArbitrationPriority;
        }

        @SourceRef {
            document = "Legacy SYSR-18";
        }
        @ValueStatus {
            status = ValueStatusKind::project;
            rationale =
                "Derived requirement without a numeric value; the legacy priority levels are not carried over.";
        }
    }

    requirement <'SYSR-12'> sysrInterventionReduction : ResponseTimeRequirementTemplate {
        doc
        /* Under {preconditionActive} (valid nominal external ECU torque reduction request),
         * the system shall ensure {propulsionCommandsReduced} (air, fuel, ignition) with
         * {measuredResponseTime} <= {maxResponseTime}.
         */
        subject egas : EgasSystem;
        attribute :>> maxResponseTime = interventionResponseBudget;
        attribute propulsionCommandsReduced : Boolean;

        require constraint {
            propulsionCommandsReduced
        }

        #derivation connection {
            end #original requirement ::> TorqueInterventionRequirement;
            end #derive requirement ::> sysrInterventionReduction;
        }

        @SourceRef {
            document = "Legacy SYSR-03";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The response budget is the pilotAssumed catalog entry interventionResponseBudget (OI-09).";
        }
    }

    requirement <'SYSR-13'> sysrInterventionRelease : BooleanConditionRequirementTemplate {
        doc
        /* Whenever {preconditionActive} ({interventionReleased}) holds after external
         * intervention or brake override, the system shall satisfy {conditionSatisfied}
         * ({returnedToDriverDemand}) to resume normalDriving.driverDemand.
         */
        subject egas : EgasSystem;
        attribute interventionReleased : Boolean;
        attribute returnedToDriverDemand : Boolean;
        attribute :>> preconditionActive = interventionReleased;
        attribute :>> conditionSatisfied = returnedToDriverDemand;

        #derivation connection {
            end #original requirement ::> TorqueInterventionRequirement;
            end #derive requirement ::> sysrInterventionRelease;
        }
        #derivation connection {
            end #original requirement ::> BrakeOverrideRequirement;
            end #derive requirement ::> sysrInterventionRelease;
        }

        @SourceRef {
            document = "Legacy SYSR-19";
        }
        @ValueStatus {
            status = ValueStatusKind::project;
            rationale =
                "Derived requirement without a numeric value; the legacy reset timing is not carried over.";
        }
    }

    requirement <'SYSR-14'> sysrPedalOutputResponse : ResponseTimeRequirementTemplate {
        doc
        /* Under {preconditionActive} (accelerator pedal input in normal driving), the
         * system shall output air and fuel commands within
         * {measuredResponseTime} <= {maxResponseTime} while {safetyReactionsTakePriority} holds.
         */
        subject egas : EgasSystem;
        attribute :>> maxResponseTime = pedalResponseBudget;
        attribute safetyReactionsTakePriority : Boolean;

        require constraint {
            safetyReactionsTakePriority
        }

        #derivation connection {
            end #original requirement ::> PedalResponseRequirement;
            end #derive requirement ::> sysrPedalOutputResponse;
        }

        @SourceRef {
            document = "Legacy SYSR-13";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The response budget is the pilotAssumed catalog entry pedalResponseBudget (OI-09); the ride comfort jerk is demoted.";
        }
    }

    requirement <'SYSR-15'> sysrSteadyStateTracking : TrackingErrorRequirementTemplate {
        doc
        /* Under {inSteadyState}, the delivered torque tracking error {measuredError}
         * shall not exceed {maxError}.
         */
        subject egas : EgasSystem;
        attribute :>> maxError = steadyStateTrackingLimit;

        #derivation connection {
            end #original requirement ::> SteadyStatePrecisionRequirement;
            end #derive requirement ::> sysrSteadyStateTracking;
        }

        @SourceRef {
            document = "Legacy SHR-02-1";
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "The tracking limit is the pilotAssumed catalog entry steadyStateTrackingLimit (OI-09).";
        }
    }

    // =========================================================================
    // Additional Gap-Closure TSR Usages (Identified from 03_2 FSRs & 03_4 Behavior)
    // =========================================================================
    requirement <'SYSR-16'> sysrPedalRedundantSignals : BooleanConditionRequirementTemplate {
        doc
        /* Under {preconditionActive}, the accelerator pedal assembly shall satisfy
         * {conditionSatisfied}: {dualChannelPvsProvided} and {plausibilityCheckable}
         * hold for PVS1/PVS2 signals (EGAS SReq-01).
         */
        subject pedal : AccelerationPedal;
        attribute dualChannelPvsProvided : Boolean;
        attribute plausibilityCheckable : Boolean;
        attribute :>> conditionSatisfied = dualChannelPvsProvided and plausibilityCheckable;

        #derivation connection {
            end #original requirement ::> fsr01_PedalSensorPlausibility;
            end #derive requirement ::> sysrPedalRedundantSignals;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Redundant plausibility-checkable pedal sensor signals and ASIL B allocation are directly given by EGAS (SReq-01).";
        }
    }

    requirement <'SYSR-17'> sysrThrottleRedundantSignals : BooleanConditionRequirementTemplate {
        doc
        /* Under {preconditionActive} (gasoline air-measured system), the throttle valve
         * assembly shall satisfy {conditionSatisfied}: {dualChannelTpsProvided} and
         * {plausibilityCheckable} hold for TPS1/TPS2 position feedback (EGAS SReq-02).
         */
        subject throttle : ThrottleValve;
        attribute dualChannelTpsProvided : Boolean;
        attribute plausibilityCheckable : Boolean;
        attribute :>> conditionSatisfied = dualChannelTpsProvided and plausibilityCheckable;

        #derivation connection {
            end #original requirement ::> fsr02_ThrottleSensorPlausibility;
            end #derive requirement ::> sysrThrottleRedundantSignals;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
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

    requirement <'SYSR-18'> sysrBrakeAndCruiseSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a brake switch or cruise control lever sensor fault {faultPresent} occurs,
         * the ECU shall achieve {faultDetected} via plausibility checks, enforce
         * {cruiseControlSwitchedOff}, and reach {safeStateEntered} into {safeState}
         * within {measuredFdti} + {measuredFrti} <= {maxFtti} (EGAS SReq-03).
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> maxFtti = sg01Ftti;
        attribute cruiseControlSwitchedOff : Boolean;

        require constraint {
            cruiseControlSwitchedOff
        }

        #derivation connection {
            end #original requirement ::> fsr03_SensorSystemFaultDetection;
            end #derive requirement ::> sysrBrakeAndCruiseSensorFaultDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e107", "EGAS-e504", "EGAS-e505", "EGAS-e506");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B and brake/cruise sensor fault reaction (CC switch-off) are given by EGAS (SReq-03); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-19'> sysrIgnitionOffSafeEngineStop : BooleanConditionRequirementTemplate {
        doc
        /* Whenever {preconditionActive} ({terminal15Off}) occurs, the ECU shall satisfy
         * {conditionSatisfied}: {independentSafeEngineStop} and {offStateEntered}
         * shall hold independently of L1 control (EGAS SReq-06).
         */
        subject ecu : EngineControlUnit;
        attribute terminal15Off : Boolean;
        attribute independentSafeEngineStop : Boolean;
        attribute offStateEntered : Boolean;
        attribute :>> preconditionActive = terminal15Off;
        attribute :>> conditionSatisfied = independentSafeEngineStop and offStateEntered;

        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrIgnitionOffSafeEngineStop;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e497", "EGAS-e502", "EGAS-e503");
        }
        @ValueStatus {
            status = ValueStatusKind::'standard';
            rationale =
                "Independent safe engine stop on ignition off (T15=off) is directly required by EGAS (SReq-06, FSR-06, 03_4 IgnitionOffEvent).";
        }
    }

    requirement <'SYSR-20'> sysrPowerAndProgrammingMonitoring
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a programming integrity or power-supply fault {faultPresent} occurs, the
         * ECU safety concept shall achieve {faultDetected}, enforce {bootBlockOrShutoffActive},
         * and reach {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {maxFtti} (EGAS SReq-06).
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;
        attribute bootBlockOrShutoffActive : Boolean;

        require constraint {
            bootBlockOrShutoffActive
        }

        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrPowerAndProgrammingMonitoring;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Programming and power-supply monitoring with boot block / shutoff is given by EGAS (SReq-06); sg01Ftti is pilotAssumed (OI-07).";
        }
    }

    requirement <'SYSR-21'> sysrSafeStateEscalation : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a higher-severity fault {faultPresent} (actuator cut-off fault or controller
         * integrity fault) occurs while already in a lower safe state, the ECU shall achieve
         * {faultDetected}, ensure {monotonicEscalationEnforced}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;
        attribute monotonicEscalationEnforced : Boolean;

        require constraint {
            monotonicEscalationEnforced
        }

        #derivation connection {
            end #original requirement ::> fsr05_ActuatorErrorDetection;
            end #derive requirement ::> sysrSafeStateEscalation;
        }
        #derivation connection {
            end #original requirement ::> fsr06_TorqueExcessSafeState;
            end #derive requirement ::> sysrSafeStateEscalation;
        }
        #derivation connection {
            end #original requirement ::> fsr07_FunctionControllerMonitoring;
            end #derive requirement ::> sysrSafeStateEscalation;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e87", "EGAS-e109", "EGAS-e110", "EGAS-e111", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Derived from staged safe-state escalation in 03_4 EgasBehavior (TorqueLimited -> FuelCutOff -> FullCutOff); sg01Ftti is pilotAssumed (OI-07, OI-24).";
        }
    }

    // =========================================================================
    // Refinement Traceability: Behavior (03_4) & Scenarios (03_3) -> SYSRs
    // =========================================================================
    #refinement dependency behaviorRefinesSysr
        from l2Behavior
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrSafeStateEnforcement,
            sysrControllerMonitoring,
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrThrottleSensorFaultDetection,
            sysrExternalTorqueRequestProtection,
            sysrActuatorErrorDetection,
            sysrBrakeOverrideTorque,
            sysrArbitrationPriority,
            sysrInterventionReduction,
            sysrInterventionRelease,
            sysrPedalOutputResponse,
            sysrSteadyStateTracking,
            sysrPedalRedundantSignals,
            sysrThrottleRedundantSignals,
            sysrBrakeAndCruiseSensorFaultDetection,
            sysrIgnitionOffSafeEngineStop,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation;

    #refinement dependency uc1RefinesNominalDeliverySysrs
        from deliverDriverTorque
        to sysrSteadyStateTracking, sysrPedalOutputResponse;

    #refinement dependency uc2RefinesBrakeOverrideSysrs
        from overrideTorqueOnBrake
        to sysrBrakeOverrideTorque, sysrArbitrationPriority, sysrInterventionRelease;

    #refinement dependency uc3RefinesExternalInterventionSysrs
        from handleExternalTorqueIntervention
        to sysrInterventionReduction, sysrInterventionRelease, sysrArbitrationPriority;

    #refinement dependency uc4RefinesExternalFaultSysrs
        from protectExternalTorqueRequest
        to sysrExternalTorqueRequestProtection, sysrSafeStateEnforcement;

    #refinement dependency uc5RefinesMonitoringSysrs
        from monitorAndProtectTorque
        to
            sysrTorqueComparison,
            sysrExcessConfirmation,
            sysrSafeStateEnforcement,
            sysrPedalRedundantSignals,
            sysrThrottleRedundantSignals,
            sysrPedalSensorFaultDetection,
            sysrLimpHomeTorqueLimit,
            sysrThrottleSensorFaultDetection,
            sysrBrakeAndCruiseSensorFaultDetection,
            sysrActuatorErrorDetection,
            sysrPowerAndProgrammingMonitoring,
            sysrSafeStateEscalation,
            sysrControllerMonitoring;

    #refinement dependency ucCommonRefinesSafeStateEnforcement
        from transitionToSafeState
        to sysrSafeStateEnforcement, sysrSafeStateEscalation;
} // package EgasArch_Sysr_Requirement
