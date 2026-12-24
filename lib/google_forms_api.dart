import 'dart:convert';
import 'dart:io';

import 'dough_math.dart';

const String googleFormsScope = 'https://www.googleapis.com/auth/forms.body';
const String oauthPlaygroundUrl = 'https://developers.google.com/oauthplayground';
const String googleFormsConsoleUrl =
    'https://console.cloud.google.com/apis/library/forms.googleapis.com';

class CreatedGoogleForm {
  final String formId;
  final String responderUri;
  final String editUri;
  final bool published;

  const CreatedGoogleForm({
    required this.formId,
    required this.responderUri,
    required this.editUri,
    required this.published,
  });
}

class GoogleFormsApiException implements Exception {
  final int? statusCode;
  final String message;

  const GoogleFormsApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class FormsHttpResponse {
  final int statusCode;
  final String body;

  const FormsHttpResponse(this.statusCode, this.body);
}

typedef FormsPostFn = Future<FormsHttpResponse> Function(
  Uri uri,
  Map<String, String> headers,
  String jsonBody,
);

Map<String, dynamic> buildCreateFormPayload({
  required PizzaEvent event,
  required String dateLabel,
}) {
  final titleBase =
      event.title.trim().isEmpty ? 'Pizza Night' : event.title.trim();
  final formTitle = dateLabel.isNotEmpty ? '$titleBase — $dateLabel' : titleBase;
  return {
    'info': {
      'title': formTitle,
      'documentTitle': formTitle,
    },
  };
}

Map<String, dynamic> buildBatchUpdatePayload({
  required PizzaEvent event,
  required String dateLabel,
  required List<ToppingItem> toppings,
}) {
  final titleBase =
      event.title.trim().isEmpty ? 'Pizza Night' : event.title.trim();
  final descParts = <String>[
    'RSVP for $titleBase!',
    if (dateLabel.isNotEmpty) 'When: $dateLabel',
    if (event.location.trim().isNotEmpty) 'Where: ${event.location.trim()}',
    if (event.note.trim().isNotEmpty) event.note.trim(),
  ];

  final toppingOptions = <Map<String, dynamic>>[
    for (final name in resolveFormToppings(toppings)) {'value': name},
    {'isOther': true},
  ];

  final guestOptions = <Map<String, dynamic>>[
    for (var i = 1; i <= 10; i++) {'value': '$i'},
  ];

  return {
    'requests': [
      {
        'updateFormInfo': {
          'info': {'description': descParts.join('\n')},
          'updateMask': 'description',
        },
      },
      {
        'createItem': {
          'item': {
            'title': 'Your name',
            'questionItem': {
              'question': {
                'required': true,
                'textQuestion': {'paragraph': false},
              },
            },
          },
          'location': {'index': 0},
        },
      },
      {
        'createItem': {
          'item': {
            'title': 'Are you coming?',
            'questionItem': {
              'question': {
                'required': true,
                'choiceQuestion': {
                  'type': 'RADIO',
                  'options': [
                    {'value': 'Yes, count me in!'},
                    {'value': "Sorry, can't make it"},
                  ],
                },
              },
            },
          },
          'location': {'index': 1},
        },
      },
      {
        'createItem': {
          'item': {
            'title': 'How many are you? (if coming)',
            'questionItem': {
              'question': {
                'required': false,
                'choiceQuestion': {
                  'type': 'DROP_DOWN',
                  'options': guestOptions,
                },
              },
            },
          },
          'location': {'index': 2},
        },
      },
      {
        'createItem': {
          'item': {
            'title': 'Which toppings would you like?',
            'questionItem': {
              'question': {
                'required': false,
                'choiceQuestion': {
                  'type': 'CHECKBOX',
                  'options': toppingOptions,
                },
              },
            },
          },
          'location': {'index': 3},
        },
      },
      {
        'createItem': {
          'item': {
            'title': 'Comments / allergies / requests',
            'questionItem': {
              'question': {
                'required': false,
                'textQuestion': {'paragraph': true},
              },
            },
          },
          'location': {'index': 4},
        },
      },
    ],
  };
}

Map<String, dynamic> buildPublishSettingsPayload() {
  return {
    'publishSettings': {
      'publishState': {
        'isPublished': true,
        'isAcceptingResponses': true,
      },
    },
    'updateMask': 'publishState',
  };
}

Future<FormsHttpResponse> _defaultPost(
  Uri uri,
  Map<String, String> headers,
  String jsonBody,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final req = await client.postUrl(uri);
    headers.forEach((k, v) => req.headers.set(k, v));
    final bytes = utf8.encode(jsonBody);
    req.contentLength = bytes.length;
    req.add(bytes);
    final resp = await req.close().timeout(const Duration(seconds: 25));
    final body = await resp.transform(utf8.decoder).join();
    return FormsHttpResponse(resp.statusCode, body);
  } on SocketException {
    throw const GoogleFormsApiException(
      'Network error — check your internet connection.',
    );
  } on HttpException catch (e) {
    throw GoogleFormsApiException('HTTP error: ${e.message}');
  } finally {
    client.close(force: true);
  }
}

