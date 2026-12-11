package EgasArch_Lbb_Logical {
    doc
    /* SPES 2020 Logical Viewpoint - Logical Black Box (Abstraction Layer 0).
     * Adopts the system boundary (8 external ports) and the EGAS v6.0 Fig 1
     * three-subsystem boundary (accelerationPedal, ecu, throttleValve) directly
     * from `EgasArch_Ctx_Context::egasContext.egas` via usage subsetting without
     * redundant single-use part definitions.
     */
    private import EgasArch_Ctx_Context::egasContext;

    part <'LBB-EGAS'> logicalEgasBb :> egasContext.egas {
        doc
        /* Logical black box of the EGAS System of Interest (SPES Section 6.6 Step 1).
         * Inherits all 8 system boundary ports, boundary delegations, and internal
         * subsystem interconnections from `egasContext.egas`.
         */
        part <'LBB-PED'> accelerationPedal :>> accelerationPedal {
            doc
            /* Logical black box for the accelerator pedal subsystem (EGAS SReq-01).
             * Preserves driverInput and dual-channel pedalOutput (PVS1/PVS2).
             */
        }

        part <'LBB-ECU'> ecu :>> ecu {
            doc
            /* Logical black box for the engine control unit subsystem (EGAS SReq-03~07).
             * Preserves all ECU boundary ports defined in EgasArch_Ctx_Context.
             */
        }

        part <'LBB-THR'> throttleValve :>> throttleValve {
            doc
            /* Logical black box for the throttle valve subsystem (EGAS SReq-02).
             * Preserves throttleControl (command & TPS1/TPS2 feedback) and airIntake.
             */
        }
    }
} // package EgasArch_Lbb_Logical
