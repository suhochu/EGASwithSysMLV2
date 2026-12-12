package EgasArch_Common_Signals {
    doc
    /* What: Authoritative signal and payload dictionary defining all EGAS system boundary signals (10), internal subsystem signals (3), and ECU internal monitoring/control signals (12).
     * Why: Enforces uniform, strongly-typed item flows across RV context/scenarios, FV action flows, and LV logical channels without embedding numeric thresholds or timing limits in signal definitions.
     * Traceability: Uses quantity types from `EgasArch_Common_Units`; imported by `02_4_Ctx_Context`, `03_3_Scn_Scenario`, `03_4_Beh_Behavior`, `02_Functional`, and `03_Logical`. Generic L3 Q&A signals (`QnaQuestion`, `QnaAnswer`) are imported from `EgasSemanticLibrary::ControllerMonitoring`.
     * Tooling: Maps to Simulink Bus definitions and System Composer interface dictionaries (`VW-01`, `VW-03`, `VW-04`).
     * Limitations: Logical information payloads only; electrical voltage scaling, ADC bit resolution, and CAN bit-packing layouts are abstracted.
     */
    private import ISQ::*;
    private import ScalarValues::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;

    // 1. System Boundary Signals (External Actors <-> EGAS-System, EGAS Fig 1)
    item def DriverPedalActuation {
        doc
        /* What: Mechanical/human accelerator pedal travel input from `driver` to `accelerationPedal` at the EGAS system boundary.
         * Role: Boundary stimulus for `UC1`, `UC2`, `UC5`, and `UF-14` (`pedalSensing`).
         * Limitations: Represents normalized travel percentage only; pedal return-spring force is not modeled.
         */
        attribute accelerationPedalTravel : PercentQuantity;
    }

    item def DriverBrakeActuation {
        doc
        /* What: Mechanical/human service brake pedal travel input from `driver` to external `brake` system.
         * Role: Precedes `BrakePedalPosition` in `UC2` (`overrideTorqueOnBrake`).
         * Limitations: Normalized travel percentage; hydraulic brake-force threshold is abstracted.
         */
        attribute brakePedalTravel : PercentQuantity;
    }

    item def CruiseControlRequest {
        doc
        /* What: Optional cruise control lever input (`active`, `cancelRequested`, optional `targetSpeed`) from `ccLever` to `ecu` (EGAS v6.0 Fig 1).
         * Role: Drives nominal cruise arbitration (`UF-06`) and L2/L1 plausibility monitoring (`UF-01`, `UF-11`, `UF-13`).
         * Limitations: Abstracts multi-button stalk debouncing and set/resume state logic.
         */
        attribute active : Boolean;
        attribute cancelRequested : Boolean;
        attribute targetSpeed : SpeedQuantity [0..1];
    }

    item def BrakePedalPosition {
        doc
        /* What: Redundant brake system signal (`pressure`, `stopLightSwitchActive`, `brakeTestSwitchActive`) from `brake` to `ecu` (EGAS_e38, e198).
         * Role: Triggers brake override (`UC2`, `Shr-05`) and brake-switch plausibility diagnostics (`UF-13`, `SYSR-18`).
         * Limitations: Does not model brake-booster vacuum or ABS hydraulic pressure modulation.
         */
        attribute pressure : ISQ::PressureValue;
        attribute stopLightSwitchActive : Boolean;
        attribute brakeTestSwitchActive : Boolean;
    }

    item def EngineSensorData {
        doc
        /* What: Physical engine state feedback (`engineSpeed`, optional `intakeAirMassFlow`) from `engine` to `ecu` (EGAS_e137–e138).
         * Role: Primary input for L2 independent actual-torque estimation (`FN-02`), TPS plausibility (`FN-14`), and fuel/air control (`UF-07`).
         * Limitations: Abstracts crankshaft/camshaft tooth decoding, coolant temperature, and manifold pressure sensors.
         */
        attribute engineSpeed : AngularVelocityQuantity;
        attribute intakeAirMassFlow : MassFlowRateQuantity [0..1];
    }

    item def TorqueInterventionRequest {
        doc
        /* What: External ECU torque intervention frame (`requestedTorqueDelta`, `interventionType`, `aliveCounter`, `checksum`) from `externalEcu` (TCU, ESP, AC) to `ecu` (EGAS_e51, SReq-04).
         * Role: Supports nominal torque reduction (`UC3`) and E2E transmission-path/actuality protection (`UC4`, `SM-04`, `SYSR-08`).
         * Limitations: Represents decoded E2E fields; raw CAN ID, DLC, and CRC-8/16 polynomial algorithms are abstracted.
         */
        attribute requestedTorqueDelta : TorqueQuantity;
        attribute interventionType : InterventionKind;
        attribute aliveCounter : Integer;
        attribute checksum : Integer;
    }

    item def IntakeAirFlow {
        doc
        /* What: Regulated intake air `massFlow` delivered from `throttleValve` to `engine` across the system boundary.
         * Role: Primary air-path actuation output observed in `UC1`–`UC3` and `UC_Common`.
         * Limitations: Steady-state scalar mass flow; intake manifold filling dynamics are delegated to Simulink plant models.
         */
        attribute massFlow : MassFlowRateQuantity;
    }

    item def FuelIgnitionCommand {
        doc
        /* What: Fuel injection and ignition actuation command (`injectionPulseWidth`) from `ecu` to `fuelSystem`.
         * Role: Primary propulsion/cut-off output enforcing nominal torque delivery and Stage 2/3 ICO/FullCutOff safe states.
         * Limitations: Abstracts cylinder-by-cylinder injection sequencing and ignition spark-advance angle.
         */
        attribute injectionPulseWidth : DurationQuantity;
    }

    item def DashboardWarning {
        doc
        /* What: Optical driver warning signal (`warningActive`) from `ecu` to `dashboard` HMI (EGAS_e52).
         * Role: Driven by `l2Reaction` (`UF-03`/`FN-07`) upon confirmed safety reaction in `UC_Common` and `SYSR-03`.
         * Limitations: Boolean indicator only; does not distinguish amber MIL vs. red stop lamps or DTC fault codes.
         */
        attribute warningActive : Boolean;
    }

    item def IgnitionSignal {
        doc
        /* What: Physical ignition switch status (`terminal15On`) used to trigger independent safe engine stop on ignition-off (EGAS SReq-06, `SYSR-19`).
         * Role: Supports independent Terminal-15-off shutdown semantics alongside `IgnitionOffEvent`.
         * Limitations: Not wired as a separate boundary port in `egasContext` (abstracted via `IgnitionOnEvent`/`IgnitionOffEvent` in `EgasBehavior`).
         */
        attribute terminal15On : Boolean;
    }

    // 2. EGAS Internal Subsystem Signals (Pedal <-> ECU <-> ThrottleValve)
    item def AccelerationPedalPosition {
        doc
        /* What: Redundant dual-channel accelerator pedal sensor signals (`pvs1Percentage`, `pvs2Percentage`) from `accelerationPedal` to `ecu` (EGAS SReq-01, `SYSR-16`).
         * Role: Enables dual-channel plausibility checking (`SM-01`, `UF-04`) and independent L2 permissible-torque calculation (`UF-01`).
         * Limitations: Normalized percentages; characteristic 2:1 voltage-slope electrical scaling is abstracted.
         */
        attribute pvs1Percentage : PercentQuantity;
        attribute pvs2Percentage : PercentQuantity;
    }

    item def ThrottleControlCommand {
        doc
        /* What: Electronic throttle actuation command (`targetAngle`, `powerStageEnabled`) from `ecu` to `throttleValve`.
         * Role: Drives throttle positioning and enables currentless spring-return fallback (`powerStageEnabled = false`, EGAS 11.1.2, `SYSR-09`).
         * Limitations: Abstracts closed-loop PID motor current and PWM duty-cycle modulation.
         */
        attribute targetAngle : PercentQuantity;
        attribute powerStageEnabled : Boolean;
    }

    item def ThrottlePositionFeedback {
        doc
        /* What: Redundant dual-channel throttle position feedback (`tps1Percentage`, `tps2Percentage`) from `throttleValve` to `ecu` (EGAS SReq-02, `SYSR-17`).
         * Role: Supports L2 TPS plausibility (`UF-10`) and stuck-actuator tracking error detection (`UF-12`, `SM-03`).
         * Limitations: Normalized percentages; inverse-slope electrical sensor encoding is abstracted.
         */
        attribute tps1Percentage : PercentQuantity;
        attribute tps2Percentage : PercentQuantity;
    }

    // 3. ECU Internal Signals (L1 / L2 / L3 & User Functions)
    item def TorqueDemand {
        doc
        /* What: Internal ECU absolute `requestedTorque` passed from L1 arbitration through L2 safe-state enforcement to the output stage.
         * Role: Distinct from boundary relative `TorqueInterventionRequest`; represents arbitrated propulsion demand.
         * Limitations: Single scalar torque setpoint; does not distinguish indicated vs. clutch/wheel torque losses.
         */
        attribute requestedTorque : TorqueQuantity;
    }

    item def TorqueExcessFlag {
        doc
        /* What: Boolean L2 comparison output (`excessDetected`) indicating whether estimated actual torque exceeds permissible torque.
         * Role: Connects `UF-01` (`torqueComparison`) to `UF-02` (`excessConfirmation`) and triggers `ExcessJudgeStateMachine` (`SM-SUD02`).
         * Limitations: Instantaneous comparison flag prior to `sudConfirmationTime` debouncing.
         */
        attribute excessDetected : Boolean;
    }

    item def TorqueMonitorStatus {
        doc
        /* What: Observable L2 torque-monitoring diagnostic snapshot (`permissibleTorque`, `actualTorque`, `excessDetected`).
         * Role: Exposed on `ecu.torqueMonitor` / `excessJudgeUnit.torqueMonitor` for internal monitoring observability and Simulink logging.
         * Limitations: Diagnostic observation payload only; not connected to external vehicle actors in `egasContext`.
         */
        attribute permissibleTorque : TorqueQuantity;
        attribute actualTorque : TorqueQuantity;
        attribute excessDetected : Boolean;
    }

    item def SafeStateRequest {
        doc
        /* What: Confirmed L1/L2 fault reaction request (`requested`) commanding transition to Stage 1 (`TorqueLimited`) or higher safe state.
         * Role: Primary coordination signal from `l1InputDiagnostics` and `l2Monitor` to `l1Control` and `l2Reaction`.
         * Limitations: Boolean request; Stage 2 ICO and Stage 3 FullCutOff escalations use dedicated signals (`InjectionCutOffRequest`, `ShutOffRequest`).
         */
        attribute requested : Boolean;
    }

    item def PedalFaultStatus {
        doc
        /* What: Confirmed dual-channel pedal sensor fault status (`faultConfirmed`) from `l1InputDiagnostics` (`UF-04`) to `l1Control` (`UF-05`, `UF-06`).
         * Role: Activates `limpHomeTorqueLimit` (`SYSR-06`) under `SM-01`.
         * Limitations: Does not identify which individual channel (PVS1 vs. PVS2) failed.
         */
        attribute faultConfirmed : Boolean;
    }

    item def ThrottleFaultStatus {
        doc
        /* What: Confirmed throttle position sensor or actuator fault status (`faultConfirmed`) from `l2Monitor` (`UF-10`) to `l2Reaction` (`UF-03`).
         * Role: Triggers `L2ReactionStateMachine` (`SM-LC04`) entry into safe state under `SM-03`.
         * Limitations: Boolean confirmation flag; detailed DTC fault classification is abstracted.
         */
        attribute faultConfirmed : Boolean;
    }

    item def ExternalRequestFaultStatus {
        doc
        /* What: Confirmed faulty or timed-out external torque-request status (`faultConfirmed`) from `l2Monitor` (`UF-11`) to `l1Control` (`UF-06`).
         * Role: Commands immediate inhibition of faulty external ECU torque-increasing requests (`FSR-04`, `SYSR-08`, `SM-04`).
         * Limitations: Does not identify the specific external source ECU (ESP vs. TCU vs. ACC).
         */
        attribute faultConfirmed : Boolean;
    }

    item def BrakeCruiseFaultStatus {
        doc
        /* What: Confirmed brake-switch or cruise-lever sensor fault status (`faultConfirmed`, `cruiseControlSwitchedOff`; EGAS SReq-03, `SYSR-18`).
         * Role: Models cruise-control switch-off reaction upon brake/cruise sensor implausibility.
         * Limitations: Defined in the signal dictionary for completeness; `UF-13` currently routes fault confirmation via `SafeStateRequest`.
         */
        attribute faultConfirmed : Boolean;
        attribute cruiseControlSwitchedOff : Boolean;
    }

    item def PowerProgrammingFaultStatus {
        doc
        /* What: Confirmed ROM/program-flow integrity or power-supply fault status (`faultConfirmed`, `bootBlockOrShutoffActive`; EGAS SReq-06, `SYSR-20`).
         * Role: Represents L2/L3 integrity monitoring status gating boot-block or power-stage shut-off.
         * Limitations: Defined for signal completeness; `UF-08` currently escalates integrity faults via `ShutOffRequest`.
         */
        attribute faultConfirmed : Boolean;
        attribute bootBlockOrShutoffActive : Boolean;
    }

    item def StartupSelfTestStatus {
        doc
        /* What: Pre-start Level 3 self-test result (`shutdownPathTestPassed`, `romIntegrityTestPassed`, `engineStartPermitted`; EGAS_e403, e404, e642).
         * Role: Encodes the startup gating condition requiring both shutdown-path and ROM integrity tests to pass before engine start.
         * Limitations: Data contract only; pre-start initialization sequence is not currently modeled in `03_3_Scn_Scenario`.
         */
        attribute shutdownPathTestPassed : Boolean;
        attribute romIntegrityTestPassed : Boolean;
        attribute engineStartPermitted : Boolean;
    }

    item def InjectionCutOffRequest {
        doc
        /* What: Stage 2 Safe State (`FuelCutOff`) request (`icoRequested`, `irreversible`) from `l2Monitor` through `l2Reaction` to `l2Output` (EGAS_e34, `FSR-05`, `SYSR-09`).
         * Role: Drives monotonic escalation from Stage 1 to Stage 2 irreversible fuel injection cut-off under `SM-03`.
         * Limitations: Boolean command; cylinder-cut pattern ramp-down vs. immediate all-cylinder cut is abstracted.
         */
        attribute icoRequested : Boolean;
        attribute irreversible : Boolean;
    }

    item def ShutOffRequest {
        doc
        /* What: Stage 3 Safe State (`FullCutOff`) independent power-output-stage shut-off request (`requested`) from `l3Monitor` directly to `l2Output` (`FSR-07`, `SYSR-04`).
         * Role: Bypasses L1/L2 software entirely to latch irreversible shut-off in `L2OutputStateMachine` (`SM-LC05`) under `SM-05`.
         * Limitations: Logical representation of the hardwired discrete shut-off line (`l3ShutOffLine`) deployed in TV.
         */
        attribute requested : Boolean;
    }
} // package EgasArch_Common_Signals
