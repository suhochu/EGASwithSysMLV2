package EgasArch_Common_Faults {
    doc
    /* What: First-class ISO 26262-1 causal safety fault ontology for the EGAS item, instantiating 6 root faults (`FLT-01`–`06`), 6 internal errors (`ERR-01`–`06`), 3 boundary failures (`FAIL-01`–`03`), and their directed causal connections to Safety Goal `SG-01`.
     * Why: Provides a decoupled, machine-traversable Fault → Error → Failure → SafetyGoal graph supporting both bottom-up FMEA and top-down FTA reasoning.
     * Traceability: Instantiates definitions from `FunctionalSafetySemanticLibrary::FaultOntology`; terminates at `EgasArch_Safety_Goal::sg01`; mitigated via `#MitigatesFault` in `02_Lwb_Logical` and `03_Tv_Deployment`; injected in `04_Tv_Scenarios` and `05_VandV`.
     * Tooling: Drives `VW-07` Fault Propagation Ontology View and `VW-12` / `VER-ARCH-02` 100% fault-mitigation coverage reasoning.
     * Limitations: Models 6 representative single-point fault chains qualitatively; concurrent double/dual-point fault combinations and quantitative FIT/PMHF probabilities are out of scope.
     */
    private import ScalarValues::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import EgasArch_Safety_Goal::sg01;

    // =========================================================================
    // 1. Boundary Failure Modes (FAIL-01 ~ FAIL-03)
    // =========================================================================
    occurrence <'FAIL-01'> failUnintendedTorque : SafetyFailure {
        doc
        /* What: System boundary failure mode representing unintended excess engine propulsion torque delivery.
         * Why: Consolidates pedal, torque-arbitration, and external CAN error chains into the primary vehicle-level hazard mode violating `SG-01`.
         * Links: Caused by `ERR-01`, `ERR-02`, and `ERR-05`; violates `sg01`; prevented by `val-Sg-01`.
         * Limitations: Qualitative failure mode; does not differentiate minor torque drift from full-throttle runaway.
         */
        :>> failureMode = "Unintended excess engine torque delivery";
    }

    occurrence <'FAIL-02'> failLossOfThrottleControl : SafetyFailure {
        doc
        /* What: System boundary failure mode representing loss of electronic throttle air-path control (stuck-open or implausible throttle position).
         * Why: Captures air-path failure modes that cannot be safely mitigated by throttle positioning alone and require ICO escalation.
         * Links: Caused by `ERR-03` and `ERR-04`; violates `sg01`; mitigated via `LSM-03`/`PSM-03`.
         * Limitations: Abstracts distinction between mechanical valve sticking and electrical H-bridge short-to-battery.
         */
        :>> failureMode =
            "Loss of electronic throttle control (stuck-open or unplausible air path)";
    }

    occurrence <'FAIL-03'> failControllerUnresponsive : SafetyFailure {
        doc
        /* What: System boundary failure mode representing main function controller lockup, corrupt execution, or power/ROM failure.
         * Why: Represents common-cause MCU failures that L1/L2 software cannot reliably mitigate, necessitating physically independent L3 hardware shut-off.
         * Links: Caused by `ERR-06`; violates `sg01`; mitigated via `LSM-05`/`PSM-05` (`l3Asic`).
         * Limitations: Groups CPU hang, instruction corruption, and MCU supply collapse into a single boundary failure node.
         */
        :>> failureMode = "Function controller lockup, wrong computation, or power/ROM corruption";
    }

    // =========================================================================
    // 2. Internal Error States (ERR-01 ~ ERR-06)
    // =========================================================================
    occurrence <'ERR-01'> errPvsChannelDeviation : SafetyError {
        doc
        /* What: Internal error state where redundant pedal channels diverge beyond `pvsDeviationLimit`.
         * Role: Intermediate link between `FLT-01` and `FAIL-01`, detected by `l1InputDiagnostics` (`SM-01`).
         * Limitations: Abstracts transient vs. sustained deviation; debouncing is modeled via `pvsConfirmationTime`.
         */
        :>> errorState = "|PVS1 - PVS2| exceeds pvsDeviationLimit";
    }

    occurrence <'ERR-02'> errTorqueExcess : SafetyError {
        doc
        /* What: Internal error state where L2 estimated actual torque exceeds permissible torque.
         * Role: Intermediate link between `FLT-02` and `FAIL-01`, detected by `excessJudgeUnit` (`SM-02`).
         * Limitations: Does not model torque-estimation model uncertainty bands.
         */
        :>> errorState = "Estimated actual torque exceeds permissible torque";
    }

    occurrence <'ERR-03'> errTpsPlausibilityDrift : SafetyError {
        doc
        /* What: Internal error state where TPS1/TPS2 channels diverge or contradict engine-load sensor data.
         * Role: Intermediate link between `FLT-03` and `FAIL-02`, detected by `throttleActuatorDiagUnit` (`SM-03`).
         * Limitations: Combines dual-sensor channel drift and air-mass plausibility failure into one error node.
         */
        :>> errorState = "TPS1/TPS2 channel deviation or engine-load implausibility";
    }

    occurrence <'ERR-04'> errThrottleTrackingDeviation : SafetyError {
        doc
        /* What: Internal error state where commanded vs. measured throttle angle exceeds `throttleTrackingErrorLimit`.
         * Role: Intermediate link between `FLT-04` and `FAIL-02`, triggering ICO escalation (`SM-03`).
         * Limitations: Does not separate opening-direction vs. closing-direction tracking error asymmetry.
         */
        :>> errorState =
            "Commanded vs. actual throttle position exceeds throttleTrackingErrorLimit";
    }

    occurrence <'ERR-05'> errExternalCanTimeoutOrCrc : SafetyError {
        doc
        /* What: Internal error state where an external torque-intervention CAN frame fails CRC checksum or exceeds `extRequestTimeout`.
         * Role: Intermediate link between `FLT-05` and `FAIL-01`, detected by `externalRequestGuardUnit` (`SM-04`).
         * Limitations: Groups E2E CRC corruption and alive-counter timeout into a single error state.
         */
        :>> errorState = "External torque request CAN CRC error or alive-counter timeout";
    }

    occurrence <'ERR-06'> errQnaWrongAnswerOrHang : SafetyError {
        doc
        /* What: Internal error state where consecutive wrong L3 Q&A answers reach `l3WrongAnswerThreshold` or the MCU stops responding.
         * Role: Intermediate link between `FLT-06` and `FAIL-03`, detected by `l3Monitor` / `l3Asic` (`SM-05`).
         * Limitations: Does not distinguish wrong arithmetic partial results from complete SPI timeout.
         */
        :>> errorState = "Consecutive wrong Q&A answers >= l3WrongAnswerThreshold or MCU hang";
    }

    // =========================================================================
    // 3. First-Class Safety Fault Instances (FLT-01 ~ FLT-06)
    // =========================================================================
    occurrence <'FLT-01'> faultPvsDeviation : SafetyFault {
        doc
        /* What: Permanent single-point electrical or mechanical offset fault on accelerator pedal channels PVS1/PVS2.
         * Why: Root fault anchor for redundant pedal sensor plausibility requirements (`FSR-01`, `SYSR-05`, `SYSR-16`).
         * Links: Manifests `ERR-01`; mitigated by `LSM-01` / `PSM-01`; injected in `SCN-SM01` / `VER-SM01`.
         * Tooling: Tracked by `VER-ARCH-02` closed-world fault-coverage check and Simulink Test Sequence 1.
         * Limitations: Models single-channel PVS fault only; simultaneous dual-channel common-cause corruption is tracked separately in `ccfSharedAccelerationInput`.
         */
        :>> faultMode = "pvsChannelDeviation";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel electrical short/open or mechanical offset on PVS1/PVS2";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e95", "EGAS-e105", "EGAS-e445"); }
    }

    occurrence <'FLT-02'> faultTorqueExcess : SafetyFault {
        doc
        /* What: Transient or systematic L1 torque calculation/arbitration fault commanding impermissible excess propulsion torque.
         * Why: Primary motivation for the independent EGAS Level 2 central functional monitoring concept (`FSR-06`, `SYSR-01`–`03`).
         * Links: Manifests `ERR-02`; mitigated by `LSM-02` / `PSM-02`; injected in `SCN-SM02` / `VER-SM02`.
         * Tooling: Tracked by `VER-ARCH-02` and Simulink Test Sequence 2.
         * Limitations: Abstracts specific L1 software defect root causes (e.g., calibration table corruption vs. arithmetic overflow).
         */
        :>> faultMode = "torqueExcess";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "L1 torque calculation or arbitration fault commanding excess propulsion torque";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e110", "EGAS-e121", "EGAS-e439"); }
    }

    occurrence <'FLT-03'> faultTpsPlausibility : SafetyFault {
        doc
        /* What: Permanent single-point electrical fault or drift on throttle position sensor channels TPS1/TPS2.
         * Why: Root fault anchor for redundant throttle position sensing and L2 plausibility checks (`FSR-02`, `SYSR-07`, `SYSR-17`).
         * Links: Manifests `ERR-03`; mitigated by `LSM-03` / `PSM-03`; verified in `VER-SM03`.
         * Tooling: Tracked by `VER-ARCH-02` and Simulink Test Sequence 3.
         * Limitations: Single-channel TPS fault only; shared tap corruption is tracked separately in `ccfSharedThrottleFeedbackPath`.
         */
        :>> faultMode = "tpsPlausibilityDrift";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Single-channel drift or electrical fault on throttle position sensor TPS1/TPS2";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e468"); }
    }

    occurrence <'FLT-04'> faultThrottleActuatorStuck : SafetyFault {
        doc
        /* What: Permanent single-point throttle-valve mechanical clamping, H-bridge output-stage, or fuel-quantity actuator fault.
         * Why: Motivates Stage 2 irreversible Injection Cut-Off (ICO) escalation (`FSR-05`, `SYSR-09`) when air-path control is lost.
         * Links: Manifests `ERR-04`; mitigated by `LSM-03` / `PSM-03`; injected in `SCN-SM03` / `VER-SM03`.
         * Tooling: Tracked by `VER-ARCH-02` and Simulink Test Sequence 3.
         * Limitations: Assumes fuel cut-off (ICO) remains operable when the throttle actuator is mechanically clamped.
         */
        :>> faultMode = "throttleActuatorStuck";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "Throttle valve mechanical clamping, H-bridge output-stage, or fuel-quantity error";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e109", "EGAS-e165", "EGAS-e488"); }
    }

    occurrence <'FLT-05'> faultExternalCan : SafetyFault {
        doc
        /* What: Single-point corrupted, unauthorized, or timed-out torque-increasing CAN frame from an external vehicle ECU (e.g., ESP, TCU, ACC).
         * Why: Root fault anchor for external request transmission-path and actuality protection (`FSR-04`, `SYSR-08`).
         * Links: Manifests `ERR-05`; mitigated by `LSM-04` / `PSM-04`; injected in `SCN-SM04` / `VER-SM04`.
         * Tooling: Tracked by `VER-ARCH-02` and Simulink Test Sequence 4.
         * Limitations: Does not model cybersecurity spoofing attacks with valid cryptographic MACs.
         */
        :>> faultMode = "externalCanFault";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = false;
        :>> causeDescription =
            "Corrupted, unauthorized, or timed-out external ECU torque-increasing CAN frame";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e51", "EGAS-e108", "EGAS-e494"); }
    }

    occurrence <'FLT-06'> faultControllerIntegrity : SafetyFault {
        doc
        /* What: Permanent single-point MCU execution defect including CPU instruction error, program-flow fault, ROM corruption, or power-supply failure.
         * Why: Root fault anchor for physically independent Level 3 controller monitoring (`FSR-07`, `SYSR-04`, `SYSR-20`).
         * Links: Manifests `ERR-06`; mitigated by `LSM-05` / `PSM-05` (`l3Asic`); injected in `SCN-SM05` / `VER-SM05`.
         * Tooling: Tracked by `VER-ARCH-02` and Simulink Test Sequence 5.
         * Limitations: Assumes `l3Asic` does not fail simultaneously with `mcu` (enforced via separate power/clock domains in `01_egasarch_Tv_hardware`).
         */
        :>> faultMode = "controllerIntegrityFault";
        :>> faultClass = FaultClass::singlePoint;
        :>> isPermanent = true;
        :>> causeDescription =
            "MCU CPU instruction error, program-flow fault, ROM corruption, or supply failure";
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e383"); }
    }

    // =========================================================================
    // 4. Causal Propagation Connections (Fault -> Error -> Failure -> SafetyGoal)
    // =========================================================================

    // Fault -> Error (FaultManifestation)
    connection flt01ManifestsErr01 : FaultManifestation
        connect faultPvsDeviation to errPvsChannelDeviation;
    connection flt02ManifestsErr02 : FaultManifestation
        connect faultTorqueExcess to errTorqueExcess;
    connection flt03ManifestsErr03 : FaultManifestation
        connect faultTpsPlausibility to errTpsPlausibilityDrift;
    connection flt04ManifestsErr04 : FaultManifestation
        connect faultThrottleActuatorStuck to errThrottleTrackingDeviation;
    connection flt05ManifestsErr05 : FaultManifestation
        connect faultExternalCan to errExternalCanTimeoutOrCrc;
    connection flt06ManifestsErr06 : FaultManifestation
        connect faultControllerIntegrity to errQnaWrongAnswerOrHang;

    // Error -> Failure (ErrorPropagation)
    connection err01PropagatesToFail01 : ErrorPropagation
        connect errPvsChannelDeviation to failUnintendedTorque;
    connection err02PropagatesToFail01 : ErrorPropagation
        connect errTorqueExcess to failUnintendedTorque;
    connection err03PropagatesToFail02 : ErrorPropagation
        connect errTpsPlausibilityDrift to failLossOfThrottleControl;
    connection err04PropagatesToFail02 : ErrorPropagation
        connect errThrottleTrackingDeviation to failLossOfThrottleControl;
    connection err05PropagatesToFail01 : ErrorPropagation
        connect errExternalCanTimeoutOrCrc to failUnintendedTorque;
    connection err06PropagatesToFail03 : ErrorPropagation
        connect errQnaWrongAnswerOrHang to failControllerUnresponsive;

    // Failure -> SafetyGoal (FailureViolation)
    connection fail01ViolatesSg01 : FailureViolation connect failUnintendedTorque to sg01;
    connection fail02ViolatesSg01 : FailureViolation connect failLossOfThrottleControl to sg01;
    connection fail03ViolatesSg01 : FailureViolation connect failControllerUnresponsive to sg01;
} // package EgasArch_Common_Faults