String _extractErrorMessage(String rawBody, int statusCode) {
  try {
    final json = jsonDecode(rawBody);
    if (json is Map<String, dynamic>) {
      final err = json['error'];
      if (err is Map<String, dynamic> && err['message'] is String) {
        final msg = err['message'] as String;
        if (statusCode == 401) {
          return 'Invalid or expired OAuth token ($msg). Generate a fresh token in OAuth Playground.';
        }
        if (statusCode == 403) {
          return 'Permission denied ($msg). Ensure scope "$googleFormsScope" is authorized.';
        }
        return msg;
      }
    }
  } catch (_) {
    // Fallback to generic message below
  }
  if (statusCode == 401) {
    return 'Invalid or expired OAuth token (HTTP 401). Generate a fresh token in OAuth Playground.';
  }
  if (statusCode == 403) {
    return 'Permission denied (HTTP 403). Ensure scope "$googleFormsScope" is authorized.';
  }
  return 'Google Forms API error (HTTP $statusCode).';
}

Future<CreatedGoogleForm> createAuthenticatedGoogleForm({
  required String accessToken,
  required PizzaEvent event,
  required String dateLabel,
  required List<ToppingItem> toppings,
  FormsPostFn post = _defaultPost,
}) async {
  var token = accessToken.trim();
  if (token.toLowerCase().startsWith('bearer ')) {
    token = token.substring(7).trim();
  }
  if (token.isEmpty) {
    throw const GoogleFormsApiException('Paste an OAuth access token first.');
  }

  final headers = {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json; charset=utf-8',
  };

  // 1. Create the empty form
  final createResp = await post(
    Uri.parse('https://forms.googleapis.com/v1/forms'),
    headers,
    jsonEncode(buildCreateFormPayload(event: event, dateLabel: dateLabel)),
  );
  if (createResp.statusCode < 200 || createResp.statusCode >= 300) {
    throw GoogleFormsApiException(
      _extractErrorMessage(createResp.body, createResp.statusCode),
      statusCode: createResp.statusCode,
    );
  }

  final createdJson = jsonDecode(createResp.body) as Map<String, dynamic>;
  final formId = createdJson['formId'] as String?;
  if (formId == null || formId.isEmpty) {
    throw const GoogleFormsApiException(
      'Google Forms API response did not include a formId.',
    );
  }

  // 2. Add description and all 5 RSVP/toppings/comments questions
  final batchResp = await post(
    Uri.parse('https://forms.googleapis.com/v1/forms/$formId:batchUpdate'),
    headers,
    jsonEncode(buildBatchUpdatePayload(
      event: event,
      dateLabel: dateLabel,
      toppings: toppings,
    )),
  );
  if (batchResp.statusCode < 200 || batchResp.statusCode >= 300) {
    throw GoogleFormsApiException(
      _extractErrorMessage(batchResp.body, batchResp.statusCode),
      statusCode: batchResp.statusCode,
    );
  }

  // 3. Publish the form so friends with the link can submit responses immediately
  var published = false;
  try {
    final pubResp = await post(
      Uri.parse(
          'https://forms.googleapis.com/v1/forms/$formId:setPublishSettings'),
      headers,
      jsonEncode(buildPublishSettingsPayload()),
    );
    published = pubResp.statusCode >= 200 && pubResp.statusCode < 300;
  } catch (_) {
    // Non-fatal: legacy forms don't require setPublishSettings
  }

  final responderUri = (createdJson['responderUri'] as String?)?.trim();
  final finalResponder = (responderUri != null && responderUri.isNotEmpty)
      ? responderUri
      : 'https://docs.google.com/forms/d/$formId/viewform';

  return CreatedGoogleForm(
    formId: formId,
    responderUri: finalResponder,
    editUri: 'https://docs.google.com/forms/d/$formId/edit',
    published: published,
  );
}
