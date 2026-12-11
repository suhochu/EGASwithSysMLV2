package EgasArch_Tv_Tasks {
    doc
    /* SPES 2020 Technical Viewpoint - Schedulers & Execution Tasks
     * (Section 7.2.2 Schedulers, Section 7.2.6 Tasks).
     * Reuses `SchedulingPolicyKind` and `SoftwareTask` from
     * `SPES2020SemanticLibrary::TechnicalViewpoint`, ISO 26262 types from
     * `FunctionalSafetySemanticLibrary`, and `@EgasItemSafetyMechanism` from
     * `EgasArch_Common_Metadata`.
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
        /* Execution scheduler bound to a physical EgasComputingResource. */
        attribute policy : SchedulingPolicyKind;
        ref part hostNode : EgasComputingResource [1];
    }

    action def ExecutionTask :> SoftwareTask {
        doc
        /* Periodic software/ASIC execution task specializing SPES 2020 `SoftwareTask`.
         * Inherits `period`, `deadline`, `wcet`, and `priority` (`period` maps directly
         * to the discrete Sample Time Ts in MathWorks Simulink / System Composer).
         */
        attribute asil : AsilLevel = sg01Asil;
        ref part scheduler : Scheduler [1];
    }

    // =========================================================================
    // 2. Platform Schedulers (Main MCU & Independent L3 ASIC)
    // =========================================================================
    part <'SCH-MCU'> mcuScheduler : Scheduler {
        :>> policy = SchedulingPolicyKind::fixedPriorityPreemptive;
        ref part :>> hostNode = technicalEgasPlatform.mcu;
    }

    part <'SCH-L3'> l3AsicScheduler : Scheduler {
        :>> policy = SchedulingPolicyKind::timeTriggered;
        ref part :>> hostNode = technicalEgasPlatform.l3Asic;
    }

    // =========================================================================
    // 3. Periodic Execution Tasks (Simulink Sample Time & Timing Budget Anchors)
    // =========================================================================
    action <'TASK-L1'> l1ControlTask : ExecutionTask {
        doc
        /* Periodic L1 control & input diagnostics task (Ts = 10 ms): executes
         * LC-01 (l1InputDiagnostics) and LC-02 (l1Control).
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
        /* Periodic L2 functional monitoring task (Ts = 10 ms): executes LC-03 /
         * SUD-L2 (torque comparison, TPS/actuator diagnostics, external request guard).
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
        /* Highest-priority MCU task (Ts = 10 ms): executes LC-04 (l2Reaction) and
         * LC-05 (l2Output) to enforce safe-state demand, ICO, and dashboard warning.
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
        /* Independent L3 Q&A monitoring task (Ts = 40 ms <= qnaCycleMax 80 ms):
         * executes LC-06 (l3Monitor) on l3Asic.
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
