import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/models/business_card_scan.dart';
import '../../../core/models/contact_record.dart';
import 'google_auth_service.dart';

class GoogleContactsApiException implements Exception {
  const GoogleContactsApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GoogleContactSyncResult {
  const GoogleContactSyncResult({
    required this.resourceName,
    required this.etag,
    required this.matchedExistingContact,
  });

  final String resourceName;
  final String etag;
  final bool matchedExistingContact;
}

abstract class GoogleContactsService {
  Future<GoogleContactSyncResult> syncContact(BusinessCardScan scan);
}

class PeopleApiGoogleContactsService implements GoogleContactsService {
  PeopleApiGoogleContactsService({
    required GoogleAuthService authService,
    http.Client? httpClient,
  }) : _authService = authService,
       _httpClient = httpClient ?? http.Client();

  static const String _contactsScope =
      'https://www.googleapis.com/auth/contacts';
  static const String _personFields =
      'names,emailAddresses,phoneNumbers,organizations,urls,addresses,metadata';

  final GoogleAuthService _authService;
  final http.Client _httpClient;
  static const Duration _requestTimeout = Duration(seconds: 15);

  @override
  Future<GoogleContactSyncResult> syncContact(BusinessCardScan scan) async {
    final headers = await _authorizedHeaders();
    final existing = await _resolveExistingGoogleContact(scan, headers);

    if (existing != null) {
      return _updateContact(scan.contact, existing, headers);
    }

    return _createContact(scan.contact, headers);
  }

  Future<Map<String, String>> _authorizedHeaders() async {
    final headers = await _authService.authorizationHeaders([_contactsScope]);
    return {...headers, 'Content-Type': 'application/json'};
  }

  Future<_GoogleContactReference?> _resolveExistingGoogleContact(
    BusinessCardScan scan,
    Map<String, String> headers,
  ) async {
    if (scan.googleContactResourceName != null &&
        scan.googleContactEtag != null) {
      return _GoogleContactReference(
        resourceName: scan.googleContactResourceName!,
        etag: scan.googleContactEtag!,
      );
    }

    return _findExistingGoogleContact(scan.contact, headers);
  }

  Future<_GoogleContactReference?> _findExistingGoogleContact(
    ContactRecord contact,
    Map<String, String> headers,
  ) async {
    final queries = <String>[
      contact.primaryEmail.trim(),
      _digitsOnly(contact.primaryPhone),
      contact.fullName.trim(),
      [
        contact.fullName.trim(),
        contact.company.trim(),
      ].where((item) => item.isNotEmpty).join(' '),
    ].where((query) => query.isNotEmpty).toSet().toList();

    if (queries.isEmpty) {
      return null;
    }

    await _searchContacts('', headers);

    for (final query in queries) {
      final people = await _searchContacts(query, headers);
      for (final person in people) {
        if (_matchesExactContact(contact, person)) {
          final reference = _extractReference(person);
          if (reference != null) {
            return reference;
          }
        }
      }
    }

    return null;
  }

