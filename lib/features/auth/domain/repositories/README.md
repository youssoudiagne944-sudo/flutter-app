# auth/domain/repositories

Contiene le interfacce astratte dei repository.

Qui definiamo cosa può fare l'auth, senza dire come lo fa.

Esempi:

- login
- register
- forgot password
- logout
- get current user

I usecase dipendono da queste astrazioni, non dalle implementazioni concrete.
