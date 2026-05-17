# lib

Cartella principale del frontend Flutter di Affyliate.

La struttura segue Clean Architecture feature-first.

- `app/`: configurazione generale, dependency injection e router.
- `core/`: elementi condivisi come API client, storage, tema, errori e validatori.
- `features/`: funzionalità principali divise per dominio.
- `shared/`: servizi condivisi tra più feature.
- `main.dart`: punto di ingresso dell'app.

Regola principale: la UI non deve mai chiamare direttamente backend, storage o servizi esterni. Ogni flusso deve passare da controller, usecase, repository astratto e implementazione concreta nel data layer.