  Future<List<Map<String, dynamic>>> _searchContacts(
    String query,
    Map<String, String> headers,
  ) async {
    final uri = Uri.https(
      'people.googleapis.com',
      '/v1/people:searchContacts',
      {'query': query, 'pageSize': '10', 'readMask': _personFields},
    );

    final response = await _send(
      () => _httpClient.get(uri, headers: headers),
      actionLabel: 'Google contact search',
    );
    _throwIfUnsuccessful(response, actionLabel: 'Google contact search');

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return (decoded['results'] as List<dynamic>? ?? [])
        .map((result) => result as Map<String, dynamic>)
        .map((result) => result['person'] as Map<String, dynamic>?)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  bool _matchesExactContact(
    ContactRecord contact,
    Map<String, dynamic> person,
  ) {
    final emails = (person['emailAddresses'] as List<dynamic>? ?? [])
        .map(
          (item) => ((item as Map<String, dynamic>)['value'] as String? ?? '')
              .trim()
              .toLowerCase(),
        )
        .where((item) => item.isNotEmpty)
        .toSet();
    final phones = (person['phoneNumbers'] as List<dynamic>? ?? [])
        .map(
          (item) => _digitsOnly(
            (item as Map<String, dynamic>)['value'] as String? ?? '',
          ),
        )
        .where((item) => item.isNotEmpty)
        .toSet();
    final names = (person['names'] as List<dynamic>? ?? [])
        .map(
          (item) => _normalizeWords(
            (item as Map<String, dynamic>)['displayName'] as String? ?? '',
          ),
        )
        .where((item) => item.isNotEmpty)
        .toSet();
    final companies = (person['organizations'] as List<dynamic>? ?? [])
        .map(
          (item) => _normalizeWords(
            (item as Map<String, dynamic>)['name'] as String? ?? '',
          ),
        )
        .where((item) => item.isNotEmpty)
        .toSet();

    final email = contact.primaryEmail.trim().toLowerCase();
    if (email.isNotEmpty && emails.contains(email)) {
      return true;
    }

    final phone = _digitsOnly(contact.primaryPhone);
    if (phone.isNotEmpty && phones.contains(phone)) {
      return true;
    }

    final fullName = _normalizeWords(contact.fullName);
    final company = _normalizeWords(contact.company);
    return fullName.isNotEmpty &&
        names.contains(fullName) &&
        company.isNotEmpty &&
        companies.contains(company);
  }

  _GoogleContactReference? _extractReference(Map<String, dynamic> person) {
    final resourceName = person['resourceName'] as String?;
    final metadata = person['metadata'] as Map<String, dynamic>?;
    final sources = metadata?['sources'] as List<dynamic>? ?? [];

    for (final source in sources) {
      final sourceMap = source as Map<String, dynamic>;
      if ((sourceMap['type'] as String? ?? '') == 'CONTACT') {
        final etag = sourceMap['etag'] as String?;
        if (resourceName != null && etag != null) {
          return _GoogleContactReference(
            resourceName: resourceName,
            etag: etag,
          );
        }
      }
    }

    final firstSource = sources.isEmpty
        ? null
        : sources.first as Map<String, dynamic>;
    final etag = firstSource?['etag'] as String?;
    if (resourceName != null && etag != null) {
      return _GoogleContactReference(resourceName: resourceName, etag: etag);
    }

    return null;
  }

  Future<GoogleContactSyncResult> _createContact(
    ContactRecord contact,
    Map<String, String> headers,
  ) async {
    final uri = Uri.https('people.googleapis.com', '/v1/people:createContact', {
      'personFields': _personFields,
    });
    final response = await _send(
      () => _httpClient.post(
        uri,
        headers: headers,
        body: jsonEncode(_personPayload(contact)),
      ),
      actionLabel: 'Google contact create',
    );
    _throwIfUnsuccessful(response, actionLabel: 'Google contact create');

    return _syncResultFromResponse(
      jsonDecode(response.body) as Map<String, dynamic>,
      matchedExistingContact: false,
    );
  }

  Future<GoogleContactSyncResult> _updateContact(
    ContactRecord contact,
    _GoogleContactReference existing,
    Map<String, String> headers,
  ) async {
    final uri = Uri.https(
      'people.googleapis.com',
      '/v1/${existing.resourceName}:updateContact',
      {
        'updatePersonFields':
            'names,emailAddresses,phoneNumbers,organizations,urls,addresses',
        'personFields': _personFields,
      },
    );
    final response = await _send(
      () => _httpClient.patch(
        uri,
        headers: headers,
        body: jsonEncode(
          _personPayload(
            contact,
            resourceName: existing.resourceName,
            etag: existing.etag,
          ),
        ),
      ),
      actionLabel: 'Google contact update',
    );
    _throwIfUnsuccessful(response, actionLabel: 'Google contact update');

    return _syncResultFromResponse(
      jsonDecode(response.body) as Map<String, dynamic>,
      matchedExistingContact: true,
    );
  }

  GoogleContactSyncResult _syncResultFromResponse(
    Map<String, dynamic> json, {
    required bool matchedExistingContact,
  }) {
    final resourceName = json['resourceName'] as String?;
    final reference = _extractReference(json);

    if (resourceName == null || reference == null) {
      throw const GoogleContactsApiException(
        'Google contact sync succeeded but metadata was incomplete.',
      );
    }

    return GoogleContactSyncResult(
      resourceName: resourceName,
      etag: reference.etag,
      matchedExistingContact: matchedExistingContact,
    );
  }

  Map<String, dynamic> _personPayload(
    ContactRecord contact, {
    String? resourceName,
    String? etag,
  }) {
    final nameParts = _splitName(contact.fullName);

    return {
      ...?resourceName == null ? null : {'resourceName': resourceName},
      if (etag != null)
        'metadata': {
          'sources': [
            {'type': 'CONTACT', 'etag': etag},
          ],
        },
      'names': [
        {
          'displayName': contact.fullName.trim(),
          'givenName': nameParts.first,
          'familyName': nameParts.last,
        },
      ],
      'emailAddresses': contact.primaryEmail.trim().isEmpty
          ? []
          : [
              {'value': contact.primaryEmail.trim()},
            ],
      'phoneNumbers': contact.primaryPhone.trim().isEmpty
          ? []
          : [
              {'value': contact.primaryPhone.trim()},
            ],
      'organizations':
          contact.company.trim().isEmpty && contact.jobTitle.trim().isEmpty
          ? []
          : [
              {
                'name': contact.company.trim(),
                'title': contact.jobTitle.trim(),
              },
            ],
      'urls': contact.website.trim().isEmpty
          ? []
          : [
              {'value': contact.website.trim()},
            ],
      'addresses': contact.address.trim().isEmpty
          ? []
          : [
              {'formattedValue': contact.address.trim()},
            ],
    };
  }

  ({String first, String last}) _splitName(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return (first: 'Unknown', last: '');
    }

    if (words.length == 1) {
      return (first: words.first, last: '');
    }

    return (first: words.first, last: words.sublist(1).join(' '));
  }

