# auth/presentation/pages

Contiene le pagine UI dell'autenticazione.

Pagine attuali:

- login
- register
- forgot password
- splash

Le pagine si occupano di interfaccia, validazione base, feedback utente e navigazione.

Pagine del flusso di autenticazione.

## File

### `splash_page.dart`
Schermata iniziale mostrata al lancio dell'app.

### `login_page.dart` ← MODIFICATO
Pagina di login. Dopo autenticazione risolve il ruolo tramite
`authState.pendingRoleSlug` letto da `AuthRoleLocalStore` (secure storage,
chiave per email) e naviga a `/home/:role`. Il commento obsoleto
"per ora mandiamo all'onboarding" è stato rimosso.

### `register_page.dart`
Pagina di registrazione multi-step con selezione ruolo.

### `verify_email_page.dart` ← MODIFICATO
Pagina verifica OTP post-registrazione. Corretta la navigazione post-verifica:
usava `session.user.role.name` che era sempre `owner` perché il datasource
Clerk non conosce il ruolo applicativo. Ora usa correttamente
`authState.pendingRoleSlug` salvato durante la registrazione.

### `forgot_password_page.dart`
Pagina recupero password con invio codice via email.