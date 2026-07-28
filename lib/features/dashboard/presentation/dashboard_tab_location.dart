import 'package:go_router/go_router.dart';

class DashboardTabLocation {
  const DashboardTabLocation._();

  static const home = 'home';
  static const scans = 'scans';
  static const contacts = 'contacts';
  static const settings = 'settings';

  static const homeLocation = '/';
  static const scansLocation = '/?tab=scans';
  static const contactsLocation = '/?tab=contacts';
  static const settingsLocation = '/?tab=settings';

  static int indexFromState(GoRouterState state) {
    return indexFromName(state.uri.queryParameters['tab']);
  }

  static int indexFromName(String? name) {
    switch (name) {
      case scans:
        return 1;
      case contacts:
        return 2;
      case settings:
        return 3;
      case home:
      case null:
        return 0;
    }

    return 0;
  }

  static String locationForIndex(int index) {
    switch (index) {
      case 0:
        return homeLocation;
      case 1:
        return scansLocation;
      case 2:
        return contactsLocation;
      case 3:
        return settingsLocation;
    }

    return homeLocation;
  }
}
