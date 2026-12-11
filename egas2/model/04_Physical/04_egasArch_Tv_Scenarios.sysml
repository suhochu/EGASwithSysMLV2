package EgasArch_Tv_Scenarios {
    doc
    /* SPES 2020 Technical Viewpoint - End-to-End Safety Mechanism Operational Scenarios
     * (SM-01 ~ SM-05).
     * Models concrete Fault -> Detection -> Reaction -> SafeState timelines strictly
     * aligned 1:1 with the active SM elements deployed in EgasArch_Tv_Deployment
     * (PSM-01 ~ PSM-05) to compute worst-case FDTI, FRTI, and FTTI.
     * Directly serves:
     *   - EgasArch_Ver_Verification (executable PassIf verdict cases VER-SM01 ~ VER-SM05)
     *   - MathWorks Simulink Test (5 Fault Injection Test Sequences for SM-01 ~ SM-05).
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
        /* Common fault-injection scenario contract for SM-01 ~ SM-05. */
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
        /* SM-01 (FSR-01, SYSR-05, SYSR-06, SYSR-16):
         * PVS1/PVS2 deviation (15% > 5%) -> FDTI = 61 ms, FRTI = 10 ms, FTTI = 71 ms <= 1000 ms.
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
        /* SM-02 (FSR-06, SYSR-01~03, SUD-L2-01~03):
         * Actual torque (180 N*m) > permissible torque (120 N*m) persisted >= 100 ms ->
         * FDTI = 111 ms, FRTI = 15 ms, FTTI = 126 ms <= 1000 ms.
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
        /* SM-03 (FSR-02, FSR-05, SYSR-07, SYSR-09, SYSR-17, SYSR-21, SUD-L2-04, SUD-L2-06):
         * Stuck throttle deviation (25% > 7%) -> FDTI = 61 ms, FRTI = 16 ms, FTTI = 77 ms <= 1000 ms.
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
        /* SM-04 (FSR-03, FSR-04, SYSR-08, SYSR-18, SUD-L2-05):
         * External ECU alive-counter timeout (120 ms > 100 ms) ->
         * FDTI = 112 ms, FRTI = 15 ms, FTTI = 127 ms <= 1000 ms.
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
        /* SM-05 (FSR-07, SYSR-04, SYSR-19, SYSR-20):
         * 3 consecutive wrong Q&A answers on l3Asic (40 ms cycle) -> hardwired shut-off
         * bypassing MCU -> FDTI = 121 ms, FRTI = 6 ms, FTTI = 127 ms <= 1000 ms.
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
