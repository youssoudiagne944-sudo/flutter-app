# auth/data

Layer concreto della feature auth.

Qui stanno le classi che sanno come ottenere o inviare dati.

Contiene:

- `datasources/`: mock o backend reale tramite Dio.
- `dtos/`: oggetti per serializzare/deserializzare JSON.
- `repositories/`: implementazione concreta del repository astratto.

Se cambia backend o payload JSON, si modifica principalmente questo layer.
