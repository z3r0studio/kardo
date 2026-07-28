import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardo_contact_scanner/core/models/contact_record.dart';
import 'package:kardo_contact_scanner/features/contacts/services/device_contacts_service.dart';
import 'package:kardo_contact_scanner/features/contacts/services/flutter_device_contacts_service.dart';

class _FakePermissions implements ContactsPermissionGateway {
  _FakePermissions(this.status);

  final PermissionStatus status;

  @override
  Future<PermissionStatus> requestReadWrite() async => status;
}

class _FakeContactsCrud implements ContactsCrudGateway {
  Contact? existing;
  Contact? createdContact;
  Contact? updatedContact;
  String createdId = 'new-contact-id';

  @override
  Future<String> create(Contact contact) async {
    createdContact = contact;
    return createdId;
  }

  @override
  Future<Contact?> get(String id) async => existing;

  @override
  Future<void> update(Contact contact) async {
    updatedContact = contact;
  }
}

void main() {
  group('FlutterDeviceContactsService', () {
    test('allows limited contacts permission and creates contact', () async {
      final contacts = _FakeContactsCrud();
      final service = FlutterDeviceContactsService(
        permissions: _FakePermissions(PermissionStatus.limited),
        contacts: contacts,
      );

      final id = await service.saveContact(
        const ContactRecord(
          fullName: 'Michael T. Anderson',
          company: 'Altitude Consulting Group',
          jobTitle: 'Managing Partner',
          primaryEmail: 'michael.anderson@altitudecg.com',
          primaryPhone: '+1 (617) 555-2678',
          website: '',
          address: '',
        ),
      );

      expect(id, 'new-contact-id');
      expect(contacts.createdContact, isNotNull);
      expect(contacts.createdContact!.name!.first, 'Michael');
      expect(contacts.createdContact!.name!.last, 'T. Anderson');
    });

    test('throws when contacts permission is denied', () async {
      final service = FlutterDeviceContactsService(
        permissions: _FakePermissions(PermissionStatus.denied),
        contacts: _FakeContactsCrud(),
      );

      expect(
        () => service.saveContact(const ContactRecord.empty()),
        throwsA(isA<DeviceContactPermissionDeniedException>()),
      );
    });
  });
}
