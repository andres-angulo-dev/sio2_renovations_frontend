import '../utils/global_others.dart';

// What the visitor reads when a contact form could not be sent.
class ContactFormMessages {
  ContactFormMessages._(); // private constructor to prevent instantiation

  // The browser hides why a request was blocked, so the sending limit (10 minutes) and a
  // lost connection cannot be told apart: one message covers both.
  static const String sendingFailed =
      'Votre message n’a pas pu être envoyé.\n'
      'Vérifiez votre connexion et réessayez dans 10 minutes, ou appelez-nous au ${GlobalPersonalData.contactPhone}.';

  // No answer in time: the form may have arrived all the same, so do not push for a second one.
  static const String sendingUnconfirmed =
      'Nous n’avons pas pu confirmer l’envoi de votre message.\n'
      'Si vous recevez un accusé de réception par e-mail, il est bien arrivé. Sinon, appelez-nous au ${GlobalPersonalData.contactPhone}.';
}
