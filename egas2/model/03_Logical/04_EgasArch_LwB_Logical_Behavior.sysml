package EgasArch_Lwb_Behavior {
    doc
    /* What: SPES 2020 Logical Viewpoint — Leaf Component State Machines (Section 6.6 Step 4),
     *       defining total behavioral state machines for `LC-04` (`SM-LC04`), `LC-05` (`SM-LC05`),
     *       `LC-06` (`SM-LC06`), and Layer-1 SUD `excessJudgeUnit` (`SM-SUD02`).
     * Why: Decouples stateful escalation, latching, error-counting, and debounce-timer behavior
     *      from structural logical packages so both human reviewers and formal state-machine
     *      reasoners / Simulink Stateflow generators can verify monotonic safety transitions cleanly.
     * Traceability:
     *   - Upstream: Realizes system-level `EgasArch_Beh_Behavior::EgasBehavior` and enforces
     *               catalog thresholds (`l3WrongAnswerThreshold`, `sudConfirmationTime`) from
     *               `EgasArch_Common_Catalog_SafetyTargets` and signals from `EgasArch_Common_Signals`.
     *   - Downstream: Exhibited by `LC-04`, `LC-05`, `LC-06` in `EgasArch_Lwb_Logical` and by
     *                 `excessJudgeUnit` in `EgasArch_Lwb_L2Monitor`; verified in `EgasArch_Verification`.
     * Tooling: Formal `accept ... if ... then` transitions and `accept after sudConfirmationTime`
     *          support automated state-reachability, monotonic-escalation checking, and Stateflow translation.
     * Limitations: Does not model continuous-time actuator dynamics or fault-counter decrement
     *              arithmetic inside `SM-LC06` transition effects (guard expressions check counter
     *              boundaries only).
     */
    private import ScalarValues::Integer;
    private import EgasSemanticLibrary::ControllerMonitoring::QnaAnswer;
    private import EgasArch_Common_Signals::SafeStateRequest;
    private import EgasArch_Common_Signals::ThrottleFaultStatus;
    private import EgasArch_Common_Signals::InjectionCutOffRequest;
    private import EgasArch_Common_Signals::ShutOffRequest;
    private import EgasArch_Common_Signals::TorqueExcessFlag;
    private import EgasArch_Common_Catalog_SafetyTargets::l3WrongAnswerThreshold;
    private import EgasArch_Common_Catalog_SafetyTargets::sudConfirmationTime;
    private import EgasArch_Beh_Behavior::IgnitionOnEvent;
    private import EgasArch_Beh_Behavior::IgnitionOffEvent;
    private import EgasArch_Beh_Behavior::ControllerFaultEvent;

    state def <'SM-LC04'> L2ReactionStateMachine {
        doc
        /* What: Monotonic safe-state escalation state machine for `LC-04` (`l2Reaction`):
         *       `normalPassThrough` -> `stage1TorqueLimited` -> `stage2FuelCutOff` (ICO).
         * Role: Enforces `SYSR-03` and `SYSR-21` by latching Level 2 safe states until the next
         *       ignition cycle (`IgnitionOnEvent`) and permitting escalation only upward to ICO.
         * Limitations: Abstracts optical driver-warning output timing and does not handle Stage 3
         *              hardware shut-off (handled in `SM-LC05`).
         */
        entry;
        then normalPassThrough;

        state normalPassThrough;
        state stage1TorqueLimited;
        state stage2FuelCutOff;

        transition enterStage1OnSafeReq
            first normalPassThrough
            accept req : SafeStateRequest
            if req.requested then stage1TorqueLimited;

        transition enterStage1OnThrottleFault
            first normalPassThrough
            accept tf : ThrottleFaultStatus
            if tf.faultConfirmed then stage1TorqueLimited;

        transition enterStage2Directly
            first normalPassThrough
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then stage2FuelCutOff;

        transition escalateStage1ToStage2
            first stage1TorqueLimited
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then stage2FuelCutOff;

        transition resetStage1OnNextCycle
            first stage1TorqueLimited accept ev : IgnitionOnEvent then normalPassThrough;

        transition resetStage2OnNextCycle
            first stage2FuelCutOff accept ev : IgnitionOnEvent then normalPassThrough;
    }

    state def <'SM-LC05'> L2OutputStateMachine {
        doc
        /* What: Output-stage actuation and latched shut-off state machine for `LC-05` (`l2Output`),
         *       spanning `activeOutput`, `injectionCutOff`, `latchedShutOff`, and `ignitionOffStopped`.
         * Role: Enforces `SYSR-04`, `SYSR-19`, and `SYSR-21` by allowing immediate escalation from
         *       `activeOutput` or `injectionCutOff` into `latchedShutOff`, releasing only on `IgnitionOnEvent`.
         * Limitations: Does not model direct transition from `injectionCutOff` to `ignitionOffStopped`
         *              or hardware power-stage de-energization settling time.
         */
        entry;
        then activeOutput;

        state activeOutput;
        state injectionCutOff;
        state latchedShutOff;
        state ignitionOffStopped;

        transition enterIcoFromActive
            first activeOutput
            accept ico : InjectionCutOffRequest
            if ico.icoRequested then injectionCutOff;

        transition latchShutOffFromActive
            first activeOutput accept so : ShutOffRequest if so.requested then latchedShutOff;

        transition escalateIcoToShutOff
            first injectionCutOff accept so : ShutOffRequest if so.requested then latchedShutOff;

        transition stopOnIgnitionOff
            first activeOutput accept ev : IgnitionOffEvent then ignitionOffStopped;

        transition releaseLatchOnNextCycle
            first latchedShutOff accept ev : IgnitionOnEvent then activeOutput;

        transition restartFromIgnitionOff
            first ignitionOffStopped accept ev : IgnitionOnEvent then activeOutput;
    }

    state def <'SM-LC06'> L3MonitorStateMachine {
        doc
        /* What: Independent Level 3 controller monitoring state machine for `LC-06` (`l3Monitor`),
         *       tracking `wrongAnswerCount` against `l3WrongAnswerThreshold` and latching
         *       `shutOffLatched` on threshold breach or `ControllerFaultEvent`.
         * Role: Realizes `SYSR-04` and `SYSR-20` Q&A error-counting and hardware-independent
         *       power-stage shut-off latching with reset only on next `IgnitionOnEvent`.
         * Limitations: Models threshold guards declaratively without explicit counter increment/
         *              decrement action effects on transitions; Q&A cycle timer is omitted.
         */
        attribute wrongAnswerCount : Integer = 0;

        entry;
        then monitoringNominal;

        state monitoringNominal;
        state faultCounting;
        state shutOffLatched;

        transition detectWrongAnswer
            first monitoringNominal
            accept ans : QnaAnswer
            if wrongAnswerCount + 1 < l3WrongAnswerThreshold then faultCounting;

        transition recoverOnValidAnswer
            first faultCounting
            accept ans : QnaAnswer
            if wrongAnswerCount == 0 then monitoringNominal;

        transition triggerShutOffOnThreshold
            first faultCounting
            accept ans : QnaAnswer
            if wrongAnswerCount + 1 >= l3WrongAnswerThreshold then shutOffLatched;

        transition triggerShutOffOnControllerFault
            first monitoringNominal accept ev : ControllerFaultEvent then shutOffLatched;

        transition escalateCountingOnControllerFault
            first faultCounting accept ev : ControllerFaultEvent then shutOffLatched;

        transition resetL3OnNextCycle
            first shutOffLatched accept ev : IgnitionOnEvent then monitoringNominal;
    }

    state def <'SM-SUD02'> ExcessJudgeStateMachine {
        doc
        /* What: Debounce confirmation state machine for Layer-1 SUD `excessJudgeUnit` (`SUD-L2-02`,
         *       `FN-04`), transitioning from `normalMonitoring` -> `excessPending` -> `excessConfirmed`
         *       only if torque excess persists continuously for `sudConfirmationTime` (100 ms).
         * Role: Filters transient torque spikes via `clearTransientExcess` while latching
         *       `excessConfirmed` until the next ignition cycle (`IgnitionOnEvent`).
         * Limitations: Uses a fixed continuous-persistence timer (`after sudConfirmationTime`)
         *              rather than an integrator/up-down fault counter.
         */
        entry;
        then normalMonitoring;

        state normalMonitoring;
        state excessPending;
        state excessConfirmed;

        transition detectInitialExcess
            first normalMonitoring
            accept flag : TorqueExcessFlag
            if flag.excessDetected then excessPending;

        transition clearTransientExcess
            first excessPending
            accept flag : TorqueExcessFlag
            if not flag.excessDetected then normalMonitoring;

        transition confirmPersistentExcess
            first excessPending accept after sudConfirmationTime then excessConfirmed;

        transition resetExcessJudgeOnNextCycle
            first excessConfirmed accept ev : IgnitionOnEvent then normalMonitoring;
    }
} // package EgasArch_Lwb_Behavior
