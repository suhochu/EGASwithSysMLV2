package EgasArch_Fwb_Function {
    doc
    /* What: SPES 2020 Functional Viewpoint — Functional White-Box (FWB) refinement
     *       (`UF-G1-WB` / `egasUfWb`) decomposing all 15 user functions (`UF-01`..`UF-15`)
     *       into 26 atomic white-box functions (`FN-01`..`FN-26`) with internal parameter
     *       bindings and dataflows.
     * Why: Exposes the fine-grained computational steps needed to allocate distinct safety
     *      and control responsibilities unambiguously to Layer-0 logical components and
     *      Layer-1 `l2Monitor` SUD units without duplicating inter-UF interfaces.
     * Traceability:
     *   - Upstream: Subsets `EgasArch_Fbb_Function::egasUf` (`:>`) and redefines (`:>>`)
     *               every UF while inheriting all boundary pins and inter-UF flows.
     *   - Downstream: Allocated 26/26 to logical components in `EgasArch_Lwb_Logical`
     *                 (`fn01`..`fn26`) and 8 L2 atomic functions (`FN-01`..`05`, `FN-14`,
     *                 `FN-21`, `FN-22`) further allocated to SUD units in `EgasArch_Lwb_L2Monitor`.
     * Tooling: Uses `#FunctionalWhiteBox` and direct usage subsetting (`:>`) so Simulink block
     *          decomposition and allocation-completeness reasoners can traverse UF -> FN -> LC
     *          without intermediate boilerplate action defs.
     * Limitations: Atomic functions specify typed I/O contracts only; control algorithms,
     *              lookup tables, and discrete-time sample rates belong to Simulink/code models.
     */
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
        /* What: Complete Functional White-Box refinement (`UF-G1-WB`) of `UF-G1` (`egasUf`),
         *       inheriting all 15 user functions and inter-UF flows and redefining each UF
         *       with inline atomic actions (`FN-01`..`FN-26`).
         * Why: Provides the exact granularity required for fine-grained allocation to ECU
         *      logical components (`LC-01`..`LC-06`, `LC-PED`, `LC-THR`) and `SUD-L2` units.
         * Links: Subsets `EgasArch_Fbb_Function::egasUf`; allocated in `EgasArch_Lwb_Logical`
         *        and `EgasArch_Lwb_L2Monitor`.
         * Tooling: Eliminates 26 single-use action defs by declaring `FN-01`..`FN-26` inline.
         * Limitations: Pure dataflow decomposition without explicit control-flow sequencing
         *              or task-period annotations (resolved in `04_Physical/02_egasArch_Tv_Tasks`).
         */

        // UF-01 White-Box Decomposition (GP-A)
        action :>> torqueComparison {
            action <'FN-01'> derivePermissibleTorque {
                doc
                /* What: Derives permissible engine torque from pedal, cruise control, brake,
                 *       and external torque intervention inputs.
                 * Role: Allocated to `l2Monitor` (`LC-03`) and `l2MonitorSud.permissibleTorqueUnit`.
                 * Limitations: Abstracts specific EGAS Fig 5 pedal-to-torque map interpolation.
                 */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in brakePosition : BrakePedalPosition;
                in torqueRequest : TorqueInterventionRequest;
                out permissibleTorque : TorqueQuantity;
            }

            action <'FN-02'> estimateActualTorque {
                doc
                /* What: Estimates actual engine torque from raw engine sensor data.
                 * Role: Allocated to `l2Monitor` (`LC-03`) and `l2MonitorSud.actualTorqueUnit`.
                 * Limitations: Abstracts physical air-charge/ignition-efficiency torque estimation.
                 */
                in engineSensor : EngineSensorData;
                out actualTorque : TorqueQuantity;
            }

            action <'FN-03'> compareTorque {
                doc
                /* What: Compares estimated actual torque against permissible torque and sets
                 *       the instantaneous `excessFlag`.
                 * Role: Allocated to `l2Monitor` (`LC-03`) and `l2MonitorSud.excessJudgeUnit`.
                 * Limitations: Instantaneous comparison only; persistence filtering is in `FN-04`.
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
                /* What: Confirms that a flagged torque excess persists continuously over the
                 *       required confirmation time (`sudConfirmationTime`).
                 * Role: Allocated to `l2Monitor` (`LC-03`) and `l2MonitorSud.excessJudgeUnit` (`SM-SUD02`).
                 * Limitations: Debounce timer mechanics are specified in `ExcessJudgeStateMachine`.
                 */
                in excessFlag : TorqueExcessFlag;
                out confirmedExcess : Boolean;
            }

            action <'FN-05'> issueSafeStateRequest {
                doc
                /* What: Converts a confirmed torque excess into an active `SafeStateRequest`.
                 * Role: Allocated to `l2Monitor` (`LC-03`) and `l2MonitorSud.excessJudgeUnit`.
                 * Limitations: Emits a unified safe-state request without stage-escalation logic.
                 */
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
                /* What: Replaces nominal torque demand with the safe-state demand on an active
                 *       safe-state request and forwards or triggers injection cut-off escalation.
                 * Role: Allocated to `LC-04` (`l2Reaction`, `SM-LC04`) as the independent L2 override gate.
                 * Limitations: Does not command L3 hardware shut-off (handled directly at `LC-05`).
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
                /* What: Raises an optical dashboard warning whenever a safe-state request is active.
                 * Role: Allocated to `LC-04` (`l2Reaction`) to satisfy driver-notification rules (`EGAS-e52`).
                 * Limitations: Models optical warning signaling only; cluster display logic is external.
                 */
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
                /* What: Compares redundant accelerator pedal channels (`PVS1` and `PVS2`) for
                 *       cross-channel deviation.
                 * Role: Allocated to `LC-01` (`l1InputDiagnostics`) feeding `FN-09`.
                 * Limitations: Abstracts electrical range-check and dual-slope ratio tolerances.
                 */
                in pedalPosition : AccelerationPedalPosition;
                out channelDeviated : Boolean;
            }

            action <'FN-09'> confirmPedalFault {
                doc
                /* What: Confirms a persistent pedal channel deviation as a `PedalFaultStatus`.
                 * Role: Allocated to `LC-01` (`l1InputDiagnostics`) feeding `UF-05` and `UF-06`.
                 * Limitations: Debounce counter length is deferred to software calibration.
                 */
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
                /* What: Evaluates pedal fault status and overriding safe-state requests to decide
                 *       whether limp-home torque limiting applies.
                 * Role: Allocated to `LC-02` (`l1Control`) gating `FN-11`.
                 * Limitations: Evaluates Boolean activation only; higher-stage overrides happen in `FN-06`.
                 */
                in pedalFault : PedalFaultStatus;
                in safeStateRequest : SafeStateRequest;
                out limpHomeActive : Boolean;
            }

            action <'FN-11'> limitTorqueDemand {
                doc
                /* What: Clamps torque demand to `limpHomeTorqueLimit` whenever `limpHomeActive` holds.
                 * Role: Allocated to `LC-02` (`l1Control`) to satisfy `SYSR-06`.
                 * Limitations: Applies a scalar ceiling without ramp-rate smoothing.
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
                /* What: Translates driver accelerator pedal and cruise control inputs into a
                 *       propulsion torque demand while accounting for confirmed pedal faults.
                 * Role: Allocated to `LC-02` (`l1Control`) feeding `FN-17`.
                 * Limitations: Abstracts pedal progression curves and cruise PID torque demand.
                 */
                in pedalPosition : AccelerationPedalPosition;
                in cruiseControl : CruiseControlRequest;
                in pedalFault : PedalFaultStatus;
                out propulsionDemand : TorqueDemand;
            }

            action <'FN-16'> filterExternalIntervention {
                doc
                /* What: Filters external ECU torque intervention requests, suppressing faulty
                 *       or unplausible requests flagged by `UF-11` (`SYSR-12`, `SYSR-13`).
                 * Role: Allocated to `LC-02` (`l1Control`) feeding validated interventions to `FN-17`.
                 * Limitations: Relies on `externalRequestFault` from `LC-03` rather than re-checking E2E.
                 */
                in torqueRequest : TorqueInterventionRequest;
                in externalRequestFault : ExternalRequestFaultStatus;
                out validatedIntervention : TorqueInterventionRequest;
            }

            action <'FN-17'> arbitrateTorquePriority {
                doc
                /* What: Arbitrates propulsion demand, validated external intervention, brake
                 *       override, and safe-state requests under strict safety priority (`SYSR-10`, `SYSR-11`, `SYSR-15`).
                 * Role: Allocated to `LC-02` (`l1Control`) producing the arbitrated `demand`.
                 * Limitations: Multi-ECU arbitration tie-breaking beyond min-torque reduction is abstracted.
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
                /* What: Computes the throttle control command from safe torque demand and engine
                 *       sensors, disabling the throttle power stage on latched L3 shut-off (`SYSR-14`, `SYSR-15`).
                 * Role: Allocated to `LC-05` (`l2Output`) driving the air-path actuator (`UF-15`).
                 * Limitations: Abstracts closed-loop PID throttle-plate position regulation.
                 */
                in demand : TorqueDemand;
                in engineSensor : EngineSensorData;
                in shutOffRequest : ShutOffRequest;
                out throttleCommand : ThrottleControlCommand;
            }

            action <'FN-19'> controlFuelAndShutOffPath {
                doc
                /* What: Computes fuel and ignition commands from safe torque demand and engine
                 *       sensors, enforcing ICO escalation (`SYSR-21`), T15=off safe stop (`SYSR-19`),
                 *       and latched L3 shut-off (`SYSR-04`, `SYSR-20`).
                 * Role: Allocated to `LC-05` (`l2Output`) driving the external fuel/ignition system.
                 * Limitations: Abstracts cylinder-specific injection timing and spark advance maps.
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
                /* What: Issues cyclic Q&A challenges to the function controller and verifies
                 *       responses against `qnaCycleMax` and `qnaQuestionCountMin` (`SYSR-04`).
                 * Role: Allocated to `LC-06` (`l3Monitor`) feeding `FN-13`.
                 * Limitations: Abstracts specific Q&A challenge generation and response-window timing.
                 */
                in qnaAnswer : QnaAnswer;
                out qnaQuestion : QnaQuestion;
                out answerWrong : Boolean;
            }

            action <'FN-24'> monitorPowerAndProgramIntegrity {
                doc
                /* What: Independently monitors ECU power-supply bounds and program-flow/memory
                 *       integrity outside the function controller (`SYSR-20`).
                 * Role: Allocated to `LC-06` (`l3Monitor`) feeding `FN-13`.
                 * Limitations: Abstracts concrete OV/UV comparator thresholds and boot-block CRC checks.
                 */
                out integrityFault : Boolean;
            }

            action <'FN-13'> requestShutOff {
                doc
                /* What: Triggers latched power-stage shut-off when the Q&A wrong-answer threshold
                 *       is reached or a power/programming integrity fault occurs (`OI-24`; `SYSR-04`, `SYSR-20`).
                 * Role: Allocated to `LC-06` (`l3Monitor`, `SM-LC06`) driving `LC-05` independently of L1/L2.
                 * Limitations: Error-counter increment/decrement policy is governed by `L3MonitorStateMachine`.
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
                /* What: Computes and returns the `L3_SW` diagnostic answer for each Q&A challenge
                 *       issued by `UF-08`.
                 * Role: Allocated to `LC-02` (`l1Control`) as the main-MCU half of the L3 Q&A loop.
                 * Limitations: Abstracts the underlying arithmetic/table-lookup response algorithm.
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
                /* What: Checks redundant throttle position channels (`TPS1`/`TPS2`) for
                 *       plausibility against engine sensor data, reporting throttle fault status
                 *       and requesting safe state on confirmed fault (`SYSR-07`).
                 * Role: Allocated to `LC-03` (`l2Monitor`) and `l2MonitorSud.throttleActuatorDiagUnit`.
                 * Limitations: Abstracts cross-channel tolerance curves and air-mass plausibility model.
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
                /* What: Checks external torque intervention and cruise requests for message
                 *       integrity, bounds, and actuality, flagging faults and issuing a safe-state
                 *       request on violation (`SYSR-08`, `FSR-04`).
                 * Role: Allocated to `LC-03` (`l2Monitor`) and `l2MonitorSud.externalRequestGuardUnit`.
                 * Limitations: Abstracts specific CAN E2E checksum and alive-counter validation rules.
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
                /* What: Detects throttle regulator, stuck/clamped throttle, output-stage, or
                 *       fuel-quantity deviations by comparing commanded throttle actuation against
                 *       TPS feedback and engine sensors, triggering ICO and safe-state escalation
                 *       (`SYSR-09`, `FSR-05`).
                 * Role: Allocated to `LC-03` (`l2Monitor`) and `l2MonitorSud.throttleActuatorDiagUnit`.
                 * Limitations: Abstracts position-error threshold maps and actuator clamping debounce times.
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
                /* What: Monitors brake pedal/switch signals and cruise control lever signals for
                 *       range and cross-channel plausibility, requesting safe state on confirmed
                 *       fault (`SYSR-18`, `FSR-03`).
                 * Role: Allocated to `LC-01` (`l1InputDiagnostics`).
                 * Limitations: Abstracts individual BLS/BTS switch debouncing and lever resistor ladder checks.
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
                /* What: Converts driver mechanical pedal actuation into two independent,
                 *       plausibility-checkable pedal position channels (`PVS1`, `PVS2`) (`SYSR-16`, `FSR-01`).
                 * Role: Allocated to `LC-PED` (`accelerationPedal`).
                 * Limitations: Abstracts physical Hall/potentiometer transduction and signal conditioning.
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
                /* What: Positions the throttle plate per the ECU throttle control command to
                 *       regulate intake air flow and measures dual-channel position feedback
                 *       (`TPS1`, `TPS2`) (`SYSR-17`, `FSR-02`).
                 * Role: Allocated to `LC-THR` (`throttleValve`).
                 * Limitations: Abstracts H-bridge motor drive, spring-return dynamics, and airflow physics.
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
