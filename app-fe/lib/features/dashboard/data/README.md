# dashboard/data

Layer dati della feature dashboard. Contiene i datasource che comunicano
con il backend o simulano le chiamate in locale.

## Struttura
data/
└── datasources/
└── host_datasource.dart
## File

### `datasources/host_datasource.dart` ← NUOVO
Gestisce tutte le chiamate di rete per il ruolo Host.

Espone l'interfaccia astratta `HostDataSource` con i metodi:
- `getHostData()` — recupera la dashboard completa dell'host
- `addSubordinate()` — aggiunge un membro dello staff
- `removeSubordinate()` — rimuove un membro dello staff
- `createQrCode()` — genera un nuovo QR code
- `deactivateQrCode()` — disattiva un QR code esistente

**`HostMockDataSource`** — implementazione locale attualmente attiva.
Restituisce `HostExtendedData.empty()` con dati a zero e simula latenza di rete.
Da usare durante lo sviluppo finché il backend non è pronto.

**`HostRemoteDataSource`** — implementazione reale con Dio, già scritta e pronta.
Chiama questi endpoint sul backend admin:
- `GET /api/host/dashboard` — dati completi dashboard
- `POST /api/host/subordinates` — aggiunge subordinato
- `DELETE /api/host/subordinates/:id` — rimuove subordinato
- `POST /api/host/qr-codes` — crea QR code
- `DELETE /api/host/qr-codes/:id` — disattiva QR code

Per attivare il backend reale, aprire `host_controller.dart` e sostituire
`HostMockDataSource()` con `HostRemoteDataSource(dio: ref.watch(dioProvider))`.
Assicurarsi che il base URL sia configurato in `lib/core/api/dio_client.dart`.