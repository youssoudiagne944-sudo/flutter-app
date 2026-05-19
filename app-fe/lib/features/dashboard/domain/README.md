# dashboard/domain

Contiene le entità pure del dominio dashboard, senza dipendenze da Flutter o librerie esterne.

## File

### `dashboard_role.dart`
Enum `DashboardRole` con i tre ruoli supportati: `host`, `owner`, `ambassador`.
Espone `fromSlug()` per deserializzare la stringa dal router, e `label` per la UI.

### `dashboard_data.dart`
Modello condiviso `DashboardData` usato dai widget comuni (balance card, stat card,
quick actions, recent activity). Contiene il factory `mockForRole()` usato da owner
e ambassador che non hanno ancora un datasource reale.

**Modifica recente:** aggiunto `DashboardActivityData.fromJson()` per permettere
la deserializzazione delle attività ricevute dal backend nella dashboard Host.

### `host_data.dart` ← NUOVO
Entità specifiche del ruolo Host:

- `SubordinateRole` — enum con i ruoli staff: receptionist, manager, porter, housekeeper.
- `HostSubordinate` — membro dello staff con id, nome, email, ruolo, stato attivo.
- `HostQrCode` — QR code con id, label posizione, url, stato attivo, contatore scansioni.
- `HostExtendedData` — modello completo Host con tutte le metriche (balance, revenue,
  clienti, conversione, partner, QR, subordinati, attività). Espone:
  - `empty()` — factory con tutti i valori a zero, usato come stato iniziale.
  - `fromJson()` — deserializzazione dalla risposta del backend.
  - `toDashboardData()` — converte i dati reali nel formato condiviso `DashboardData`
    atteso dai widget comuni esistenti.

## Regola
Le entità di questo layer non devono importare Dio, Flutter o qualsiasi libreria
di infrastruttura. Solo Dart puro.