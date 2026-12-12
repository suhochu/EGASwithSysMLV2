package EgasArch_Scn_Scenario {
    doc
    /* What: Black-box operational and safety use cases (UC_Common, UC1 through UC5) defining
     *       port-to-port boundary interactions, temporal ordering, and formal Assume/Require
     *       timing/state contracts for the EGAS system.
     * Why: Operationalizes Stakeholder Requirements (SHRs) and Functional Safety Requirements
     *      (FSRs) into observable boundary scenarios with explicit Preconditions, Invariants,
     *      Postconditions, and FDTI/FRTI/FTTI timing budgets before internal decomposition.
     * Traceability:
     *   - Upstream: Refines EgasArch_Shr_Requirement (Shr-01..03, Shr-05) and EgasArch_Shr_Fsr
     *               (FSR-01..07); binds actors/ports from EgasArch_Ctx_Context and states from
     *               EgasArch_Beh_Behavior.
     *   - Downstream: Refined into EgasArch_Sysr_Requirement (via #refinement dependencies in 04_1)
     *                 and allocated to functional chains in EgasArch_Fbb_Function / EgasArch_Fwb_Function;
     *                 validated in EgasArch_Validation.
     * Tooling: Uses #nominalUC and #safeUC stereotypes, SysML v2 TimeOf() expressions, and
     *          FdtiConstraint/FrtiConstraint/FttiConstraint blocks for automated timing-budget
     *          reasoning and Simulink/test-scenario generation.
     * Limitations: Captures black-box boundary message ordering only; internal Level 1/2/3
     *              execution concurrency, bus serialization delays, and pending catalog bindings
     *              for UC4/UC5 fdtiBudget and frtiBudget are resolved in lower layers.
     */
    private import ScalarValues::*;
    private import Occurrences::Occurrence;
    private import Time::TimeOf;
    private import FunctionalSafetySemanticLibrary::*;
    private import SystemArchitectureSemanticLibrary::ScenariosAndContracts::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Signals::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Needs_Stakeholder::Driver;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Requirement::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Common_Calc::*;
    private import SI::*;

    // Precondition, Postcondition, Invariant, and #nominalUC are imported from
    // SystemArchitectureSemanticLibrary::ScenariosAndContracts;
    // FDTI/FRTI/FTTI constraints and #safeUC are imported from FunctionalSafetySemanticLibrary.

    // -------------------------------------------------------------------------
    // UC_Common: Safe State Transition & Driver Warning (FRTI Scope)
    // -------------------------------------------------------------------------
    #safeUC use case <UC_Common> transitionToSafeState {
        doc
        /* What: Reusable black-box safety capability (FRTI scope) that limits or cuts off
         *       propulsion output at EGAS boundary ports, triggers optical driver warning
         *       (EGAS_e52, EGAS_e87), and completes safe-state transition within FRTI upon
         *       a confirmed fault.
         * Role: Included by UC4 and UC5 to factor out the common Fault Reaction Time Interval
         *       (FRTI) contract and safe-output synchronization across all safety scenarios.
         * Limitations: FTTI and FRTI budgets are governed by the including parent #safeUC use case;
         *              does not model fault detection (FDTI) or post-fault ignition-cycle reset.
         */
        subject egasSystem :> egasContext.egas;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        // Boundary trigger & stage parameters from parent #safeUC use case (UC4 / UC5)
        in ref faultConfirmed : Occurrence;
        in attribute ucCutOffRequired : Boolean;

        // Black-box milestone marking completion of transition into the safe state
        event occurrence safeStateReached;

        // FRTI: elapsed time from fault confirmation until safe-state transition completes
        out attribute actualFrti : DurationQuantity =
            TimeOf(safeStateReached) - TimeOf(faultConfirmed);

        // 1. Boundary Messages (EGAS Output Ports -> External Actuator & HMI Input Ports)
        message safeAirOutput of IntakeAirFlow
            from egasSystem.airIntake.airFlow to engine.airInput.airFlow;
        message safeFuelOutput of FuelIgnitionCommand
            from egasSystem.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;
        message driverWarningOutput of DashboardWarning
            from egasSystem.dashboardOutput.warning to dashboard.warningInput.warning;

        // 2. Boundary Message Ordering (Fault Confirmation -> Safe-State Outputs -> Safe State Reached)
        fork sendSafeOutputs;
        join safeOutputsSent;

        first faultConfirmed then sendSafeOutputs;
        first sendSafeOutputs then safeAirOutput;
        first sendSafeOutputs then safeFuelOutput;
        first sendSafeOutputs then driverWarningOutput;
        first safeAirOutput then safeOutputsSent;
        first safeFuelOutput then safeOutputsSent;
        first driverWarningOutput then safeOutputsSent;
        first safeOutputsSent then safeStateReached;

        // 3. FRTI Completion Bound (safeStateReached occurs only after safeState entry;
        //    message completion is already enforced by join safeOutputsSent above)
        assert constraint frtiCompletionBound {
            TimeOf(safeStateReached) >= TimeOf(egasSystem.behavior.safeState.start)
        }

        objective reachSafeStateObjective {
            doc
            /* Complete transition to the applicable safe state and warn the driver within FRTI. */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* EGAS power supply and safety reaction paths remain operational. */
                isInState(egasSystem.behavior)
            }
            require constraint post_safeStateReached : Postcondition {
                (ucCutOffRequired implies
                    (isInState(egasSystem.behavior.safeState.fuelCutOff) or
                        isInState(egasSystem.behavior.safeState.fullCutOff))) and
                (not ucCutOffRequired implies
                    isInState(egasSystem.behavior.safeState.torqueLimited))
            }
            require constraint post_frtiWithinBudget : FrtiConstraint {
                in :>> measuredFrti = actualFrti;
                in :>> maxFrti = frtiBudget;
            }
        }
    }

    // -------------------------------------------------------------------------
    // UC1: Deliver Driver Torque (Nominal: normalDriving.driverDemand)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC1> deliverDriverTorque {
        doc
        /* What: Nominal black-box propulsion scenario converting driver accelerator pedal
         *       actuation and engine sensor feedback into air intake and fuel/ignition commands.
         * Role: Operationalizes Shr-01 (steady-state precision) and Shr-03 (pedal response time)
         *       while in normalDriving.driverDemand, bounding output latency by pedalResponseBudget
         *       and steady-state error by steadyStateTrackingLimit.
         * Limitations: Assumes fault-free operation with no concurrent brake override or external
         *              ECU torque intervention; transient torque shaping dynamics are abstracted.
         */
        subject egasSystem :> egasContext.egas;
        actor driver : Driver;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;

        // Externally observable steady-state torque tracking error
        attribute steadyStateTrackingError : PercentQuantity;

        // 1. Boundary Messages (Port-to-Port Item Transfers)
        message pedalInput of DriverPedalActuation
            from driver.P_pedalActuation.actuation to egasSystem.driverPedalInput.actuation;
        message engineSensorInput of EngineSensorData
            from engine.sensorOutput.engineSensor to egasSystem.sensorInput.engineSensor;
        message airFlowOutput of IntakeAirFlow
            from egasSystem.airIntake.airFlow to engine.airInput.airFlow;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;

        // 2. Boundary Message Ordering (Inputs -> Join -> Fork -> Outputs)
        join inputsReceived;
        fork sendOutputs;

        first pedalInput then inputsReceived;
        first engineSensorInput then inputsReceived;
        first inputsReceived then sendOutputs;
        first sendOutputs then airFlowOutput;
        first sendOutputs then fuelCommandOutput;

        objective deliverDriverTorqueObjective {
            doc
            /* Nominal black-box capability: respond to the driver's accelerator pedal
             * input by delivering air and fuel/ignition commands accurately and within
             * the pedal response budget (Shr-01, Shr-03).
             */
            assume constraint pre_drivingMode : Precondition {
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
            require constraint post_nominalDelivery : Postcondition {
                // Note: TimeOf(m.endShot) is equivalent to TimeOf(m) + DurationOf(m)
                TimeOf(airFlowOutput) - TimeOf(pedalInput.endShot) <= pedalResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(pedalInput.endShot) <= pedalResponseBudget and
                steadyStateTrackingError <= steadyStateTrackingLimit
            }
        }

        dependency uc1RefinesShrs
            from deliverDriverTorque
            to SteadyStatePrecisionRequirement, PedalResponseRequirement;
    }

    // -------------------------------------------------------------------------
    // UC2: Override Torque on Brake (Nominal: normalDriving.brakeOverride)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC2> overrideTorqueOnBrake {
        doc
        /* What: Nominal brake-override arbitration scenario giving brake priority whenever
         *       service braking overlaps with driver accelerator or cruise control demand.
         * Role: Operationalizes Shr-05 (BrakeOverrideRequirement), ensuring propulsion outputs
         *       are limited within interventionResponseBudget and control returns to
         *       normalDriving.driverDemand upon intervention release.
         * Limitations: Models nominal brake-priority arbitration only; brake switch or cruise
         *              lever plausibility faults are handled under UC5 / SYSR-18.
         */
        subject egasSystem :> egasContext.egas;
        actor driver : Driver;
        actor ccLever :> egasContext.ccLever [0..1];
        actor brake :> egasContext.brake;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;

        // 1. Boundary Messages (Port-to-Port Item Transfers)
        message pedalInput of DriverPedalActuation
            from driver.P_pedalActuation.actuation to egasSystem.driverPedalInput.actuation;
        message ccRequestInput of CruiseControlRequest
            from ccLever.ccOutput.ccRequest to egasSystem.cruiseControlInput.ccRequest;
        message pressBrakePedal of DriverBrakeActuation
            from driver.P_brakeActuation.actuation to brake.driverInput.actuation;
        message brakeInput of BrakePedalPosition
            from brake.brakeOutput.brakePosition to egasSystem.brakeInput.brakePosition;
        message engineSensorInput of EngineSensorData
            from engine.sensorOutput.engineSensor to egasSystem.sensorInput.engineSensor;

        message airFlowOutput of IntakeAirFlow
            from egasSystem.airIntake.airFlow to engine.airInput.airFlow;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;

        // 2. Boundary Message Ordering (Brake Actuation -> Inputs Join -> Outputs Fork/Join -> Release)
        join inputsReceived;
        fork sendOutputs;
        join outputsSent;

        first pressBrakePedal then brakeInput;
        first pedalInput then inputsReceived;
        first brakeInput then inputsReceived;
        first engineSensorInput then inputsReceived;
        first inputsReceived then sendOutputs;
        first sendOutputs then airFlowOutput;
        first sendOutputs then fuelCommandOutput;
        first airFlowOutput then outputsSent;
        first fuelCommandOutput then outputsSent;
        first outputsSent then egasSystem.interventionReleased;

        objective overrideTorqueOnBrakeObjective {
            doc
            /* Nominal arbitration capability: while the driver requests propulsion by
             * accelerator pedal (or cruise control) and operates the service brake,
             * give brake priority, limit propulsion power within the intervention
             * response budget, and return to driver demand on release (Shr-05).
             */
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_brakeOverrideResponse : Postcondition {
                TimeOf(airFlowOutput) - TimeOf(brakeInput.endShot) <= interventionResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(brakeInput.endShot) <=
                interventionResponseBudget and
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
        }

        dependency uc2RefinesShr05 from overrideTorqueOnBrake to BrakeOverrideRequirement;
    }

    // -------------------------------------------------------------------------
    // UC3: Handle External Torque Intervention (Nominal: normalDriving.externalIntervention)
    // -------------------------------------------------------------------------
    #nominalUC use case <UC3> handleExternalTorqueIntervention {
        doc
        /* What: Nominal external torque-reduction scenario executing valid reduction requests
         *       from external ECUs (e.g., ESP, TCU, AC) and restoring driver demand on release.
         * Role: Operationalizes Shr-02 (TorqueInterventionRequirement) with response latency
         *       bounded by interventionResponseBudget.
         * Limitations: Covers valid torque-reduction requests only; faulty, corrupted, or
         *              missing torque-increasing requests are separated into safety use case UC4.
         */
        subject egasSystem :> egasContext.egas;
        actor externalEcu :> egasContext.externalEcu;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;

        // 1. Boundary Messages (Port-to-Port Item Transfers)
        message externalRequestInput of TorqueInterventionRequest
            from externalEcu.requestOutput.torqueRequest
            to egasSystem.torqueIntervention.torqueRequest;
        message engineSensorInput of EngineSensorData
            from engine.sensorOutput.engineSensor to egasSystem.sensorInput.engineSensor;
        message airFlowOutput of IntakeAirFlow
            from egasSystem.airIntake.airFlow to engine.airInput.airFlow;
        message fuelCommandOutput of FuelIgnitionCommand
            from egasSystem.fuelCommand.fuelCommand to fuelSystem.commandInput.fuelCommand;

        // 2. Boundary Message Ordering (Inputs Join -> Outputs Fork/Join -> Release)
        join inputsReceived;
        fork sendOutputs;
        join outputsSent;

        first externalRequestInput then inputsReceived;
        first engineSensorInput then inputsReceived;
        first inputsReceived then sendOutputs;
        first sendOutputs then airFlowOutput;
        first sendOutputs then fuelCommandOutput;
        first airFlowOutput then outputsSent;
        first fuelCommandOutput then outputsSent;
        first outputsSent then egasSystem.interventionReleased;

        objective handleExternalTorqueInterventionObjective {
            doc
            /* Nominal arbitration capability: upon a valid torque reduction request from
             * an external ECU (e.g., ESP, TCU, AC), reduce air and fuel/ignition commands
             * within the intervention response budget and return to driver demand once
             * released (Shr-02).
             */
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_externalReductionResponse : Postcondition {
                TimeOf(airFlowOutput) - TimeOf(externalRequestInput.endShot) <=
                interventionResponseBudget and
                TimeOf(fuelCommandOutput) - TimeOf(externalRequestInput.endShot) <=
                interventionResponseBudget and
                isInState(egasSystem.behavior.normalDriving.driverDemand)
            }
        }

        dependency uc3RefinesShr02
            from handleExternalTorqueIntervention
            to TorqueInterventionRequirement;
    }

    // -------------------------------------------------------------------------
    // UC4: Protect Against Faulty External Torque Request (Safety: FSR-04)
    // -------------------------------------------------------------------------
    #safeUC use case <UC4> protectExternalTorqueRequest {
        doc
        /* What: Safety scenario detecting a faulty, corrupted, or missing torque-increasing
         *       request from an external ECU within FDTI and delegating Stage 1 safe-state
         *       entry (TorqueLimited) to UC_Common within FTTI (sg01Ftti).
         * Role: Operationalizes FSR-04 (fsr04_ExternalTorqueRequestProtection) and links FDTI
         *       detection latency with UC_Common FRTI reaction latency into an end-to-end FTTI contract.
         * Limitations: fdtiBudget and frtiBudget remain unbound placeholders pending finalized
         *              catalog allocation; assumes the EGAS system itself remains operational.
         */
        subject egasSystem :> egasContext.egas;
        actor externalEcu :> egasContext.externalEcu;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        :>> ftti = sg01Ftti;
        // Bind :>> fdtiBudget and :>> frtiBudget to approved catalog values when finalized.

        // FDTI measurement: faulty external torque-increasing request arrival -> fault confirmed
        attribute actualFdti : DurationQuantity =
            TimeOf(egasSystem.externalRequestFault) - TimeOf(externalRequestInput.endShot);

        // 1. Boundary Message (Port-to-Port Item Transfer with Named Payload for Fault Condition)
        message externalRequestInput of faultyRequest : TorqueInterventionRequest
            from externalEcu.requestOutput.torqueRequest
            to egasSystem.torqueIntervention.torqueRequest;

        // 2. Included Safe-State Transition (FRTI Scope -> Stage 1 TorqueLimited)
        include use case enterSafeState :> transitionToSafeState {
            subject :>> egasSystem;
            :>> ftti = protectExternalTorqueRequest.ftti;
            :>> frtiBudget = protectExternalTorqueRequest.frtiBudget;
            in :>> faultConfirmed = egasSystem.externalRequestFault;
            in :>> ucCutOffRequired = false;
        }

        // 3. Temporal Ordering (Faulty External Request -> Fault Detected/Confirmed -> UC_Common)
        first externalRequestInput then egasSystem.externalRequestFault;
        first egasSystem.externalRequestFault then enterSafeState;

        objective protectExternalTorqueRequestObjective {
            doc
            /* Safety capability (FDTI + Included FRTI -> FTTI): detect a faulty,
             * corrupted, or missing torque-increasing request from an external ECU
             * (transmission path / actuality check) within FDTI, inhibit the request,
             * and transition to safeState.torqueLimited via UC_Common within FTTI (FSR-04).
             */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* The EGAS system remains operational throughout fault detection and transition. */
                isInState(egasSystem.behavior)
            }
            assume constraint pre_normalDriving : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            assume constraint pre_faultyTorqueIncreasingRequest : Precondition {
                doc
                /* External ECU sends a torque-increasing request (requestedTorqueDelta > 0)
                 * with a transmission-path, plausibility, or actuality fault (FSR-04).
                 */
                externalRequestInput.faultyRequest.requestedTorqueDelta > 0 [N * m]
            }
            require constraint post_externalFaultFdti : FdtiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> maxFdti = fdtiBudget;
            }
            require constraint post_externalFaultFtti : FttiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> measuredFrti = enterSafeState.actualFrti;
                in :>> maxFtti = ftti;
            }
            require constraint post_torqueLimitedEntered : Postcondition {
                doc
                /* Faulty external torque-increasing request is inhibited and EGAS enters
                 * Stage 1 safe state (torqueLimited) without delivering unintended torque.
                 */
                isInState(egasSystem.behavior.safeState.torqueLimited)
            }
        }

        dependency uc4RefinesFsr04
            from protectExternalTorqueRequest
            to fsr04_ExternalTorqueRequestProtection;
    }

    // -------------------------------------------------------------------------
    // UC5: Monitor and Protect Against Unintended Acceleration (Safety: FSR-01~03, 05~07)
    // -------------------------------------------------------------------------
    #safeUC use case <UC5> monitorAndProtectTorque {
        doc
        /* What: Core safety monitoring scenario detecting sensor, actuator, torque-excess, or
         *       controller integrity faults within FDTI and delegating safe-state transition
         *       (TorqueLimited, FuelCutOff, or FullCutOff) to UC_Common within FTTI (sg01Ftti).
         * Role: Operationalizes FSR-01..03 and FSR-05..07 as a unified black-box fault-detection
         *       and containment contract spanning Level 2 functional and Level 3 controller monitoring.
         * Limitations: Abstracts specific internal fault triggers into faultOnset/confirmedFault
         *              occurrences; fdtiBudget and frtiBudget await finalized catalog binding.
         */
        subject egasSystem :> egasContext.egas;
        actor driver : Driver;
        actor brake :> egasContext.brake;
        actor ccLever :> egasContext.ccLever [0..1];
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        :>> ftti = sg01Ftti;
        // Bind :>> fdtiBudget and :>> frtiBudget to approved catalog values when finalized.

        // Black-box observable fault lifecycle events for FDTI measurement
        // (confirmedFault abstracts sensorOrActuatorFault, unintendedAcceleration, or controllerFault)
        event occurrence faultOnset;
        event occurrence confirmedFault;

        attribute actualFdti : DurationQuantity = TimeOf(confirmedFault) - TimeOf(faultOnset);

        // 1. Boundary Messages (Port-to-Port Item Transfers)
        message pedalInput of DriverPedalActuation
            from driver.P_pedalActuation.actuation to egasSystem.driverPedalInput.actuation;
        message brakeInput of BrakePedalPosition
            from brake.brakeOutput.brakePosition to egasSystem.brakeInput.brakePosition;
        message ccRequestInput of CruiseControlRequest
            from ccLever.ccOutput.ccRequest to egasSystem.cruiseControlInput.ccRequest;
        message engineSensorInput of EngineSensorData
            from engine.sensorOutput.engineSensor to egasSystem.sensorInput.engineSensor;

        // 2. Included Safe-State Transition (FRTI Scope)
        include use case enterSafeState :> transitionToSafeState {
            subject :>> egasSystem;
            :>> ftti = monitorAndProtectTorque.ftti;
            :>> frtiBudget = monitorAndProtectTorque.frtiBudget;
            in :>> faultConfirmed = monitorAndProtectTorque.confirmedFault;
            in :>> ucCutOffRequired =
                isInState(egasSystem.behavior.safeState.fuelCutOff) or
                isInState(egasSystem.behavior.safeState.fullCutOff);
        }

        // 3. Temporal Ordering (Inputs Join -> Fault Onset -> Fault Confirmed -> UC_Common)
        join inputsReceived;

        first pedalInput then inputsReceived;
        first engineSensorInput then inputsReceived;
        first inputsReceived then faultOnset;
        first faultOnset then confirmedFault;
        first confirmedFault then enterSafeState;

        objective protectAgainstUnintendedAccelerationObjective {
            doc
            /* Core safety capability (FDTI + Included FRTI -> FTTI): prevent unintended
             * vehicle acceleration under sensor, actuator, torque-excess, or controller
             * faults by confirming the fault within FDTI and delegating the safe-state
             * transition to UC_Common (FRTI), so that FDTI + FRTI <= FTTI (FSR-01~03, 05~07).
             */
            assume constraint inv_systemOperational : Invariant {
                doc
                /* The EGAS system remains operational with independent monitoring active. */
                isInState(egasSystem.behavior)
            }
            assume constraint pre_monitoringActive : Precondition {
                isInState(egasSystem.behavior.normalDriving)
            }
            require constraint post_faultDetectionFdti : FdtiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> maxFdti = fdtiBudget;
            }
            require constraint post_safeStateWithinFtti : FttiConstraint {
                in :>> measuredFdti = actualFdti;
                in :>> measuredFrti = enterSafeState.actualFrti;
                in :>> maxFtti = ftti;
            }
            require constraint post_safeStateEntered : Postcondition {
                isInState(egasSystem.behavior.safeState)
            }
        }

        dependency uc5RefinesFsrs
            from monitorAndProtectTorque
            to
                fsr01_PedalSensorPlausibility,
                fsr02_ThrottleSensorPlausibility,
                fsr03_SensorSystemFaultDetection,
                fsr05_ActuatorErrorDetection,
                fsr06_TorqueExcessSafeState,
                fsr07_FunctionControllerMonitoring;
    }
} // package EgasArch_Scn_Scenario
