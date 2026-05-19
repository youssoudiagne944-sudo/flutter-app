# dashboard/presentation/controllers

Controller Riverpod della feature dashboard.

## File

### `host_controller.dart` ← NUOVO
Controller per il ruolo Host basato su `StateNotifier`.

**`HostState`** — stato immutabile con:
- `isLoading` — true durante le chiamate di rete
- `data` — `HostExtendedData` ricevuta dal backend, null finché non arriva
- `errorMessage` — messaggio di errore non fatale da mostrare in un banner

**`HostController`** — chiama il datasource e aggiorna lo stato locale
ottimisticamente senza ricaricare tutto dal backend ad ogni azione. Metodi:
- `load()` — carica tutti i dati Host, chiamato automaticamente alla creazione
- `addSubordinate()` — aggiunge staff e aggiorna la lista localmente
- `removeSubordinate()` — rimuove staff e aggiorna la lista localmente
- `createQrCode()` — crea QR e incrementa il contatore `activeQrCodes`
- `deactivateQrCode()` — disattiva QR e decrementa il contatore `activeQrCodes`

**`hostControllerProvider`** — provider Riverpod da usare nei widget con
`ref.watch(hostControllerProvider)` per leggere lo stato e
`ref.read(hostControllerProvider.notifier)` per chiamare i metodi.

**`hostDataSourceProvider`** — provider del datasource. Attualmente punta a
`HostMockDataSource`. Sostituire con `HostRemoteDataSource` quando il backend
è pronto.