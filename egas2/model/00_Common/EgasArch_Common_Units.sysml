package EgasArch_Common_Units {
    doc
    /* What: Project-wide physical quantity and unit-type alias package specializing standard ISO/ISQ quantity value types (`DurationQuantity`, `TorqueQuantity`, `MassFlowRateQuantity`, `AngularVelocityQuantity`, `PressureQuantity`, `SpeedQuantity`, `PercentQuantity`).
     * Why: Decouples EGAS signal, catalog, and requirement packages from raw `ISQ` / `ScalarValues` internals and guarantees dimensional consistency across timing and physical torque expressions.
     * Traceability: Imported across `00_Common` catalogs/signals, `01_Requirements`, `02_Functional`, `03_Logical`, `04_Physical`, and `05_VandV`.
     * Tooling: Enables SysIDE dimensional unit checking (e.g., `[milli * s]`, `[N * m]`) in `VER-ARCH-01` and Simulink parameter export (`VW-11`).
     * Limitations: `PercentQuantity` is aliased to dimensionless `Real` without enforcing `[0.0 .. 100.0]` range bounds at the type level.
     */
    private import ISQ::*;
    private import ScalarValues::*;

    attribute def DurationQuantity :> ISQ::DurationValue {
        doc
        /* What: Physical time-duration quantity specializing `ISQ::DurationValue` (used with `[s]` and `[milli * s]`).
         * Role: Types all FTTI, FDTI, FRTI, task `period`/`wcet`/`deadline`, transport delay, and response-budget attributes.
         * Limitations: Does not restrict negative durations at type level; positivity is implied by physical context.
         */
    }
    attribute def TorqueQuantity :> ISQ::TorqueValue {
        doc
        /* What: Physical mechanical torque quantity specializing `ISQ::TorqueValue` (used with `[N * m]`).
         * Role: Types torque demands, permissible/actual torque comparisons, intervention deltas, and `limpHomeTorqueLimit`.
         * Limitations: Signed torque value (negative values denote torque-reduction requests).
         */
    }
    attribute def MassFlowRateQuantity :> ISQ::MassFlowRateValue {
        doc
        /* What: Physical mass-flow-rate quantity specializing `ISQ::MassFlowRateValue`.
         * Role: Types `IntakeAirFlow.massFlow` and `EngineSensorData.intakeAirMassFlow`.
         * Limitations: Standard SI mass-flow dimension; specific air-density corrections are outside type scope.
         */
    }
    attribute def AngularVelocityQuantity :> ISQ::AngularVelocityValue {
        doc
        /* What: Physical rotational-speed quantity specializing `ISQ::AngularVelocityValue`.
         * Role: Types `EngineSensorData.engineSpeed`.
         * Limitations: Dimensioned in SI angular velocity; RPM conversion is handled in plant simulation if needed.
         */
    }
    attribute def PressureQuantity :> ISQ::PressureValue {
        doc
        /* What: Physical pressure quantity specializing `ISQ::PressureValue`.
         * Role: Available for hydraulic brake or manifold pressure attributes across signals.
         * Limitations: `BrakePedalPosition.pressure` currently references `ISQ::PressureValue` directly (equivalent supertype).
         */
    }
    attribute def SpeedQuantity :> ISQ::SpeedValue {
        doc
        /* What: Physical linear vehicle-speed quantity specializing `ISQ::SpeedValue`.
         * Role: Types `CruiseControlRequest.targetSpeed`.
         * Limitations: Scalar speed magnitude without longitudinal direction sign.
         */
    }

    alias PercentQuantity for Real;
} // package EgasArch_Common_Units
