package EgasArch_Common_Faults {
    doc
    /* ISO 26262-1 First-Class Safety Fault Ontology (Fault -> Error -> Failure -> Hazard).
     * Models Fault, Error, and Failure as `occurrence` (phenomena that happen with a
     * temporal lifetime, distinct from flowing `item` signals) so SysML v2 Reasoners
     * can verify fault coverage
     * (no uncovered Fault) and causal propagation to Safety Goal SZ-01 without circular
     * imports into 01_Requirements.
     */
    private import ScalarValues::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;

    // =========================================================================
    // 1. ISO 26262 Causal Chain Occurrence Definitions (Fault -> Error -> Failure)
    // =========================================================================
    occurrence def SafetyFailure {
        doc
        /* System or subsystem boundary failure mode violating a Safety Goal (Hazard). */
        attribute failureMode : String;
        attribute violatedSafetyGoal : SafetyGoalId default SafetyGoalId::'SZ-01';
    }

    occurrence def SafetyError {
        doc
        /* Internal abnormal state caused by a Fault that can propagate to a Failure. */
        attribute errorState : String;
        ref propagatesToFailure : SafetyFailure [1..*];
    }

    occurrence def SafetyFault {
        doc
        /* Root physical or logical defect manifesting as an internal Error. */
        attribute faultMode : FaultModeKind;
        attribute faultClass : FaultClass;
        attribute isPermanent : Boolean;
        attribute causeDescription : String;
        ref manifestsAsError : SafetyError [1..*];
    }

    // =========================================================================
    // 2. Boundary Failure Modes (FAIL-01 ~ FAIL-03 -> SZ-01)
    // =========================================================================
    occurrence <'FAIL-01'> failUnintendedTorque : SafetyFailure {
        :>> failureMode = "Unintended excess engine torque delivery";
        :>> violatedSafetyGoal = SafetyGoalId::'SZ-01';
    }

    occurrence <'FAIL-02'> failLossOfThrottleControl : SafetyFailure {
        :>> failureMode =
            "Loss of electronic throttle control (stuck-open or unplausible air path)";
        :>> violatedSafetyGoal = SafetyGoalId::'SZ-01';
    }

    occurrence <'FAIL-03'> failControllerUnresponsive : SafetyFailure {
        :>> failureMode = "Function controller lockup, wrong computation, or power/ROM corruption";
        :>> violatedSafetyGoal = SafetyGoalId::'SZ-01';
    }

    // =========================================================================
    // 3. Internal Error States (ERR-01 ~ ERR-06 -> FAIL-01 ~ FAIL-03)
    // =========================================================================
    occurrence <'ERR-01'> errPvsChannelDeviation : SafetyError {
        :>> errorState = "|PVS1 - PVS2| exceeds pvsDeviationLimit";
        ref :>> propagatesToFailure = failUnintendedTorque;
    }

    occurrence <'ERR-02'> errTorqueExcess : SafetyError {
        :>> errorState = "Estimated actual torque exceeds permissible torque";
        ref :>> propagatesToFailure = failUnintendedTorque;
    }

    occurrence <'ERR-03'> errTpsPlausibilityDrift : SafetyError {
        :>> errorState = "TPS1/TPS2 channel deviation or engine-load implausibility";
        ref :>> propagatesToFailure = failLossOfThrottleControl;
    }

    occurrence <'ERR-04'> errThrottleTrackingDeviation : SafetyError {
        :>> errorState =
            "Commanded vs. actual throttle position exceeds throttleTrackingErrorLimit";
        ref :>> propagatesToFailure = failLossOfThrottleControl;
    }

    occurrence <'ERR-05'> errExternalCanTimeoutOrCrc : SafetyError {
        :>> errorState = "External torque request CAN CRC error or alive-counter timeout";
        ref :>> propagatesToFailure = failUnintendedTorque;
    }

    occurrence <'ERR-06'> errQnaWrongAnswerOrHang : SafetyError {
        :>> errorState = "Consecutive wrong Q&A answers >= l3WrongAnswerThreshold or MCU hang";
        ref :>> propagatesToFailure = failControllerUnresponsive;
    }

    // =========================================================================
    // 4. First-Class Safety Fault Instances (FLT-01 ~ FLT-06 -> ERR-01 ~ ERR-06)
    // =========================================================================
    occurrence <'FLT-01'> faultPvsDeviation : SafetyFault {
        :>> faultMode = FaultModeKind::pvsChannelDeviation;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel electrical short/open or mechanical offset on PVS1/PVS2";
        ref :>> manifestsAsError = errPvsChannelDeviation;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e445"); }
    }

    occurrence <'FLT-02'> faultTorqueExcess : SafetyFault {
        :>> faultMode = FaultModeKind::torqueExcess;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "L1 torque calculation or arbitration fault commanding excess propulsion torque";
        ref :>> manifestsAsError = errTorqueExcess;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e110", "EGAS-e121", "EGAS-e439"); }
    }

    occurrence <'FLT-03'> faultTpsPlausibility : SafetyFault {
        :>> faultMode = FaultModeKind::tpsPlausibilityDrift;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel drift or electrical fault on throttle position sensor TPS1/TPS2";
        ref :>> manifestsAsError = errTpsPlausibilityDrift;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e468"); }
    }

    occurrence <'FLT-04'> faultThrottleActuatorStuck : SafetyFault {
        :>> faultMode = FaultModeKind::throttleActuatorStuck;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Throttle valve mechanical clamping, H-bridge output-stage, or fuel-quantity error";
        ref :>> manifestsAsError = errThrottleTrackingDeviation;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e165", "EGAS-e488"); }
    }

    occurrence <'FLT-05'> faultExternalCan : SafetyFault {
        :>> faultMode = FaultModeKind::externalCanFault;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "Corrupted, unauthorized, or timed-out external ECU torque-increasing CAN frame";
        ref :>> manifestsAsError = errExternalCanTimeoutOrCrc;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
    }

    occurrence <'FLT-06'> faultControllerIntegrity : SafetyFault {
        :>> faultMode = FaultModeKind::controllerIntegrityFault;
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "MCU CPU instruction error, program-flow fault, ROM corruption, or supply failure";
        ref :>> manifestsAsError = errQnaWrongAnswerOrHang;
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e383"); }
    }
} // package EgasArch_Common_Faults
