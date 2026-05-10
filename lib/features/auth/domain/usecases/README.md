# auth/domain/usecases

Contiene le azioni principali della feature auth.

Ogni usecase rappresenta un'operazione chiara:

- login
- register
- forgot password
- logout
- get current user

Il controller chiama i usecase. I usecase chiamano il repository astratto. Così la UI resta pulita e testabile.
