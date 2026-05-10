# auth/data/repositories

Contiene l'implementazione concreta del repository auth.

Questo layer collega il repository astratto del domain ai datasource reali o mock.

Qui decidiamo:

- quale datasource usare
- come trasformare DTO in entities
- quando salvare o cancellare token nello storage sicuro
