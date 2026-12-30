// Checks what the visitor is told when a contact form cannot be sent, and what leaves
// with the form. No request goes out: the HTTP client is a fake one.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:sio2_renovations_frontend/api/contact_form_api.dart';
import 'package:sio2_renovations_frontend/data/contact_form_messages_data.dart';
import 'package:sio2_renovations_frontend/models/contact_form_request_model.dart';
import 'package:sio2_renovations_frontend/widgets/files_picker_widget.dart';

/// Builds a form; a request type makes it a customer form, otherwise a partner one.
ContactFormRequestModel buildRequest({String? requestType, List<PickedFile>? files}) => ContactFormRequestModel(
      requestType: requestType,
      lastName: 'Martin',
      firstName: 'Anne',
      company: '',
      email: 'visitor@example.org',
      phone: '',
      message: 'Hello',
      files: files,
    );

/// Sends a form through [client] and returns the message shown to the visitor.
Future<String> failureMessage(http.Client client, {String? requestType, Duration? timeout}) async {
  try {
    await ContactFormApi.send(buildRequest(requestType: requestType), client: client, timeout: timeout ?? const Duration(seconds: 5));
  } on ContactFormException catch (error) {
    return error.message;
  }
  fail('the form should not have been accepted');
}

void main() {
  setUpAll(() => dotenv.testLoad(fileInput: 'PARTNER_BACKEND_API_URL=https://api.test/partner\nCUSTOMER_BACKEND_API_URL=https://api.test/customer'));

  for (final requestType in [null, 'Quote']) {
    final form = requestType == null ? 'partner' : 'customer';

    test('$form form: an accepted form does not raise an error', () async {
      final client = MockClient((_) async => http.Response('{"result":true}', 200));
      await ContactFormApi.send(buildRequest(requestType: requestType), client: client);
    });

    test('$form form: the reason given by the server is shown as is', () async {
      const reason = 'Un des champs contient trop de texte.';
      final client = MockClient((_) async => http.Response.bytes(utf8.encode(jsonEncode({'result': false, 'error': reason})), 200));
      expect(await failureMessage(client, requestType: requestType), reason);
    });

    test('$form form: a blocked request gives a clear message', () async {
      // What the browser reports when the host blocks the request (sending limit)
      final client = MockClient((_) async => throw http.ClientException('Failed to fetch'));
      expect(await failureMessage(client, requestType: requestType), ContactFormMessages.sendingFailed);
    });

    test('$form form: a server failure does not show technical details', () async {
      final client = MockClient((_) async => http.Response('<html>535 login</html>', 500));
      expect(await failureMessage(client, requestType: requestType), ContactFormMessages.sendingFailed);
    });

    test('$form form: an unreadable answer gives a clear message', () async {
      final client = MockClient((_) async => http.Response('<html>', 200));
      expect(await failureMessage(client, requestType: requestType), ContactFormMessages.sendingFailed);
    });

    test('$form form: no answer in time does not claim the form was lost', () async {
      final client = MockClient((_) => Completer<http.Response>().future);
      expect(
        await failureMessage(client, requestType: requestType, timeout: const Duration(milliseconds: 50)),
        ContactFormMessages.sendingUnconfirmed,
      );
    });
  }

  test('an attached photo leaves with the form, under its name', () async {
    late String body;
    final client = MockClient((request) async {
      body = latin1.decode(request.bodyBytes);
      return http.Response('{"result":true}', 200);
    });
    final photo = PickedFile(_NamedFile('salon.jpg'), 3, false);
    await ContactFormApi.send(buildRequest(requestType: 'Quote', files: [photo]), client: client);
    expect(body, contains('filename="salon.jpg"'));
  });
}

/// File in memory with a chosen name (outside the web, XFile takes its name from a path).
class _NamedFile extends XFile {
  _NamedFile(this._name) : super.fromData(Uint8List.fromList([1, 2, 3]));
  final String _name;
  @override
  String get name => _name;
}
