# auth/presentation/controllers

Contiene il controller auth basato su Riverpod.

Gestisce lo stato della UI:

- loading
- errore
- sessione
- email recupero password inviata

Il controller non chiama Dio direttamente. Usa i usecase del domain layer.
