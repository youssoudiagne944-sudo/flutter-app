/// Validatori frontend per i form di autenticazione.
/// Servono solo a bloccare errori banali prima della chiamata backend.
/// La validazione definitiva resta comunque lato backend.
class AuthValidators {
  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Inserisci la tua email.';
    }

    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+');

    if (!regex.hasMatch(email)) {
      return 'Inserisci un’email valida.';
    }

    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Inserisci la password.';
    }

    if (password.length < 8) {
      return 'La password deve contenere almeno 8 caratteri.';
    }

    return null;
  }

  static String? validateFullName(String? value) {
    final fullName = value?.trim() ?? '';

    if (fullName.isEmpty) {
      return 'Inserisci nome e cognome.';
    }

    if (fullName.length < 3) {
      return 'Il nome deve contenere almeno 3 caratteri.';
    }

    return null;
  }

  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';

    if (phone.isEmpty) {
      return 'Inserisci il numero di telefono.';
    }

    if (phone.length < 8) {
      return 'Inserisci un numero di telefono valido.';
    }

    return null;
  }
}
