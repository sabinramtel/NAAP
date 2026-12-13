class ProfileRepo {
  ProfileRepo._();
  static final ProfileRepo instance = ProfileRepo._();

  void saveAccount({required String name, required String email}) {}

  Future<Map<String, dynamic>?> readProfile() async => null;

  void saveProfile(String name, Map<String, dynamic> profile) {}
}
