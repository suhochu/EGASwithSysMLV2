package EgasArch_Common_Catalog_RequirementTargets {
    doc
    /* What: Quantitative target catalog for nominal driving performance, torque arbitration response budgets, and limp-home torque limitation.
     * Why: Centralizes non-FTTI functional/performance thresholds as a Single Source of Truth separated from ISO 26262 safety timing budgets.
     * Traceability: Referenced by `03_2_EgasArch_Shr_Fsr`, `03_3_EgasArch_Scn_Scenario` (`UC1`–`UC3`), `04_1_EgasArch_Sysr_Requirement` (`SYSR-06`, `10`, `12`, `14`, `15`), `04_Tv_Scenarios` (`SCN-SM01`), and `05_VandV`.
     * Tooling: Exposed in `VW-11` as Simulink Test acceptance bounds for `VER-NOM-01` and `VER-SM01`.
     * Limitations: Scalar worst-case bounds only; does not capture speed/gear-dependent drivability maps or overshoot percentage curves.
     */
    private import EgasArch_Common_Units::*;
    private import SystemArchitectureSemanticLibrary::Traceability::SourceRef;
    private import SI::*;

    attribute steadyStateTrackingLimit : PercentQuantity = 5.0 as PercentQuantity {
        doc
        /* What: Maximum allowable steady-state relative error between requested and delivered engine torque.
         * Role: Quantitative bound for `UC1`, `SYSR-15`, `val-Shr-01`, and `VER-NOM-01`.
         * Limitations: Applies strictly in steady-state driving; transient tip-in/tip-out overshoot is checked qualitatively via `overshootWithinLimit`.
         */
        @SourceRef { document = "Legacy SHR-02-1 (Tier 1 supplier interview)"; }
    }

    attribute interventionResponseBudget : DurationQuantity = 50 [milli * s] {
        doc
        /* What: Maximum permitted latency from a brake override or valid external ECU torque-reduction request to air/fuel command reduction.
         * Role: Quantitative response bound for `UC2`, `UC3`, `SYSR-10`, `SYSR-12`, `val-Shr-02`, `val-Shr-05`, and `VER-NOM-01`.
         * Limitations: Covers ECU command output latency only; mechanical combustion torque decay delay in the engine plant is excluded.
         */
        @SourceRef { document = "Legacy SHR-04 (chassis control meeting minutes)"; }
    }

    attribute pedalResponseBudget : DurationQuantity = 100 [milli * s] {
        doc
        /* What: Maximum permitted latency from driver accelerator pedal actuation to corresponding air and fuel/ignition command output in normal driving.
         * Role: Quantitative drivability bound for `UC1`, `SYSR-14`, `val-Shr-03`, and `VER-NOM-01`.
         * Limitations: Waived whenever safety reactions (`FSR-01`–`07`) or brake override (`Shr-05`) take priority.
         */
        @SourceRef { document = "Legacy SHR-08 (vehicle dynamics and ergonomics guidelines)"; }
    }

    attribute limpHomeTorqueLimit : TorqueQuantity = 50 [N * m] {
        doc
        /* What: Maximum permissible engine torque delivered during Stage 1 Limp-Home (`TorqueLimited`) operation after a confirmed pedal sensor fault.
         * Role: Quantitative limit referenced by `FSR-03`, `SYSR-06`, `UF-05`/`FN-11`, and `SCN-SM01`.
         * Limitations: Fixed scalar ceiling; actual vehicles may adjust limp-home torque as a function of engine speed or gear ratio.
         */
        @SourceRef {
            document = "EGAS v6.0";
            itemId = (
                "EGAS-e445", "EGAS-e446", "EGAS-e447", "EGAS-e448", "EGAS-e449", "EGAS-e450",
                "EGAS-e451", "EGAS-e452", "EGAS-e453", "EGAS-e454", "EGAS-e455", "EGAS-e456",
                "EGAS-e457", "EGAS-e458", "EGAS-e459", "EGAS-e460", "EGAS-e461", "EGAS-e462",
                "EGAS-e463", "EGAS-e464", "EGAS-e465",
            );
        }
    }
} // package EgasArch_Common_Catalog_RequirementTargets
