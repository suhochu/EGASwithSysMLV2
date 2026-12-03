package EgasArch_Lbb_Logical {
    doc
    /* SPES 2020 Logical Viewpoint - Logical Black Box (Abstraction Layer 0).
     * Adopts the system boundary (8 external ports) and the EGAS v6.0 Fig 1
     * three-subsystem boundary (AccelerationPedal, EngineControlUnit, ThrottleValve)
     * directly from EgasArch_Ctx_Context without altering external contracts.
     */
    private import EgasArch_Ctx_Context::EgasSystem;
    private import EgasArch_Ctx_Context::AccelerationPedal;
    private import EgasArch_Ctx_Context::EngineControlUnit;
    private import EgasArch_Ctx_Context::ThrottleValve;

    part def <'LBB-PED'> LogicalAccelerationPedal :> AccelerationPedal {
        doc
        /* Logical black box for the accelerator pedal subsystem (EGAS SReq-01).
         * Preserves driverInput and dual-channel pedalOutput (PVS1/PVS2).
         */
    }

    part def <'LBB-ECU'> LogicalEngineControlUnit :> EngineControlUnit {
        doc
        /* Logical black box for the engine control unit subsystem (EGAS SReq-03~07).
         * Preserves all ECU boundary ports defined in EgasArch_Ctx_Context.
         */
    }

    part def <'LBB-THR'> LogicalThrottleValve :> ThrottleValve {
        doc
        /* Logical black box for the throttle valve subsystem (EGAS SReq-02).
         * Preserves throttleControl (command & TPS1/TPS2 feedback) and airIntake.
         */
    }

    part def <'LBB-EGAS'> LogicalEgasSystem :> EgasSystem {
        doc
        /* Logical black box of the EGAS System of Interest (SPES Section 6.6 Step 1).
         * Inherits all 8 system boundary ports, boundary delegations, and internal
         * subsystem interconnections from EgasSystem.
         */
    }
} // package EgasArch_Lbb_Logical
