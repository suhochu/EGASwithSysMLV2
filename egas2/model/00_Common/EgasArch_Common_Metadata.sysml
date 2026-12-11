package EgasArch_Common_Metadata {
    doc
    /* Project-specific metadata specialization for the gasoline E-Gas item.
     * Reusable metadata definitions have been migrated to the 4 Semantic Libraries:
     *   - `SystemArchitectureSemanticLibrary::Traceability`: `SourceRef`, `ArchitecturalDecision`
     *   - `SPES2020SemanticLibrary`: `GoalData`, `AbstractionLayer`, `GoalConflict`, `GoalContribution`
     *   - `FunctionalSafetySemanticLibrary`: `SafetyMechanism`, `MitigatesFault`, `<CCF>`, `<FFI>`
     *   - `EgasSemanticLibrary::SafetyMechanisms`: `EgasSafetyMechanism` (`monitoringLevel`, `egasCategory`)
     */
    private import EgasSemanticLibrary::SafetyMechanisms::EgasSafetyMechanism;
    private import EgasArch_Common_Enums::FaultModeKind;

    metadata def EgasItemSafetyMechanism :> EgasSafetyMechanism {
        doc
        /* Gasoline E-Gas item specialization of `EgasSafetyMechanism` binding
         * strongly-typed project fault modes (`FaultModeKind`) for reasoner-checked
         * safety mechanism coverage across LV/TV.
         */
        attribute targetFaults : FaultModeKind [1..*];
    }
} // package EgasArch_Common_Metadata
