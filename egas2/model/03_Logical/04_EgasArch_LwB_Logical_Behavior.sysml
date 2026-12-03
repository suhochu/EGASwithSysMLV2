package EgasArch_Lwb_Behavior {
    doc
    /* SPES 2020 Logical Viewpoint - Leaf Component State Machines (Section 6.6 Step 4).
     * Separates stateful total-behavior definitions for key leaf logical components
     * (LC-04 L2Reaction, LC-05 L2Output, LC-06 L3Monitor, and Layer-1 SUD excessJudgeUnit)
     * into a dedicated package imported by EgasArch_Lwb_Logical and EgasArch_Lwb_L2Monitor.
     */
    private import ScalarValues::Integer;
    private import EgasArch_Common_Signals::SafeStateRequest;
    private import EgasArch_Common_Signals::ThrottleFaultStatus;
    private import EgasArch_Common_Signals::InjectionCutOffRequest;
    private import EgasArch_Common_Signals::ShutOffRequest;
    private import EgasArch_Common_Signals::QnaAnswer;
    private import EgasArch_Common_Signals::TorqueExcessFlag;
    private import EgasArch_Common_Catalog_SafetyTargets::l3WrongAnswerThreshold;
    private import EgasArch_Common_Catalog_SafetyTargets::sudConfirmationTime;
    private import EgasArch_Beh_Behavior::IgnitionOnEvent;
    private import EgasArch_Beh_Behavior::IgnitionOffEvent;
    private import EgasArch_Beh_Behavior::ControllerFaultEvent;

    state def <'SM-LC04'> L2ReactionStateMachine {
        doc
        /* Escalation state machine of L2ReactionComponent (SYSR-03, SYSR-21):
         * normalPassThrough -> stage1TorqueLimited -> stage2FuelCutOff (ICO).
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
        /* Output-stage actuation and latched shut-off state machine of L2OutputComponent
         * (SYSR-04, SYSR-19, SYSR-21; OI-24 latch release only on next driving cycle).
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
        /* Independent L3 controller monitoring state machine (SYSR-04, SYSR-20):
         * tracks Q&A wrong answers against l3WrongAnswerThreshold and latches shut-off
         * on threshold violation or controller power/programming integrity fault.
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
        /* Debounce confirmation state machine for excessJudgeUnit (SUD-L2-02, FN-04):
         * confirms torque excess only when it persists for sudConfirmationTime (100 ms).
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
