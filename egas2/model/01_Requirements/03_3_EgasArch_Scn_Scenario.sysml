package EgasArch_Scn_Scenario {
    private import ScalarValues::*;
    private import Occurrences::Occurrence;
    private import Time::TimeOf;
    private import Functional_Safety_Metadata::*;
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

    // -------------------------------------------------------------------------
    // Constraint Definitions (General Pre/Post/Invariant; FDTI/FRTI/FTTI from library)
    // -------------------------------------------------------------------------
    constraint def Precondition;
    constraint def Postcondition;
    constraint def Invariant;

    // -------------------------------------------------------------------------
    // Use Case Templates (Pure Black-Box System Level)
    // -------------------------------------------------------------------------
    use case def <NominalUC> NominalUseCase {
        doc
        /* Template for nominal black-box operational capabilities of the EGAS system. */
        subject egasSystem :> egasContext.egas;
    }

    // -------------------------------------------------------------------------
    // UC_Common: Safe State Transition & Driver Warning (FRTI Scope)
    // -------------------------------------------------------------------------
    #safeUC use case <UC_Common> transitionToSafeState {
        doc
        /* Reusable black-box safety capability (FRTI scope): upon a confirmed fault,
         * limit or cut off propulsion output at the EGAS boundary ports, optically
         * warn the driver (EGAS_e52, EGAS_e87), and complete transition into the
         * safe state within FRTI.
         * ASIL, FTTI, and FRTI budget are governed by the parent EgasSafetyUseCase.
         */
        subject egasSystem :>> egasContext.egas;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        // Boundary trigger & stage parameters from parent EgasSafetyUseCase (UC4 / UC5)
        in ref faultConfirmed : Occurrence;
        in attribute ucCutOffRequired : Boolean;

        // Black-box milestone marking completion of transition into the safe state
        event occurrence safeStateReached;

        // FRTI: elapsed time from fault confirmation until safe-state transition completes
        out attribute actualFrti : DurationQuantity =
            TimeOf(safeStateReached) - TimeOf(faultConfirmed);

        assert constraint inv_systemOperational : Invariant {
            doc
            /* EGAS power supply and safety reaction paths remain operational. */
            isInState(egasSystem.behavior)
        }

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
    use case <UC1> deliverDriverTorque : NominalUseCase {
        subject :>> egasSystem;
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
    use case <UC2> overrideTorqueOnBrake : NominalUseCase {
        subject :>> egasSystem;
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
    use case <UC3> handleExternalTorqueIntervention : NominalUseCase {
        subject :>> egasSystem;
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
        subject egasSystem :>> egasContext.egas;
        actor externalEcu :> egasContext.externalEcu;
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        :>> asil = sg01Asil;
        :>> ftti = sg01Ftti;
        // Bind :>> fdtiBudget and :>> frtiBudget to approved catalog values when finalized.

        // FDTI measurement: faulty external torque-increasing request arrival -> fault confirmed
        attribute actualFdti : DurationQuantity =
            TimeOf(egasSystem.externalRequestFault) - TimeOf(externalRequestInput.endShot);

        assert constraint inv_systemOperational : Invariant {
            doc
            /* The EGAS system remains operational throughout fault detection and transition. */
            isInState(egasSystem.behavior)
        }

        // 1. Boundary Message (Port-to-Port Item Transfer with Named Payload for Fault Condition)
        message externalRequestInput of faultyRequest : TorqueInterventionRequest
            from externalEcu.requestOutput.torqueRequest
            to egasSystem.torqueIntervention.torqueRequest;

        // 2. Included Safe-State Transition (FRTI Scope -> Stage 1 TorqueLimited)
        include use case enterSafeState :> transitionToSafeState {
            subject :>> egasSystem;
            :>> asil = protectExternalTorqueRequest.asil;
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
        subject egasSystem :>> egasContext.egas;
        actor driver : Driver;
        actor brake :> egasContext.brake;
        actor ccLever :> egasContext.ccLever [0..1];
        actor engine :> egasContext.engine;
        actor fuelSystem :> egasContext.fuelSystem;
        actor dashboard :> egasContext.dashboard;

        :>> asil = sg01Asil;
        :>> ftti = sg01Ftti;
        // Bind :>> fdtiBudget and :>> frtiBudget to approved catalog values when finalized.

        // Black-box observable fault lifecycle events for FDTI measurement
        // (confirmedFault abstracts sensorOrActuatorFault, unintendedAcceleration, or controllerFault)
        event occurrence faultOnset;
        event occurrence confirmedFault;

        attribute actualFdti : DurationQuantity = TimeOf(confirmedFault) - TimeOf(faultOnset);

        assert constraint inv_systemOperational : Invariant {
            doc
            /* The EGAS system remains operational with independent monitoring active. */
            isInState(egasSystem.behavior)
        }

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
            :>> asil = monitorAndProtectTorque.asil;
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
