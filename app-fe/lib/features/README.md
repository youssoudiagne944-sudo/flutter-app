# features

Contiene le funzionalità principali dell'app.

Ogni feature importante deve seguire questa struttura:

- `data/`: datasource, DTO, repository implementation.
- `domain/`: entities, repository astratti, usecase.
- `presentation/`: controller, pagine, widget.

La presentation non deve sapere se sotto usiamo mock, Dio, Clerk, backend custom o altro.
