package EgasArch_Fbb_Function {
    doc
    /* Functional black box (FBB) of EgasSystem: the user function (UF) hierarchy that
     * decomposes the system into five composite function groups (SPES 2020 Ch. 5, Step 1-5).
     * activeModes is a pilot allocation; plausibility thresholds and confirmation times not
     * fixed by EGAS stay tbd (see 00_Common catalogs for the few fixed values).
     *
     * Mode escalation priority (high to low, monotonic within a driving cycle):
     *   fullCutOff > fuelCutOff > torqueLimited > brakeOverride > externalIntervention > driverDemand.
     * Independently of this order, ignitionSignal.terminal15On = false forces off from any
     * mode (SYSR-19, EGAS-e110). The L3 shut off request (UF-14) and the T15=off engine stop
     * (UF-12) both reach the output group directly, bypassing the L1 torqueArbitration and the
     * L2 safeStateEnforcement/safeStateEscalation path (EGAS 10.1.5, 11.3).
     */
    private import ScalarValues::Boolean;
    private import ModelingMetadata::*;
    private import EgasArch_Common_Enums::OperatingMode;
    private import EgasArch_Common_Enums::ValueStatusKind;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;

    // =====================================================================
    // Group 1: dual-channel sensor acquisition and diagnosis (SReq-01~05)
    // =====================================================================
    action def <'UF-01'> PedalSensorFaultDetectionFunction {
        doc
        /* UF-01: check the redundant pedal channels PVS1/PVS2 for plausibility
         * (dual-channel acquisition required by SYSR-16/FSR-01), confirm a pedal value
         * sensor fault for limpHomeTorqueLimit to react to, and request the torqueLimited
         * safe state and driver optical warning via L2 safeStateEnforcement (SYSR-05,
         * val-Fsr-03, EGAS-e95, e105, e445-e465). Deviation limit and confirmation time
         * are tbd.
         */
        in pedalPosition : AccelerationPedalPosition;
        out pedalFault : PedalFaultStatus;
        out safeStateRequest : SafeStateRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-02'> ThrottleSensorFaultDetectionFunction {
        doc
        /* UF-02: check the redundant throttle channels TPS1/TPS2 (dual-channel acquisition
         * required by SYSR-17/FSR-02) against the engine sensor data by plausibility and
         * request the safe state once the fault is confirmed; unlike the pedal channel fault
         * this has no limp-home stage and goes straight to a safe state request (EGAS-e96,
         * e106, e112, e468). The plausibility rule and the confirmation time are tbd.
         */
        in throttleFeedback : ThrottlePositionFeedback;
        in engineSensor : EngineSensorData;
        out throttleFault : ThrottleFaultStatus;
        out safeStateRequest : SafeStateRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-03'> BrakeAndCruiseSensorFaultDetectionFunction {
        doc
        /* UF-03: check the brake switch (SS/BTS) and the cruise control lever sensor by
         * plausibility; a confirmed fault switches cruise control off and requests the
         * torqueLimited safe state (EGAS-e107, e504-e506). The plausibility rule and the
         * confirmation time are tbd.
         */
        in brakePosition : BrakePedalPosition;
        in ccRequest : CruiseControlRequest [0..1];
        out faultStatus : BrakeCruiseFaultStatus;
        out safeStateRequest : SafeStateRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-04'> ExternalTorqueRequestProtectionFunction {
        doc
        /* UF-04: check the transmission path (aliveCounter, checksum) and the actuality of
         * an external ECU torque-increasing request, forward it as validatedRequest only
         * while both checks pass, and request the torqueLimited safe state on a faulty or
         * missing request (EGAS-e51, e108, e148, e494-e496, e508-e509).
         */
        in torqueRequest : TorqueInterventionRequest;
        out faultStatus : ExternalRequestFaultStatus;
        out validatedRequest : TorqueInterventionRequest [0..1];
        out safeStateRequest : SafeStateRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-05'> ActuatorErrorDetectionFunction {
        doc
        /* UF-05: check the throttle regulator, clamping and output stage by plausibility of
         * the commanded versus fed-back throttle position, and the fuel quantity by
         * plausibility of the engine sensor data; on a confirmed actuator error enforce an
         * irreversible injection cut off and a currentless throttle actuator, and flag
         * actuatorFaultConfirmed so safeStateEscalation can raise the mode to fuelCutOff
         * (SYSR-09, SUD-L2-06, EGAS-e109, e165, e488-e493). The plausibility rule is tbd.
         */
        in throttleCommand : ThrottleControlCommand;
        in throttleFeedback : ThrottlePositionFeedback;
        in engineSensor : EngineSensorData;
        out icoRequest : InjectionCutOffRequest;
        out actuatorFaultConfirmed : Boolean;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-G1'> SensorFaultDiagnosisFunctions {
        doc
        /* Composite UF group: dual-channel sensor acquisition, plausibility and fault
         * diagnosis across the pedal, throttle, brake/cruise and actuator paths.
         */
        action pedalSensorFaultDetection : PedalSensorFaultDetectionFunction;
        action throttleSensorFaultDetection : ThrottleSensorFaultDetectionFunction;
        action brakeAndCruiseSensorFaultDetection : BrakeAndCruiseSensorFaultDetectionFunction;
        action externalTorqueRequestProtection : ExternalTorqueRequestProtectionFunction;
        action actuatorErrorDetection : ActuatorErrorDetectionFunction;
    }

    // =====================================================================
    // Group 2: nominal control and arbitration (SReq-01/02 10.1.2.3~4)
    // =====================================================================
    action def <'UF-06'> TorqueArbitrationFunction {
        doc
        /* UF-06: turn the pedal (dual-channel PVS1/PVS2, minimum value selected downstream
         * per EGAS 10.1.2.3), brake and validated external intervention inputs into the
         * nominal torque demand and broadcast the nominal mode channel. Whenever the brake
         * and the accelerator are both actuated while driving, brakeOverride takes priority
         * regardless of the input order (SYSR-10); a validated external request enters
         * externalIntervention (SYSR-12/13); otherwise driverDemand applies. Safety
         * reactions and brake override always override the driver demand (SYSR-11). Cruise
         * control arbitration itself stays out of the pilot scope (EGAS-e197-e199, e246-e247).
         */
        in pedalPosition : AccelerationPedalPosition;
        in brakePosition : BrakePedalPosition;
        in validatedTorqueRequest : TorqueInterventionRequest [0..1];
        out demand : TorqueDemand;
        out modeChannel : ModeChannel;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride,
        );
    }

    action def <'UF-07'> LimpHomeTorqueLimitFunction {
        doc
        /* UF-07: keep the torque demand limited to the pilotAssumed catalog entry
         * limpHomeTorqueLimit whenever a confirmed pedal sensor fault holds (whether
         * detected during normal driving or already in torqueLimited), while L2
         * safeStateEnforcement escalates the recorded mode to torqueLimited
         * (EGAS-e445-e465, SYSR-06, FSR-03).
         */
        in pedalFault : PedalFaultStatus;
        in modeChannel : ModeChannel;
        in demand : TorqueDemand;
        out limitedDemand : TorqueDemand;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-G2'> NominalControlFunctions {
        doc
        /* Composite UF group: nominal torque arbitration and the limp-home torque limit. */
        action torqueArbitration : TorqueArbitrationFunction;
        action limpHomeTorqueLimit : LimpHomeTorqueLimitFunction;

        flow torqueArbitration.demand to limpHomeTorqueLimit.demand;
        flow torqueArbitration.modeChannel to limpHomeTorqueLimit.modeChannel;
    }

    // =====================================================================
    // Group 3: L2 functional monitoring and safe-state enforcement (10.1.3, 10.3.1, 11.2)
    // =====================================================================
    action def <'UF-08'> TorqueComparisonFunction {
        doc
        /* UF-08: compare the permissible torque (derived from the pedal position) with the
         * estimated actual torque (from the engine sensor data) and flag an excess
         * (EGAS-e110, e127, e439-e441).
         */
        in pedalPosition : AccelerationPedalPosition;
        in engineSensor : EngineSensorData;
        out excessFlag : TorqueExcessFlag;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-09'> ExcessConfirmationFunction {
        doc
        /* UF-09: debounce a flagged torque excess from the assumed to the confirmed
         * DefectState before the safe state is requested (EGAS-e47, e439-e441). The
         * confirmation time is the pilotAssumed catalog candidate sudConfirmationTime.
         */
        in excessFlag : TorqueExcessFlag;
        out safeStateRequest : SafeStateRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-10'> SafeStateEnforcementFunction {
        doc
        /* UF-10: on any confirmed safe-state request (torque excess, pedal fault, throttle
         * fault, brake/cruise fault or external request fault) force the torque demand to a
         * safe value independent of L1 arbitration (independentOfL1, EGAS-e52, e127), raise
         * the driver optical warning and escalate the nominal mode channel to torqueLimited.
         * Otherwise it passes the limp-home-adjusted demand and the nominal mode on
         * unchanged, so it is the only L1-independent path of the torque demand toward
         * safeStateEscalation and the output group.
         */
        in demand : TorqueDemand;
        in modeChannel : ModeChannel;
        in safeStateRequest : SafeStateRequest [0..*];
        out safeDemand : TorqueDemand;
        out warning : DashboardWarning;
        out escalatedModeChannel : ModeChannel;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited,
        );
    }

    action def <'UF-11'> PowerAndProgrammingMonitoringFunction {
        doc
        /* UF-11: monitor the function controller's programming (ROM/program-flow)
         * integrity and the power supply; on a confirmed fault enforce the boot block or
         * the power-stage shutoff and flag the fault to safeStateEscalation so the mode can
         * be raised toward fullCutOff (EGAS-e110, e497-e503).
         */
        out faultStatus : PowerProgrammingFaultStatus;
        out programmingOrPowerFaultConfirmed : Boolean;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited, OperatingMode::fuelCutOff,
            OperatingMode::fullCutOff,
        );
    }

    action def <'UF-12'> IgnitionOffSafeEngineStopFunction {
        doc
        /* UF-12: on terminal15On turning false, independently stop the engine and enter
         * off (EGAS-e110, e497, e502, e503). This reaction is an independent path: its
         * engineStopRequest reaches the output group directly, bypassing torqueArbitration
         * (L1) and safeStateEnforcement/safeStateEscalation (L2), and takes priority over
         * every other mode.
         */
        in ignitionSignal : IgnitionSignal;
        out engineStopRequest : ShutOffRequest;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited, OperatingMode::fuelCutOff,
            OperatingMode::fullCutOff,
        );
    }

    action def <'UF-13'> SafeStateEscalationFunction {
        doc
        /* UF-13: enforce the monotonic safe-state escalation torqueLimited -> fuelCutOff ->
         * fullCutOff (never the reverse within a driving cycle): an actuatorFaultConfirmed
         * (UF-05) raises the mode to fuelCutOff; a controllerFaultConfirmed (UF-14) or a
         * programmingOrPowerFaultConfirmed (UF-11) raises it to fullCutOff. If L1 does not
         * already apply the injection cut off, icoEnforced forces the output-stage cutoff
         * directly (EGAS-e531-e532). This path still passes through L1/L2, unlike the
         * independent UF-12/UF-14 shut off paths.
         */
        in modeChannel : ModeChannel;
        in actuatorFaultConfirmed : Boolean;
        in controllerFaultConfirmed : Boolean;
        in programmingOrPowerFaultConfirmed : Boolean;
        out escalatedModeChannel : ModeChannel;
        out icoEnforced : Boolean;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::torqueLimited, OperatingMode::fuelCutOff, OperatingMode::fullCutOff,
        );
    }

    action def <'UF-G3'> L2SafetyMonitoringFunctions {
        doc
        /* Composite UF group: L2 torque comparison, excess confirmation, safe-state
         * enforcement, programming/power monitoring, the independent ignition-off engine
         * stop, and the final safe-state escalation.
         */
        action torqueComparison : TorqueComparisonFunction;
        action excessConfirmation : ExcessConfirmationFunction;
        action safeStateEnforcement : SafeStateEnforcementFunction;
        action powerAndProgrammingMonitoring : PowerAndProgrammingMonitoringFunction;
        action ignitionOffSafeEngineStop : IgnitionOffSafeEngineStopFunction;
        action safeStateEscalation : SafeStateEscalationFunction;

        flow torqueComparison.excessFlag to excessConfirmation.excessFlag;
        flow excessConfirmation.safeStateRequest to safeStateEnforcement.safeStateRequest;
        flow safeStateEnforcement.escalatedModeChannel to safeStateEscalation.modeChannel;
        flow
            powerAndProgrammingMonitoring.programmingOrPowerFaultConfirmed
            to safeStateEscalation.programmingOrPowerFaultConfirmed;
    }

    // =====================================================================
    // Group 4: L3 function controller monitoring (10.1.5, Fig. 3, 11.3)
    // =====================================================================
    action def <'UF-14'> ControllerMonitoringFunction {
        doc
        /* UF-14: the independent monitoring module (L3_MM); ask the function controller
         * questions within qnaCycleMax and at least qnaQuestionCountMin questions, check
         * its answers, and on a wrong answer both request the shut off directly
         * (independent of L1/L2 except the Q&A partner UF-15) and flag
         * controllerFaultConfirmed so safeStateEscalation records the fullCutOff mode
         * (EGAS-e111, e117-e128, e340, e369, e383).
         */
        in qnaAnswer : QnaAnswer;
        out qnaQuestion : QnaQuestion;
        out shutOffRequest : ShutOffRequest;
        out controllerFaultConfirmed : Boolean;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited, OperatingMode::fuelCutOff,
            OperatingMode::fullCutOff,
        );
    }

    action def <'UF-15'> QnaAnsweringFunction {
        doc
        /* UF-15: the L3_SW role in the function controller; answer the questions of UF-14.
         * Its internal behavior is not modeled.
         */
        in qnaQuestion : QnaQuestion;
        out qnaAnswer : QnaAnswer;
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited, OperatingMode::fuelCutOff,
            OperatingMode::fullCutOff,
        );
    }

    action def <'UF-16'> StartupSelfTestFunction {
        doc
        /* UF-16: before the engine is allowed to run, the independent monitoring module
         * tests the shut off path once per driving cycle (EGAS-e403) and the full ROM
         * integrity once per driving cycle (EGAS-e642); engineStartPermitted is set only
         * once both pass (EGAS-e404), gating output actuation before off -> driverDemand.
         */
        in ignitionSignal : IgnitionSignal;
        out selfTestStatus : StartupSelfTestStatus;
        attribute activeModes : OperatingMode [1..*] = OperatingMode::off;
    }

    action def <'UF-G4'> L3ControllerMonitoringFunctions {
        doc
        /* Composite UF group: L3 Q&A controller monitoring and the pre-start self tests. */
        action controllerMonitoring : ControllerMonitoringFunction;
        action qnaAnswering : QnaAnsweringFunction;
        action startupSelfTest : StartupSelfTestFunction;

        // The Q&A flows pass only through qnaAnswering, not through torque arbitration or the output group.
        flow controllerMonitoring.qnaQuestion to qnaAnswering.qnaQuestion;
        flow qnaAnswering.qnaAnswer to controllerMonitoring.qnaAnswer;
    }

    // =====================================================================
    // Group 5: output actuation and shut off enforcement
    // =====================================================================
    action def <'UF-17'> PedalOutputResponseFunction {
        doc
        /* UF-17: command the throttle valve and output the air and fuel commands for the
         * final (safe-state and escalation adjusted) torque demand, honoring icoEnforced
         * from safeStateEscalation and gated by selfTestStatus from startupSelfTest
         * (EGAS-e404). The independent L3 shut off request (UF-14) and the independent
         * ignition-off engine stop (UF-12) both take priority over the demand through
         * dedicated ports that bypass torqueArbitration and safeStateEnforcement/
         * safeStateEscalation; neither changes the recorded operating mode, and both stay
         * latched until the next driving cycle (pilot assumption, OI-24).
         */
        in demand : TorqueDemand;
        in modeChannel : ModeChannel;
        in engineSensor : EngineSensorData;
        in icoRequest : InjectionCutOffRequest;
        in icoEnforced : Boolean;
        in l3ShutOffRequest : ShutOffRequest;
        in ignitionOffRequest : ShutOffRequest;
        in selfTestStatus : StartupSelfTestStatus;
        out throttleCommand : ThrottleControlCommand;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        attribute shutOffLatched : Boolean = true {
            @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e403", "EGAS-e404",); }
            @ValueStatus {
                status = ValueStatusKind::pilotAssumed;
                rationale =
                    "EGAS tests the shut off path once per driving cycle (e403) and allows engine drive only after the test succeeds (e404) but gives no latch rule; the latch, its release by a new driving cycle and the Boolean default are pilot derivations, not a catalog value, and not approved (OI-24).";
            }
        }
        attribute activeModes : OperatingMode [1..*] = (
            OperatingMode::driverDemand, OperatingMode::externalIntervention,
            OperatingMode::brakeOverride, OperatingMode::torqueLimited, OperatingMode::fuelCutOff,
            OperatingMode::fullCutOff,
        );
    }

    action def <'UF-G5'> OutputActuationFunctions {
        doc
        /* Composite UF group: the single output stage that turns the arbitrated and
         * safety-adjusted demand, plus every independent shut off path, into air and fuel.
         */
        action pedalOutputResponse : PedalOutputResponseFunction;
    }

    // =====================================================================
    // Top-level user function hierarchy (EgasSystem decomposition)
    // =====================================================================
    action def <'UF-SYS'> EgasUserFunctions {
        doc
        /* Hierarchy of the user functions of the pilot scope, grouped into the five
         * composite UFs above. Boundary inputs/outputs mirror 02_4 EgasArch_Ctx_Context's
         * ECU-level FBB interface: physical DriverPedalActuation -> AccelerationPedalPosition
         * conversion is performed by the AccelerationPedal hardware assembly outside the
         * ECU software FBB scope, and ignitionSignal is included ahead of its Ctx port.
         */
        in pedalPosition : AccelerationPedalPosition;
        in throttleFeedback : ThrottlePositionFeedback;
        in brakePosition : BrakePedalPosition;
        in ccRequest : CruiseControlRequest [0..1];
        in engineSensor : EngineSensorData;
        in torqueRequest : TorqueInterventionRequest;
        in ignitionSignal : IgnitionSignal;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        out warning : DashboardWarning;

        action sensorFaultDiagnosis : SensorFaultDiagnosisFunctions;
        action nominalControl : NominalControlFunctions;
        action l2SafetyMonitoring : L2SafetyMonitoringFunctions;
        action l3ControllerMonitoring : L3ControllerMonitoringFunctions;
        action outputActuation : OutputActuationFunctions;

        // Boundary inputs into the diagnosis and arbitration groups.
        bind pedalPosition = sensorFaultDiagnosis.pedalSensorFaultDetection.pedalPosition;
        bind pedalPosition = nominalControl.torqueArbitration.pedalPosition;
        bind pedalPosition = l2SafetyMonitoring.torqueComparison.pedalPosition;
        bind throttleFeedback = sensorFaultDiagnosis.throttleSensorFaultDetection.throttleFeedback;
        bind throttleFeedback = sensorFaultDiagnosis.actuatorErrorDetection.throttleFeedback;
        bind brakePosition = sensorFaultDiagnosis.brakeAndCruiseSensorFaultDetection.brakePosition;
        bind brakePosition = nominalControl.torqueArbitration.brakePosition;
        bind ccRequest = sensorFaultDiagnosis.brakeAndCruiseSensorFaultDetection.ccRequest;
        bind engineSensor = sensorFaultDiagnosis.throttleSensorFaultDetection.engineSensor;
        bind engineSensor = sensorFaultDiagnosis.actuatorErrorDetection.engineSensor;
        bind engineSensor = l2SafetyMonitoring.torqueComparison.engineSensor;
        bind engineSensor = outputActuation.pedalOutputResponse.engineSensor;
        bind torqueRequest = sensorFaultDiagnosis.externalTorqueRequestProtection.torqueRequest;
        bind ignitionSignal = l2SafetyMonitoring.ignitionOffSafeEngineStop.ignitionSignal;
        bind ignitionSignal = l3ControllerMonitoring.startupSelfTest.ignitionSignal;

        // Sensor fault diagnosis -> nominal control and arbitration.
        flow
            sensorFaultDiagnosis.pedalSensorFaultDetection.pedalFault
            to nominalControl.limpHomeTorqueLimit.pedalFault;
        flow
            sensorFaultDiagnosis.externalTorqueRequestProtection.validatedRequest
            to nominalControl.torqueArbitration.validatedTorqueRequest;

        // Sensor fault diagnosis -> L2 safe-state request aggregation (SafeStateRequest fan-in).
        flow
            sensorFaultDiagnosis.pedalSensorFaultDetection.safeStateRequest
            to l2SafetyMonitoring.safeStateEnforcement.safeStateRequest;
        flow
            sensorFaultDiagnosis.throttleSensorFaultDetection.safeStateRequest
            to l2SafetyMonitoring.safeStateEnforcement.safeStateRequest;
        flow
            sensorFaultDiagnosis.brakeAndCruiseSensorFaultDetection.safeStateRequest
            to l2SafetyMonitoring.safeStateEnforcement.safeStateRequest;
        flow
            sensorFaultDiagnosis.externalTorqueRequestProtection.safeStateRequest
            to l2SafetyMonitoring.safeStateEnforcement.safeStateRequest;

        // Sensor fault diagnosis -> safe-state escalation (fuelCutOff on actuator fault).
        flow
            sensorFaultDiagnosis.actuatorErrorDetection.actuatorFaultConfirmed
            to l2SafetyMonitoring.safeStateEscalation.actuatorFaultConfirmed;
        flow
            sensorFaultDiagnosis.actuatorErrorDetection.icoRequest
            to outputActuation.pedalOutputResponse.icoRequest;

        // Output actuation -> actuator error detection (commanded vs. fed-back throttle loop).
        flow
            outputActuation.pedalOutputResponse.throttleCommand
            to sensorFaultDiagnosis.actuatorErrorDetection.throttleCommand;

        // Nominal control -> L2 safe-state enforcement (the only L1 demand/mode source for L2).
        flow
            nominalControl.limpHomeTorqueLimit.limitedDemand
            to l2SafetyMonitoring.safeStateEnforcement.demand;
        flow
            nominalControl.torqueArbitration.modeChannel
            to l2SafetyMonitoring.safeStateEnforcement.modeChannel;

        // L3 controller monitoring -> safe-state escalation (recorded mode, non-bypass path).
        flow
            l3ControllerMonitoring.controllerMonitoring.controllerFaultConfirmed
            to l2SafetyMonitoring.safeStateEscalation.controllerFaultConfirmed;

        // L2 enforcement and escalation -> the single output stage.
        flow
            l2SafetyMonitoring.safeStateEnforcement.safeDemand
            to outputActuation.pedalOutputResponse.demand;
        bind l2SafetyMonitoring.safeStateEnforcement.warning = warning;
        flow
            l2SafetyMonitoring.safeStateEscalation.escalatedModeChannel
            to outputActuation.pedalOutputResponse.modeChannel;
        flow
            l2SafetyMonitoring.safeStateEscalation.icoEnforced
            to outputActuation.pedalOutputResponse.icoEnforced;

        // Independent shut off and startup gating paths: bypass L1/L2 arbitration.
        flow
            l3ControllerMonitoring.controllerMonitoring.shutOffRequest
            to outputActuation.pedalOutputResponse.l3ShutOffRequest;
        flow
            l2SafetyMonitoring.ignitionOffSafeEngineStop.engineStopRequest
            to outputActuation.pedalOutputResponse.ignitionOffRequest;
        flow
            l3ControllerMonitoring.startupSelfTest.selfTestStatus
            to outputActuation.pedalOutputResponse.selfTestStatus;

        // Boundary outputs from the single output stage.
        bind outputActuation.pedalOutputResponse.airFlow = airFlow;
        bind outputActuation.pedalOutputResponse.fuelCommand = fuelCommand;
    }

    action egasUf : EgasUserFunctions;

    // =====================================================================
    // FSR-01~07 (03_2 EgasArch_Shr_Fsr): every FSR refined by at least one UF.
    // =====================================================================
    #refinement dependency ufRefinesFsr01
        from egasUf::sensorFaultDiagnosis::pedalSensorFaultDetection
        to fsr01_PedalSensorPlausibility;

    #refinement dependency ufRefinesFsr02
        from egasUf::sensorFaultDiagnosis::throttleSensorFaultDetection
        to fsr02_ThrottleSensorPlausibility;

    #refinement dependency ufRefinesFsr03
        from
            egasUf::sensorFaultDiagnosis::pedalSensorFaultDetection,
            egasUf::sensorFaultDiagnosis::throttleSensorFaultDetection,
            egasUf::sensorFaultDiagnosis::brakeAndCruiseSensorFaultDetection,
            egasUf::nominalControl::limpHomeTorqueLimit
        to fsr03_SensorSystemFaultDetection;

    #refinement dependency ufRefinesFsr04
        from egasUf::sensorFaultDiagnosis::externalTorqueRequestProtection
        to fsr04_ExternalTorqueRequestProtection;

    #refinement dependency ufRefinesFsr05
        from
            egasUf::sensorFaultDiagnosis::actuatorErrorDetection,
            egasUf::l2SafetyMonitoring::safeStateEscalation
        to fsr05_ActuatorErrorDetection;

    #refinement dependency ufRefinesFsr06
        from
            egasUf::l2SafetyMonitoring::safeStateEnforcement,
            egasUf::l2SafetyMonitoring::powerAndProgrammingMonitoring,
            egasUf::l2SafetyMonitoring::ignitionOffSafeEngineStop,
            egasUf::l2SafetyMonitoring::safeStateEscalation,
            egasUf::outputActuation::pedalOutputResponse
        to fsr06_TorqueExcessSafeState;

    #refinement dependency ufRefinesFsr07
        from
            egasUf::l2SafetyMonitoring::safeStateEscalation,
            egasUf::l3ControllerMonitoring::controllerMonitoring,
            egasUf::l3ControllerMonitoring::qnaAnswering,
            egasUf::l3ControllerMonitoring::startupSelfTest,
            egasUf::outputActuation::pedalOutputResponse
        to fsr07_FunctionControllerMonitoring;

    // =====================================================================
    // SYSR-01~21 (04_1 EgasArch_Sysr_Requirement): every SYSR refined by at least one UF.
    // =====================================================================
    #refinement dependency ufRefinesSysr01
        from egasUf::l2SafetyMonitoring::torqueComparison
        to sysrTorqueComparison;

    #refinement dependency ufRefinesSysr02
        from egasUf::l2SafetyMonitoring::excessConfirmation
        to sysrExcessConfirmation;

    #refinement dependency ufRefinesSysr03
        from egasUf::l2SafetyMonitoring::safeStateEnforcement
        to sysrSafeStateEnforcement;

    #refinement dependency ufRefinesSysr04
        from
            egasUf::l3ControllerMonitoring::controllerMonitoring,
            egasUf::l3ControllerMonitoring::qnaAnswering
        to sysrControllerMonitoring;

    #refinement dependency ufRefinesSysr05
        from egasUf::sensorFaultDiagnosis::pedalSensorFaultDetection
        to sysrPedalSensorFaultDetection;

    #refinement dependency ufRefinesSysr06
        from egasUf::nominalControl::limpHomeTorqueLimit
        to sysrLimpHomeTorqueLimit;

    #refinement dependency ufRefinesSysr07
        from egasUf::sensorFaultDiagnosis::throttleSensorFaultDetection
        to sysrThrottleSensorFaultDetection;

    #refinement dependency ufRefinesSysr08
        from egasUf::sensorFaultDiagnosis::externalTorqueRequestProtection
        to sysrExternalTorqueRequestProtection;

    #refinement dependency ufRefinesSysr09
        from egasUf::sensorFaultDiagnosis::actuatorErrorDetection
        to sysrActuatorErrorDetection;

    #refinement dependency ufRefinesSysr10
        from egasUf::nominalControl::torqueArbitration
        to sysrBrakeOverrideTorque;

    #refinement dependency ufRefinesSysr11
        from egasUf::nominalControl::torqueArbitration
        to sysrArbitrationPriority;

    #refinement dependency ufRefinesSysr12
        from egasUf::nominalControl::torqueArbitration
        to sysrInterventionReduction;

    #refinement dependency ufRefinesSysr13
        from egasUf::nominalControl::torqueArbitration
        to sysrInterventionRelease;

    #refinement dependency ufRefinesSysr14
        from egasUf::outputActuation::pedalOutputResponse
        to sysrPedalOutputResponse;

    #refinement dependency ufRefinesSysr15
        from egasUf::outputActuation::pedalOutputResponse
        to sysrSteadyStateTracking;

    #refinement dependency ufRefinesSysr16
        from egasUf::sensorFaultDiagnosis::pedalSensorFaultDetection
        to sysrPedalRedundantSignals;

    #refinement dependency ufRefinesSysr17
        from egasUf::sensorFaultDiagnosis::throttleSensorFaultDetection
        to sysrThrottleRedundantSignals;

    #refinement dependency ufRefinesSysr18
        from egasUf::sensorFaultDiagnosis::brakeAndCruiseSensorFaultDetection
        to sysrBrakeAndCruiseSensorFaultDetection;

    #refinement dependency ufRefinesSysr19
        from egasUf::l2SafetyMonitoring::ignitionOffSafeEngineStop
        to sysrIgnitionOffSafeEngineStop;

    #refinement dependency ufRefinesSysr20
        from egasUf::l2SafetyMonitoring::powerAndProgrammingMonitoring
        to sysrPowerAndProgrammingMonitoring;

    #refinement dependency ufRefinesSysr21
        from egasUf::l2SafetyMonitoring::safeStateEscalation
        to sysrSafeStateEscalation;
} // package EgasArch_Fbb_Function
