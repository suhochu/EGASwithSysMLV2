package EgasArch_Tv_Tasks {
    doc
    /* SPES 2020 Technical Viewpoint - Schedulers & Execution Tasks
     * (Section 7.2.2 Schedulers, Section 7.2.6 Tasks).
     * Defines the MCU and L3 ASIC scheduling policies, periodic execution tasks
     * (mapped directly to Simulink discrete Sample Times), and formal worst-case
     * FDTI / FRTI timing assertions verifiable by a SysML v2 Reasoner.
     */
    private import ScalarValues::*;
    private import SI::*;
    private import EgasArch_Common_Units::*;
    private import EgasArch_Common_Enums::*;
    private import EgasArch_Common_Metadata::*;
    private import EgasArch_Common_Catalog_EgasStandard::qnaCycleMax;
    private import EgasArch_Common_Catalog_SafetyTargets::*;
    private import EgasArch_Tv_Hardware::*;

    // =========================================================================
    // 1. Scheduler & Task Base Definitions (SPES 7.2.2 & 7.2.6)
    // =========================================================================
    enum def SchedulingPolicyKind {
        enum timeTriggered;
        enum fixedPriorityPreemptive;
    }

    part def Scheduler {
        doc
        /* Execution scheduler bound to a physical ComputingResource. */
        attribute policy : SchedulingPolicyKind;
        ref part hostNode : ComputingResource [1];
    }

    action def ExecutionTask {
        doc
        /* Periodic software/ASIC execution task. `period` maps directly to the
         * discrete Sample Time (Ts) in MathWorks Simulink / System Composer.
         */
        attribute period : DurationQuantity;
        attribute wcet : DurationQuantity;
        attribute deadline : DurationQuantity;
        attribute priority : Integer;
        attribute asil : AsilLevel = sg01Asil;
        ref part scheduler : Scheduler [1];
    }

    // =========================================================================
    // 2. Platform Schedulers (Main MCU & Independent L3 ASIC)
    // =========================================================================
    part <'SCH-MCU'> mcuScheduler : Scheduler {
        :>> policy = SchedulingPolicyKind::fixedPriorityPreemptive;
        ref part :>> hostNode = technicalEgasPlatform.mcu;
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Fixed-priority preemptive RTOS scheduler on FunctionControllerMcu (L2 reaction > L2 monitor > L1 control).";
        }
    }

    part <'SCH-L3'> l3AsicScheduler : Scheduler {
        :>> policy = SchedulingPolicyKind::timeTriggered;
        ref part :>> hostNode = technicalEgasPlatform.l3Asic;
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Deterministic time-triggered watchdog scheduler on independent MonitoringModuleAsic.";
        }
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
        @SafetyMechanism {
            smId = "SM-TK-01";
            kind = MechanismKind::plausibility;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L1;
            targetFaults = FaultModeKind::pvsChannelDeviation;
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "10 ms cycle aligns with typical EGAS torque-control loop and Simulink Ts = 0.01 s.";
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
        @SafetyMechanism {
            smId = "SM-TK-02";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::detection;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = (
                FaultModeKind::torqueExcess, FaultModeKind::tpsPlausibilityDrift,
                FaultModeKind::throttleActuatorStuck, FaultModeKind::externalCanFault,
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale = "10 ms L2 monitoring cycle with higher priority than L1 control.";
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
        @SafetyMechanism {
            smId = "SM-TK-03";
            kind = MechanismKind::monitor;
            scope = SmScopeKind::reaction;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L2;
            targetFaults = (
                FaultModeKind::torqueExcess, FaultModeKind::tpsPlausibilityDrift,
                FaultModeKind::throttleActuatorStuck, FaultModeKind::externalCanFault,
            );
        }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "Highest priority on MCU to guarantee deterministic fault reaction latency.";
        }
    }

    action <'TASK-L3'> l3QnaTask : ExecutionTask {
        doc
        /* Independent L3 Q&A monitoring task (Ts = 40 ms <= qnaCycleMax 80 ms):
         * executes LC-06 (l3Monitor) on MonitoringModuleAsic.
         */
        :>> period = 40 [milli * s];
        :>> wcet = 1 [milli * s];
        :>> deadline = 40 [milli * s];
        :>> priority = 1;
        ref part :>> scheduler = l3AsicScheduler;
        @SafetyMechanism {
            smId = "SM-TK-04";
            kind = MechanismKind::questionAnswer;
            scope = SmScopeKind::endToEnd;
            elementKind = SmElementKind::swTask;
            abstractionLevel = SmAbstractionLevel::physical;
            monitoringLevel = MonitoringLevel::L3;
            targetFaults = FaultModeKind::controllerIntegrityFault;
        }
        @SourceRef { document = "EGAS v6.0"; itemId = ("EGAS-e340", "EGAS-e369",); }
        @ValueStatus {
            status = ValueStatusKind::pilotAssumed;
            rationale =
                "40 ms Q&A period satisfies EGAS qnaCycleMax (80 ms) with 2x margin (Simulink Ts = 0.04 s).";
        }
    }

    // =========================================================================
    // 4. Formal Schedulability & Worst-Case Safety Timing Assertions (Reasoner)
    // =========================================================================
    assert constraint mcuFrameSchedulability {
        doc
        /* Sum of WCETs of all 10 ms MCU tasks stays within the 10 ms harmonic frame
         * (2 + 2 + 1 = 5 ms <= 10 ms; 50% CPU load).
         */
        l1ControlTask.wcet + l2MonitorTask.wcet + l2ReactionOutputTask.wcet <=
        l1ControlTask.deadline
    }

    assert constraint l3QnaCycleCompliance {
        doc
        /* L3 Q&A task period satisfies the EGAS standard maximum Q&A cycle (80 ms). */
        l3QnaTask.period <= qnaCycleMax
    }

    assert constraint sm01WorstCaseFdtiWithinBudget {
        doc
        /* SM-01 (Pedal Plausibility): PVS ADC delay + L1 task period + confirmation time <= p1Fdti
         * (1 + 10 + 50 = 61 ms <= 500 ms).
         */
        technicalEgasPlatform.pvsAnalogBus.transportDelay +
        l1ControlTask.period +
        pvsConfirmationTime <=
        p1Fdti
    }

    assert constraint sm02WorstCaseFdtiWithinBudget {
        doc
        /* SM-02 (Torque Monitoring): ADC delay + L2 task period + confirmation time <= p1Fdti
         * (1 + 10 + 100 = 111 ms <= 500 ms).
         */
        technicalEgasPlatform.pvsAnalogBus.transportDelay +
        l2MonitorTask.period +
        sudConfirmationTime <=
        p1Fdti
    }

    assert constraint sm02WorstCaseFrtiWithinBudget {
        doc
        /* SM-02 / SM-03 reaction: L2 reaction task period + power-stage switching <= p1Frti
         * (10 + 5 = 15 ms <= 300 ms).
         */
        l2ReactionOutputTask.period + technicalEgasPlatform.powerStage.shutOffSwitchingTime <=
        p1Frti
    }

    assert constraint sm03WorstCaseFdtiWithinBudget {
        doc
        /* SM-03 (TPS/Actuator): TPS ADC delay + L2 task period + confirmation time <= p1Fdti
         * (1 + 10 + 50 = 61 ms <= 500 ms).
         */
        technicalEgasPlatform.tpsAnalogBus.transportDelay +
        l2MonitorTask.period +
        tpsConfirmationTime <=
        p1Fdti
    }

    assert constraint sm04WorstCaseFdtiWithinBudget {
        doc
        /* SM-04 (External Request): CAN delay + L2 task period + timeout <= p1Fdti
         * (2 + 10 + 100 = 112 ms <= 500 ms).
         */
        technicalEgasPlatform.vehicleCanBus.transportDelay +
        l2MonitorTask.period +
        extRequestTimeout <=
        p1Fdti
    }

    assert constraint sm05WorstCaseFdtiWithinBudget {
        doc
        /* SM-05 (L3 Q&A): 3 wrong answers * 40 ms + SPI delay <= l3Fdti
         * (120 + 1 = 121 ms <= 240 ms).
         */
        l3WrongAnswerThreshold * l3QnaTask.period +
        technicalEgasPlatform.spiQnaBus.transportDelay <=
        l3Fdti
    }

    assert constraint sm05WorstCaseFrtiWithinBudget {
        doc
        /* SM-05 (L3 Hardwired Shut-Off): shut-off line delay + power-stage switch <= l3Frti
         * (1 + 5 = 6 ms <= 300 ms).
         */
        technicalEgasPlatform.l3ShutOffLine.transportDelay +
        technicalEgasPlatform.powerStage.shutOffSwitchingTime <=
        l3Frti
    }
} // package EgasArch_Tv_Tasks
