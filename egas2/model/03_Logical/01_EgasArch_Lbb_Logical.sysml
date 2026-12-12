package EgasArch_Lbb_Logical {
    doc
    /* What: SPES 2020 Logical Viewpoint — Logical Black-Box (LBB, Abstraction Layer 0)
     *       defining `logicalEgasBb` (`LBB-EGAS`) and its three top-level subsystem
     *       boundaries (`LBB-PED`, `LBB-ECU`, `LBB-THR`) per EGAS v6.0 Figure 1.
     * Why: Establishes the structural black-box baseline before internal ECU logical
     *      decomposition, guaranteeing exact port and boundary continuity between the
     *      Requirements Context (`egasContext.egas`) and Logical White-Box (`logicalEgasWb`).
     * Traceability:
     *   - Upstream: Subsets `EgasArch_Ctx_Context::egasContext.egas` (`:>`) directly without
     *               introducing redundant single-use part definitions.
     *   - Downstream: Refined by `EgasArch_Lwb_Logical::logicalEgasWb` (`:>`) which populates
     *                 the internal logical components (`LC-01`..`LC-06`), channels, and allocations.
     * Tooling: Usage-to-usage subsetting preserves all 8 inherited system boundary ports and
     *          internal subsystem interconnections automatically for structural consistency checks.
     * Limitations: Contains no internal ECU components, function allocations, or safety mechanisms
     *              (all deferred to `EgasArch_Lwb_Logical`).
     */
    private import EgasArch_Ctx_Context::egasContext;

    part <'LBB-EGAS'> logicalEgasBb :> egasContext.egas {
        doc
        /* What: Logical black-box representation (`LBB-EGAS`) of the EGAS System of Interest
         *       (SPES Section 6.6 Step 1), inheriting all 8 boundary ports, boundary delegations,
         *       and internal subsystem interconnections from `egasContext.egas`.
         * Why: Anchors the Logical Viewpoint to the exact validated system boundary defined in
         *      the Requirements Context without port drift.
         * Links: Subsets `EgasArch_Ctx_Context::egasContext.egas`; refined by `logicalEgasWb`
         *        in `EgasArch_Lwb_Logical`.
         * Limitations: Treats each of the three EGAS subsystems as an opaque logical black box.
         */
        part <'LBB-PED'> accelerationPedal :>> accelerationPedal {
            doc
            /* What: Logical black box for the accelerator pedal subsystem (`EGAS SReq-01`).
             * Role: Preserves `driverInput` and dual-channel `pedalOutput` (`PVS1`/`PVS2`)
             *       for refinement into `LC-PED` in `EgasArch_Lwb_Logical`.
             * Limitations: Does not expose internal redundant sensor hardware or wiring.
             */
        }

        part <'LBB-ECU'> ecu :>> ecu {
            doc
            /* What: Logical black box for the engine control unit subsystem (`EGAS SReq-03~07`).
             * Role: Preserves all ECU boundary ports defined in `EgasArch_Ctx_Context` prior to
             *       white-box decomposition into `LC-01`..`LC-06`.
             * Limitations: Internal Level 1, Level 2, Output Stage, and Level 3 partitions are hidden.
             */
        }

        part <'LBB-THR'> throttleValve :>> throttleValve {
            doc
            /* What: Logical black box for the throttle valve subsystem (`EGAS SReq-02`).
             * Role: Preserves `throttleControl` (command and `TPS1`/`TPS2` feedback) and
             *       `airIntake` for refinement into `LC-THR` in `EgasArch_Lwb_Logical`.
             * Limitations: Does not expose internal motor drive or spring-return mechanics.
             */
        }
    }
} // package EgasArch_Lbb_Logical
