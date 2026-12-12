package EgasArch_Tv_Scenarios {
    doc
    /* What: SPES 2020 Technical Viewpoint — End-to-End Safety Mechanism Operational Scenarios
     *       (`SCN-SM01` through `SCN-SM05`) specializing the reusable `SafetyMechanismScenario`
     *       contract to compute analytical worst-case FDTI, FRTI, and FTTI for each deployed
     *       safety mechanism (`PSM-01`..`PSM-05`).
     * Why: Links physical hardware delays (`transportDelay`, `shutOffSwitchingTime`), periodic
     *      task cadences (`period`), and catalog debounce thresholds into deterministic
     *      Fault -> Detection -> Reaction -> SafeState timelines prior to MIL/SIL execution.
     * Traceability:
     *   - Upstream: Binds 1:1 to `PSM-01`..`05` (`EgasArch_Tv_Deployment`), `FLT-01`..`06`
     *               (`EgasArch_Common_Faults`), hardware delays (`EgasArch_Tv_Hardware`), task
     *               periods (`EgasArch_Tv_Tasks`), and catalog limits (`EgasArch_Common_Catalog_*`).
     *   - Downstream: Instantiated directly by executable `PassIf` verification cases
     *                 `VER-SM01`..`VER-SM05` in `EgasArch_Ver_Verification` and exposed in `VW-11`
     *                 for MathWorks Simulink Test fault-injection sequence generation.
     * Tooling: Evaluates closed-form `measuredFdti`, `measuredFrti`, and `measuredFtti` expressions
     *          directly in SysML v2 so static reasoners and Simulink Test share identical stimuli
     *          and timing budgets.
     * Limitations: Uses deterministic worst-case additive latency bounds and representative single-point
     *              injected fault stimuli rather than continuous-time plant dynamics or stochastic jitter.
     */
    private import ScalarValues::*;
    private import SI::*;
    private import FunctionalSafetySemanticLibrary::Types::SafeState;
    private import FunctionalSafetySemanticLibrary::FaultOntology::SafetyFault;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Catalog_RequirementTargets::limpHomeTorqueLimit;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Ctx_Context::TorqueLimited;
    private import EgasArch_Ctx_Context::FuelCutOff;
    private import EgasArch_Ctx_Context::FullCutOff;
    private import EgasArch_Tv_Hardware::*;
    private import EgasArch_Tv_Tasks::*;
    private import EgasArch_Tv_Deployment::*;

    // =========================================================================
    // Reusable Base Template for End-to-End SM Fault-Injection Scenarios
    // =========================================================================
    action def SafetyMechanismScenario {
        doc
        /* What: Abstract fault-injection scenario contract shared by `SCN-SM01`..`SCN-SM05`,
         *       binding `deployedSm`, `injectedFault`, `targetSafeState`, confirmation flags,
         *       and `measuredFtti = measuredFdti + measuredFrti`.
         * Role: Guarantees uniform output signatures consumed by `VER-SM01`..`VER-SM05` and
         *       MathWorks Simulink Test harness generators.
         * Limitations: Models single-fault injection sequences; multi-fault cascading is excluded.
         */
        ref deployedSm : PhysicalSafetyMechanismDeployment [1];
        ref injectedFault : SafetyFault [1..*];
        ref state targetSafeState : SafeState [1];
        out attribute faultConfirmed : Boolean;
        out attribute safeStateEntered : Boolean;
        out attribute measuredFdti : DurationQuantity;
        out attribute measuredFrti : DurationQuantity;
        out attribute measuredFtti : DurationQuantity = measuredFdti + measuredFrti;
    }

    // =========================================================================
    // SM-01 Scenario: Pedal Sensor (PVS1/PVS2) Plausibility Fault -> TorqueLimited
    // Active SM Elements (PSM-01): pvsAnalogBus, l1ControlTask (LC-01 -> LC-02)
    // =========================================================================
    action def <'SCN-SM01'> Sm01PedalFaultScenario :> SafetyMechanismScenario {
        doc
        /* What: Fault-injection scenario for `PSM-01` injecting a 15% `PVS1`/`PVS2` deviation
         *       (> `pvsDeviationLimit` 5%) and verifying `TorqueLimited` entry with
         *       `FDTI = 61 ms`, `FRTI = 10 ms`, `FTTI = 71 ms <= sg01Ftti`.
         * Role: Drives `VER-SM01` (`FSR-01`, `SYSR-05`, `SYSR-06`, `SYSR-16`) and Simulink Test Sequence 1.
         * Limitations: Uses static `deliveredTorque = 45 N*m` rather than closed-loop engine plant feedback.
         */
        ref :>> deployedSm = psm01_PedalPlausibilityLimpHome;
        ref :>> injectedFault = faultPvsDeviation;
        ref state :>> targetSafeState [1] : TorqueLimited;

        out :>> faultConfirmed = detectAndConfirmPedalFault.confirmed;
        out :>> safeStateEntered = enforceLimpHomeSafeState.entered;
        out :>> measuredFdti = detectAndConfirmPedalFault.fdti;
        out :>> measuredFrti = enforceLimpHomeSafeState.frti;

        attribute injectedPvs1 : PercentQuantity = 60.0 as PercentQuantity;
        attribute injectedPvs2 : PercentQuantity = 45.0 as PercentQuantity;
        attribute deliveredTorque : TorqueQuantity = 45 [N * m];

        action injectPvsDeviationFault {
            out deviationExceeded : Boolean = injectedPvs1 - injectedPvs2 > pvsDeviationLimit;
        }
        then action detectAndConfirmPedalFault {
            out confirmed : Boolean = injectPvsDeviationFault.deviationExceeded;
            out fdti : DurationQuantity =
                technicalEgasPlatform.pvsAnalogBus.transportDelay +
                l1ControlTask.period +
                pvsConfirmationTime;
        }
        then action enforceLimpHomeSafeState {
            out entered : Boolean =
                detectAndConfirmPedalFault.confirmed and deliveredTorque <= limpHomeTorqueLimit;
            out frti : DurationQuantity = l1ControlTask.period;
        }
    }

    // =========================================================================
    // SM-02 Scenario: L2 Torque Excess -> TorqueLimited + Optical Warning
    // Active SM Elements (PSM-02): pvsAnalogBus, l2MonitorTask -> l2ReactionOutputTask, powerStage
    // =========================================================================
    action def <'SCN-SM02'> Sm02TorqueExcessScenario :> SafetyMechanismScenario {
        doc
        /* What: Fault-injection scenario for `PSM-02` injecting actual torque (180 N*m) exceeding
         *       permissible torque (120 N*m) past `sudConfirmationTime` (100 ms), computing
         *       `FDTI = 111 ms`, `FRTI = 15 ms`, `FTTI = 126 ms <= sg01Ftti`.
         * Role: Drives `VER-SM02` (`FSR-06`, `SYSR-01`..`03`, `SUD-L2-01`..`03`) and Simulink Test Sequence 2.
         * Limitations: Treats `opticalWarningIssued` as a constant Boolean true flag.
         */
        ref :>> deployedSm = psm02_TorqueMonitoringSafeState;
        ref :>> injectedFault = faultTorqueExcess;
        ref state :>> targetSafeState [1] : TorqueLimited;

        out :>> faultConfirmed = confirmExcessInL2Monitor.confirmed;
        out :>> safeStateEntered = enforceL2SafeStateAndWarn.entered;
        out :>> measuredFdti = confirmExcessInL2Monitor.fdti;
        out :>> measuredFrti = enforceL2SafeStateAndWarn.frti;

        attribute permissibleTorque : TorqueQuantity = 120 [N * m];
        attribute injectedActualTorque : TorqueQuantity = 180 [N * m];
        attribute opticalWarningIssued : Boolean = true;

        action injectTorqueExcessFault {
            out excessDetected : Boolean = injectedActualTorque > permissibleTorque;
        }
        then action confirmExcessInL2Monitor {
            out confirmed : Boolean = injectTorqueExcessFault.excessDetected;
            out fdti : DurationQuantity =
                technicalEgasPlatform.pvsAnalogBus.transportDelay +
                l2MonitorTask.period +
                sudConfirmationTime;
        }
        then action enforceL2SafeStateAndWarn {
            out entered : Boolean = confirmExcessInL2Monitor.confirmed and opticalWarningIssued;
            out frti : DurationQuantity =
                l2ReactionOutputTask.period + technicalEgasPlatform.powerStage.shutOffSwitchingTime;
        }
    }

    // =========================================================================
    // SM-03 Scenario: Throttle Sensor / Actuator Fault -> FuelCutOff (ICO)
    // Active SM Elements (PSM-03): tpsAnalogBus, l2MonitorTask -> l2ReactionOutputTask, l2IcoLine, powerStage
    // =========================================================================
    action def <'SCN-SM03'> Sm03ThrottleActuatorFaultScenario :> SafetyMechanismScenario {
        doc
        /* What: Fault-injection scenario for `PSM-03` injecting a stuck throttle deviation (25% > 7%)
         *       and verifying escalation to `FuelCutOff` (ICO) with `FDTI = 61 ms`, `FRTI = 16 ms`,
         *       `FTTI = 77 ms <= sg01Ftti`.
         * Role: Drives `VER-SM03` (`FSR-02`, `FSR-05`, `SYSR-07`, `SYSR-09`, `SYSR-17`, `SYSR-21`,
         *       `SUD-L2-04`, `SUD-L2-06`) and Simulink Test Sequence 3.
         * Limitations: Abstracts mechanical spring-return settling time after `powerStage` cut-off.
         */
        ref :>> deployedSm = psm03_ThrottleActuatorIcoEscalation;
        ref :>> injectedFault = (faultTpsPlausibility, faultThrottleActuatorStuck);
        ref state :>> targetSafeState [1] : FuelCutOff;

        out :>> faultConfirmed = detectActuatorFaultInL2.confirmed;
        out :>> safeStateEntered = escalateToIrreversibleIco.entered;
        out :>> measuredFdti = detectActuatorFaultInL2.fdti;
        out :>> measuredFrti = escalateToIrreversibleIco.frti;

        attribute commandedThrottle : PercentQuantity = 20.0 as PercentQuantity;
        attribute stuckThrottleFeedback : PercentQuantity = 45.0 as PercentQuantity;
        attribute irreversibleIcoActive : Boolean = true;
        attribute throttleCurrentless : Boolean = true;

        action injectStuckThrottleFault {
            out actuatorDeviationExceeded : Boolean =
                stuckThrottleFeedback - commandedThrottle > throttleTrackingErrorLimit;
        }
        then action detectActuatorFaultInL2 {
            out confirmed : Boolean = injectStuckThrottleFault.actuatorDeviationExceeded;
            out fdti : DurationQuantity =
                technicalEgasPlatform.tpsAnalogBus.transportDelay +
                l2MonitorTask.period +
                tpsConfirmationTime;
        }
        then action escalateToIrreversibleIco {
            out entered : Boolean =
                detectActuatorFaultInL2.confirmed and irreversibleIcoActive and throttleCurrentless;
            out frti : DurationQuantity =
                l2ReactionOutputTask.period +
                technicalEgasPlatform.l2IcoLine.transportDelay +
                technicalEgasPlatform.powerStage.shutOffSwitchingTime;
        }
    }

    // =========================================================================
    // SM-04 Scenario: External Torque Request CAN Timeout/Corruption -> TorqueLimited
    // Active SM Elements (PSM-04): vehicleCanBus, l2MonitorTask -> l2ReactionOutputTask, powerStage
    // =========================================================================
    action def <'SCN-SM04'> Sm04ExternalRequestFaultScenario :> SafetyMechanismScenario {
        doc
        /* What: Fault-injection scenario for `PSM-04` injecting an external ECU CAN timeout
         *       (120 ms > `extRequestTimeout` 100 ms) and verifying inhibition and `TorqueLimited`
         *       entry with `FDTI = 112 ms`, `FRTI = 15 ms`, `FTTI = 127 ms <= sg01Ftti`.
         * Role: Drives `VER-SM04` (`FSR-03`, `FSR-04`, `SYSR-08`, `SYSR-18`, `SUD-L2-05`) and
         *       Simulink Test Sequence 4.
         * Limitations: Models timeout failure mode; CRC-corruption detection latency is shorter and
         *              bounded by this worst-case timeout scenario.
         */
        ref :>> deployedSm = psm04_ExternalAndInputProtection;
        ref :>> injectedFault = faultExternalCan;
        ref state :>> targetSafeState [1] : TorqueLimited;

        out :>> faultConfirmed = detectExternalFaultInL2.confirmed;
        out :>> safeStateEntered = inhibitAndEnterTorqueLimited.entered;
        out :>> measuredFdti = detectExternalFaultInL2.fdti;
        out :>> measuredFrti = inhibitAndEnterTorqueLimited.frti;

        attribute injectedCanTimeout : DurationQuantity = 120 [milli * s];
        attribute faultyRequestInhibited : Boolean = true;

        action injectExternalCanFault {
            out timeoutExceeded : Boolean = injectedCanTimeout > extRequestTimeout;
        }
        then action detectExternalFaultInL2 {
            out confirmed : Boolean = injectExternalCanFault.timeoutExceeded;
            out fdti : DurationQuantity =
                technicalEgasPlatform.vehicleCanBus.transportDelay +
                l2MonitorTask.period +
                extRequestTimeout;
        }
        then action inhibitAndEnterTorqueLimited {
            out entered : Boolean = detectExternalFaultInL2.confirmed and faultyRequestInhibited;
            out frti : DurationQuantity =
                l2ReactionOutputTask.period + technicalEgasPlatform.powerStage.shutOffSwitchingTime;
        }
    }

    // =========================================================================
    // SM-05 Scenario: L3 Q&A Integrity Failure -> Independent Latched FullCutOff
    // Active SM Elements (PSM-05): l3Asic, l3QnaTask, spiQnaBus -> l3ShutOffLine, powerStage
    // =========================================================================
    action def <'SCN-SM05'> Sm05L3ShutOffScenario :> SafetyMechanismScenario {
        doc
        /* What: Fault-injection scenario for `PSM-05` injecting 3 consecutive wrong Q&A answers
         *       on `l3Asic` (40 ms cycle) and verifying MCU-bypassing hardwired `FullCutOff` with
         *       `FDTI = 121 ms`, `FRTI = 6 ms`, `FTTI = 127 ms <= sg01Ftti`.
         * Role: Drives `VER-SM05` (`FSR-07`, `SYSR-04`, `SYSR-19`, `SYSR-20`) and Simulink Test Sequence 5.
         * Limitations: Does not include MCU cold-reset recovery timing after shut-off latch release.
         */
        ref :>> deployedSm = psm05_L3ControllerMonitoringShutOff;
        ref :>> injectedFault = faultControllerIntegrity;
        ref state :>> targetSafeState [1] : FullCutOff;

        out :>> faultConfirmed = detectFaultInL3Asic.confirmed;
        out :>> safeStateEntered = assertHardwiredShutOff.entered;
        out :>> measuredFdti = detectFaultInL3Asic.fdti;
        out :>> measuredFrti = assertHardwiredShutOff.frti;

        attribute injectedWrongAnswers : Integer = 3;
        attribute independentShutOffLatched : Boolean = true;

        action injectControllerQnaFault {
            out thresholdReached : Boolean = injectedWrongAnswers >= l3WrongAnswerThreshold;
        }
        then action detectFaultInL3Asic {
            out confirmed : Boolean = injectControllerQnaFault.thresholdReached;
            out fdti : DurationQuantity =
                l3WrongAnswerThreshold * l3QnaTask.period +
                technicalEgasPlatform.spiQnaBus.transportDelay;
        }
        then action assertHardwiredShutOff {
            out entered : Boolean = detectFaultInL3Asic.confirmed and independentShutOffLatched;
            out frti : DurationQuantity =
                technicalEgasPlatform.l3ShutOffLine.transportDelay +
                technicalEgasPlatform.powerStage.shutOffSwitchingTime;
        }
    }
} // package EgasArch_Tv_Scenarios
