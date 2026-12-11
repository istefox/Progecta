import Foundation

// Every synchronised row has a UUID `id`: `ArchivioLocale.aggiorna` reads it to find the stored row.
extension RigaAzienda: Identifiable {}
extension RigaContatto: Identifiable {}
extension RigaPratica: Identifiable {}
extension RigaPraticaRiferimento: Identifiable {}
extension RigaPraticaPersona: Identifiable {}
extension RigaFaseStoria: Identifiable {}
extension RigaPallaStoria: Identifiable {}
extension RigaPuntoAperto: Identifiable {}
extension RigaStoricoModifiche: Identifiable {}
extension RigaEvento: Identifiable {}
extension RigaEventoPersona: Identifiable {}
extension RigaAllegato: Identifiable {}
extension RigaEventoAllegato: Identifiable {}
extension RigaAnnotazione: Identifiable {}
extension RigaMessaggio: Identifiable {}
extension RigaConversazione: Identifiable {}
extension RigaPostaRegola: Identifiable {}
extension RigaEtichetta: Identifiable {}
extension RigaEtichettaUso: Identifiable {}
extension RigaImpostazione: Identifiable {}
