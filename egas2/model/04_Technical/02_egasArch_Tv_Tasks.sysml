package EgasArch_Tv_Tasks {
    doc
    /* What: SPES 2020 Technical Viewpoint — Execution Schedulers & Periodic Software/ASIC Tasks
     *       (Sections 7.2.2, 7.2.6), defining `mcuScheduler` (`SCH-MCU`), `l3AsicScheduler` (`SCH-L3`),
     *       and 4 periodic execution tasks (`TASK-L1`, `TASK-L2M`, `TASK-L2R`, `TASK-L3`) with
     *       explicit `period`, `wcet`, `deadline`, `priority`, and `@EgasItemSafetyMechanism` tags.
     * Why: Establishes the temporal execution model required to verify harmonic MCU schedulability,
     *      enforce strict priority ordering (`L2R > L2M > L1`), bound L3 Q&A cycle times, and anchor
     *      discrete sample times (`Ts`) for Simulink / System Composer simulation.
     * Traceability:
     *   - Upstream: Specializes `SoftwareTask` and `SchedulingPolicyKind` from
     *               `SPES2020SemanticLibrary::TechnicalViewpoint`; binds `hostNode` to `HW-MCU`
     *               and `HW-L3` in `EgasArch_Tv_Hardware`.
     *   - Downstream: Target of LC-to-Task allocations in `EgasArch_Tv_Deployment`; feeds analytical
     *                 FDTI/FRTI timing equations in `EgasArch_Tv_Scenarios` and `VER-ARCH-01`;
     *                 verified for host-node separation in `VER-ARCH-02`.
     * Tooling: `period` maps 1:1 to Simulink discrete Sample Time `Ts`; `wcet`/`deadline`/`priority`
     *          support automated RMA/harmonic schedulability checks in `VER-ARCH-01`.
     * Limitations: Abstracts OS context-switch overhead, ISR preemption latencies, inter-task
     *              shared-buffer locking, and non-EGAS background ECU tasks (e.g., OBD diagnostics).
     */
    private import ScalarValues::*;
    private import SI::*;
    private import FunctionalSafetySemanticLibrary::Types::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SPES2020SemanticLibrary::TechnicalViewpoint::SchedulingPolicyKind;
    private import SPES2020SemanticLibrary::TechnicalViewpoint::SoftwareTask;
    private import EgasSemanticLibrary::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::FaultModeKind;
    private import EgasArch_Common_Metadata::EgasItemSafetyMechanism;
    private import EgasArch_Common_Catalog_SafetyTargets::sg01Asil;
    private import EgasArch_Tv_Hardware::*;

    // =========================================================================
    // 1. Reusable Scheduler & Task Definitions (Reused 2+ times)
    // =========================================================================
    part def Scheduler {
        doc
        /* What: Execution scheduler bound to a single physical `EgasComputingResource` with a
         *       typed `SchedulingPolicyKind`.
         * Role: Bridges periodic `ExecutionTask` instances to their physical execution host for
         *       node-independence checks (`VER-ARCH-02`).
         * Limitations: Models single-core scheduling policy without multicore affinity masks.
         */
        attribute policy : SchedulingPolicyKind;
        ref part hostNode : EgasComputingResource [1];
    }

    action def ExecutionTask :> SoftwareTask {
        doc
        /* What: Periodic software or ASIC execution task specializing SPES 2020 `SoftwareTask`
         *       with inherited `period`, `deadline`, `wcet`, `priority`, plus `asil` and `scheduler`.
         * Role: Standardized executable unit anchoring Simulink Sample Time (`Ts = period`) and
         *       WCET/FDTI/FRTI timing budgets across all 4 EGAS tasks.
         * Limitations: Assumes harmonic periodic activation with implicit-deadline synchronous releases.
         */
        attribute asil : AsilLevel = sg01Asil;
        ref part scheduler : Scheduler [1];
    }

    // =========================================================================
    // 2. Platform Schedulers (Main MCU & Independent L3 ASIC)
    // =========================================================================
    part <'SCH-MCU'> mcuScheduler : Scheduler {
        doc
        /* What: Fixed-priority preemptive RTOS scheduler hosted on `technicalEgasPlatform.mcu`.
         * Role: Schedules `l1ControlTask` (prio 2), `l2MonitorTask` (prio 3), and
         *       `l2ReactionOutputTask` (prio 4) so L2 reaction preempts L2 monitor and L1 control.
         * Limitations: Abstracts AUTOSAR OS alarm/counter configuration and MPU partition switches.
         */
        :>> policy = SchedulingPolicyKind::fixedPriorityPreemptive;
        ref part :>> hostNode = technicalEgasPlatform.mcu;
    }

    part <'SCH-L3'> l3AsicScheduler : Scheduler {
        doc
        /* What: Independent time-triggered hardware scheduler hosted on `technicalEgasPlatform.l3Asic`.
         * Role: Drives `l3QnaTask` deterministically on an isolated clock/power domain without
         *       dependency on the main MCU RTOS.
         * Limitations: Abstracts ASIC internal state-machine clock dividers.
         */
        :>> policy = SchedulingPolicyKind::timeTriggered;
        ref part :>> hostNode = technicalEgasPlatform.l3Asic;
    }

    // =========================================================================
    // 3. Periodic Execution Tasks (Simulink Sample Time & Timing Budget Anchors)
    // =========================================================================
    action <'TASK-L1'> l1ControlTask : ExecutionTask {
        doc
        /* What: Periodic Level 1 control and input-diagnostics task (`period = 10 ms`, `wcet = 2 ms`,
         *       `deadline = 10 ms`, `priority = 2`) scheduled on `mcuScheduler`.
         * Why: Executes `LC-01` (`l1InputDiagnostics`) and `LC-02` (`l1Control`) at a 10 ms
         *      control cadence while yielding CPU priority to Level 2 monitoring and reaction.
         * Links: Deployed from `LC-01` and `LC-02` in `EgasArch_Tv_Deployment`; active detection
         *        and reaction task (`SM-TK-01`) in `PSM-01` and `SCN-SM01`.
         * Tooling: Maps to 10 ms Simulink Sample Time; WCET contributes to `VER-ARCH-01` sum <= 10 ms.
         * Limitations: Combines `LC-01` diagnostics and `LC-02` control in one task; intra-task
         *              runnable ordering is deferred to AUTOSAR RTE configuration.
         */
        :>> period = 10 [milli * s];
        :>> wcet = 2 [milli * s];
        :>> deadline = 10 [milli * s];
        :>> priority = 2;
        ref part :>> scheduler = mcuScheduler;
        @EgasItemSafetyMechanism {
            smId = "SM-TK-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = "pvsChannelDeviation";
            monitoringLevel = MonitoringLevel::L1;
            egasCategory = EgasMechanismCategory::redundantSensorPlausibility;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }
    }

    action <'TASK-L2M'> l2MonitorTask : ExecutionTask {
        doc
        /* What: Periodic Level 2 functional monitoring task (`period = 10 ms`, `wcet = 2 ms`,
         *       `deadline = 10 ms`, `priority = 3`) scheduled on `mcuScheduler`.
         * Why: Executes `LC-03` / `SUD-L2` (`l2MonitorSud`) at higher priority than `l1ControlTask`
         *      to guarantee timely torque-excess, TPS/actuator, and external-CAN fault detection.
         * Links: Deployed from `LC-03` and `l2MonitorSud`; active detection task (`SM-TK-02`) in
         *        `PSM-02`, `PSM-03`, `PSM-04`, and `SCN-SM02`..`04`.
         * Tooling: Maps to 10 ms Simulink Sample Time; feeds `VER-ARCH-01` FDTI checks.
         * Limitations: Assumes MPU spatial isolation from `l1ControlTask` on shared `HW-MCU`.
         */
        :>> period = 10 [milli * s];
        :>> wcet = 2 [milli * s];
        :>> deadline = 10 [milli * s];
        :>> priority = 3;
        ref part :>> scheduler = mcuScheduler;
        @EgasItemSafetyMechanism {
            smId = "SM-TK-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = (
                "torqueExcess", "tpsPlausibilityDrift", "throttleActuatorStuck", "externalCanFault",
            );
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
            targetFaults = (
                FaultModeKind::torqueExcess, FaultModeKind::tpsPlausibilityDrift,
                FaultModeKind::throttleActuatorStuck, FaultModeKind::externalCanFault,
            );
        }
    }

    action <'TASK-L2R'> l2ReactionOutputTask : ExecutionTask {
        doc
        /* What: Highest-priority MCU task (`period = 10 ms`, `wcet = 1 ms`, `deadline = 10 ms`,
         *       `priority = 4`) scheduled on `mcuScheduler`.
         * Why: Executes `LC-04` (`l2Reaction`) and `LC-05` (`l2Output`) with top MCU priority
         *      so safe-state demand override, ICO assertion, and driver warning cannot be delayed
         *      by lower-priority tasks within `p1Frti`.
         * Links: Deployed from `LC-04` and `LC-05`; active reaction task (`SM-TK-03`) in
         *        `PSM-02`, `PSM-03`, `PSM-04`, and `SCN-SM02`..`04`.
         * Tooling: Maps to 10 ms Simulink Sample Time; feeds `VER-ARCH-01` FRTI checks.
         * Limitations: Cannot recover from whole-MCU hang (`ccfSharedEcu`), which is handled by `TASK-L3`.
         */
        :>> period = 10 [milli * s];
        :>> wcet = 1 [milli * s];
        :>> deadline = 10 [milli * s];
        :>> priority = 4;
        ref part :>> scheduler = mcuScheduler;
        @EgasItemSafetyMechanism {
            smId = "SM-TK-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::reaction;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = (
                "torqueExcess", "tpsPlausibilityDrift", "throttleActuatorStuck", "externalCanFault",
            );
            monitoringLevel = MonitoringLevel::L2;
            egasCategory = EgasMechanismCategory::continuousFunctionalMonitoring;
            targetFaults = (
                FaultModeKind::torqueExcess, FaultModeKind::tpsPlausibilityDrift,
                FaultModeKind::throttleActuatorStuck, FaultModeKind::externalCanFault,
            );
        }
    }

    action <'TASK-L3'> l3QnaTask : ExecutionTask {
        doc
        /* What: Independent Level 3 Q&A controller-monitoring task (`period = 40 ms <= qnaCycleMax 80 ms`,
         *       `wcet = 1 ms`, `deadline = 40 ms`, `priority = 1`) scheduled on `l3AsicScheduler`.
         * Why: Executes `LC-06` (`l3Monitor`) on the physically separate `l3Asic` to detect main-MCU
         *      integrity faults within `l3WrongAnswerThreshold * 40 ms` and assert hardwired shut-off.
         * Links: Deployed from `LC-06`; active end-to-end mechanism (`SM-TK-04`) in `PSM-05` and
         *        `SCN-SM05`; verified for cycle compliance (`VER-ARCH-01`) and node separation (`VER-ARCH-02`).
         * Tooling: Maps to 40 ms Simulink Sample Time on the independent L3 monitoring subsystem.
         * Limitations: Abstracts SPI DMA timing jitter and watchdog open/closed window sub-intervals.
         */
        :>> period = 40 [milli * s];
        :>> wcet = 1 [milli * s];
        :>> deadline = 40 [milli * s];
        :>> priority = 1;
        ref part :>> scheduler = l3AsicScheduler;
        @EgasItemSafetyMechanism {
            smId = "SM-TK-04";
            kind = MechanismKind::watchdog;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            targetFaultModes = "controllerIntegrityFault";
            monitoringLevel = MonitoringLevel::L3;
            egasCategory = EgasMechanismCategory::qnaControllerMonitoring;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e369",); }
    }
} // package EgasArch_Tv_Tasks