  String _digitsOnly(String value) {
    return value.replaceAll(RegExp(r'[^0-9]'), '');
  }

  String _normalizeWords(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request, {
    required String actionLabel,
  }) async {
    try {
      return await request().timeout(_requestTimeout);
    } on SocketException {
      throw GoogleContactsApiException(
        '$actionLabel could not finish because this device looks offline.',
      );
    } on HttpException {
      throw GoogleContactsApiException(
        '$actionLabel stopped because the connection dropped.',
      );
    } on FormatException {
      throw GoogleContactsApiException(
        '$actionLabel came back with something Kardo could not read.',
      );
    } on IOException {
      throw GoogleContactsApiException(
        '$actionLabel could not finish because of a connection problem on this device.',
      );
    } on TimeoutException {
      throw GoogleContactsApiException(
        '$actionLabel took too long. Check your connection and try again.',
      );
    }
  }

  void _throwIfUnsuccessful(
    http.Response response, {
    required String actionLabel,
  }) {
    if (response.statusCode == 200) {
      return;
    }

    switch (response.statusCode) {
      case 400:
        throw GoogleContactsApiException(
          '$actionLabel was rejected by Google. Check the contact details and your Google setup.',
        );
      case 401:
      case 403:
        throw GoogleContactsApiException(
          '$actionLabel was not allowed. Reconnect Google in Settings and try again.',
        );
      case 404:
        throw GoogleContactsApiException(
          '$actionLabel could not find that Google contact anymore. Try again.',
        );
      case 409:
      case 412:
        throw GoogleContactsApiException(
          '$actionLabel ran into an update conflict. Try again in a moment.',
        );
      case 429:
        throw GoogleContactsApiException(
          '$actionLabel hit Google too often. Wait a moment and try again.',
        );
      default:
        if (response.statusCode >= 500) {
          throw GoogleContactsApiException(
            '$actionLabel could not finish because Google is having a problem right now.',
          );
        }

        throw GoogleContactsApiException(
          '$actionLabel could not finish right now. Please try again.',
        );
    }
  }
}

class _GoogleContactReference {
  const _GoogleContactReference({
    required this.resourceName,
    required this.etag,
  });

  final String resourceName;
  final String etag;
}
