
class FirestorePaths {
  static const String users = 'users';
  static const String profiles = 'profiles';
  static const String modules = 'modules';
  static const String pages = 'pages';
  static const String widgets = 'widgets';

  static String profilesOf(String uid) => '$users/$uid/$profiles';
  static String modulesOf(String uid, String profileId) =>
      '${profilesOf(uid)}/$profileId/$modules';
  static String pagesOf(String uid, String profileId) =>
      '${profilesOf(uid)}/$profileId/$pages';
  static String widgetsOf(String uid, String profileId) =>
      '${profilesOf(uid)}/$profileId/$widgets';
}
