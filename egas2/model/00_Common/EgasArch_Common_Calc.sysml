package EgasArch_Common_Calc {
    doc
    /* What: Shared helper calculation package providing reusable boolean predicates for behavioral state-activity evaluation.
     * Why: Centralizes SysML v2 state-membership checks so operational scenarios avoid repeating low-level `SequenceFunctions::notEmpty` expressions.
     * Traceability: Imported by `01_Requirements/03_3_EgasArch_Scn_Scenario` to express preconditions, postconditions, and operational invariants over `EgasBehavior` states.
     * Tooling: Evaluates active state occurrences in SysML v2 expression reasoners and maps conceptually to Stateflow `in(StateName)` queries.
     * Limitations: Checks occurrence non-emptiness only; does not inspect sub-state history, entry/exit timestamps, or continuous-time dwell duration.
     */
    private import ScalarValues::*;
    calc def isInState {
        doc
        /* What: Boolean predicate returning `true` when at least one occurrence of `targetState` is active (`SequenceFunctions::notEmpty(targetState)`).
         * Why: Provides a readable, reusable state-membership test for scenario preconditions, postconditions, and invariants.
         * Links: Invoked across `UC_Common` and `UC1`–`UC5` in `03_3_EgasArch_Scn_Scenario` against states of `egasSystem.behavior`.
         * Tooling: Evaluated by SysML v2 constraint/reasoner engines and corresponds to Stateflow's `in(...)` state-activity operator.
         * Limitations: Evaluates instantaneous set occupancy only; cannot by itself assert persistence over a time window without `TimeOf(...)` or state-machine timers.
         */
        in targetState : States::StateAction [0..*];
        return : Boolean = SequenceFunctions::notEmpty(targetState);
    }
} // package EgasArch_Common_Calc
