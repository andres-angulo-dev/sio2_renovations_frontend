// For only Web, is called by ContactFormService. Version with multipart/form-data (text + files).
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../data/contact_form_messages_data.dart';
import '../models/contact_form_request_model.dart';

/// The form was not sent. [message] is written for the visitor, in French.
class ContactFormException implements Exception {
  final String message;
  const ContactFormException(this.message);

  @override
  String toString() => message;
}

class ContactFormApi {
  // Long enough for the largest upload (about 4 MB) on a slow mobile connection
  static const Duration _defaultTimeout = Duration(seconds: 90);

  /// Sends a contact form and completes when the server has accepted it.
  /// Throws a [ContactFormException] in every other case.
  /// [client] and [timeout] are only replaced by the tests.
  static Future<void> send(ContactFormRequestModel request, {http.Client? client, Duration timeout = _defaultTimeout}) async {
    final httpClient = client ?? http.Client();

    try {
      final response = await _post(request, httpClient).timeout(timeout);
      final Object? answer = response.statusCode == 200 ? jsonDecode(utf8.decode(response.bodyBytes)) : null;

      if (answer is Map && answer['result'] == true) return;

      // The server explains its refusals in French, for the visitor (e.g. file not accepted)
      final Object? reason = answer is Map ? answer['error'] : null;
      throw ContactFormException(reason is String ? reason : ContactFormMessages.sendingFailed);
    } on ContactFormException {
      rethrow;
    } on TimeoutException {
      throw const ContactFormException(ContactFormMessages.sendingUnconfirmed);
    } catch (error) {
      // Blocked request, lost connection, unreadable answer: the details are for the console
      debugPrint('Contact form not sent: $error');
      throw const ContactFormException(ContactFormMessages.sendingFailed);
    } finally {
      httpClient.close();
    }
  }

  /// Builds the request of the right form and returns the raw answer of the server.
  static Future<http.Response> _post(ContactFormRequestModel request, http.Client client) async {
    final backendUrl = request.requestType == null ? dotenv.env['PARTNER_BACKEND_API_URL'] : dotenv.env['CUSTOMER_BACKEND_API_URL'];

    if (backendUrl == null || backendUrl.isEmpty) {
      throw Exception('Missing or invalid BACKEND API URL');
    }

    final uri = Uri.parse(backendUrl);

    // CASE n°1 PartnersScreen -> JSON Method (req.body)
    if (request.requestType == null) {
      // Send request as JSON (no files, only req.body)
      return client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(request.toJson()),
      );
    }

    //  CASE n°2 ContactScreen -> multipart/form-data Method (req.files)
    final httpRequest = http.MultipartRequest("POST", uri); // Create a multipart request (supports text fields + file uploads)

    // Add text fields to multipart request (these go into req.body)
    httpRequest.fields['requestType'] = request.requestType ?? '';
    httpRequest.fields['firstName'] = request.firstName;
    httpRequest.fields['lastName'] = request.lastName;
    httpRequest.fields['company'] = request.company;
    httpRequest.fields['email'] = request.email;
    httpRequest.fields['phone'] = request.phone;
    httpRequest.fields['message'] = request.message;
    if (request.typeWork != null) {
      httpRequest.fields['typeWork'] = request.typeWork!.join(',');
    }
    if (request.startDate != null) {
      httpRequest.fields['startDate'] = request.startDate!;
    }
    if (request.address != null) {
      httpRequest.fields['address'] = request.address!;
    }

    // Add files to multipart request (these go into req.files)
    if (request.files != null && request.files!.isNotEmpty) {
      for (var picked in request.files!) {
        final bytes = await picked.file.readAsBytes();  // On Web: read file bytes directly

        httpRequest.files.add(
          http.MultipartFile.fromBytes(
            'files', // Backend expects this key
            bytes,
            filename: picked.file.name,
          )
        );
      }
    }

    // Send multipart request and convert StreamedResponse to http.Response
    return http.Response.fromStream(await client.send(httpRequest));
  }
}



// // Is called by ContactFormService
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:flutter_dotenv/flutter_dotenv.dart';
// import '../models/contact_form_request_model.dart';

// class ContactFormApi {
//   static Future<bool> send(ContactFormRequestModel request) async {
//     final backendUrl = request.requestType == null ? dotenv.env['PARTNER_URL'] : dotenv.env['CUSTOMER_URL'];

//     if (backendUrl == null || backendUrl.isEmpty) {
//       throw Exception('Missing or invalid backend URL');
//     }

//     final uri = Uri.parse(backendUrl);

//     final response = await http.post(
//       uri,
//       headers: {'Content-Type': 'application/json'},
//       body: jsonEncode(request.toJson()),
//     );

//     if (response.statusCode == 200) {
//       final responseData = jsonDecode(response.body);
//       if (responseData['result'] == true) {
//         return true;
//       } else {
//         // Error message returned by the backend
//         throw Exception(responseData['error'] ?? 'Unknown error on the server side');
//       }
//     } else {
//       // HTTP error (ex: 500, 404…)
//       throw Exception(
//         'Network error (${response.statusCode}) : ${response.reasonPhrase}',
//       );
//     }
//   }
// }
