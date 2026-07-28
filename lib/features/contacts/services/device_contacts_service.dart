import '../../../core/models/contact_record.dart';

class DeviceContactPermissionDeniedException implements Exception {
  const DeviceContactPermissionDeniedException();

  @override
  String toString() => 'Contacts permission was denied.';
}

abstract class DeviceContactsService {
  Future<String> saveContact(ContactRecord record, {String? existingContactId});
}
