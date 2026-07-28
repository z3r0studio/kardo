import 'package:flutter_contacts/flutter_contacts.dart';

import '../../../core/models/contact_record.dart';
import 'device_contacts_service.dart';

abstract class ContactsPermissionGateway {
  Future<PermissionStatus> requestReadWrite();
}

class FlutterContactsPermissionGateway implements ContactsPermissionGateway {
  const FlutterContactsPermissionGateway();

  @override
  Future<PermissionStatus> requestReadWrite() {
    return FlutterContacts.permissions.request(PermissionType.readWrite);
  }
}

abstract class ContactsCrudGateway {
  Future<Contact?> get(String id);

  Future<String> create(Contact contact);

  Future<void> update(Contact contact);
}

class FlutterContactsCrudGateway implements ContactsCrudGateway {
  const FlutterContactsCrudGateway();

  @override
  Future<Contact?> get(String id) {
    return FlutterContacts.get(id, properties: ContactProperties.all);
  }

  @override
  Future<String> create(Contact contact) {
    return FlutterContacts.create(contact);
  }

  @override
  Future<void> update(Contact contact) {
    return FlutterContacts.update(contact);
  }
}

class FlutterDeviceContactsService implements DeviceContactsService {
  const FlutterDeviceContactsService({
    ContactsPermissionGateway permissions =
        const FlutterContactsPermissionGateway(),
    ContactsCrudGateway contacts = const FlutterContactsCrudGateway(),
  }) : _permissions = permissions,
       _contacts = contacts;

  final ContactsPermissionGateway _permissions;
  final ContactsCrudGateway _contacts;

  @override
  Future<String> saveContact(
    ContactRecord record, {
    String? existingContactId,
  }) async {
    final permissionStatus = await _permissions.requestReadWrite();
    switch (permissionStatus) {
      case PermissionStatus.granted:
      case PermissionStatus.limited:
        break;
      case PermissionStatus.denied:
      case PermissionStatus.permanentlyDenied:
      case PermissionStatus.restricted:
      case PermissionStatus.notDetermined:
        throw const DeviceContactPermissionDeniedException();
    }

    final existing = existingContactId == null ? null : await _contacts.get(
      existingContactId,
    );

    final nameParts = _splitName(record.fullName);
    final contact = (existing ?? const Contact()).copyWith(
      name: Name(first: nameParts.first, last: nameParts.last),
      phones: record.primaryPhone.trim().isEmpty
          ? []
          : [Phone(number: record.primaryPhone.trim())],
      emails: record.primaryEmail.trim().isEmpty
          ? []
          : [Email(address: record.primaryEmail.trim())],
      addresses: record.address.trim().isEmpty
          ? []
          : [Address(formatted: record.address.trim())],
      organizations: [
        Organization(
          name: record.company.trim(),
          jobTitle: record.jobTitle.trim(),
        ),
      ],
      websites: record.website.trim().isEmpty
          ? []
          : [Website(url: record.website.trim())],
    );

    if (existing == null) {
      return _contacts.create(contact);
    } else {
      await _contacts.update(contact);
      return existing.id!;
    }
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
}
