package EgasArch_Common_Metadata {
    doc
    /* What: Project-specific metadata specialization package binding the item-independent `EgasSafetyMechanism` stereotype to the gasoline EGAS item's strongly-typed `FaultModeKind`.
     * Why: Keeps domain-independent semantic libraries decoupled from project fault enums while still enabling type-safe reasoner coverage checks across the EGAS model.
     * Traceability: Specializes `EgasSemanticLibrary::SafetyMechanisms::EgasSafetyMechanism`; applied to all 22 active SM elements across `02_Lwb_Logical`, `01_Tv_hardware`, `02_Tv_Tasks`, and `03_Tv_Deployment`; filtered by `VW-08`.
     * Tooling: Primary metadata predicate for `VW-08` Safety Mechanism Catalog Matrix and SysML v2 reasoner fault-coverage queries.
     * Limitations: Contains only the single item-level SM specialization; all generic traceability, SPES, and ISO 26262 metadata live in `Library/`.
     */
    private import EgasSemanticLibrary::SafetyMechanisms::EgasSafetyMechanism;
    private import EgasArch_Common_Enums::FaultModeKind;

    metadata def EgasItemSafetyMechanism :> EgasSafetyMechanism {
        doc
        /* What: Gasoline EGAS item specialization of `EgasSafetyMechanism` adding strongly-typed `targetFaults : FaultModeKind [1..*]`.
         * Why: Prevents silent typos in string-based `targetFaultModes` and lets reasoners cross-check SM coverage directly against `FaultModeKind`.
         * Links: Annotates `LSM-01`–`05`, `SM-HW-01`–`02`, `SM-PT-01`–`02`, `SM-CH-01`–`04`, `SM-TK-01`–`04`, and `PSM-01`–`05`.
         * Tooling: Consumed by `VW-08` catalog views and automated SM-to-Fault coverage audits.
         * Limitations: Attached strictly to active detection/reaction/end-to-end SM elements; generic host nodes (`mcu`) and fault targets (`pedalHw`, `throttleHw`) are intentionally untagged.
         */
        attribute targetFaults : FaultModeKind [1..*];
    }
} // package EgasArch_Common_Metadata
