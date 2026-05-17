# auth/data/datasources

Contiene le sorgenti dati dell'auth.

- `auth_mock_datasource.dart`: risposte finte per sviluppare senza backend.
- `auth_remote_datasource.dart`: chiamate reali tramite Dio verso il backend.

Con `useMockAuth = true` usiamo il mock.
Con `useMockAuth = false` Dio chiamerà gli endpoint reali.
