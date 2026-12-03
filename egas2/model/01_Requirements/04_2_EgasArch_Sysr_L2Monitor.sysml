package EgasArch_Sysr_L2Monitor {
    private import RequirementDerivation::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Asil;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Ftti;
    private import EgasArch_Ctx_Context::EngineControlUnit;
    private import EgasArch_Ctx_Context::TorqueLimited;
    private import EgasArch_Ctx_Context::FuelCutOff;
    private import EgasArch_Sysr_Requirement::BooleanConditionRequirementTemplate;
    private import EgasArch_Sysr_Requirement::FttiSafetyReactionRequirementTemplate;
    private import EgasArch_Sysr_Requirement::sysrTorqueComparison;
    private import EgasArch_Sysr_Requirement::sysrExcessConfirmation;
    private import EgasArch_Sysr_Requirement::sysrSafeStateEnforcement;
    private import EgasArch_Sysr_Requirement::sysrThrottleSensorFaultDetection;
    private import EgasArch_Sysr_Requirement::sysrExternalTorqueRequestProtection;
    private import EgasArch_Sysr_Requirement::sysrActuatorErrorDetection;

    // =========================================================================
    // SPES 2020 Abstraction Layer 1 (SUD: l2Monitor inside EngineControlUnit)
    // Reuses formal requirement templates from EgasArch_Sysr_Requirement and
    // declares #derivation connections inside each SUD requirement usage.
    // =========================================================================
    requirement <'SUD-L2-01'> sudTorqueComparison : BooleanConditionRequirementTemplate {
        doc
        /* Under {preconditionActive}, the L2 monitor shall satisfy {conditionSatisfied}:
         * whenever {estimatedActualTorque} exceeds {permissibleTorque} derived from pedal
         * position, {excessJudged} shall be set true.
         */
        subject ecu : EngineControlUnit;
        attribute estimatedActualTorque : TorqueQuantity;
        attribute permissibleTorque : TorqueQuantity;
        attribute excessJudged : Boolean;
        attribute :>> conditionSatisfied =
            estimatedActualTorque > permissibleTorque implies excessJudged;

        #derivation connection {
            end #original requirement ::> sysrTorqueComparison;
            end #derive requirement ::> sudTorqueComparison;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = sg01Asil;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::reviewed;
            rationale =
                "ASIL B is inherited from sysrTorqueComparison (FSR-06, SG-01, EGAS-e83); the split into Layer 1 SUD requirements is a pilot derivation approved by A-18.";
        }
    }

    requirement <'SUD-L2-02'> sudExcessConfirmation : BooleanConditionRequirementTemplate {
        doc
        /* Whenever {preconditionActive} ({excessJudged}) holds, the L2 monitor shall
         * satisfy {conditionSatisfied}: {excessConfirmed} is asserted when
         * {elapsedExcessDuration} >= {confirmationTime} (catalog candidate
         * sudConfirmationTime, part of p1Fdti), and {safeStateRequested} shall only be
         * issued when {excessConfirmed} is true.
         */
        subject ecu : EngineControlUnit;
        attribute excessJudged : Boolean;
        attribute elapsedExcessDuration : DurationQuantity;
        attribute confirmationTime : DurationQuantity;
        attribute excessConfirmed : Boolean;
        attribute safeStateRequested : Boolean;
        attribute :>> preconditionActive = excessJudged;
        attribute :>> conditionSatisfied =
            (elapsedExcessDuration >= confirmationTime implies excessConfirmed) and
            (safeStateRequested implies excessConfirmed);

        #derivation connection {
            end #original requirement ::> sysrExcessConfirmation;
            end #derive requirement ::> sudExcessConfirmation;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e110", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from sysrExcessConfirmation (FSR-06, SG-01, EGAS-e83); EGAS gives no confirmation time; sudConfirmationTime is a pilot candidate. Not approved (A-18, A-19).";
        }
    }

    requirement <'SUD-L2-03'> sudSafeStateEnforcement : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a confirmed L2 fault {faultPresent} occurs, the L2 reaction path shall
         * achieve {faultDetected} and {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {maxFtti}, while ensuring
         * {opticalWarningIssued} (EGAS-e52) and {independentOfL1}.
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;
        attribute opticalWarningIssued : Boolean;
        attribute independentOfL1 : Boolean;

        require constraint {
            opticalWarningIssued and independentOfL1
        }

        #derivation connection {
            end #original requirement ::> sysrSafeStateEnforcement;
            end #derive requirement ::> sudSafeStateEnforcement;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from sysrSafeStateEnforcement (FSR-06, SG-01, EGAS-e83); safeState selection and sg01Ftti are pilotAssumed (OI-07). Pending user approval.";
        }
    }

    requirement <'SUD-L2-04'> sudThrottleSensorFaultDetection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a TPS1/TPS2 fault {faultPresent} occurs, the L2 monitor shall ensure
         * {tpsChannelsPlausibilityChecked}, achieve {faultDetected}, and reach
         * {safeStateEntered} into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        attribute :>> maxFtti = sg01Ftti;
        attribute tpsChannelsPlausibilityChecked : Boolean;

        require constraint {
            tpsChannelsPlausibilityChecked
        }

        #derivation connection {
            end #original requirement ::> sysrThrottleSensorFaultDetection;
            end #derive requirement ::> sudThrottleSensorFaultDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e107", "EGAS-e112", "EGAS-e468");
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "ASIL B is inherited from sysrThrottleSensorFaultDetection (FSR-02/FSR-03, SG-01, EGAS-e83); confirmation timing and sg01Ftti are pilotAssumed (OI-07). Pending user approval.";
        }
    }

    requirement <'SUD-L2-05'> sudExternalTorqueRequestProtection
        : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a faulty or missing external ECU torque-increasing request {faultPresent}
         * occurs, the L2 monitor shall ensure {transmissionPathAndActualityChecked} and
         * {faultyRequestInhibited}, achieve {faultDetected}, and reach {safeStateEntered}
         * into {safeState} within {measuredFdti} + {measuredFrti} <= {maxFtti}.
         */
        subject ecu : EngineControlUnit;
        ref state :>> safeState [1] : TorqueLimited;
        attribute :>> maxFtti = sg01Ftti;
        attribute transmissionPathAndActualityChecked : Boolean;
        attribute faultyRequestInhibited : Boolean;

        require constraint {
            transmissionPathAndActualityChecked and faultyRequestInhibited
        }

        #derivation connection {
            end #original requirement ::> sysrExternalTorqueRequestProtection;
            end #derive requirement ::> sudExternalTorqueRequestProtection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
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
                "ASIL B is inherited from sysrExternalTorqueRequestProtection (FSR-04, SG-01, EGAS-e83); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }

    requirement <'SUD-L2-06'> sudActuatorErrorDetection : FttiSafetyReactionRequirementTemplate {
        doc
        /* When a throttle-valve or fuel-quantity actuator fault {faultPresent} occurs,
         * the L2 monitor shall achieve {faultDetected}, enforce {irreversibleIcoActive}
         * and {throttleCurrentless}, and reach {safeStateEntered} into {safeState} within
         * {measuredFdti} + {measuredFrti} <= {maxFtti}.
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
            end #original requirement ::> sysrActuatorErrorDetection;
            end #derive requirement ::> sudActuatorErrorDetection;
        }

        @SafetyRequirementData {
            level = SafetyRequirementLevel::TSR;
            asil = AsilLevel::B;
            asilOrigin = AsilOrigin::inherited;
        }
        @AbstractionLayer { layer = 1; }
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
                "ASIL B is inherited from sysrActuatorErrorDetection (FSR-05, SG-01, EGAS-e83); sg01Ftti is pilotAssumed (OI-07). Pending user approval.";
        }
    }
} // package EgasArch_Sysr_L2Monitor
