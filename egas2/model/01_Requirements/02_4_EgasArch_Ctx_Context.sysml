package EgasArch_Ctx_Context {
    doc
    /* What: SPES 2020 Requirements Viewpoint operational context model defining the EGAS System of Interest (`egasContext.egas`), its 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`), 8 external boundary ports, 7 external actors, top-level vehicle/safe states, and context-level item flows aligned with EGAS v6.0 Fig 1.
     * Why: Fixes the authoritative system boundary and subject targets (`egas`, `accelerationPedal`, `ecu`, `throttleValve`) inherited by all requirements, use cases, functional models, and logical black-box/white-box architectures.
     * Traceability: Uses signals from `EgasArch_Common_Signals` and behavior from `03_4_Beh_Behavior`; subsetted directly by `01_Lbb_Logical::logicalEgasBb` and referenced as `subject` across `01_Requirements` and `05_VandV`.
     * Tooling: Exposed by `VW-01` (`egasContextBoundaryView`) as the primary system-context interconnection diagram and System Composer root boundary.
     * Limitations: Models runtime operational context only (no maintenance/manufacturing enabling systems); ignition switch (Terminal 15) is abstracted as events on `EgasBehavior` rather than a dedicated boundary port.
     */
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Needs_Stakeholder::Driver;
    private import EgasArch_Beh_Behavior::*;
    private import FunctionalSafetySemanticLibrary::*;

    // Port Definitions (Reused 2+ times within EgasArch_Ctx_Context)

    port def DriverPedalActuationPort {
        doc
        /* What: Boundary port receiving mechanical accelerator pedal actuation from `driver` into `accelerationPedal`.
         * Role: System-boundary driver propulsion input (conjugated on `Driver`).
         * Limitations: Captures pedal travel signal only; physical pedal force feedback is omitted.
         */
        in item actuation : DriverPedalActuation;
    }

    port def AccelerationInputPort {
        doc
        /* What: Internal EGAS port carrying dual-channel pedal position (`PVS1`, `PVS2`) from `accelerationPedal` to `ecu`.
         * Role: Internal subsystem interface enabling L1/L2 pedal plausibility checks (EGAS SReq-01).
         * Limitations: Logical signal port; electrical wiring and ADC conversion are modeled in `01_egasarch_Tv_hardware`.
         */
        in item pedalPosition : AccelerationPedalPosition;
    }

    port def ThrottleControlPort {
        doc
        /* What: Bidirectional internal EGAS port between `ecu` and `throttleValve` carrying `out command` (`ThrottleControlCommand`) and `in feedback` (`TPS1`/`TPS2`).
         * Role: Unifies throttle actuator drive and redundant position feedback across the ECU–ThrottleValve boundary.
         * Limitations: Logical interface; physical H-bridge drive and analog TPS lines are separated in `01_egasarch_Tv_hardware`.
         */
        out item command : ThrottleControlCommand;
        in item feedback : ThrottlePositionFeedback;
    }

    port def CruiseControlPort {
        doc
        /* What: Boundary port receiving optional cruise control lever requests from `ccLever` into `ecu` (EGAS v6.0 Fig 1).
         * Role: Carries nominal cruise demand and cancellation inputs for arbitration and L2 plausibility checks.
         * Limitations: Optional actor interface (`ccLever [0..1]`); stalk hardware diagnostics are abstracted.
         */
        in item ccRequest : CruiseControlRequest;
    }

    port def DriverBrakeActuationPort {
        doc
        /* What: Context-level mechanical interface from `driver` to the external `brake` system.
         * Role: Models driver brake-pedal input preceding `BrakePedalPosition` in `UC2` (`overrideTorqueOnBrake`).
         * Limitations: External to the EGAS SoI boundary; hydraulic braking mechanics are out of scope.
         */
        in item actuation : DriverBrakeActuation;
    }

    port def BrakeInputPort {
        doc
        /* What: Boundary port receiving redundant brake pressure and switch signals (`BrakePedalPosition`) from `brake` into `ecu`.
         * Role: Triggers brake override (`UC2`, `Shr-05`) and brake-switch fault detection (`SYSR-18`).
         * Limitations: Logical interface; discrete stop-light vs. brake-test wiring redundancy is abstracted.
         */
        in item brakePosition : BrakePedalPosition;
    }

    port def SensorInputPort {
        doc
        /* What: Boundary port receiving physical engine sensor data (`engineSpeed`, `intakeAirMassFlow`) from `engine` into `ecu`.
         * Role: Feeds independent L2 actual-torque estimation, TPS plausibility, and fuel/air control.
         * Limitations: Groups multiple torque-affecting engine sensors into a single logical port.
         */
        in item engineSensor : EngineSensorData;
    }

    port def TorqueInterventionPort {
        doc
        /* What: Boundary port receiving E2E-protected `TorqueInterventionRequest` messages from external ECUs (TCU, ESP, AC) into `ecu`.
         * Role: Supports nominal torque reduction (`UC3`) and safety fault inhibition (`UC4`, `SM-04`).
         * Limitations: Deployed onto `vehicleCanBus` in TV; bus arbitration and frame filtering are modeled in `04_Physical`.
         */
        in item torqueRequest : TorqueInterventionRequest;
    }

    port def AirIntakePort {
        doc
        /* What: Boundary port outputting regulated `IntakeAirFlow` from `throttleValve` to `engine`.
         * Role: Air-path propulsion output observed at the EGAS system boundary.
         * Limitations: Physical manifold pressure and air-fuel stoichiometry are outside the port contract.
         */
        out item airFlow : IntakeAirFlow;
    }

    port def FuelCommandPort {
        doc
        /* What: Boundary port outputting `FuelIgnitionCommand` from `ecu` to `fuelSystem`.
         * Role: Carries nominal injection/ignition commands as well as Stage 2 ICO and Stage 3 FullCutOff deactivation.
         * Limitations: Abstracts multi-cylinder injector driver channels into one logical port.
         */
        out item fuelCommand : FuelIgnitionCommand;
    }

    port def DashboardPort {
        doc
        /* What: Boundary port outputting optical `DashboardWarning` signals from `ecu` to `dashboard` HMI (EGAS_e52).
         * Role: Ensures driver notification during safe-state transitions (`UC_Common`, `SYSR-03`).
         * Limitations: Logical boolean warning interface; CAN cluster message formatting is abstracted.
         */
        out item warning : DashboardWarning;
    }

    // Top-level Vehicle States (SafeState imported from FunctionalSafetySemanticLibrary::Types)
    state def OffState {
        doc
        /* What: Top-level vehicle/EGAS inactive state (ignition off, engine stopped).
         * Role: Initial and ignition-off termination state of `EgasBehavior`.
         */
    }
    state def DrivingState {
        doc
        /* What: Top-level nominal operational state covering fault-free driver demand, external torque reduction, and brake override.
         * Role: Expected operating state for `UC1`–`UC3` and `VER-NOM-01`.
         */
    }
    state def TorqueLimited :> SafeState {
        doc
        /* What: Stage 1 ISO 26262 Safe State (`SafeState` specialization) providing controllable limp-home or torque-limited propulsion.
         * Role: Target safe state for `SM-01`, `SM-02`, and `SM-04` (`limpHomeTorqueLimit`).
         */
    }
    state def FuelCutOff :> SafeState {
        doc
        /* What: Stage 2 ISO 26262 Safe State (`SafeState` specialization) cutting off fuel injection (irreversible ICO) when air-path control is lost.
         * Role: Target safe state for `SM-03` (`FSR-05`, `SYSR-09`) with throttle actuator de-energized.
         */
    }
    state def FullCutOff :> SafeState {
        doc
        /* What: Stage 3 ISO 26262 Safe State (`SafeState` specialization) enforcing independent hardware power-output-stage shut-off and engine stop/lockout.
         * Role: Target safe state for `SM-05` (`FSR-07`, `SYSR-04`) driven by independent L3 controller monitoring.
         */
    }

    // System Context Usage (EGAS-System + External Environment, EGAS v6.0 Fig 1)
    part egasContext {
        doc
        /* What: Operational system context aligned with EGAS v6.0 Fig 1, connecting the EGAS System of Interest (`egas`) to 7 external actors via 9 typed context-level item flows.
         * Why: Establishes a single unambiguous boundary shared across Requirements, Functional, and Logical viewpoints.
         * Links: Exposed in `VW-01`; referenced by all RV requirements, scenarios, and `01_Lbb_Logical`.
         * Tooling: Root structural container for `InterconnectionView` (`VW-01`) and System Composer context import.
         * Limitations: Excludes non-runtime actors (diagnostic testers, calibration tools) and ambient environmental disturbances.
         */

        // System of Interest: EGAS-System (EGAS v6.0 Fig 1 dashed boundary)
        part egas {
            doc
            /* What: System of Interest (SoI) matching the EGAS v6.0 Fig 1 dashed boundary, exposing 8 external ports and composed of 3 internal subsystems (`accelerationPedal`, `ecu`, `throttleValve`) plus observable fault events and `EgasBehavior`.
             * Why: Defines the authoritative black-box boundary and Layer-0 subject for system-level requirements, scenarios, and V&V.
             * Links: Subsetted by `logicalEgasBb` (`01_Lbb_Logical`) and `logicalEgasWb` (`02_Lwb_Logical`); subject of `SG-01`, `Shr-01`–`05`, `SYSR-10/12/14/15`, `UC1`–`UC5`, `val-*`, and `VER-SM01/03/NOM-01`.
             * Tooling: Top-level structural anchor for end-to-end RV→FV→LV→V&V traceability.
             * Limitations: Internal ECU 3-level decomposition (`L1`/`L2`/`L3`) is intentionally deferred to `02_EgasArch_Lwb_Logical`.
             */

            // System Boundary Ports
            port driverPedalInput : DriverPedalActuationPort;
            port cruiseControlInput : CruiseControlPort;
            port brakeInput : BrakeInputPort;
            port sensorInput : SensorInputPort;
            port torqueIntervention : TorqueInterventionPort;
            port airIntake : AirIntakePort;
            port fuelCommand : FuelCommandPort;
            port dashboardOutput : DashboardPort;

            // Internal Subsystems (EGAS_e75~e77)
            part accelerationPedal {
                doc
                /* What: Internal EGAS subsystem (`EGAS_e75`, SReq-01) transducing mechanical driver pedal actuation into redundant dual-channel `PVS1`/`PVS2` signals for the ECU.
                 * Why: Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-01` and `SYSR-16` directly to the pedal sensor assembly.
                 * Links: Subject of `FSR-01` and `SYSR-16`; refined by `LC-PED` (`02_Lwb_Logical`) and deployed to `pedalHw` (`01_Tv_hardware`).
                 * Limitations: Abstracts sensor technology (Hall-effect vs. potentiometer) and mechanical pedal ergonomics.
                 */
                port driverInput : DriverPedalActuationPort;
                port pedalOutput : ~AccelerationInputPort;
            }

            part ecu {
                doc
                /* What: Internal EGAS Engine Control Unit subsystem (`EGAS_e76`, SReq-03–07) performing torque arbitration, diagnostics, and 3-Level Monitoring (L1/L2/L3).
                 * Why: Primary computation and safety-reaction subsystem hosting most technical safety requirements and ECU-scoped verifications.
                 * Links: Subject of `FSR-03`–`07`, ECU-scoped `SYSR`s, and `VER-SM02/04/05`; decomposed into `LC-01`–`06` in `02_Lwb_Logical`.
                 * Limitations: Physical separation between main `mcu`, `l3Asic`, and `powerStage` is deferred to `04_Physical`.
                 */
                port torqueMonitor {
                    doc
                    /* What: Internal ECU observability port exposing `TorqueMonitorStatus` (permissible vs. actual torque and excess flag).
                     * Role: Supports internal monitoring observation and Simulink logging; intentionally not connected to external actors in `egasContext`.
                     */
                    out item monitorStatus : TorqueMonitorStatus;
                }
                port accelerationInput : AccelerationInputPort;
                port throttleControl : ThrottleControlPort;
                port cruiseControlInput : CruiseControlPort;
                port brakeInput : BrakeInputPort;
                port sensorInput : SensorInputPort;
                port torqueIntervention : TorqueInterventionPort;
                port fuelCommand : FuelCommandPort;
                port dashboardOutput : DashboardPort;
            }

            part throttleValve {
                doc
                /* What: Internal EGAS subsystem (`EGAS_e77`, SReq-02) actuating intake airflow per ECU commands and returning redundant dual-channel `TPS1`/`TPS2` feedback.
                 * Why: Isolated as an SoI subsystem because EGAS v6.0 allocates `FSR-02` and `SYSR-17` directly to the throttle valve assembly.
                 * Links: Subject of `FSR-02` and `SYSR-17`; refined by `LC-THR` (`02_Lwb_Logical`) and deployed to `throttleHw` (`01_Tv_hardware`).
                 * Limitations: Mechanical return-spring limp-home dynamics are modeled in `01_Tv_hardware` and external Simulink plant models.
                 */
                port throttleControl : ~ThrottleControlPort;
                port airIntake : AirIntakePort;
            }

            // Boundary Port Delegations
            bind driverPedalInput = accelerationPedal.driverInput;
            bind cruiseControlInput = ecu.cruiseControlInput;
            bind brakeInput = ecu.brakeInput;
            bind sensorInput = ecu.sensorInput;
            bind torqueIntervention = ecu.torqueIntervention;
            bind airIntake = throttleValve.airIntake;
            bind fuelCommand = ecu.fuelCommand;
            bind dashboardOutput = ecu.dashboardOutput;

            // Internal Subsystem Interconnections (Fig 1)
            connect accelerationPedal.pedalOutput to ecu.accelerationInput;
            connect ecu.throttleControl to throttleValve.throttleControl;

            // Observable System Fault / Mode Events
            event occurrence unintendedAcceleration : UnintendedAccelerationEvent;
            event occurrence sensorOrActuatorFault : SensorOrActuatorFaultEvent;
            event occurrence externalRequestFault : ExternalRequestFaultEvent;
            event occurrence controllerFault : ControllerFaultEvent;
            event occurrence interventionReleased : InterventionReleasedEvent;

            exhibit state behavior : EgasBehavior;
        }

        // External Actors / Systems (Outside EGAS-System Boundary, Fig 1)
        part driver : Driver;

        part ccLever [0..1] {
            doc
            /* What: Optional external cruise control lever actor (EGAS v6.0 Fig 1).
             * Role: Supplies `CruiseControlRequest` inputs to `egas.cruiseControlInput` in `UC2` and `UC5`.
             * Limitations: Multiplicity `[0..1]` reflects vehicle variants without cruise control.
             */
            port ccOutput : ~CruiseControlPort;
        }

        part brake {
            doc
            /* What: External vehicle brake system/switch actor converting driver brake actuation into `BrakePedalPosition` (EGAS v6.0 Fig 1).
             * Role: Provides redundant brake-intent signals for `UC2` brake override and `SYSR-18` plausibility checks.
             * Limitations: External to EGAS; hydraulic braking deceleration mechanics are not modeled.
             */
            port driverInput : DriverBrakeActuationPort;
            port brakeOutput : ~BrakeInputPort;
        }

        part externalEcu {
            doc
            /* What: External vehicle ECU actor (e.g., TCU, ESP, AC, ACC) issuing torque intervention requests over CAN (EGAS v6.0 Fig 1).
             * Role: Source of nominal torque reductions (`UC3`) and faulty torque-increasing requests (`UC4`, `FLT-05`).
             * Limitations: Aggregates all requesting vehicle ECUs into a single context actor.
             */
            port requestOutput : ~TorqueInterventionPort;
        }

        part engine {
            doc
            /* What: External combustion engine and torque-affecting sensor actor receiving `IntakeAirFlow` and supplying `EngineSensorData` (EGAS v6.0 Fig 1).
             * Role: Closes the physical air-path plant loop at the EGAS system boundary.
             * Limitations: Thermodynamic combustion dynamics reside in external Simulink plant models.
             */
            port sensorOutput : ~SensorInputPort;
            port airInput : ~AirIntakePort;
        }

        part fuelSystem {
            doc
            /* What: External fuel injection and ignition actuator system receiving `FuelIgnitionCommand` from `ecu` (EGAS v6.0 Fig 1).
             * Role: Executes nominal fuel/ignition delivery as well as Stage 2 ICO and Stage 3 FullCutOff propulsion cut-off.
             * Limitations: Individual fuel injectors and ignition coils are abstracted into one external actor.
             */
            port commandInput : ~FuelCommandPort;
        }

        part dashboard {
            doc
            /* What: External instrument cluster HMI actor displaying optical `DashboardWarning` alerts to the driver (EGAS_e52).
             * Role: Sink for driver fault notification during `UC_Common` safe-state transitions.
             * Limitations: Optical warning only; audible/haptic warnings are not modeled.
             */
            port warningInput : ~DashboardPort;
        }

        // Context-Level Item Flows
        flow of DriverPedalActuation
            from driver.P_pedalActuation.actuation to egas.driverPedalInput.actuation;
        flow of DriverBrakeActuation
            from driver.P_brakeActuation.actuation to brake.driverInput.actuation;
        flow of BrakePedalPosition
            from brake.brakeOutput.brakePosition to egas.brakeInput.brakePosition;
        flow of CruiseControlRequest
            from ccLever.ccOutput.ccRequest to egas.cruiseControlInput.ccRequest;
        flow of TorqueInterventionRequest
            from externalEcu.requestOutput.torqueRequest to egas.torqueIntervention.torqueRequest;
        flow of EngineSensorData
            from engine.sensorOutput.engineSensor to egas.sensorInput.engineSensor;
        flow of IntakeAirFlow from egas.airIntake.airFlow to engine.airInput.airFlow;
        flow of FuelIgnitionCommand
            from egas.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;
        flow of DashboardWarning
            from egas.dashboardOutput.warning to dashboard.warningInput.warning;
    }
} // package EgasArch_Ctx_Context
