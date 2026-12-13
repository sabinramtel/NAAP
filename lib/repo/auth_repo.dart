class AuthRepo {
  AuthRepo._();
  static final AuthRepo instance = AuthRepo._();

  dynamic get currentUser => null;

  Future<dynamic> savedUser() async => null;

  Future<dynamic> createAccount({required String name, required String email, required String password}) async => null;

  Future<dynamic> signIn({required String email, required String password}) async => null;

  Future<dynamic> signInWithGoogle() async => (user: null, name: null);

  Future<void> sendPasswordReset(String email, {required String languageCode}) async {}

  Future<void> confirmPasswordReset({required String code, required String newPassword}) async {}

  Future<void> sendVerificationEmail({required String languageCode}) async {}

  Future<bool> reloadVerified() async => false;

  bool get hasPassword => false;

  Future<void> checkPassword(String currentPassword) async {}

  Future<void> updatePassword(String newPassword) async {}

  Future<void> signOut() async {}
}
