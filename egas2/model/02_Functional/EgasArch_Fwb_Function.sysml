package EgasArch_Fwb_Function {
    doc
    /* Functional white box (FWB) of EgasSystem (SPES 2020 Ch. 5, Step 6-7): specializes
     * the five composite UF groups and EgasUserFunctions from EgasArch_Fbb_Function,
     * redefining each atomic UF (UF-01~17) with inline realization functions (FN-01~47)
     * ready for 1:1 allocation to logical components in 03_Logical. FBB boundary binds,
     * inter-group flows, and decomposition traceability are inherited automatically.
     */
    private import ScalarValues::*;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Fbb_Function::*;
    private import EgasArch_Sysr_L2Monitor::*;

    // =====================================================================
    // Group 1 Wb: dual-channel sensor acquisition and diagnosis (UF-01~05)
    // =====================================================================
    action def <'UF-G1-WB'> SensorFaultDiagnosisWb :> SensorFaultDiagnosisFunctions {
        action <'UF-01-WB'> :>> pedalSensorFaultDetection {
            action <'FN-01'> comparePedalChannels {
                doc
                /* compare redundant pedal channels PVS1/PVS2 by range/synchronism. Deviation limit is tbd. */
                in pedalPosition : AccelerationPedalPosition;
                out channelDeviated : Boolean;
            }
            action <'FN-02'> confirmPedalFault {
                doc
                /* debounce pedal deviation to confirmed fault and request torqueLimited safe state. Confirmation time is tbd. */
                in channelDeviated : Boolean;
                out pedalFault : PedalFaultStatus;
                out safeStateRequest : SafeStateRequest;
            }
            bind pedalPosition = comparePedalChannels.pedalPosition;
            flow comparePedalChannels.channelDeviated to confirmPedalFault.channelDeviated;
            bind confirmPedalFault.pedalFault = pedalFault;
            bind confirmPedalFault.safeStateRequest = safeStateRequest;
        }

        action <'UF-02-WB'> :>> throttleSensorFaultDetection {
            action <'FN-03'> compareThrottleChannels {
                doc
                /* compare redundant throttle channels TPS1/TPS2 by range/synchronism. Deviation limit is tbd. */
                in throttleFeedback : ThrottlePositionFeedback;
                out channelDeviated : Boolean;
            }
            action <'FN-04'> checkThrottleLoadPlausibility {
                doc
                /* check throttle position against substitute value (TVDV) and engine load for plausibility (SUD-L2-04). Rule is tbd. */
                in throttleFeedback : ThrottlePositionFeedback;
                in engineSensor : EngineSensorData;
                out loadImplausible : Boolean;
            }
            action <'FN-05'> confirmThrottleFault {
                doc
                /* confirm throttle sensor fault and request safe state directly; no limp-home stage (EGAS-e96, e106, e112, e468). */
                in channelDeviated : Boolean;
                in loadImplausible : Boolean;
                out throttleFault : ThrottleFaultStatus;
                out safeStateRequest : SafeStateRequest;
            }
            bind throttleFeedback = compareThrottleChannels.throttleFeedback;
            bind throttleFeedback = checkThrottleLoadPlausibility.throttleFeedback;
            bind engineSensor = checkThrottleLoadPlausibility.engineSensor;
            flow compareThrottleChannels.channelDeviated to confirmThrottleFault.channelDeviated;
            flow
                checkThrottleLoadPlausibility.loadImplausible
                to confirmThrottleFault.loadImplausible;
            bind confirmThrottleFault.throttleFault = throttleFault;
            bind confirmThrottleFault.safeStateRequest = safeStateRequest;
        }

        action <'UF-03-WB'> :>> brakeAndCruiseSensorFaultDetection {
            action <'FN-06'> checkBrakeDualSignalPlausibility {
                doc
                /* check dual brake signals (SS/BTS) for plausibility (EGAS-e504-e506). Rule is tbd. */
                in brakePosition : BrakePedalPosition;
                out brakeSignalImplausible : Boolean;
            }
            action <'FN-07'> detectCruiseLeverFault {
                doc
                /* detect cruise control lever sensor fault from optional cruise control request. */
                in ccRequest : CruiseControlRequest [0..1];
                out ccLeverFaultDetected : Boolean;
            }
            action <'FN-08'> confirmBrakeCruiseFault {
                doc
                /* confirm brake/cruise fault, switch cruise control off and request torqueLimited safe state. */
                in brakeSignalImplausible : Boolean;
                in ccLeverFaultDetected : Boolean;
                out faultStatus : BrakeCruiseFaultStatus;
                out safeStateRequest : SafeStateRequest;
            }
            bind brakePosition = checkBrakeDualSignalPlausibility.brakePosition;
            bind ccRequest = detectCruiseLeverFault.ccRequest;
            flow
                checkBrakeDualSignalPlausibility.brakeSignalImplausible
                to confirmBrakeCruiseFault.brakeSignalImplausible;
            flow
                detectCruiseLeverFault.ccLeverFaultDetected
                to confirmBrakeCruiseFault.ccLeverFaultDetected;
            bind confirmBrakeCruiseFault.faultStatus = faultStatus;
            bind confirmBrakeCruiseFault.safeStateRequest = safeStateRequest;
        }

        action <'UF-04-WB'> :>> externalTorqueRequestProtection {
            action <'FN-09'> checkTransmissionPathIntegrity {
                doc
                /* check external torque request transmission path by checksum (SUD-L2-05). */
                in torqueRequest : TorqueInterventionRequest;
                out transmissionValid : Boolean;
            }
            action <'FN-10'> checkRequestActuality {
                doc
                /* check external torque request actuality by aliveCounter (SUD-L2-05). */
                in torqueRequest : TorqueInterventionRequest;
                out requestCurrent : Boolean;
            }
            action <'FN-11'> validateExternalTorqueRequest {
                doc
                /* forward request as validatedRequest only while both checks pass; otherwise inhibit and request torqueLimited (EGAS-e51, e108, e148, e494-e496, e508-e509). */
                in torqueRequest : TorqueInterventionRequest;
                in transmissionValid : Boolean;
                in requestCurrent : Boolean;
                out faultStatus : ExternalRequestFaultStatus;
                out validatedRequest : TorqueInterventionRequest [0..1];
                out safeStateRequest : SafeStateRequest;
            }
            bind torqueRequest = checkTransmissionPathIntegrity.torqueRequest;
            bind torqueRequest = checkRequestActuality.torqueRequest;
            bind torqueRequest = validateExternalTorqueRequest.torqueRequest;
            flow
                checkTransmissionPathIntegrity.transmissionValid
                to validateExternalTorqueRequest.transmissionValid;
            flow
                checkRequestActuality.requestCurrent
                to validateExternalTorqueRequest.requestCurrent;
            bind validateExternalTorqueRequest.faultStatus = faultStatus;
            bind validateExternalTorqueRequest.validatedRequest = validatedRequest;
            bind validateExternalTorqueRequest.safeStateRequest = safeStateRequest;
        }

        action <'UF-05-WB'> :>> actuatorErrorDetection {
            action <'FN-12'> checkThrottleActuatorDeviation {
                doc
                /* check throttle regulator, clamping and output stage by commanded vs. fed-back position. Rule is tbd. */
                in throttleCommand : ThrottleControlCommand;
                in throttleFeedback : ThrottlePositionFeedback;
                out throttleActuatorFaulty : Boolean;
            }
            action <'FN-13'> checkFuelQuantityPlausibility {
                doc
                /* check fuel quantity by plausibility of engine sensor data. Rule is tbd. */
                in engineSensor : EngineSensorData;
                out fuelQuantityFaulty : Boolean;
            }
            action <'FN-14'> enforceIrreversibleIco {
                doc
                /* on confirmed actuator error enforce irreversible ICO and flag actuatorFaultConfirmed (SUD-L2-06, EGAS-e109, e165, e488-e493). */
                in throttleActuatorFaulty : Boolean;
                in fuelQuantityFaulty : Boolean;
                out icoRequest : InjectionCutOffRequest;
                out actuatorFaultConfirmed : Boolean;
            }
            bind throttleCommand = checkThrottleActuatorDeviation.throttleCommand;
            bind throttleFeedback = checkThrottleActuatorDeviation.throttleFeedback;
            bind engineSensor = checkFuelQuantityPlausibility.engineSensor;
            flow
                checkThrottleActuatorDeviation.throttleActuatorFaulty
                to enforceIrreversibleIco.throttleActuatorFaulty;
            flow
                checkFuelQuantityPlausibility.fuelQuantityFaulty
                to enforceIrreversibleIco.fuelQuantityFaulty;
            bind enforceIrreversibleIco.icoRequest = icoRequest;
            bind enforceIrreversibleIco.actuatorFaultConfirmed = actuatorFaultConfirmed;
        }
    }

    // =====================================================================
    // Group 2 Wb: nominal control and arbitration (UF-06~07)
    // =====================================================================
    action def <'UF-G2-WB'> NominalControlWb :> NominalControlFunctions {
        action <'UF-06-WB'> :>> torqueArbitration {
            action <'FN-15'> normalizePedalVotes {
                doc
                /* normalize PVS2 and derive driver torque demand as min(PVS1, PVS2) (EGAS-e195, e196). */
                in pedalPosition : AccelerationPedalPosition;
                out driverTorqueRequest : TorqueDemand;
            }
            action <'FN-16'> detectSimultaneousBrakeAccel {
                doc
                /* judge simultaneous brake and accelerator actuation while driving, order-independent (EGAS-e197-e199, SYSR-10). */
                in pedalPosition : AccelerationPedalPosition;
                in brakePosition : BrakePedalPosition;
                out brakeOverrideActive : Boolean;
            }
            action <'FN-17'> arbitrateExternalIntervention {
                doc
                /* apply validated external deceleration request to driver demand and restore on release. */
                in driverTorqueRequest : TorqueDemand;
                in validatedTorqueRequest : TorqueInterventionRequest [0..1];
                out interventionAdjustedDemand : TorqueDemand;
            }
            action <'FN-18'> resolveFinalTorqueDemand {
                doc
                /* resolve final torque demand by priority (brakeOverride > externalIntervention > driverDemand, SYSR-11) and broadcast modeChannel. */
                in interventionAdjustedDemand : TorqueDemand;
                in brakeOverrideActive : Boolean;
                in validatedTorqueRequest : TorqueInterventionRequest [0..1];
                out demand : TorqueDemand;
                out modeChannel : ModeChannel;
            }
            bind pedalPosition = normalizePedalVotes.pedalPosition;
            bind pedalPosition = detectSimultaneousBrakeAccel.pedalPosition;
            bind brakePosition = detectSimultaneousBrakeAccel.brakePosition;
            flow
                normalizePedalVotes.driverTorqueRequest
                to arbitrateExternalIntervention.driverTorqueRequest;
            bind validatedTorqueRequest = arbitrateExternalIntervention.validatedTorqueRequest;
            flow
                arbitrateExternalIntervention.interventionAdjustedDemand
                to resolveFinalTorqueDemand.interventionAdjustedDemand;
            flow
                detectSimultaneousBrakeAccel.brakeOverrideActive
                to resolveFinalTorqueDemand.brakeOverrideActive;
            bind validatedTorqueRequest = resolveFinalTorqueDemand.validatedTorqueRequest;
            bind resolveFinalTorqueDemand.demand = demand;
            bind resolveFinalTorqueDemand.modeChannel = modeChannel;
        }

        action <'UF-07-WB'> :>> limpHomeTorqueLimit {
            action <'FN-19'> evaluateLimpHomeCondition {
                doc
                /* decide from pedalFault and modeChannel whether limp-home limit applies. */
                in pedalFault : PedalFaultStatus;
                in modeChannel : ModeChannel;
                out limpHomeActive : Boolean;
            }
            action <'FN-20'> limitTorqueDemand {
                doc
                /* limit torque demand to catalog entry limpHomeTorqueLimit while limp-home applies. */
                in limpHomeActive : Boolean;
                in demand : TorqueDemand;
                out limitedDemand : TorqueDemand;
            }
            bind pedalFault = evaluateLimpHomeCondition.pedalFault;
            bind modeChannel = evaluateLimpHomeCondition.modeChannel;
            flow evaluateLimpHomeCondition.limpHomeActive to limitTorqueDemand.limpHomeActive;
            bind demand = limitTorqueDemand.demand;
            bind limitTorqueDemand.limitedDemand = limitedDemand;
        }
    }

    // =====================================================================
    // Group 3 Wb: L2 functional monitoring and safe-state enforcement (UF-08~13)
    // =====================================================================
    action def <'UF-G3-WB'> L2SafetyMonitoringWb :> L2SafetyMonitoringFunctions {
        action <'UF-08-WB'> :>> torqueComparison {
            action <'FN-21'> derivePermissibleTorque {
                doc
                /* derive permissible torque from driver pedal position (SUD-L2-01). */
                in pedalPosition : AccelerationPedalPosition;
                out permissibleTorque : TorqueQuantity;
            }
            action <'FN-22'> estimateActualTorque {
                doc
                /* estimate actual engine torque from engine sensor data (SUD-L2-01). */
                in engineSensor : EngineSensorData;
                out actualTorque : TorqueQuantity;
            }
            action <'FN-23'> compareTorque {
                doc
                /* compare actual torque with permissible torque and set excessFlag (SUD-L2-01, EGAS-e110, e127, e439-e441). */
                in permissibleTorque : TorqueQuantity;
                in actualTorque : TorqueQuantity;
                out excessFlag : TorqueExcessFlag;
            }
            bind pedalPosition = derivePermissibleTorque.pedalPosition;
            bind engineSensor = estimateActualTorque.engineSensor;
            flow derivePermissibleTorque.permissibleTorque to compareTorque.permissibleTorque;
            flow estimateActualTorque.actualTorque to compareTorque.actualTorque;
            bind compareTorque.excessFlag = excessFlag;
        }

        action <'UF-09-WB'> :>> excessConfirmation {
            action <'FN-24'> confirmExcessPersistence {
                doc
                /* confirm flagged excess persists for sudConfirmationTime (SUD-L2-02). Time is tbd. */
                in excessFlag : TorqueExcessFlag;
                out confirmedExcess : Boolean;
            }
            action <'FN-25'> issueSafeStateRequest {
                doc
                /* turn confirmed excess into safeStateRequest (SUD-L2-02). */
                in confirmedExcess : Boolean;
                out safeStateRequest : SafeStateRequest;
            }
            bind excessFlag = confirmExcessPersistence.excessFlag;
            flow confirmExcessPersistence.confirmedExcess to issueSafeStateRequest.confirmedExcess;
            bind issueSafeStateRequest.safeStateRequest = safeStateRequest;
        }

        action <'UF-10-WB'> :>> safeStateEnforcement {
            action <'FN-26'> forceSafeStateDemand {
                doc
                /* force torque demand to safe value independent of L1 on confirmed safeStateRequest (SUD-L2-03). Value is tbd. */
                in safeStateRequest : SafeStateRequest [0..*];
                in demand : TorqueDemand;
                out safeDemand : TorqueDemand;
            }
            action <'FN-27'> raiseDriverWarning {
                doc
                /* raise driver optical warning on confirmed safeStateRequest (SUD-L2-03, EGAS-e52). */
                in safeStateRequest : SafeStateRequest [0..*];
                out warning : DashboardWarning;
            }
            action <'FN-28'> escalateModeOnSafeState {
                doc
                /* escalate nominal modeChannel to torqueLimited on confirmed safeStateRequest. */
                in safeStateRequest : SafeStateRequest [0..*];
                in modeChannel : ModeChannel;
                out escalatedModeChannel : ModeChannel;
            }
            bind safeStateRequest = forceSafeStateDemand.safeStateRequest;
            bind demand = forceSafeStateDemand.demand;
            bind safeStateRequest = raiseDriverWarning.safeStateRequest;
            bind safeStateRequest = escalateModeOnSafeState.safeStateRequest;
            bind modeChannel = escalateModeOnSafeState.modeChannel;
            bind forceSafeStateDemand.safeDemand = safeDemand;
            bind raiseDriverWarning.warning = warning;
            bind escalateModeOnSafeState.escalatedModeChannel = escalatedModeChannel;
        }

        action <'UF-11-WB'> :>> powerAndProgrammingMonitoring {
            action <'FN-29'> monitorProgrammingIntegrity {
                doc
                /* monitor function controller Flash/ROM/program-flow integrity (EGAS-e110, e497-e503). */
                out programmingFaulty : Boolean;
            }
            action <'FN-30'> monitorPowerSupply {
                doc
                /* monitor power supply (boot block, reset) independently (EGAS-e110, e497-e503). */
                out powerSupplyFaulty : Boolean;
            }
            action <'FN-31'> enforceBootBlockOrShutoff {
                doc
                /* enforce boot block or power-stage shutoff and flag programmingOrPowerFaultConfirmed. */
                in programmingFaulty : Boolean;
                in powerSupplyFaulty : Boolean;
                out faultStatus : PowerProgrammingFaultStatus;
                out programmingOrPowerFaultConfirmed : Boolean;
            }
            flow
                monitorProgrammingIntegrity.programmingFaulty
                to enforceBootBlockOrShutoff.programmingFaulty;
            flow
                monitorPowerSupply.powerSupplyFaulty to enforceBootBlockOrShutoff.powerSupplyFaulty;
            bind enforceBootBlockOrShutoff.faultStatus = faultStatus;
            bind enforceBootBlockOrShutoff.programmingOrPowerFaultConfirmed =
                programmingOrPowerFaultConfirmed;
        }

        action <'UF-12-WB'> :>> ignitionOffSafeEngineStop {
            action <'FN-32'> requestIndependentEngineStop {
                doc
                /* on terminal15On turning false, independently request engine stop bypassing L1/L2 (EGAS-e110, e497, e502, e503). */
                in ignitionSignal : IgnitionSignal;
                out engineStopRequest : ShutOffRequest;
            }
            bind ignitionSignal = requestIndependentEngineStop.ignitionSignal;
            bind requestIndependentEngineStop.engineStopRequest = engineStopRequest;
        }

        action <'UF-13-WB'> :>> safeStateEscalation {
            action <'FN-33'> escalateSafeStateMode {
                doc
                /* enforce monotonic escalation torqueLimited -> fuelCutOff -> fullCutOff. */
                in modeChannel : ModeChannel;
                in actuatorFaultConfirmed : Boolean;
                in controllerFaultConfirmed : Boolean;
                in programmingOrPowerFaultConfirmed : Boolean;
                out escalatedModeChannel : ModeChannel;
            }
            action <'FN-34'> enforceIcoOnEscalation {
                doc
                /* force output-stage ICO whenever escalated mode reaches fuelCutOff or fullCutOff (EGAS-e531, e532). */
                in escalatedModeChannel : ModeChannel;
                out icoEnforced : Boolean;
            }
            bind modeChannel = escalateSafeStateMode.modeChannel;
            bind actuatorFaultConfirmed = escalateSafeStateMode.actuatorFaultConfirmed;
            bind controllerFaultConfirmed = escalateSafeStateMode.controllerFaultConfirmed;
            bind programmingOrPowerFaultConfirmed =
                escalateSafeStateMode.programmingOrPowerFaultConfirmed;
            flow
                escalateSafeStateMode.escalatedModeChannel
                to enforceIcoOnEscalation.escalatedModeChannel;
            bind escalateSafeStateMode.escalatedModeChannel = escalatedModeChannel;
            bind enforceIcoOnEscalation.icoEnforced = icoEnforced;
        }
    }

    // =====================================================================
    // Group 4 Wb: L3 function controller monitoring (UF-14~16)
    // =====================================================================
    action def <'UF-G4-WB'> L3ControllerMonitoringWb :> L3ControllerMonitoringFunctions {
        action <'UF-14-WB'> :>> controllerMonitoring {
            action <'FN-35'> generateQnaQuestion {
                doc
                /* generate pseudo-random question (>= qnaQuestionCountMin kinds) within qnaCycleMax (EGAS-e117-e128, e340). */
                out qnaQuestion : QnaQuestion;
            }
            action <'FN-36'> validateQnaAnswer {
                doc
                /* validate function controller answer and timing against asked question (EGAS-e117-e128, e369). */
                in qnaQuestion : QnaQuestion;
                in qnaAnswer : QnaAnswer;
                out answerInvalid : Boolean;
            }
            action <'FN-37'> accumulateAsymmetricErrorCounter {
                doc
                /* accumulate asymmetric (fast up, slow down) error counter and flag limit exceedance (EGAS-e357). */
                in answerInvalid : Boolean;
                out errorCounterExceeded : Boolean;
            }
            action <'FN-38'> requestShutOffOrReset {
                doc
                /* on exceeded error counter request shut off/reset directly and flag controllerFaultConfirmed (EGAS-e111, e383). */
                in errorCounterExceeded : Boolean;
                out shutOffRequest : ShutOffRequest;
                out controllerFaultConfirmed : Boolean;
            }
            flow generateQnaQuestion.qnaQuestion to validateQnaAnswer.qnaQuestion;
            bind generateQnaQuestion.qnaQuestion = qnaQuestion;
            bind qnaAnswer = validateQnaAnswer.qnaAnswer;
            flow validateQnaAnswer.answerInvalid to accumulateAsymmetricErrorCounter.answerInvalid;
            flow
                accumulateAsymmetricErrorCounter.errorCounterExceeded
                to requestShutOffOrReset.errorCounterExceeded;
            bind requestShutOffOrReset.shutOffRequest = shutOffRequest;
            bind requestShutOffOrReset.controllerFaultConfirmed = controllerFaultConfirmed;
        }

        action <'UF-15-WB'> :>> qnaAnswering {
            action <'FN-39'> checkProgramFlow {
                doc
                /* run program-flow check (PFC) requested by question. */
                in qnaQuestion : QnaQuestion;
                out programFlowResult : Boolean;
            }
            action <'FN-40'> testFunctionalInstructionSet {
                doc
                /* run per-function instruction-set test requested by question. */
                in qnaQuestion : QnaQuestion;
                out instructionSetResult : Boolean;
            }
            action <'FN-41'> combinePartialResults {
                doc
                /* combine partial program-flow and instruction-set results into qnaAnswer. */
                in programFlowResult : Boolean;
                in instructionSetResult : Boolean;
                out qnaAnswer : QnaAnswer;
            }
            bind qnaQuestion = checkProgramFlow.qnaQuestion;
            bind qnaQuestion = testFunctionalInstructionSet.qnaQuestion;
            flow checkProgramFlow.programFlowResult to combinePartialResults.programFlowResult;
            flow
                testFunctionalInstructionSet.instructionSetResult
                to combinePartialResults.instructionSetResult;
            bind combinePartialResults.qnaAnswer = qnaAnswer;
        }

        action <'UF-16-WB'> :>> startupSelfTest {
            action <'FN-42'> testShutOffPath {
                doc
                /* before engine runs, test shut off path once per driving cycle (EGAS-e403). */
                in ignitionSignal : IgnitionSignal;
                out shutdownPathTestPassed : Boolean;
            }
            action <'FN-43'> testRomIntegrity {
                doc
                /* before engine runs, test full ROM integrity once per driving cycle (EGAS-e642). */
                in ignitionSignal : IgnitionSignal;
                out romIntegrityTestPassed : Boolean;
            }
            action <'FN-44'> gateEngineStartPermission {
                doc
                /* permit engine start only once both self tests pass (EGAS-e404). */
                in shutdownPathTestPassed : Boolean;
                in romIntegrityTestPassed : Boolean;
                out selfTestStatus : StartupSelfTestStatus;
            }
            bind ignitionSignal = testShutOffPath.ignitionSignal;
            bind ignitionSignal = testRomIntegrity.ignitionSignal;
            flow
                testShutOffPath.shutdownPathTestPassed
                to gateEngineStartPermission.shutdownPathTestPassed;
            flow
                testRomIntegrity.romIntegrityTestPassed
                to gateEngineStartPermission.romIntegrityTestPassed;
            bind gateEngineStartPermission.selfTestStatus = selfTestStatus;
        }
    }

    // =====================================================================
    // Group 5 Wb: output actuation and shut off enforcement (UF-17)
    // =====================================================================
    action def <'UF-G5-WB'> OutputActuationWb :> OutputActuationFunctions {
        action <'UF-17-WB'> :>> pedalOutputResponse {
            action <'FN-45'> latchShutOffRequests {
                doc
                /* OR and latch L3 shut off and ignition-off requests, and keep outputs inhibited until startup selfTestStatus permits engine start (EGAS-e403, e404). */
                in l3ShutOffRequest : ShutOffRequest;
                in ignitionOffRequest : ShutOffRequest;
                in selfTestStatus : StartupSelfTestStatus;
                out shutOffActive : Boolean;
            }
            action <'FN-46'> commandThrottleAndAirFlow {
                doc
                /* command throttle valve and air flow, honoring icoEnforced and latched shutOffActive (currentless throttle, EGAS-e531, e532). */
                in demand : TorqueDemand;
                in modeChannel : ModeChannel;
                in icoEnforced : Boolean;
                in shutOffActive : Boolean;
                out throttleCommand : ThrottleControlCommand;
                out airFlow : IntakeAirFlow;
            }
            action <'FN-47'> commandFuelAndIgnition {
                doc
                /* command fuel injection and ignition, applying L1 icoRequest, icoEnforced and latched shutOffActive. */
                in demand : TorqueDemand;
                in engineSensor : EngineSensorData;
                in icoRequest : InjectionCutOffRequest;
                in icoEnforced : Boolean;
                in shutOffActive : Boolean;
                out fuelCommand : FuelIgnitionCommand;
            }
            bind l3ShutOffRequest = latchShutOffRequests.l3ShutOffRequest;
            bind ignitionOffRequest = latchShutOffRequests.ignitionOffRequest;
            bind selfTestStatus = latchShutOffRequests.selfTestStatus;
            bind demand = commandThrottleAndAirFlow.demand;
            bind modeChannel = commandThrottleAndAirFlow.modeChannel;
            bind icoEnforced = commandThrottleAndAirFlow.icoEnforced;
            flow latchShutOffRequests.shutOffActive to commandThrottleAndAirFlow.shutOffActive;
            bind demand = commandFuelAndIgnition.demand;
            bind engineSensor = commandFuelAndIgnition.engineSensor;
            bind icoRequest = commandFuelAndIgnition.icoRequest;
            bind icoEnforced = commandFuelAndIgnition.icoEnforced;
            flow latchShutOffRequests.shutOffActive to commandFuelAndIgnition.shutOffActive;
            bind commandThrottleAndAirFlow.throttleCommand = throttleCommand;
            bind commandThrottleAndAirFlow.airFlow = airFlow;
            bind commandFuelAndIgnition.fuelCommand = fuelCommand;
        }
    }

    // =====================================================================
    // Top-level white-box hierarchy (inherits all FBB boundary binds & flows)
    // =====================================================================
    action def <'UF-SYS-WB'> EgasUserFunctionsWb :> EgasUserFunctions {
        action :>> sensorFaultDiagnosis : SensorFaultDiagnosisWb;
        action :>> nominalControl : NominalControlWb;
        action :>> l2SafetyMonitoring : L2SafetyMonitoringWb;
        action :>> l3ControllerMonitoring : L3ControllerMonitoringWb;
        action :>> outputActuation : OutputActuationWb;
    }

    action egasUfWb : EgasUserFunctionsWb;

    // =====================================================================
    // Layer 1 SUD traceability: 04_2 EgasArch_Sysr_L2Monitor (SUD-L2-01~06).
    // =====================================================================
    #refinement dependency wbRefinesSudL201
        from egasUfWb::l2SafetyMonitoring::torqueComparison
        to sudTorqueComparison;

    #refinement dependency wbRefinesSudL202
        from egasUfWb::l2SafetyMonitoring::excessConfirmation
        to sudExcessConfirmation;

    #refinement dependency wbRefinesSudL203
        from egasUfWb::l2SafetyMonitoring::safeStateEnforcement
        to sudSafeStateEnforcement;

    #refinement dependency wbRefinesSudL204
        from egasUfWb::sensorFaultDiagnosis::throttleSensorFaultDetection
        to sudThrottleSensorFaultDetection;

    #refinement dependency wbRefinesSudL205
        from egasUfWb::sensorFaultDiagnosis::externalTorqueRequestProtection
        to sudExternalTorqueRequestProtection;

    #refinement dependency wbRefinesSudL206
        from egasUfWb::sensorFaultDiagnosis::actuatorErrorDetection
        to sudActuatorErrorDetection;
} // package EgasArch_Fwb_Function
