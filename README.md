# Backlitly

App iPhone (iOS 26, SwiftUI) che raccoglie notizie da fonti attendibili per temi,
notizie locali e norme di UE, Stati Uniti e Cina. Nessuna API a pagamento, nessun server, nessuna chiave.

- **Notizie:** feed RSS/Atom elencati in `Backlitly/Models/Catalog.swift`.
- **Città:** testate locali per provincia in `Backlitly/Resources/testate.txt`; comuni da dati Istat (CC BY 3.0 IT).
- **Leggi e direttive:** fonti UE, USA e Cina con confronto degli argomenti.
- **Traduzione:** framework Translation di Apple, sul telefono.
- **Sintesi:** modello AI di Apple sul telefono; senza Apple Intelligence, breve estratto tradotto.

## Pubblicazione su TestFlight (come English Train)

1. Crea su GitHub il repository `adverzjo/backlitly-ios`. Se è pubblico, le build sono gratuite.
2. Aggiungi gli stessi 6 segreti di English Train (elenco in `.github/workflows/release-testflight.yml`).
3. Su developer.apple.com crea l'App ID `com.adverzjo.backlitly` e un profilo App Store Connect
   collegato al certificato Apple Distribution esistente. Salvalo come
   `signing/Backlitly_App_Store.mobileprovision`.
4. Su App Store Connect crea l'app con quel bundle ID.
5. Actions → Release to TestFlight → Run workflow.

A ogni push su `main`, "App build (simulator)" controlla che il codice compili.

## Da verificare prima dell'App Store

Condizioni di riuso di ogni feed. L'app legge gli articoli per riassumerli sul telefono e mostra titolo, data, sintesi, fonte e link.
