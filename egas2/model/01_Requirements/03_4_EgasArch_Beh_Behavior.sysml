package EgasArch_Beh_Behavior {
    doc
    /* What: System-level black-box behavioral specification of the EGAS system, defining
     *       observable boundary events, black-box action definitions, the EgasBehavior
     *       mode/safe-state machine, and refinement links back to SHRs and FSRs.
     * Why: Establishes an unambiguous, solution-neutral behavioral contract for nominal
     *      propulsion modes and monotonic safe-state escalation (TorqueLimited -> FuelCutOff
     *      -> FullCutOff) prior to functional and logical decomposition.
     * Traceability:
     *   - Upstream: Refines EgasArch_Shr_Requirement (Shr-01..03, Shr-05) and EgasArch_Shr_Fsr
     *               (FSR-01..07) via #refinement dependencies; uses signals from EgasArch_Common_Signals
     *               and state definitions from EgasArch_Ctx_Context.
     *   - Downstream: Exhibited by egasContext.egas (02_4), queried via isInState() in
     *                 EgasArch_Scn_Scenario (03_3), refined into EgasArch_Sysr_Requirement (04_1),
     *                 and realized by EgasArch_LwB_Logical_Behavior (03_Logical/04).
     * Tooling: Formal state machine and typed occurrence/action definitions enable state-reachability
     *          reasoning, Simulink Stateflow mapping, and requirement-to-behavior coverage audits.
     * Limitations: Represents black-box observable mode transitions only; internal debounce timers,
     *              control-loop sample periods, and Level 1/2/3 software partitioning are abstracted.
     */
    private import ScalarValues::*;
    private import SI::*;
    private import ModelingMetadata::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import EgasArch_Common_Units::PercentQuantity;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;

    // System-Level Observable Events
    occurrence def IgnitionOnEvent {
        doc
        /* What: Observable Terminal 15 (ignition) switch-on event.
         * Role: Triggers transition from off to normalDriving in EgasBehavior.
         * Limitations: Abstracts power-on self-test (POST) and pre-drive readiness checks.
         */
    }
    occurrence def IgnitionOffEvent {
        doc
        /* What: Observable Terminal 15 (ignition) switch-off event (FSR-06).
         * Role: Triggers independent safe engine stop from normalDriving or safeState into off.
         * Limitations: Does not model ECU after-run (NVRAM persistence) timing after engine stop.
         */
    }
    occurrence def UnintendedAccelerationEvent {
        doc
        /* What: Observable onset of impermissible driving torque or unintended acceleration (EGAS SReq-06).
         * Role: Triggers transition from normalDriving into safeState.torqueLimited.
         * Limitations: Abstracts the underlying Level 2 torque comparison and debounce confirmation.
         */
    }
    occurrence def SensorOrActuatorFaultEvent {
        doc
        /* What: Confirmed fault of accelerator pedal, throttle valve, brake sensor, or actuator (EGAS SReq-01~03, 05).
         * Role: Carries cutOffRequired flag to select Stage 1 (torqueLimited) vs. Stage 2 (fuelCutOff)
         *       entry or escalation in EgasBehavior.
         * Limitations: Aggregates heterogeneous sensor and actuator fault classes into a single
         *              black-box event; specific fault codes are modeled in EgasArch_Common_Faults.
         */
        attribute cutOffRequired : Boolean;
    }
    occurrence def ExternalRequestFaultEvent {
        doc
        /* What: Faulty, corrupted, or missing torque-increasing request from an external ECU (EGAS SReq-04).
         * Role: Triggers RejectFaultyExternalRequest and transition from normalDriving to safeState.torqueLimited.
         * Limitations: Does not distinguish CRC, alive-counter, or timeout root causes at this layer.
         */
    }
    occurrence def ControllerFaultEvent {
        doc
        /* What: Confirmed integrity fault of the engine function controller (EGAS SReq-07).
         * Role: Triggers immediate entry or escalation into safeState.fullCutOff from normalDriving,
         *       torqueLimited, or fuelCutOff.
         * Limitations: Abstracts Level 3 Q&A error-counter and watchdog window details (deferred to SYSR-04).
         */
    }
    occurrence def InterventionReleasedEvent {
        doc
        /* What: Observable release of an active external torque reduction or brake override condition.
         * Role: Returns EgasBehavior from externalIntervention or brakeOverride back to driverDemand.
         * Limitations: Assumes no concurrent safety fault is active; ramp-out comfort shaping is omitted.
         */
    }

    // Externally Observable Black-Box Actions
    action def DeliverRequestedPropulsion {
        doc
        /* What: Black-box propulsion action converting driver pedal actuation and engine sensor
         *       feedback into air flow, fuel/ignition commands, and observable tracking error.
         * Role: Executed continuously in normalDriving.driverDemand; refines Shr-01 and Shr-03.
         * Limitations: Abstracts internal air-path/fuel-path control laws and closed-loop dynamics.
         */
        in driverActuation : DriverPedalActuation;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
        out trackingError : PercentQuantity;
    }

    action def DetectAndConfirmFault {
        doc
        /* What: Black-box fault detection and confirmation action across pedal, engine, brake,
         *       and cruise control inputs (FDTI scope; FSR-01~03, 05~07).
         * Role: Captures observable fault-confirmation capability refining detection-oriented FSRs.
         * Limitations: Does not partition detection logic between Level 2 software and Level 3 hardware.
         */
        in driverActuation : DriverPedalActuation;
        in engineSensor : EngineSensorData;
        in brakePosition : BrakePedalPosition [0..1];
        in ccRequest : CruiseControlRequest [0..1];
        out faultConfirmed : Boolean;
    }

    action def ApplyBrakeOverride {
        doc
        /* What: Black-box arbitration action limiting propulsion power to a controllable maximum
         *       whenever service brake and propulsion demand overlap (Shr-05, EGAS 10.1.2.4).
         * Role: Executed in normalDriving.brakeOverride; refines BrakeOverrideRequirement.
         * Limitations: Omits vehicle-speed threshold and pedal-application hysteresis tuning parameters.
         */
        in driverActuation : DriverPedalActuation;
        in ccRequest : CruiseControlRequest [0..1];
        in brakePosition : BrakePedalPosition;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def ApplyExternalTorqueReduction {
        doc
        /* What: Black-box action reducing air and fuel/ignition commands in response to a valid
         *       external ECU torque-reduction request (Shr-02).
         * Role: Executed in normalDriving.externalIntervention; refines TorqueInterventionRequirement.
         * Limitations: Covers torque-reduction requests only; torque-increasing requests are excluded.
         */
        in externalRequest : TorqueInterventionRequest;
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def RejectFaultyExternalRequest {
        doc
        /* What: Black-box safety action inhibiting a faulty or missing external torque-increasing
         *       request (EGAS SReq-04).
         * Role: Executed as a transition effect on enterTorqueLimitedByExternalFault; refines FSR-04.
         * Limitations: Abstracts bus-level frame discarding and DTC logging behavior.
         */
        in externalRequest : TorqueInterventionRequest;
    }

    action def LimitPropulsionPower {
        doc
        /* What: Stage 1 safe-state action (TorqueLimited) capping vehicle propulsion output to
         *       limp-home or idle demand.
         * Role: Executed in safeState.torqueLimited; refines FSR-03 and FSR-06.
         * Limitations: Does not detail throttle-angle vs. fuel-trim torque-limiting strategies.
         */
        in engineSensor : EngineSensorData;
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def CutOffPropulsion {
        doc
        /* What: Stage 2/3 safe-state action (FuelCutOff / FullCutOff) cutting off fuel injection
         *       (ICO) or switching off actuator power stages.
         * Role: Executed in safeState.fuelCutOff and safeState.fullCutOff; refines FSR-05, FSR-06, FSR-07.
         * Limitations: Shares one black-box action signature across Stage 2 (software ICO) and
         *              Stage 3 (hardware power-stage shut-off); physical paths diverge in 03_Logical/04_Physical.
         */
        out airFlow : IntakeAirFlow;
        out fuelCommand : FuelIgnitionCommand;
    }

    action def WarnDriver {
        doc
        /* What: Black-box HMI action raising an optical warning on the dashboard upon fault
         *       reaction (EGAS_e52; invoked by UC_Common).
         * Role: Refines the driver-notification aspect of FSR-06 (fsr06_TorqueExcessSafeState).
         * Limitations: Models optical warning output only; acoustic alerts or text messages are out of scope.
         */
        out warning : DashboardWarning;
    }

    // System-Level Black-Box State Machine
    state def EgasBehavior {
        doc
        /* What: System-level black-box state machine of the EGAS system spanning off,
         *       normalDriving (driverDemand, externalIntervention, brakeOverride), and
         *       monotonically escalating safeState (torqueLimited -> fuelCutOff -> fullCutOff).
         * Role: Single authoritative behavioral reference queried by UC_Common and UC1..UC5
         *       via isInState() and refined into all runtime SHRs, FSRs, and SYSRs.
         * Limitations: Prohibits recovery from safeState back to normalDriving without an
         *              ignition-off cycle (IgnitionOffEvent -> off), enforcing fail-safe latching
         *              at the black-box level; finer diagnostic healing is excluded.
         */
        entry;
        then off;

        state off : OffState {
            doc
            /* What: Ignition-off / engine-stopped quiescent state.
             * Role: Initial state and safe stop target reachable from normalDriving or safeState
             *       on IgnitionOffEvent.
             * Limitations: Abstracts ECU sleep/wake-up and post-drive memory commit phases.
             */
        }

        state normalDriving : DrivingState {
            doc
            /* What: Composite nominal operating state serving driver demand, nominal external
             *       ECU torque reductions, and brake-override arbitration.
             * Role: Encapsulates all fault-free driving sub-modes; any confirmed safety fault
             *       preempts all sub-states uniformly via outgoing transitions to safeState.
             * Limitations: Models mutually exclusive sub-states rather than simultaneous partial
             *              blending of external intervention and brake override.
             */
            entry;
            then driverDemand;

            state driverDemand {
                do action deliver : DeliverRequestedPropulsion;
            }

            state externalIntervention {
                do action reduce : ApplyExternalTorqueReduction;
            }

            state brakeOverride {
                do action overrideOnBrake : ApplyBrakeOverride;
            }

            transition enterInterventionByEcu
                first driverDemand
                accept req : TorqueInterventionRequest
                if req.requestedTorqueDelta < 0 [N * m] then externalIntervention;

            transition enterOverrideByBrakeFromDriver
                first driverDemand
                accept brake : BrakePedalPosition
                if brake.stopLightSwitchActive or brake.brakeTestSwitchActive then brakeOverride;

            transition enterOverrideByBrakeFromIntervention
                first externalIntervention
                accept brake : BrakePedalPosition
                if brake.stopLightSwitchActive or brake.brakeTestSwitchActive then brakeOverride;

            transition returnFromIntervention
                first externalIntervention accept rel : InterventionReleasedEvent then driverDemand;

            transition returnFromBrakeOverride
                first brakeOverride accept rel : InterventionReleasedEvent then driverDemand;
        }

        state safeState : SafeState {
            doc
            /* What: Composite fault-containment state holding the vehicle in a controllable
             *       safe state across three monotonically escalating stages (torqueLimited,
             *       fuelCutOff, fullCutOff).
             * Role: Ensures fail-safe latching and monotonic escalation upon severe or
             *       secondary faults; driver optical warning is coordinated by UC_Common.
             * Limitations: Does not permit de-escalation to a lower safe state or return to
             *              normalDriving within the same ignition cycle.
             */

            state torqueLimited : TorqueLimited {
                do action limitPower : LimitPropulsionPower;
            }
            state fuelCutOff : FuelCutOff {
                do action cutOffFuel : CutOffPropulsion;
            }
            state fullCutOff : FullCutOff {
                do action shutOffPower : CutOffPropulsion;
            }

            transition escalateToFuelCutOff
                first torqueLimited
                accept ev : SensorOrActuatorFaultEvent
                if ev.cutOffRequired then fuelCutOff;

            transition escalateTorqueLimitedToFullCutOff
                first torqueLimited accept ev : ControllerFaultEvent then fullCutOff;

            transition escalateToFullCutOff
                first fuelCutOff accept ev : ControllerFaultEvent then fullCutOff;
        }

        // Ignition On / Off transitions
        transition startDriving first off accept ev : IgnitionOnEvent then normalDriving;

        transition stopFromNormalDriving first normalDriving accept ev : IgnitionOffEvent then off;

        transition stopFromSafeState first safeState accept ev : IgnitionOffEvent then off;

        // Transitions from normalDriving (covers driverDemand, externalIntervention, and brakeOverride) to SafeState
        transition enterTorqueLimitedByExcess
            first normalDriving
            accept ev : UnintendedAccelerationEvent
            then safeState.torqueLimited;

        transition enterTorqueLimitedByExternalFault
            first normalDriving
            accept ev : ExternalRequestFaultEvent
            do action rejectExternal : RejectFaultyExternalRequest
            then safeState.torqueLimited;

        transition enterTorqueLimitedBySensorFault
            first normalDriving
            accept ev : SensorOrActuatorFaultEvent
            if not ev.cutOffRequired then safeState.torqueLimited;

        transition enterFuelCutOffByActuatorFault
            first normalDriving
            accept ev : SensorOrActuatorFaultEvent
            if ev.cutOffRequired then safeState.fuelCutOff;

        transition enterFullCutOffByControllerFault
            first normalDriving accept ev : ControllerFaultEvent then safeState.fullCutOff;
    }

    state l2Behavior : EgasBehavior;

    // Refinement Traceability: Behavior -> Runtime SHRs & All FSRs
    #refinement dependency behaviorRefinesRuntimeShrs
        from EgasBehavior
        to
            SteadyStatePrecisionRequirement,
            PedalResponseRequirement,
            TorqueInterventionRequirement,
            BrakeOverrideRequirement;

    #refinement dependency behaviorRefinesAllFsrs
        from EgasBehavior
        to
            fsr01_PedalSensorPlausibility,
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            fsr04_ExternalTorqueRequestProtection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;

    // Action-level fine-grained refinement links
    #refinement dependency deliverRefinesPrecisionShr
        from DeliverRequestedPropulsion
        to SteadyStatePrecisionRequirement;
    #refinement dependency deliverRefinesResponseShr
        from DeliverRequestedPropulsion
        to PedalResponseRequirement;
    #refinement dependency reductionRefinesInterventionShr
        from ApplyExternalTorqueReduction
        to TorqueInterventionRequirement;
    #refinement dependency brakeOverrideRefinesShr05
        from ApplyBrakeOverride
        to BrakeOverrideRequirement;
    #refinement dependency detectFaultRefinesDetectionFsrs
        from DetectAndConfirmFault
        to
            fsr01_PedalSensorPlausibility,
            fsr02_ThrottleSensorPlausibility,
            fsr03_SensorSystemFaultDetection,
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;
    #refinement dependency rejectExternalRefinesFsr04
        from RejectFaultyExternalRequest
        to fsr04_ExternalTorqueRequestProtection;
    #refinement dependency limitPowerRefinesFsr03AndFsr06
        from LimitPropulsionPower
        to fsr03_SensorSystemFaultDetection, fsr06_TorqueExcessSafeState;
    #refinement dependency cutOffRefinesFsr05Fsr06Fsr07
        from CutOffPropulsion
        to
            fsr05_ActuatorErrorDetection,
            fsr06_TorqueExcessSafeState,
            fsr07_FunctionControllerMonitoring;
    #refinement dependency warnDriverRefinesFsr06 from WarnDriver to fsr06_TorqueExcessSafeState;
} // package EgasArch_Beh_Behavior
