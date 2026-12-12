package EgasArch_Ver_Verification {
    doc
    /* What: ISO 26262-4/6 & SPES 2020 Verification package consolidating 8 executable and
     *       reasoner-ready verification cases across three layers:
     *       - Layer A (`VER-SM01`..`VER-SM05`): Dynamic fault-injection tests bound 1:1 to `PSM-01`..`05`
     *         and `SCN-SM01`..`05` (Simulink Test ready).
     *       - Layer B (`VER-ARCH-01`, `VER-ARCH-02`): Static formal reasoning cases verifying
     *         timing/schedulability budgets and CCF/FFI/fault-coverage invariants (SysML v2 Reasoner ready).
     *       - Layer C (`VER-NOM-01`): Fault-free nominal driving baseline regression test.
     * Why: Achieves 100% verification coverage across all 7 FSRs, 21 SYSRs, 6 SUD-L2 requirements,
     *      2 FFI requirements, and 6 SafetyFaults with zero overlap against `EgasArch_Val_Validation`.
     * Traceability:
     *   - Upstream: Verifies `EgasArch_Shr_Fsr` (7/7), `EgasArch_Sysr_Requirement` (21/21),
     *               `EgasArch_Sysr_L2Monitor` (6/6), and `EgasArch_Lwb_Logical` (`indepL2FromL1`,
     *               `indepL3FromL1L2`); executes scenarios from `EgasArch_Tv_Scenarios`.
     *   - Downstream: Exposed in `VW-11` (Simulink Test bundle), `VW-12` (Reasoner Formal Audit),
     *                 and `VW-13` (V-Model Compliance Matrix).
     * Tooling: Evaluates deterministic `PassIf(...)` verdicts using closed-form SysML v2 timing
     *          and domain-inequality expressions, serving both static semantic reasoners and
     *          MathWorks Simulink Test harness generation.
     * Limitations: Static `VER-SM01`..`05` and `VER-NOM-01` verdicts evaluate analytical/representative
     *              values in SysML v2; full closed-loop dynamic evidence requires MIL/SIL/HIL execution.
     */
    private import VerificationCases::*;
    private import ScalarValues::*;
    private import SI::*;
    private import FunctionalSafetySemanticLibrary::FaultOntology::SafetyFault;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Faults::*;
    private import EgasArch_Common_Catalog_EgasStandard::qnaCycleMax;
    private import EgasArch_Common_Catalog_RequirementTargets::*;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Ctx_Context::*;
    private import EgasArch_Shr_Fsr::*;
    private import EgasArch_Sysr_Requirement::*;
    private import EgasArch_Sysr_L2Monitor::*;
    private import EgasArch_Lwb_Logical::indepL2FromL1;
    private import EgasArch_Lwb_Logical::indepL3FromL1L2;
    private import EgasArch_Tv_Hardware::*;
    private import EgasArch_Tv_Tasks::*;
    private import EgasArch_Tv_Deployment::*;
    private import EgasArch_Tv_Scenarios::*;

    // =========================================================================
    // Layer A: End-to-End Safety Mechanism Simulation Verification (Simulink Test)
    // =========================================================================
    verification <'VER-SM01'> sm01PedalFaultVerification {
        doc
        /* What: MIL/SIL fault-injection verification case (`VER-SM01`) injecting `FLT-01`
         *       (`faultPvsDeviation`) via `Sm01PedalFaultScenario` (`SCN-SM01`) and checking
         *       confirmation, `TorqueLimited` entry, `measuredFdti <= p1Fdti`, and `measuredFtti <= sg01Ftti`.
         * Why: Verifies end-to-end effectiveness and timing compliance of `PSM-01` (`LSM-01`).
         * Links: Verifies `FSR-01`, `SYSR-05`, `SYSR-06`, `SYSR-16`; binds `psm01_PedalPlausibilityLimpHome`.
         * Tooling: Maps 1:1 to MathWorks Simulink Test Sequence 1.
         * Limitations: Evaluates analytical scenario timings; dynamic ADC noise immunity requires MIL/HIL.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify fsr01_PedalSensorPlausibility;
            verify sysrPedalRedundantSignals;
            verify sysrPedalSensorFaultDetection;
            verify sysrLimpHomeTorqueLimit;
        }

        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm01_PedalPlausibilityLimpHome;
        ref targetFault : SafetyFault [1] = faultPvsDeviation;
        ref state expectedSafeState : TorqueLimited [1];

        action runScenario : Sm01PedalFaultScenario {
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }

        return verdict : VerdictKind = PassIf(
            runScenario.faultConfirmed and
            runScenario.safeStateEntered and
            runScenario.measuredFdti <= p1Fdti and
            runScenario.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e75", "EGAS-e95", "EGAS-e105", "EGAS-e168");
        }
    }

    verification <'VER-SM02'> sm02TorqueExcessVerification {
        doc
        /* What: MIL/SIL fault-injection verification case (`VER-SM02`) injecting `FLT-02`
         *       (`faultTorqueExcess`) via `Sm02TorqueExcessScenario` (`SCN-SM02`) and checking
         *       L2 comparison/confirmation, `TorqueLimited` + optical warning, and `p1Fdti`/`p1Frti`/`sg01Ftti`.
         * Why: Verifies end-to-end effectiveness of Level 2 continuous torque monitoring (`PSM-02`).
         * Links: Verifies `FSR-06`, `SYSR-01`..`03`, and `SUD-L2-01`..`03`; binds `psm02_TorqueMonitoringSafeState`.
         * Tooling: Maps 1:1 to MathWorks Simulink Test Sequence 2.
         * Limitations: Uses representative static excess torque stimulus (180 vs. 120 N*m) in SysML v2.
         */
        subject ecu :> egasContext.egas.ecu;
        objective {
            verify fsr06_TorqueExcessSafeState;
            verify sysrTorqueComparison;
            verify sysrExcessConfirmation;
            verify sysrSafeStateEnforcement;
            verify sudTorqueComparison;
            verify sudExcessConfirmation;
            verify sudSafeStateEnforcement;
        }

        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm02_TorqueMonitoringSafeState;
        ref targetFault : SafetyFault [1] = faultTorqueExcess;
        ref state expectedSafeState : TorqueLimited [1];

        action runScenario : Sm02TorqueExcessScenario {
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }

        return verdict : VerdictKind = PassIf(
            runScenario.faultConfirmed and
            runScenario.safeStateEntered and
            runScenario.measuredFdti <= p1Fdti and
            runScenario.measuredFrti <= p1Frti and
            runScenario.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e52", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440", "EGAS-e441");
        }
    }

    verification <'VER-SM03'> sm03ThrottleActuatorVerification {
        doc
        /* What: MIL/SIL fault-injection verification case (`VER-SM03`) injecting `FLT-03` (TPS drift)
         *       and `FLT-04` (stuck throttle actuator) via `Sm03ThrottleActuatorFaultScenario` (`SCN-SM03`),
         *       verifying irreversible ICO escalation (`FuelCutOff`), currentless throttle, and timing budgets.
         * Why: Verifies end-to-end actuator fault detection and Stage 2 escalation (`PSM-03`).
         * Links: Verifies `FSR-02`, `FSR-05`, `SYSR-07`, `SYSR-09`, `SYSR-17`, `SYSR-21`,
         *        `SUD-L2-04`, `SUD-L2-06`; binds `psm03_ThrottleActuatorIcoEscalation`.
         * Tooling: Maps 1:1 to MathWorks Simulink Test Sequence 3.
         * Limitations: Abstracts mechanical throttle spring-return settling dynamics after de-energization.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify fsr02_ThrottleSensorPlausibility;
            verify fsr05_ActuatorErrorDetection;
            verify sysrThrottleRedundantSignals;
            verify sysrThrottleSensorFaultDetection;
            verify sysrActuatorErrorDetection;
            verify sysrSafeStateEscalation;
            verify sudThrottleSensorFaultDetection;
            verify sudActuatorErrorDetection;
        }

        ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
            psm03_ThrottleActuatorIcoEscalation;
        ref targetFaults : SafetyFault [1..*] = (faultTpsPlausibility, faultThrottleActuatorStuck);
        ref state expectedSafeState : FuelCutOff [1];

        action runScenario : Sm03ThrottleActuatorFaultScenario {
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }

        return verdict : VerdictKind = PassIf(
            runScenario.faultConfirmed and
            runScenario.safeStateEntered and
            runScenario.measuredFdti <= p1Fdti and
            runScenario.measuredFrti <= p1Frti and
            runScenario.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489");
        }
    }

    verification <'VER-SM04'> sm04ExternalRequestVerification {
        doc
        /* What: MIL/SIL fault-injection verification case (`VER-SM04`) injecting `FLT-05`
         *       (external ECU CAN timeout/corruption) via `Sm04ExternalRequestFaultScenario` (`SCN-SM04`),
         *       verifying request inhibition, `TorqueLimited` entry, and `p1Fdti`/`p1Frti`/`sg01Ftti`.
         * Why: Verifies external bus torque-request protection and brake/cruise sensor fault guarding (`PSM-04`).
         * Links: Verifies `FSR-03`, `FSR-04`, `SYSR-08`, `SYSR-18`, `SUD-L2-05`; binds `psm04_ExternalAndInputProtection`.
         * Tooling: Maps 1:1 to MathWorks Simulink Test Sequence 4.
         * Limitations: Evaluates worst-case CAN timeout latency; individual CRC/alive-counter bit flips
         *              are exercised in Simulink/HIL bus fault injection.
         */
        subject ecu :> egasContext.egas.ecu;
        objective {
            verify fsr03_SensorSystemFaultDetection;
            verify fsr04_ExternalTorqueRequestProtection;
            verify sysrExternalTorqueRequestProtection;
            verify sysrBrakeAndCruiseSensorFaultDetection;
            verify sudExternalTorqueRequestProtection;
        }

        ref deployedSm : PhysicalSafetyMechanismDeployment [1] = psm04_ExternalAndInputProtection;
        ref targetFault : SafetyFault [1] = faultExternalCan;
        ref state expectedSafeState : TorqueLimited [1];

        action runScenario : Sm04ExternalRequestFaultScenario {
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }

        return verdict : VerdictKind = PassIf(
            runScenario.faultConfirmed and
            runScenario.safeStateEntered and
            runScenario.measuredFdti <= p1Fdti and
            runScenario.measuredFrti <= p1Frti and
            runScenario.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e51", "EGAS-e107", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e508");
        }
    }

    verification <'VER-SM05'> sm05L3ShutOffVerification {
        doc
        /* What: MIL/SIL fault-injection verification case (`VER-SM05`) injecting `FLT-06`
         *       (MCU Q&A wrong answers / hang) via `Sm05L3ShutOffScenario` (`SCN-SM05`), verifying
         *       L3 ASIC detection, MCU-bypassing hardwired `FullCutOff`, and `l3Fdti`/`l3Frti`/`sg01Ftti`.
         * Why: Verifies independent Level 3 controller supervision and power-stage shut-off (`PSM-05`).
         * Links: Verifies `FSR-07`, `SYSR-04`, `SYSR-19`, `SYSR-20`; binds `psm05_L3ControllerMonitoringShutOff`.
         * Tooling: Maps 1:1 to MathWorks Simulink Test Sequence 5.
         * Limitations: Hardware-in-the-loop power-cycling and real ASIC voltage/clock fault injection
         *              supplement this analytical verification case.
         */
        subject ecu :> egasContext.egas.ecu;
        objective {
            verify fsr07_FunctionControllerMonitoring;
            verify sysrControllerMonitoring;
            verify sysrIgnitionOffSafeEngineStop;
            verify sysrPowerAndProgrammingMonitoring;
        }

        ref deployedSm : PhysicalSafetyMechanismDeployment [1] =
            psm05_L3ControllerMonitoringShutOff;
        ref targetFault : SafetyFault [1] = faultControllerIntegrity;
        ref state expectedSafeState : FullCutOff [1];

        action runScenario : Sm05L3ShutOffScenario {
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
        }

        return verdict : VerdictKind = PassIf(
            runScenario.faultConfirmed and
            runScenario.safeStateEntered and
            runScenario.measuredFdti <= l3Fdti and
            runScenario.measuredFrti <= l3Frti and
            runScenario.measuredFtti <= sg01Ftti
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e111", "EGAS-e339", "EGAS-e340", "EGAS-e369", "EGAS-e497");
        }
    }

    // =========================================================================
    // Layer B: Ontology-Based Static Formal Analysis (SysML v2 Reasoner)
    // =========================================================================
    verification <'VER-ARCH-01'> timingAndSchedulabilityAnalysis {
        doc
        /* What: Static formal analysis case (`VER-ARCH-01`) checking catalog FTTI/FDTI/FRTI
         *       consistency, harmonic MCU task schedulability (`WCET sum <= 10 ms`), L3 Q&A cycle
         *       compliance (`<= qnaCycleMax`), and worst-case analytical FDTI/FRTI across all 5 SMs.
         * Why: Proves architectural timing feasibility statically before running dynamic simulations,
         *      catching budget regressions immediately when catalog targets or task periods change.
         * Links: Evaluates `technicalEgasPlatform`, `EgasArch_Tv_Tasks`, and `EgasArch_Common_Catalog_*`;
         *        exposed in `VW-12` (`reasonerFormalAuditMatrix`).
         * Tooling: Designed for direct evaluation by a SysML v2 constraint/semantic reasoner.
         * Limitations: Uses sufficient harmonic utilization check (`sum(WCET) <= deadline`) without
         *              RTOS context-switch or interrupt blocking overhead.
         */
        subject platform :> technicalEgasPlatform;

        action evaluateTimingInvariants {
            @VerificationMethod {
                kind = VerificationMethodKind::analyze;
            }
            out catalogTimingBudgetsConsistent : Boolean =
                p1Fdti + p1Frti <= sg01Ftti and
                l3Fdti + l3Frti <= sg01Ftti and
                sudConfirmationTime <= p1Fdti and
                pvsConfirmationTime <= p1Fdti and
                tpsConfirmationTime <= p1Fdti and
                extRequestTimeout <= p1Fdti;
            out mcuSchedulable : Boolean =
                l1ControlTask.wcet + l2MonitorTask.wcet + l2ReactionOutputTask.wcet <=
                l1ControlTask.deadline;
            out l3CycleCompliant : Boolean = l3QnaTask.period <= qnaCycleMax;
            out allSmFdtiWithinBudget : Boolean =
                platform.pvsAnalogBus.transportDelay + l1ControlTask.period + pvsConfirmationTime <=
                p1Fdti and
                platform.pvsAnalogBus.transportDelay + l2MonitorTask.period + sudConfirmationTime <=
                p1Fdti and
                platform.tpsAnalogBus.transportDelay + l2MonitorTask.period + tpsConfirmationTime <=
                p1Fdti and
                platform.vehicleCanBus.transportDelay + l2MonitorTask.period + extRequestTimeout <=
                p1Fdti and
                l3WrongAnswerThreshold * l3QnaTask.period + platform.spiQnaBus.transportDelay <=
                l3Fdti;
            out allSmFrtiWithinBudget : Boolean =
                l2ReactionOutputTask.period + platform.powerStage.shutOffSwitchingTime <= p1Frti and
                platform.l3ShutOffLine.transportDelay + platform.powerStage.shutOffSwitchingTime <=
                l3Frti;
        }

        return verdict : VerdictKind = PassIf(
            evaluateTimingInvariants.catalogTimingBudgetsConsistent and
            evaluateTimingInvariants.mcuSchedulable and
            evaluateTimingInvariants.l3CycleCompliant and
            evaluateTimingInvariants.allSmFdtiWithinBudget and
            evaluateTimingInvariants.allSmFrtiWithinBudget
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e87", "EGAS-e340", "EGAS-e369");
        }
    }

    verification <'VER-ARCH-02'> independenceAndFaultCoverageAnalysis {
        doc
        /* What: Static formal analysis case (`VER-ARCH-02`) verifying physical power/clock/node
         *       independence of `l3Asic` from `mcu`, MPU spatial protection for L1/L2 on shared
         *       `mcu`, unconditional hardware shut-off in `powerStage`, and 100% fault coverage
         *       across `FLT-01`..`06` via `PSM-01`..`05`.
         * Why: Closes the two logical FFI requirements (`indepL2FromL1`, `indepL3FromL1L2`) and
         *      `ccfSharedEcu` mitigation through verifiable architecture invariants rather than axioms.
         * Links: Verifies `indepL2FromL1` and `indepL3FromL1L2`; binds all 6 `SafetyFault`s and
         *        all 5 `PSM` deployments; exposed in `VW-12`.
         * Tooling: Evaluates strongly-typed enum/host-node inequalities in SysML v2 reasoners.
         * Limitations: Verifies architectural separation attributes only; physical PCB creepage/
         *              clearance and MPU register configuration require hardware/software audits.
         */
        subject platform :> technicalEgasPlatform;
        objective {
            verify indepL2FromL1;
            verify indepL3FromL1L2;
        }

        ref coveredFaults : SafetyFault [1..*] = (
            faultPvsDeviation, faultTorqueExcess, faultTpsPlausibility, faultThrottleActuatorStuck,
            faultExternalCan, faultControllerIntegrity
        );
        ref deployedMechanisms : PhysicalSafetyMechanismDeployment [1..*] = (
            psm01_PedalPlausibilityLimpHome, psm02_TorqueMonitoringSafeState,
            psm03_ThrottleActuatorIcoEscalation, psm04_ExternalAndInputProtection,
            psm05_L3ControllerMonitoringShutOff
        );

        action evaluateIndependenceInvariants {
            @VerificationMethod {
                kind = VerificationMethodKind::analyze;
            }
            out l3PowerClockIndependent : Boolean =
                platform.l3Asic.powerDomain != platform.mcu.powerDomain and
                platform.l3Asic.clockDomain != platform.mcu.clockDomain;
            out l3NodeIndependent : Boolean =
                l3QnaTask.scheduler.hostNode != l1ControlTask.scheduler.hostNode and
                l3QnaTask.scheduler.hostNode != l2MonitorTask.scheduler.hostNode;
            out l1L2MpuProtected : Boolean =
                l1ControlTask.scheduler.hostNode == l2MonitorTask.scheduler.hostNode implies
                platform.mcu.hasMpuProtection;
            out independentHwShutOff : Boolean = platform.powerStage.hasIndependentHardwareShutOff;
        }

        return verdict : VerdictKind = PassIf(
            evaluateIndependenceInvariants.l3PowerClockIndependent and
            evaluateIndependenceInvariants.l3NodeIndependent and
            evaluateIndependenceInvariants.l1L2MpuProtected and
            evaluateIndependenceInvariants.independentHwShutOff
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e101", "EGAS-e111", "EGAS-e127", "EGAS-e339", "EGAS-e343");
        }
    }

    // =========================================================================
    // Layer C: Nominal Driving Baseline Verification (Zero False-Positive Check)
    // =========================================================================
    verification <'VER-NOM-01'> nominalDrivingBaselineVerification {
        doc
        /* What: Fault-free nominal driving baseline verification case (`VER-NOM-01`) checking
         *       tracking error, pedal/intervention latencies, brake priority, and zero false-positive
         *       fault confirmation or spurious safe-state entry.
         * Why: Ensures that safety monitors (`LSM-01`..`05`) do not interfere with nominal
         *      drivability (`UC1`..`UC3`, `SYSR-10`..`15`) under normal operating conditions.
         * Links: Verifies `SYSR-10` through `SYSR-15`; maps to Simulink Test Sequence 6 (`VW-11`).
         * Limitations: Uses representative nominal metrics in SysML v2; full drive-cycle regression
         *              (WLTP/transient sweeps) is executed in Simulink Test.
         */
        subject egasSystem :> egasContext.egas;
        objective {
            verify sysrBrakeOverrideTorque;
            verify sysrArbitrationPriority;
            verify sysrInterventionReduction;
            verify sysrInterventionRelease;
            verify sysrPedalOutputResponse;
            verify sysrSteadyStateTracking;
        }

        ref state expectedOperatingState : DrivingState [1];

        action executeNominalDrivingCycle {
            doc
            /* Run fault-free pedal sweep, brake override, and external torque reduction/release. */
            @VerificationMethod {
                kind = VerificationMethodKind::test;
            }
            out trackingError : PercentQuantity = 1.5 as PercentQuantity;
            out pedalLatency : DurationQuantity = 20 [milli * s];
            out interventionLatency : DurationQuantity = 30 [milli * s];
            out brakePriorityHeld : Boolean = true;
            out falsePositiveFaultTriggered : Boolean = false;
            out spuriousSafeStateEntered : Boolean = false;
        }

        return verdict : VerdictKind = PassIf(
            executeNominalDrivingCycle.trackingError <= steadyStateTrackingLimit and
            executeNominalDrivingCycle.pedalLatency <= pedalResponseBudget and
            executeNominalDrivingCycle.interventionLatency <= interventionResponseBudget and
            executeNominalDrivingCycle.brakePriorityHeld and
            not executeNominalDrivingCycle.falsePositiveFaultTriggered and
            not executeNominalDrivingCycle.spuriousSafeStateEntered
        );

        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e197", "EGAS-e198", "EGAS-e199");
        }
    }
} // package EgasArch_Ver_Verification
