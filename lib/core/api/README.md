# core/api

Contiene il client HTTP centrale dell'app.

Attualmente usiamo Dio per comunicare con il backend REST.

Qui gestiamo:

- base URL
- timeout
- interceptor
- header auth
- access token
- refresh token

La UI non deve mai usare Dio direttamente. Le chiamate API partono dai datasource nel data layer.
