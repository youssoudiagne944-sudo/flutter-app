# dashboard/presentation/widgets

Widget della feature dashboard. Tutti i widget condivisi sono riusabili
tra i ruoli. I widget specifici Host sono separati per non inquinare
la logica comune.

## Widget condivisi (tutti i ruoli)

### `dashboard_header.dart`
Header con logo Affyliate, badge ruolo e bottone logout.

### `dashboard_balance_card.dart`
Card hero con saldo commissioni, tre mini-metriche (mese corrente, clienti,
conversione) e bottoni Preleva e Dettagli.

### `dashboard_quick_actions.dart`
Row di quattro action card con icona e label. Le azioni variano per ruolo
e vengono passate come lista da `DashboardData`.

### `dashboard_stat_card.dart`
Card statistica con icona, valore principale, titolo e caption.
Usata in griglia 2x2 in ogni dashboard.

### `dashboard_recent_activity.dart`
Lista attività recenti con icona, titolo, sottotitolo e badge importo.

### `dashboard_role_shell.dart`
Shell comune a tutti i ruoli. Gestisce background decorativo, scroll e
header. Smista alla view corretta tramite switch su `DashboardRole`.

## View per ruolo

### `host_dashboard_view.dart` ← MODIFICATO
View del ruolo Host. Legge tutti i dati da `hostControllerProvider` —
nessun dato hardcodato. Converte `HostExtendedData` in `DashboardData`
tramite `toDashboardData()` per alimentare i widget condivisi.
Gestisce tre stati: loading skeleton, errore fatale con retry, dati caricati.
Non accetta più il parametro `data` dall'esterno.

### `owner_dashboard_view.dart`
View del ruolo Owner. Usa ancora `DashboardData.mockForRole()` — da
collegare al backend quando disponibile, seguendo lo stesso pattern Host.

### `ambassador_dashboard_view.dart`
View del ruolo Ambassador. Stessa situazione di Owner.

## Widget specifici Host ← NUOVI

### `host_subordinates_section.dart`
Sezione gestione staff. Mostra la lista dei subordinati con nome, ruolo
e stato attivo. Permette di aggiungere nuovi collaboratori tramite bottom
sheet con form (nome, email, ruolo) e di rimuoverli con dialog di conferma.
Legge e scrive tramite `hostControllerProvider`.

### `host_qr_section.dart`
Sezione gestione QR code. Mostra la lista dei QR con label posizione,
contatore scansioni e stato. Permette di creare nuovi QR tramite bottom
sheet, copiare il link negli appunti e disattivare quelli esistenti con
dialog di conferma. Legge e scrive tramite `hostControllerProvider`.