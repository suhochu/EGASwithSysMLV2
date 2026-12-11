package EgasArch_Fwb_Function {
    private import ScalarValues::*;
    private import SPES2020SemanticLibrary::FunctionalViewpoint::FunctionalWhiteBox;
    private import EgasSemanticLibrary::ControllerMonitoring::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Fbb_Function::*;

    // Subsets `egasUf` directly via usage-to-usage subsetting (`:>`) without a redundant
    // single-use `action def EgasUserFunctionsWb`.
    #FunctionalWhiteBox action <'UF-G1-WB'> egasUfWb :> egasUf {
        doc
        /* UF-G1-WB: Complete Functional White-Box refinement of UF-G1 (egasUf). Inherits all 15 user functions (UF-01 ~ UF-15) and
         * inter-UF flows from EgasArch_Fbb_Function, and redefines (:>>) every user
         * function with inline atomic white-box actions (FN-01 ~ FN-26) without
         * introducing redundant standalone action defs.
         */

        // UF-01 White-Box Decomposition (GP-A)
        action :>> torqueComparison {
            action <'FN-01'> derivePermissibleTorque {
                doc
                /* FN-01: derive the permissible torque from driver pedal, cruise control,
                 * brake, and external torque intervention inputs.
                 */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in brakePosition : BrakePedalPosition;
                in torqueRequest : TorqueInterventionRequest;
                out permissibleTorque : TorqueQuantity;
            }

            action <'FN-02'> estimateActualTorque {
                doc
                /* FN-02: estimate the actual engine torque from the engine sensor data. */
                in engineSensor : EngineSensorData;
                out actualTorque : TorqueQuantity;
            }

            action <'FN-03'> compareTorque {
                doc
                /* FN-03: compare the actual torque with the permissible torque and set
                 * the excess flag.
                 */
                in permissibleTorque : TorqueQuantity;
                in actualTorque : TorqueQuantity;
                out excessFlag : TorqueExcessFlag;
            }

            bind pedalPosition = derivePermissibleTorque.pedalPosition;
            bind cruiseControl = derivePermissibleTorque.cruiseControl;
            bind brakePosition = derivePermissibleTorque.brakePosition;
            bind torqueRequest = derivePermissibleTorque.torqueRequest;
            bind engineSensor = estimateActualTorque.engineSensor;
            flow derivePermissibleTorque.permissibleTorque to compareTorque.permissibleTorque;
            flow estimateActualTorque.actualTorque to compareTorque.actualTorque;
            bind compareTorque.excessFlag = excessFlag;
        }

        // UF-02 White-Box Decomposition (GP-A)
        action :>> excessConfirmation {
            action <'FN-04'> confirmExcessPersistence {
                doc
                /* FN-04: confirm that the flagged excess persists over the confirmation time. */
                in excessFlag : TorqueExcessFlag;
                out confirmedExcess : Boolean;
            }

            action <'FN-05'> issueSafeStateRequest {
                doc
                /* FN-05: turn a confirmed excess into the safe state request. */
                in confirmedExcess : Boolean;
                out safeStateRequest : SafeStateRequest;
            }

            bind excessFlag = confirmExcessPersistence.excessFlag;
            flow confirmExcessPersistence.confirmedExcess to issueSafeStateRequest.confirmedExcess;
            bind issueSafeStateRequest.safeStateRequest = safeStateRequest;
        }

        // UF-03 White-Box Decomposition (GP-A)
        action :>> safeStateEnforcement {
            action <'FN-06'> forceSafeStateDemand {
                doc
                /* FN-06: replace the torque demand by the safe state demand on a safe
                 * state request and forward or trigger injection cut-off escalation.
                 */
                in safeStateRequest : SafeStateRequest;
                in throttleFault : ThrottleFaultStatus;
                in injectionCutOff : InjectionCutOffRequest;
                in demand : TorqueDemand;
                out safeDemand : TorqueDemand;
                out injectionCutOffOut : InjectionCutOffRequest;
            }

            action <'FN-07'> raiseDriverWarning {
                doc
                /* FN-07: raise the optical dashboard warning on a safe state request. */
                in safeStateRequest : SafeStateRequest;
                out warning : DashboardWarning;
            }

            bind safeStateRequest = forceSafeStateDemand.safeStateRequest;
            bind safeStateRequest = raiseDriverWarning.safeStateRequest;
            bind throttleFault = forceSafeStateDemand.throttleFault;
            bind injectionCutOff = forceSafeStateDemand.injectionCutOff;
            bind demand = forceSafeStateDemand.demand;
            bind forceSafeStateDemand.safeDemand = safeDemand;
            bind forceSafeStateDemand.injectionCutOffOut = injectionCutOffOut;
            bind raiseDriverWarning.warning = warning;
        }

        // UF-04 White-Box Decomposition (GP-B)
        action :>> pedalSensorFaultDetection {
            action <'FN-08'> comparePedalChannels {
                doc
                /* FN-08: compare the redundant pedal channels PVS1 and PVS2 for a deviation. */
                in pedalPosition : AccelerationPedalPosition;
                out channelDeviated : Boolean;
            }

            action <'FN-09'> confirmPedalFault {
                doc
                /* FN-09: confirm a pedal channel deviation as a pedal sensor fault. */
                in channelDeviated : Boolean;
                out pedalFault : PedalFaultStatus;
            }

            bind pedalPosition = comparePedalChannels.pedalPosition;
            flow comparePedalChannels.channelDeviated to confirmPedalFault.channelDeviated;
            bind confirmPedalFault.pedalFault = pedalFault;
        }

        // UF-05 White-Box Decomposition (GP-B)
        action :>> limpHomeTorqueLimit {
            action <'FN-10'> evaluateLimpHomeCondition {
                doc
                /* FN-10: decide from the pedal fault status and any overriding safe-state
                 * request whether the limp-home torque limit applies.
                 */
                in pedalFault : PedalFaultStatus;
                in safeStateRequest : SafeStateRequest;
                out limpHomeActive : Boolean;
            }

            action <'FN-11'> limitTorqueDemand {
                doc
                /* FN-11: limit the torque demand while the limp home limit applies.
                 * The limit value is the catalog entry limpHomeTorqueLimit.
                 */
                in limpHomeActive : Boolean;
                in demand : TorqueDemand;
                out limitedDemand : TorqueDemand;
            }

            bind pedalFault = evaluateLimpHomeCondition.pedalFault;
            bind safeStateRequest = evaluateLimpHomeCondition.safeStateRequest;
            flow evaluateLimpHomeCondition.limpHomeActive to limitTorqueDemand.limpHomeActive;
            bind demand = limitTorqueDemand.demand;
            bind limitTorqueDemand.limitedDemand = limitedDemand;
        }

        // UF-06 White-Box Decomposition (L1 Torque Arbitration)
        action :>> torqueArbitration {
            action <'FN-15'> interpretDriverAndCruiseRequest {
                doc
                /* FN-15: translate driver accelerator pedal and cruise control inputs
                 * into a propulsion torque demand, accounting for pedal sensor faults.
                 */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in pedalFault : PedalFaultStatus;
                out propulsionDemand : TorqueDemand;
            }

            action <'FN-16'> filterExternalIntervention {
                doc
                /* FN-16: validate external ECU torque intervention requests and suppress
                 * unplausible or faulty external requests (SYSR-12, SYSR-13).
                 */
                in torqueRequest : TorqueInterventionRequest;
                in externalRequestFault : ExternalRequestFaultStatus;
                out validatedIntervention : TorqueInterventionRequest;
            }

            action <'FN-17'> arbitrateTorquePriority {
                doc
                /* FN-17: arbitrate propulsion demand, validated external intervention,
                 * brake override, and safe-state request with strict safety priority
                 * (SYSR-10, SYSR-11, SYSR-15).
                 */
                in propulsionDemand : TorqueDemand;
                in validatedIntervention : TorqueInterventionRequest;
                in brakePosition : BrakePedalPosition;
                in safeStateRequest : SafeStateRequest;
                out demand : TorqueDemand;
            }

            bind pedalPosition = interpretDriverAndCruiseRequest.pedalPosition;
            bind cruiseControl = interpretDriverAndCruiseRequest.cruiseControl;
            bind pedalFault = interpretDriverAndCruiseRequest.pedalFault;
            bind torqueRequest = filterExternalIntervention.torqueRequest;
            bind externalRequestFault = filterExternalIntervention.externalRequestFault;
            bind brakePosition = arbitrateTorquePriority.brakePosition;
            bind safeStateRequest = arbitrateTorquePriority.safeStateRequest;
            flow
                interpretDriverAndCruiseRequest.propulsionDemand
                to arbitrateTorquePriority.propulsionDemand;
            flow
                filterExternalIntervention.validatedIntervention
                to arbitrateTorquePriority.validatedIntervention;
            bind arbitrateTorquePriority.demand = demand;
        }

        // UF-07 White-Box Decomposition (L2 Output & Shut-Off Actuation)
        action :>> pedalOutputResponse {
            action <'FN-18'> controlThrottleCommandPath {
                doc
                /* FN-18: compute throttle control command from the safe torque demand
                 * and engine sensor feedback; disable throttle power stage on latched
                 * L3 shut-off request (SYSR-14, SYSR-15).
                 */
                in demand : TorqueDemand;
                in engineSensor : EngineSensorData;
                in shutOffRequest : ShutOffRequest;
                out throttleCommand : ThrottleControlCommand;
            }

            action <'FN-19'> controlFuelAndShutOffPath {
                doc
                /* FN-19: compute fuel and ignition commands from the safe torque demand
                 * and engine sensor feedback; enforce injection cut-off escalation
                 * (SYSR-21), ignition-off safe engine stop (SYSR-19), and latched L3
                 * shut-off (SYSR-04, SYSR-20).
                 */
                in demand : TorqueDemand;
                in engineSensor : EngineSensorData;
                in injectionCutOff : InjectionCutOffRequest;
                in shutOffRequest : ShutOffRequest;
                out fuelCommand : FuelIgnitionCommand;
            }

            bind demand = controlThrottleCommandPath.demand;
            bind engineSensor = controlThrottleCommandPath.engineSensor;
            bind shutOffRequest = controlThrottleCommandPath.shutOffRequest;
            bind demand = controlFuelAndShutOffPath.demand;
            bind engineSensor = controlFuelAndShutOffPath.engineSensor;
            bind injectionCutOff = controlFuelAndShutOffPath.injectionCutOff;
            bind shutOffRequest = controlFuelAndShutOffPath.shutOffRequest;
            bind controlThrottleCommandPath.throttleCommand = throttleCommand;
            bind controlFuelAndShutOffPath.fuelCommand = fuelCommand;
        }

        // UF-08 White-Box Decomposition (L3 Independent Controller Monitoring)
        action :>> controllerMonitoring {
            action <'FN-12'> checkQnaAnswer {
                doc
                /* FN-12: send a question to the function controller and check its answer.
                 * The cycle and the question count are the EGAS catalog entries qnaCycleMax
                 * and qnaQuestionCountMin (SYSR-04).
                 */
                in qnaAnswer : QnaAnswer;
                out qnaQuestion : QnaQuestion;
                out answerWrong : Boolean;
            }

            action <'FN-24'> monitorPowerAndProgramIntegrity {
                doc
                /* FN-24: monitor ECU power-supply bounds and program-flow / memory
                 * integrity independently of the function controller (SYSR-20).
                 */
                out integrityFault : Boolean;
            }

            action <'FN-13'> requestShutOff {
                doc
                /* FN-13: request the latched shut off when either the Q&A wrong-answer
                 * threshold is reached or a power/programming integrity fault occurs
                 * (OI-24; SYSR-04, SYSR-20).
                 */
                in answerWrong : Boolean;
                in integrityFault : Boolean;
                out shutOffRequest : ShutOffRequest;
            }

            bind qnaAnswer = checkQnaAnswer.qnaAnswer;
            bind checkQnaAnswer.qnaQuestion = qnaQuestion;
            flow checkQnaAnswer.answerWrong to requestShutOff.answerWrong;
            flow monitorPowerAndProgramIntegrity.integrityFault to requestShutOff.integrityFault;
            bind requestShutOff.shutOffRequest = shutOffRequest;
        }

        // UF-09 White-Box Decomposition (L3_SW Q&A Responder)
        action :>> qnaAnswering {
            action <'FN-20'> computeQnaResponse {
                doc
                /* FN-20: compute and return the L3_SW diagnostic response to each Q&A
                 * challenge issued by independent L3 controller monitoring (UF-08).
                 */
                in qnaQuestion : QnaQuestion;
                out qnaAnswer : QnaAnswer;
            }

            bind qnaQuestion = computeQnaResponse.qnaQuestion;
            bind computeQnaResponse.qnaAnswer = qnaAnswer;
        }

        // UF-10 White-Box Decomposition (Throttle Sensor Plausibility)
        action :>> throttleSensorFaultDetection {
            action <'FN-14'> checkThrottleSensor {
                doc
                /* FN-14: check redundant throttle position sensor channels (TPS1/TPS2)
                 * for plausibility against engine sensor data; report throttle fault
                 * status and safe-state request on confirmed fault (SYSR-07).
                 */
                in engineSensor : EngineSensorData;
                in throttleFeedback : ThrottlePositionFeedback;
                out throttleFault : ThrottleFaultStatus;
                out safeStateRequest : SafeStateRequest;
            }

            bind engineSensor = checkThrottleSensor.engineSensor;
            bind throttleFeedback = checkThrottleSensor.throttleFeedback;
            bind checkThrottleSensor.throttleFault = throttleFault;
            bind checkThrottleSensor.safeStateRequest = safeStateRequest;
        }

        // UF-11 White-Box Decomposition (External Torque Request Protection)
        action :>> externalTorqueRequestProtection {
            action <'FN-21'> validateExternalTorqueRequest {
                doc
                /* FN-21: check external torque intervention and cruise requests for
                 * message integrity, bounds, and plausibility; flag external request
                 * faults and issue a safe-state request on violation (SYSR-08, FSR-04).
                 */
                in torqueRequest : TorqueInterventionRequest;
                in cruiseControl : CruiseControlRequest;
                out externalRequestFault : ExternalRequestFaultStatus;
                out safeStateRequest : SafeStateRequest;
            }

            bind torqueRequest = validateExternalTorqueRequest.torqueRequest;
            bind cruiseControl = validateExternalTorqueRequest.cruiseControl;
            bind validateExternalTorqueRequest.externalRequestFault = externalRequestFault;
            bind validateExternalTorqueRequest.safeStateRequest = safeStateRequest;
        }

        // UF-12 White-Box Decomposition (Actuator Error Detection & ICO)
        action :>> actuatorErrorDetection {
            action <'FN-22'> detectThrottleAndFuelActuatorError {
                doc
                /* FN-22: detect throttle regulator, stuck/clamped throttle, output-stage,
                 * or fuel-quantity actuator deviations by comparing commanded throttle
                 * position against TPS feedback and engine sensor data; trigger injection
                 * cut-off (ICO) and safe-state escalation (SYSR-09, FSR-05).
                 */
                in throttleCommand : ThrottleControlCommand;
                in throttleFeedback : ThrottlePositionFeedback;
                in engineSensor : EngineSensorData;
                out injectionCutOff : InjectionCutOffRequest;
                out safeStateRequest : SafeStateRequest;
            }

            bind throttleCommand = detectThrottleAndFuelActuatorError.throttleCommand;
            bind throttleFeedback = detectThrottleAndFuelActuatorError.throttleFeedback;
            bind engineSensor = detectThrottleAndFuelActuatorError.engineSensor;
            bind detectThrottleAndFuelActuatorError.injectionCutOff = injectionCutOff;
            bind detectThrottleAndFuelActuatorError.safeStateRequest = safeStateRequest;
        }

        // UF-13 White-Box Decomposition (Brake & Cruise Sensor Fault Detection)
        action :>> brakeAndCruiseSensorFaultDetection {
            action <'FN-23'> checkBrakeAndCruisePlausibility {
                doc
                /* FN-23: monitor brake pedal/switch signals and cruise control lever
                 * signals for range and cross-channel plausibility; request safe state
                 * on confirmed sensor fault (SYSR-18, FSR-03).
                 */
                in brakePosition : BrakePedalPosition;
                in cruiseControl : CruiseControlRequest;
                out safeStateRequest : SafeStateRequest;
            }

            bind brakePosition = checkBrakeAndCruisePlausibility.brakePosition;
            bind cruiseControl = checkBrakeAndCruisePlausibility.cruiseControl;
            bind checkBrakeAndCruisePlausibility.safeStateRequest = safeStateRequest;
        }

        // UF-14 White-Box Decomposition (Pedal Sensing Subsystem)
        action :>> pedalSensing {
            action <'FN-25'> acquireDualPedalChannels {
                doc
                /* FN-25: convert driver mechanical pedal actuation into two independent,
                 * plausibilizable pedal position channels (PVS1, PVS2) (SYSR-16, FSR-01).
                 */
                in driverPedal : DriverPedalActuation;
                out pedalPosition : AccelerationPedalPosition;
            }

            bind driverPedal = acquireDualPedalChannels.driverPedal;
            bind acquireDualPedalChannels.pedalPosition = pedalPosition;
        }

        // UF-15 White-Box Decomposition (Throttle Actuation & Sensing Subsystem)
        action :>> throttleActuationAndSensing {
            action <'FN-26'> actuateThrottleAndAcquireFeedback {
                doc
                /* FN-26: position the throttle plate per the ECU throttle control command
                 * to regulate intake air flow, and measure dual-channel throttle position
                 * feedback (TPS1, TPS2) (SYSR-17, FSR-02).
                 */
                in throttleCommand : ThrottleControlCommand;
                out airFlow : IntakeAirFlow;
                out throttleFeedback : ThrottlePositionFeedback;
            }

            bind throttleCommand = actuateThrottleAndAcquireFeedback.throttleCommand;
            bind actuateThrottleAndAcquireFeedback.airFlow = airFlow;
            bind actuateThrottleAndAcquireFeedback.throttleFeedback = throttleFeedback;
        }
    }
} // package EgasArch_Fwb_Function
