package EgasArch_Shr_Fsr {
    doc
    /* What: Functional Safety Requirements (FSR-01 through FSR-07) derived from SG-01,
     *       specifying ISO 26262-3 Clause 7 safety concept requirements mapped to EGAS v6.0
     *       SReq-01 through SReq-07.
     * Why: Bridges the top-level vehicle Safety Goal (SG-01, ASIL B, FTTI = 250 ms) to
     *      allocatable system-level Technical Safety Requirements (SYSR/TSR) by partitioning
     *      safety responsibilities across sensors, external ECU communication, actuators,
     *      central functional monitoring (Level 2), and independent controller monitoring (Level 3).
     * Traceability:
     *   - Upstream: EgasArch_Safety_Goal::sg01 (via #derivation connections fsr01FromSg01..fsr07FromSg01);
     *               EGAS v6.0 normative items via @SourceRef.
     *   - Downstream: Refined by EgasArch_Scn_Scenario (UC4, UC5) and EgasArch_Beh_Behavior (EgasBehavior);
     *                 derived into EgasArch_Sysr_Requirement (SYSR-01..09, SYSR-16..21) and
     *                 EgasArch_Sysr_L2Monitor (SUD-L2-01..06); verified in EgasArch_Verification.
     * Tooling: Uses #fsr stereotype from FunctionalSafetySemanticLibrary, @GoalData (hard), and
     *          @SourceRef for automated ISO 26262 safety-case traceability and coverage queries.
     * Limitations: FSRs remain black-box and solution-neutral at the concept level; quantitative
     *              plausibility thresholds, debounce timings, and hardware/software allocations
     *              are deferred to Technical Safety Requirements (04_1, 04_2) and Logical/Physical layers.
     */
    private import RequirementDerivation::*;
    private import FunctionalSafetySemanticLibrary::*;
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::RequirementsViewpoint::*;
    private import EgasArch_Common_Catalog_RequirementTargets::limpHomeTorqueLimit;
    private import EgasArch_Safety_Goal::*;
    private import EgasArch_Beh_Behavior::*;
    private import EgasArch_Ctx_Context::*;

    // Functional Safety Requirements (ISO 26262-3 Cl.7, #fsr from FunctionalSafetySemanticLibrary)

    #fsr requirement <'FSR-01'> fsr01_PedalSensorPlausibility {
        doc
        /* What: EGAS SReq-01 — The accelerator pedal sensor assembly shall provide redundant,
         *       plausibility-checkable signals to enable fault detection of driver demand.
         * Why: Prevents a single-point accelerator pedal sensor failure from producing an
         *      undetected erroneous driver torque demand that could cause unintended acceleration (SG-01).
         * Links: Derived from sg01 (ASIL B, FTTI inherited); subject is egasContext.egas.accelerationPedal;
         *        refined by UC5 (monitorAndProtectTorque) and DetectAndConfirmFault;
         *        derived into SYSR-05 (sysrPedalSensorFaultDetection) and SYSR-16 (sysrPedalRedundantSignals).
         * Limitations: Specifies redundancy and plausibility capability at the pedal assembly boundary
         *              only; electrical channel characteristics (e.g., dual-slope voltage ratios, PVS1/PVS2
         *              tolerances) are deferred to hardware/TSR specifications.
         */

        subject pedal :> egasContext.egas.accelerationPedal;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;

        #derivation connection fsr01FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr01_PedalSensorPlausibility;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e95", "EGAS-e105");
        }
    }

    #fsr requirement <'FSR-02'> fsr02_ThrottleSensorPlausibility {
        doc
        /* What: EGAS SReq-02 — The throttle valve sensor assembly (gasoline air-measured systems)
         *       shall provide redundant, plausibility-checkable position signals to enable fault detection.
         * Why: Ensures that actual throttle opening can be independently verified against commanded
         *      air charge, preventing undetected throttle-position drift from causing excess engine torque (SG-01).
         * Links: Derived from sg01 (ASIL B, FTTI inherited); subject is egasContext.egas.throttleValve;
         *        refined by UC5 (monitorAndProtectTorque) and DetectAndConfirmFault;
         *        derived into SYSR-07 (sysrThrottleSensorFaultDetection), SYSR-17 (sysrThrottleRedundantSignals),
         *        and SUD-L2-04 (sudThrottleSensorFaultDetection).
         * Limitations: Applies specifically to gasoline air-measured throttle systems; sensor-specific
         *              electrical interfaces (TPS1/TPS2 voltage ranges, cross-check tolerances) are outside
         *              the FSR abstraction level.
         */

        subject throttle :> egasContext.egas.throttleValve;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;

        #derivation connection fsr02FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr02_ThrottleSensorPlausibility;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = ("EGAS-e96", "EGAS-e106", "EGAS-e112");
        }
    }

    #fsr requirement <'FSR-03'> fsr03_SensorSystemFaultDetection {
        doc
        /* What: EGAS SReq-03 — The engine control unit shall detect faults in torque-affecting
         *       sensors (accelerator pedal, throttle position, brake, cruise lever, etc.) via
         *       plausibility checks and, once confirmed, enter the applicable limp-home or safe
         *       state within the FTTI of SG-01.
         * Why: Guarantees timely containment of faulty sensor inputs by transitioning to a
         *      controllable degraded state (bounded by limpHomeTorqueLimit) or full safe state
         *      before hazardous vehicle acceleration develops.
         * Links: Derived from sg01; subject is egasContext.egas.ecu; targets SafeState [1..*] with
         *        limpHomeTorqueLimit; refined by UC5, DetectAndConfirmFault, and LimitPropulsionPower;
         *        derived into SYSR-05, SYSR-06, SYSR-07, SYSR-18, and SUD-L2-04.
         * Limitations: Encompasses multiple torque-affecting sensor classes without fixing per-sensor
         *              debounce counters or diagnostic trouble code (DTC) storage policies; specific
         *              fault-handling paths are detailed in downstream SYSRs and logical monitor models.
         */

        subject ecu :> egasContext.egas.ecu;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;
        ref state :>> safeState [1..*] : SafeState;
        attribute torqueLimit : TorqueQuantity = limpHomeTorqueLimit;

        #derivation connection fsr03FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr03_SensorSystemFaultDetection;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e107", "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449",
                "EGAS-e450", "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455",
                "EGAS-e456", "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461",
                "EGAS-e462", "EGAS-e463", "EGAS-e464", "EGAS-e465", "EGAS-e468", "EGAS-e469",
                "EGAS-e470", "EGAS-e471", "EGAS-e472", "EGAS-e473", "EGAS-e474", "EGAS-e475",
                "EGAS-e476", "EGAS-e477", "EGAS-e478", "EGAS-e479", "EGAS-e480", "EGAS-e481",
                "EGAS-e482", "EGAS-e483", "EGAS-e484", "EGAS-e485", "EGAS-e486", "EGAS-e487",
                "EGAS-e504", "EGAS-e505", "EGAS-e506"
            );
        }
    }

    #fsr requirement <'FSR-04'> fsr04_ExternalTorqueRequestProtection {
        doc
        /* What: EGAS SReq-04 — The engine control unit shall protect torque-affecting requests
         *       received from external ECUs (e.g., cruise control, ESP, AC, transmission) in the
         *       ECU network by checking transmission path and actuality, and inhibit faulty or
         *       missing torque-increasing requests within the FTTI of SG-01.
         * Why: Prevents corrupted, stale, or erroneous torque-increasing commands arriving over
         *      vehicle buses from causing unintended acceleration while preserving nominal torque
         *      reductions for stability systems.
         * Links: Derived from sg01; subject is egasContext.egas.ecu; target safeState is TorqueLimited;
         *        refined by UC4 (protectExternalTorqueRequest) and RejectFaultyExternalRequest;
         *        derived into SYSR-08 (sysrExternalTorqueRequestProtection) and SUD-L2-05.
         * Limitations: Does not prescribe specific bus E2E protection profiles (e.g., AUTOSAR E2E
         *              CRC/alive-counter algorithms or timeout thresholds), which are deferred to
         *              communication and software architecture layers.
         */

        subject ecu :> egasContext.egas.ecu;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;
        ref state :>> safeState [1] : TorqueLimited;

        #derivation connection fsr04FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr04_ExternalTorqueRequestProtection;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e51", "EGAS-e108", "EGAS-e148", "EGAS-e494", "EGAS-e495", "EGAS-e496",
                "EGAS-e508", "EGAS-e509"
            );
        }
    }

    #fsr requirement <'FSR-05'> fsr05_ActuatorErrorDetection {
        doc
        /* What: EGAS SReq-05 — The engine control unit shall detect actuator errors (e.g.,
         *       throttle-valve regulator/clamping/output-stage faults, fuel quantity faults) via
         *       plausibility checks and transition to the safe state (e.g., irreversible ICO and
         *       throttle actuator currentless) within the FTTI of SG-01.
         * Why: Contains mechanical or electrical actuator sticking and over-delivery faults where
         *      ordinary torque limitation is insufficient, requiring immediate propulsion cut-off
         *      (FuelCutOff) to uphold SG-01.
         * Links: Derived from sg01; subject is egasContext.egas.ecu; target safeState is FuelCutOff;
         *        refined by UC5, DetectAndConfirmFault, and CutOffPropulsion;
         *        derived into SYSR-09, SYSR-21, and SUD-L2-06.
         * Limitations: Abstracts over actuator-specific diagnostic algorithms (H-bridge current
         *              sensing, spring-return test, injector stuck-open detection) and focuses on
         *              the required safe-state outcome and FTTI bound.
         */

        subject ecu :> egasContext.egas.ecu;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;
        ref state :>> safeState [1] : FuelCutOff;

        #derivation connection fsr05FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr05_ActuatorErrorDetection;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e109", "EGAS-e165", "EGAS-e488", "EGAS-e489", "EGAS-e490", "EGAS-e491",
                "EGAS-e492", "EGAS-e493"
            );
        }
    }

    #fsr requirement <'FSR-06'> fsr06_TorqueExcessSafeState {
        doc
        /* What: EGAS SReq-06 — The engine control unit shall implement an independent safety
         *       concept (central functional monitoring) that detects and confirms impermissible
         *       high driving torque or unintended acceleration, monitors programming and power
         *       supply, supports independent safe engine stop on ignition off (T15=off),
         *       transitions to a safe state within the FTTI of SG-01, and informs the driver
         *       when required.
         * Why: Establishes the core EGAS Level 2 functional monitoring safety barrier so that
         *      Level 1 propulsion control errors cannot result in sustained excess torque,
         *      uncontrolled ignition-off run-on, or silent degradation without driver indication.
         * Links: Derived from sg01; subject is egasContext.egas.ecu; targets SafeState [1..*];
         *        refined by UC5, UC_Common, EgasBehavior, DetectAndConfirmFault, LimitPropulsionPower,
         *        CutOffPropulsion, and WarnDriver; derived into SYSR-01, SYSR-02, SYSR-03, SYSR-19,
         *        SYSR-20, SYSR-21, and SUD-L2-01..03.
         * Limitations: Bundles torque comparison, power/programming monitoring, T15 safe stop,
         *              and driver warning under one concept-level FSR per EGAS SReq-06; these
         *              distinct responsibilities are decomposed into separate TSRs in 04_1 and 04_2.
         */

        subject ecu :> egasContext.egas.ecu;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;
        ref state :>> safeState [1..*] : SafeState;

        #derivation connection fsr06FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr06_TorqueExcessSafeState;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e52", "EGAS-e87", "EGAS-e110", "EGAS-e127", "EGAS-e439", "EGAS-e440",
                "EGAS-e441", "EGAS-e497", "EGAS-e498", "EGAS-e499", "EGAS-e500", "EGAS-e501",
                "EGAS-e502", "EGAS-e503"
            );
        }
    }

    #fsr requirement <'FSR-07'> fsr07_FunctionControllerMonitoring {
        doc
        /* What: EGAS SReq-07 — The engine control unit shall independently monitor the function
         *       controller (Level 3 controller monitoring) and trigger reset or irreversible
         *       power-output-stage shut-off independently of the function controller within the
         *       FTTI of SG-01.
         * Why: Protects against systematic or random hardware faults in the main function
         *      controller (affecting both Level 1 and Level 2 software) via an independent
         *      monitoring module capable of forcing FullCutOff without main-MCU cooperation.
         * Links: Derived from sg01; subject is egasContext.egas.ecu; target safeState is FullCutOff;
         *        refined by UC5, DetectAndConfirmFault, and CutOffPropulsion;
         *        derived into SYSR-04 (sysrControllerMonitoring) and SYSR-21 (sysrSafeStateEscalation).
         * Limitations: Leaves specific Level 3 supervision mechanisms (question-and-answer protocol,
         *              watchdog window, error-counter thresholds, hardware shut-off path) to SYSR-04
         *              and the Logical/Hardware architecture layers.
         */

        subject ecu :> egasContext.egas.ecu;
        :>> safetyGoal = sg01;
        :>> asil = safetyGoal.asil;
        :>> ftti = safetyGoal.ftti;
        ref state :>> safeState [1] : FullCutOff;

        #derivation connection fsr07FromSg01 {
            end #original requirement ::> sg01;
            end #derive requirement ::> fsr07_FunctionControllerMonitoring;
        }

        @GoalData {
            kind = GoalKind::hard;
        }
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e111", "EGAS-e117", "EGAS-e118", "EGAS-e119", "EGAS-e120", "EGAS-e121",
                "EGAS-e122", "EGAS-e123", "EGAS-e124", "EGAS-e125", "EGAS-e126", "EGAS-e127",
                "EGAS-e128", "EGAS-e333", "EGAS-e334", "EGAS-e335", "EGAS-e336", "EGAS-e337",
                "EGAS-e338", "EGAS-e339", "EGAS-e340", "EGAS-e341", "EGAS-e342", "EGAS-e343",
                "EGAS-e344", "EGAS-e345", "EGAS-e346", "EGAS-e347", "EGAS-e348", "EGAS-e349",
                "EGAS-e350", "EGAS-e351", "EGAS-e352", "EGAS-e353", "EGAS-e354", "EGAS-e355",
                "EGAS-e356", "EGAS-e357", "EGAS-e358", "EGAS-e359", "EGAS-e360", "EGAS-e361",
                "EGAS-e362", "EGAS-e363", "EGAS-e364", "EGAS-e365", "EGAS-e366", "EGAS-e367",
                "EGAS-e368", "EGAS-e369", "EGAS-e370", "EGAS-e371", "EGAS-e372", "EGAS-e373",
                "EGAS-e374", "EGAS-e375", "EGAS-e376", "EGAS-e377", "EGAS-e378", "EGAS-e379",
                "EGAS-e380", "EGAS-e381", "EGAS-e382", "EGAS-e383", "EGAS-e384", "EGAS-e385",
                "EGAS-e386", "EGAS-e387", "EGAS-e388", "EGAS-e389", "EGAS-e390", "EGAS-e391",
                "EGAS-e392", "EGAS-e393", "EGAS-e394", "EGAS-e395", "EGAS-e396", "EGAS-e397",
                "EGAS-e398", "EGAS-e399", "EGAS-e400", "EGAS-e401", "EGAS-e402", "EGAS-e403",
                "EGAS-e404", "EGAS-e405", "EGAS-e406", "EGAS-e407", "EGAS-e408", "EGAS-e409",
                "EGAS-e410", "EGAS-e411", "EGAS-e412", "EGAS-e413", "EGAS-e414", "EGAS-e415",
                "EGAS-e416", "EGAS-e417", "EGAS-e418", "EGAS-e419", "EGAS-e420", "EGAS-e421",
                "EGAS-e422", "EGAS-e423", "EGAS-e424", "EGAS-e425", "EGAS-e426", "EGAS-e427",
                "EGAS-e428", "EGAS-e429", "EGAS-e430", "EGAS-e558", "EGAS-e559", "EGAS-e560",
                "EGAS-e561", "EGAS-e562", "EGAS-e563", "EGAS-e564", "EGAS-e565", "EGAS-e566",
                "EGAS-e567", "EGAS-e568", "EGAS-e569", "EGAS-e570"
            );
        }
    }
} // package EgasArch_Shr_Fsr
