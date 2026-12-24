import 'dart:convert';
import 'dart:io';

import 'dough_math.dart';

const String googleFormsBodyScope =
    'https://www.googleapis.com/auth/forms.body';
const String googleFormsResponsesScope =
    'https://www.googleapis.com/auth/forms.responses.readonly';
const List<String> googleFormsScopes = [
  googleFormsBodyScope,
  googleFormsResponsesScope,
];

const String androidPackageName = 'com.poolish.pizza_dough_calculator';
const String debugKeystoreSha1 =
    'D2:22:7A:5B:3C:F1:60:00:B3:63:5A:31:8B:6B:DA:17:75:D6:F0:51';
const String compileTimeServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue:
      '593064806156-ev9vemumkfirjqnhssl1nfgfbft9sl63.apps.googleusercontent.com',
);

const String oauthPlaygroundUrl =
    'https://developers.google.com/oauthplayground';
const String googleFormsConsoleUrl =
    'https://console.cloud.google.com/apis/library/forms.googleapis.com';
const String googleCredentialsConsoleUrl =
    'https://console.cloud.google.com/apis/credentials';
const String googleConsentConsoleUrl =
    'https://console.cloud.google.com/apis/credentials/consent';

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

class ParsedFormLink {
  final String? formId;
  final bool isResponderOnlyUrl;

  const ParsedFormLink({
    this.formId,
    this.isResponderOnlyUrl = false,
  });
}

/// Extracts the Google Forms document `formId` from an Edit URL, View URL,
/// or raw ID. Published responder URLs (`/forms/d/e/...`) cannot be queried
/// via the Forms REST API, so those are flagged with [isResponderOnlyUrl].
ParsedFormLink extractGoogleFormId(String rawInput) {
  final s = rawInput.trim();
  if (s.isEmpty) return const ParsedFormLink();

  if (s.contains('/forms/d/e/')) {
    return const ParsedFormLink(isResponderOnlyUrl: true);
  }

  final urlMatch = RegExp(r'/forms/d/([a-zA-Z0-9_-]{10,})').firstMatch(s);
  if (urlMatch != null) {
    return ParsedFormLink(formId: urlMatch.group(1));
  }

  final rawIdMatch = RegExp(r'^[a-zA-Z0-9_-]{15,}$').firstMatch(s);
  if (rawIdMatch != null) {
    return ParsedFormLink(formId: s);
  }

  return const ParsedFormLink();
}

enum RsvpStatus { yes, no, unknown }

class FormRsvpEntry {
  final String responseId;
  final DateTime? submittedAt;
  final String name;
  final RsvpStatus status;
  final int partySize;
  final List<String> toppings;
  final String comments;
  final List<MapEntry<String, String>> extraAnswers;

  const FormRsvpEntry({
    required this.responseId,
    this.submittedAt,
    required this.name,
    required this.status,
    required this.partySize,
    required this.toppings,
    required this.comments,
    this.extraAnswers = const [],
  });
}

class FormResultsSummary {
  final String formId;
  final String formTitle;
  final String responderUri;
  final String editUri;
  final int totalResponses;
  final int comingResponses;
  final int notComingResponses;
  final int totalHeadcount;
  final Map<String, int> toppingCounts;
  final List<FormRsvpEntry> entries;
  final DateTime fetchedAt;

  const FormResultsSummary({
    required this.formId,
    required this.formTitle,
    required this.responderUri,
    required this.editUri,
    required this.totalResponses,
    required this.comingResponses,
    required this.notComingResponses,
    required this.totalHeadcount,
    required this.toppingCounts,
    required this.entries,
    required this.fetchedAt,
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

typedef FormsGetFn = Future<FormsHttpResponse> Function(
  Uri uri,
  Map<String, String> headers,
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

Future<FormsHttpResponse> _defaultGet(
  Uri uri,
  Map<String, String> headers,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final req = await client.getUrl(uri);
    headers.forEach((k, v) => req.headers.set(k, v));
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
          return 'Session expired or invalid token ($msg). Please sign in again.';
        }
        if (statusCode == 403) {
          return 'Permission denied ($msg). Make sure Google Forms scopes are granted and your account owns this form.';
        }
        if (statusCode == 404) {
          return 'Form not found ($msg). Double-check the Form ID from the Edit URL.';
        }
        return msg;
      }
    }
  } catch (_) {
    // Fallback below
  }
  if (statusCode == 401) {
    return 'Session expired or invalid token (HTTP 401). Please sign in again.';
  }
  if (statusCode == 403) {
    return 'Permission denied (HTTP 403). Make sure Google Forms scopes are granted.';
  }
  if (statusCode == 404) {
    return 'Form not found (HTTP 404). Double-check the Form ID from the Edit URL.';
  }
  return 'Google Forms API error (HTTP $statusCode).';
}

