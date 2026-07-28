import '../../features/contacts/services/device_contacts_service.dart';
import '../../features/contacts/services/google_auth_service.dart';
import '../../features/contacts/services/google_contacts_service.dart';
import '../../features/linkedin/services/linkedin_launcher_service.dart';
import '../../features/scans/services/card_image_picker_service.dart';

String describePhoneContactSaveError(Object error) {
  if (error is DeviceContactPermissionDeniedException) {
    return 'Allow Contacts access before saving this person to your phone.';
  }

  if (error is StateError) {
    return 'Check the details first, then try again.';
  }

  return 'This person was not saved to your phone. Try again in a moment.';
}

String describeGoogleSyncError(Object error) {
  if (error is GoogleAuthNotConfiguredException) {
    return 'Finish your Google setup in Settings before saving there.';
  }

  if (error is GoogleAuthorizationException) {
    return error.message;
  }

  if (error is GoogleContactsApiException) {
    return error.message;
  }

  if (error is StateError) {
    return 'Check the details first, then try again.';
  }

  return 'Saving to Google did not finish. Try again in a moment.';
}

String describeLinkedInOpenError(Object error) {
  if (error is LinkedInLaunchException) {
    return error.message;
  }

  return 'LinkedIn could not be opened right now.';
}

String describeOcrError(Object error) {
  if (error is StateError) {
    return 'Add a card photo first.';
  }

  return 'Kardo could not read this card. Try again with a clearer photo.';
}

String describeCardImagePickError(Object error, CardImageSource source) {
  if (error is CardImagePermissionDeniedException) {
    return source == CardImageSource.camera
        ? 'Allow Camera access before scanning a card.'
        : 'Allow Photos access before picking a card image.';
  }

  if (error is CardImageAccessRestrictedException) {
    return source == CardImageSource.camera
        ? 'Camera access is restricted on this device.'
        : 'Photo library access is restricted on this device.';
  }

  if (error is CardImageUnavailableException) {
    return source == CardImageSource.camera
        ? 'This device does not have a camera available right now.'
        : 'Photos are not available on this device right now.';
  }

  return source == CardImageSource.camera
      ? 'That card photo could not be captured. Try again.'
      : 'That card photo could not be imported. Try again.';
}

String describeDisconnectGoogleError(Object error) {
  if (error is GoogleAuthorizationException) {
    return error.message;
  }

  return 'Google could not be disconnected right now.';
}
