# features/auth

Feature dedicata all'autenticazione.

Gestisce:

- login
- registrazione
- recupero password
- logout
- sessione utente
- token access/refresh
- mock auth finché il backend non è pronto

Struttura:

- `data/`: API, mock, DTO, repository concreto.
- `domain/`: entities, repository astratti, usecase.
- `presentation/`: UI, controller, widget.