String _normalizeToken(String raw) {
  var token = raw.trim();
  if (token.toLowerCase().startsWith('bearer ')) {
    token = token.substring(7).trim();
  }
  return token;
}

Future<CreatedGoogleForm> createAuthenticatedGoogleForm({
  required String accessToken,
  required PizzaEvent event,
  required String dateLabel,
  required List<ToppingItem> toppings,
  FormsPostFn post = _defaultPost,
}) async {
  final token = _normalizeToken(accessToken);
  if (token.isEmpty) {
    throw const GoogleFormsApiException(
      'Sign in with Google (or paste an OAuth token) first.',
    );
  }

  final headers = {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json; charset=utf-8',
  };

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
    // Non-fatal for legacy forms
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

enum _QuestionRole { name, coming, partySize, toppings, comments, other }

_QuestionRole _classifyQuestion(String title) {
  final t = title.toLowerCase();
  if (t.contains('topping')) return _QuestionRole.toppings;
  if (t.contains('coming') ||
      t.contains('attend') ||
      t.contains('rsvp') ||
      t.contains('join')) {
    return _QuestionRole.coming;
  }
  if (t.contains('how many') ||
      t.contains('guest') ||
      t.contains('people') ||
      t.contains('party') ||
      t.contains('count') ||
      t.contains('number')) {
    return _QuestionRole.partySize;
  }
  if (t.contains('comment') ||
      t.contains('allerg') ||
      t.contains('request') ||
      t.contains('note')) {
    return _QuestionRole.comments;
  }
  if (t.contains('name') || t.contains('who')) return _QuestionRole.name;
  return _QuestionRole.other;
}

RsvpStatus _parseRsvpStatus(String value) {
  final v = value.trim().toLowerCase();
  if (v.isEmpty) return RsvpStatus.unknown;
  if (v.startsWith('yes') ||
      v.contains('count me in') ||
      v.contains("i'm in") ||
      v.contains('im in') ||
      v == 'coming') {
    return RsvpStatus.yes;
  }
  if (v.startsWith('no') ||
      v.contains("can't") ||
      v.contains('cannot') ||
      v.contains('sorry') ||
      v.contains('not coming')) {
    return RsvpStatus.no;
  }
  return RsvpStatus.unknown;
}

List<String> _extractTextAnswers(Map<String, dynamic> answerObj) {
  final textAnswers = answerObj['textAnswers'];
  if (textAnswers is! Map<String, dynamic>) return const [];
  final list = textAnswers['answers'];
  if (list is! List<dynamic>) return const [];
  return list
      .whereType<Map<String, dynamic>>()
      .map((a) => (a['value'] as String? ?? '').trim())
      .where((v) => v.isNotEmpty)
      .toList();
}

Future<FormResultsSummary> fetchFormResponses({
  required String accessToken,
  required String formId,
  FormsGetFn get = _defaultGet,
}) async {
  final token = _normalizeToken(accessToken);
  if (token.isEmpty) {
    throw const GoogleFormsApiException(
      'Sign in with Google (or paste an OAuth token) first.',
    );
  }
  final cleanId = formId.trim();
  if (cleanId.isEmpty) {
    throw const GoogleFormsApiException(
      'No Form ID found. Paste the form\'s Edit URL (docs.google.com/forms/d/{ID}/edit).',
    );
  }

  final headers = {'Authorization': 'Bearer $token'};

  // 1. Fetch form schema to map questionId -> title
  final schemaResp = await get(
    Uri.parse('https://forms.googleapis.com/v1/forms/$cleanId'),
    headers,
  );
  if (schemaResp.statusCode < 200 || schemaResp.statusCode >= 300) {
    throw GoogleFormsApiException(
      _extractErrorMessage(schemaResp.body, schemaResp.statusCode),
      statusCode: schemaResp.statusCode,
    );
  }

  final schema = jsonDecode(schemaResp.body) as Map<String, dynamic>;
  final info = schema['info'] as Map<String, dynamic>?;
  final formTitle = (info?['title'] as String?)?.trim().isNotEmpty == true
      ? (info!['title'] as String).trim()
      : 'Pizza Night Form';
  final responderUri = (schema['responderUri'] as String?)?.trim() ??
      'https://docs.google.com/forms/d/$cleanId/viewform';

  final questionTitles = <String, String>{};
  final questionRoles = <String, _QuestionRole>{};
  final items = schema['items'];
  if (items is List<dynamic>) {
    for (final rawItem in items) {
      if (rawItem is! Map<String, dynamic>) continue;
      final itemTitle = (rawItem['title'] as String? ?? '').trim();
      final qItem = rawItem['questionItem'];
      if (qItem is Map<String, dynamic>) {
        final q = qItem['question'];
        if (q is Map<String, dynamic>) {
          final qId = q['questionId'] as String?;
          if (qId != null && qId.isNotEmpty) {
            questionTitles[qId] = itemTitle;
            questionRoles[qId] = _classifyQuestion(itemTitle);
          }
        }
      }
    }
  }

  // 2. Fetch all responses (paginated, capped at 5 pages)
  final rawResponses = <Map<String, dynamic>>[];
  String? pageToken;
  for (var page = 0; page < 5; page++) {
    final uri = Uri.parse(
      'https://forms.googleapis.com/v1/forms/$cleanId/responses',
    ).replace(
      queryParameters: pageToken != null ? {'pageToken': pageToken} : null,
    );
    final resp = await get(uri, headers);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw GoogleFormsApiException(
        _extractErrorMessage(resp.body, resp.statusCode),
        statusCode: resp.statusCode,
      );
    }
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = json['responses'];
    if (list is List<dynamic>) {
      rawResponses.addAll(list.whereType<Map<String, dynamic>>());
    }
    pageToken = json['nextPageToken'] as String?;
    if (pageToken == null || pageToken.isEmpty) break;
  }

  // 3. Parse responses into structured RSVP entries + aggregates
  var comingCount = 0;
  var notComingCount = 0;
  var totalHeadcount = 0;
  final toppingCounts = <String, int>{};
  final entries = <FormRsvpEntry>[];

  for (final r in rawResponses) {
    final respId = r['responseId'] as String? ?? '';
    final submittedRaw = r['lastSubmittedTime'] as String? ??
        r['createTime'] as String?;
    final submittedAt =
        submittedRaw != null ? DateTime.tryParse(submittedRaw) : null;

    var name = '';
    var status = RsvpStatus.unknown;
    var parsedPartySize = 0;
    final toppings = <String>[];
    final commentParts = <String>[];
    final extras = <MapEntry<String, String>>[];

    final answers = r['answers'];
    if (answers is Map<String, dynamic>) {
      answers.forEach((qId, rawAns) {
        if (rawAns is! Map<String, dynamic>) return;
        final values = _extractTextAnswers(rawAns);
        if (values.isEmpty) return;
        final role = questionRoles[qId] ?? _QuestionRole.other;
        final title = questionTitles[qId] ?? 'Question';

        switch (role) {
          case _QuestionRole.name:
            name = values.join(' ');
          case _QuestionRole.coming:
            status = _parseRsvpStatus(values.first);
            if (status == RsvpStatus.unknown) {
              extras.add(MapEntry(title, values.join(', ')));
            }
          case _QuestionRole.partySize:
            final m = RegExp(r'\d+').firstMatch(values.first);
            if (m != null) {
              parsedPartySize = int.tryParse(m.group(0)!) ?? 0;
            }
          case _QuestionRole.toppings:
            toppings.addAll(values);
          case _QuestionRole.comments:
            commentParts.add(values.join(' '));
          case _QuestionRole.other:
            extras.add(MapEntry(title, values.join(', ')));
        }
      });
    }

    if (name.isEmpty) {
      final email = (r['respondentEmail'] as String?)?.trim() ?? '';
      name = email.isNotEmpty ? email : 'Guest';
    }

    final effectiveSize = switch (status) {
      RsvpStatus.yes => parsedPartySize > 0 ? parsedPartySize : 1,
      RsvpStatus.no => 0,
      RsvpStatus.unknown => parsedPartySize > 0 ? parsedPartySize : 1,
    };

    if (status == RsvpStatus.yes) {
      comingCount++;
      totalHeadcount += effectiveSize;
      for (final t in toppings) {
        toppingCounts[t] = (toppingCounts[t] ?? 0) + 1;
      }
    } else if (status == RsvpStatus.no) {
      notComingCount++;
    } else {
      for (final t in toppings) {
        toppingCounts[t] = (toppingCounts[t] ?? 0) + 1;
      }
    }

    entries.add(FormRsvpEntry(
      responseId: respId,
      submittedAt: submittedAt,
      name: name,
      status: status,
      partySize: effectiveSize,
      toppings: toppings,
      comments: commentParts.join(' • '),
      extraAnswers: extras,
    ));
  }

  entries.sort((a, b) {
    final ta = a.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final tb = b.submittedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return tb.compareTo(ta);
  });

  final sortedToppings = Map<String, int>.fromEntries(
    toppingCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
  );

  return FormResultsSummary(
    formId: cleanId,
    formTitle: formTitle,
    responderUri: responderUri,
    editUri: 'https://docs.google.com/forms/d/$cleanId/edit',
    totalResponses: entries.length,
    comingResponses: comingCount,
    notComingResponses: notComingCount,
    totalHeadcount: totalHeadcount,
    toppingCounts: sortedToppings,
    entries: entries,
    fetchedAt: DateTime.now(),
  );
}
