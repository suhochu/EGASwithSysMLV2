package EgasArch_Needs_Concern {
    doc
    /* What: Stakeholder concern model defining 6 concerns (`Concern-01`–`06`), their derivation from top-level objectives, and explicit inter-concern `#GoalConflict` / `#GoalContribution` relationships.
     * Why: Translates strategic objectives into stakeholder-specific risk and quality concerns and documents why safety overrides drivability when conflicts occur.
     * Traceability: Refines `01_EgasArch_Obj_Objective`; binds stakeholders from `02_2_Needs_Stakeholder` and subject `egasContext.egas`; framed by `02_3_Safety_Goal`, `03_1_Shr_Requirement`, and `06_1_Viewpoints` (`VP-01`–`06`, 6/6 coverage).
     * Tooling: Forms the starting column of `VW-06` Safety Requirements Trace Matrix and validates 100% concern framing in ISO/IEC/IEEE 42010 viewpoint audits.
     * Limitations: Concern conflict resolution (safety wins over jerk) is documented qualitatively; numeric jerk thresholds are not modeled.
     */
    private import SPES2020SemanticLibrary::RequirementsViewpoint::*;
    private import EgasArch_Obj_Objective::*;
    private import EgasArch_Needs_Stakeholder::*;
    private import EgasArch_Ctx_Context::egasContext;
    private import RequirementDerivation::*;

    // hard concerns refine SafeTorqueObjective, soft concerns refine ResponsiveTorqueObjective
    concern <'Concern-01'> unintendedAccelerationConcern {
        doc
        /* What: Safety concern held by `Driver` and `SafetyRegulator` that the engine must not accelerate without a driver request.
         * Role: Directly framed by `SG-01` (`UnintendedAccelerationGoal`) and viewpoints `VP-02`, `VP-03`, and `VP-06`.
         * Limitations: Focuses strictly on unintended acceleration; unintended deceleration is excluded as QM in `02_3_Safety_Goal`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-02'> hardwareFailureConcern {
        doc
        /* What: Safety concern held by `SafetyRegulator` that sensor, actuator, or controller hardware faults shall not cause unintended acceleration and shall guarantee a safe state.
         * Role: Drives `SG-01`, 3-level hardware/software safety mechanisms (`LSM`/`PSM`), and viewpoints `VP-03`–`05`.
         * Limitations: Qualitative concern; specific fault modes and FTTI bounds are detailed in `EgasArch_Common_Faults` and `Catalog_SafetyTargets`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-03'> functionalSafetyConcern {
        doc
        /* What: Regulatory compliance concern held by `SafetyRegulator` requiring demonstrable conformance to ISO 26262 so faults do not injure occupants.
         * Role: Framed by `Shr-04` (`FunctionalSafetyComplianceRequirement`) and viewpoints `VP-02`, `VP-05`, and `VP-06`.
         * Limitations: Covers ISO 26262 functional safety compliance only; SOTIF (ISO 21448) and cybersecurity (ISO/SAE 21434) are out of scope.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder safetyRegulator : SafetyRegulator;
    }

    concern <'Concern-04'> torqueArbitrationConcern {
        doc
        /* What: Control-authority concern held by `Driver` and `PlatformEngineer` that conflicting torque requests and simultaneous brake/accelerator inputs shall preserve driver control.
         * Role: Derives `SG-01`, `Shr-02` (external intervention), and `Shr-05` (brake override); framed by `VP-01` and `VP-04`.
         * Limitations: Covers propulsion torque arbitration only; chassis brake-force distribution is external to EGAS.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
        stakeholder platformEngineer : PlatformEngineer;
    }

    concern <'Concern-05'> preciseControlConcern {
        doc
        /* What: Nominal control-accuracy concern held by `Driver` that engine torque shall track requested torque with small error and minimal delay.
         * Role: Derives `Shr-01` (`SteadyStatePrecisionRequirement`) and positively contributes to `Concern-06`; framed by `VP-01`.
         * Limitations: Qualitative expectation; numeric steady-state tracking limits are specified in `Catalog_RequirementTargets`.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    concern <'Concern-06'> drivabilityAndResponseConcern {
        doc
        /* What: Nominal drivability concern held by `Driver` that vehicle propulsion shall respond immediately and predictably to pedal input without jerk.
         * Role: Derives `Shr-03` (`PedalResponseRequirement`); explicitly waived during `#GoalConflict` safety/brake overrides.
         * Limitations: Jerk is treated qualitatively; longitudinal acceleration derivative (`da/dt`) is not modeled.
         */
        subject egasSystem :> egasContext.egas;
        stakeholder driver : Driver;
    }

    #GoalConflict dependency arbitrationConflictsDrivability
        from torqueArbitrationConcern
        to drivabilityAndResponseConcern {
        doc
        /* What: Goal conflict recording that immediate brake-override torque limiting introduces vehicle jerk.
         * Role: Documents the architectural resolution rule that safety arbitration takes strict priority over drivability comfort.
         */
    }
    #GoalConflict dependency hardwareFailureConflictsDrivability
        from hardwareFailureConcern
        to drivabilityAndResponseConcern {
        doc
        /* What: Goal conflict recording that fault reactions (limp-home, ICO, or full cut-off) cause abrupt torque reduction and jerk.
         * Role: Documents the resolution rule that confirmed safety reactions unconditionally override drivability criteria.
         */
    }
    #GoalContribution dependency preciseControlSupportsDrivability
        from preciseControlConcern
        to drivabilityAndResponseConcern {
        doc
        /* What: Positive goal contribution indicating that tight steady-state torque tracking and low overshoot reduce acceleration/deceleration jerk.
         * Role: Records synergy between `Shr-01` and `Shr-03` during nominal driving (`UC1`).
         */
    }

    #derivation connection unintendedAccelerationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> unintendedAccelerationConcern;
    }

    #derivation connection hardwareFailureFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> hardwareFailureConcern;
    }

    #derivation connection functionalSafetyFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> functionalSafetyConcern;
    }

    #derivation connection torqueArbitrationFromSafeTorque {
        end #original egasObjective ::> SafeTorqueObjective;
        end #derive concern ::> torqueArbitrationConcern;
    }

    #derivation connection preciseControlFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> preciseControlConcern;
    }

    #derivation connection drivabilityAndResponseFromResponsiveTorque {
        end #original egasObjective ::> ResponsiveTorqueObjective;
        end #derive concern ::> drivabilityAndResponseConcern;
    }
} // package EgasArch_Needs_Concern
