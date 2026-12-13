class FamilyRepo {
  FamilyRepo._();
  static final FamilyRepo instance = FamilyRepo._();

  Future<List<Map<String, dynamic>>> list() async => [];

  Future<Map<String, dynamic>?> read(String id) async => null;

  void save(String id, Map<String, dynamic> member) {}

  Future<void> delete(String id) async {}
}
