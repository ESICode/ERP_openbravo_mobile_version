import 'dart:convert';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'secure_store.dart';
import 'storage_keys.dart';

/// App-wide encrypted SQLite database.
///
/// The file is opened with SQLCipher. The passphrase lives in the platform
/// keystore ([SecureStore]) and survives logout, so locally-owned rows such as
/// medical claims remain readable after the next sign-in.
class AppDatabase {
  AppDatabase({Future<Database> Function()? opener, SecureStore? secureStore})
    : _opener = opener,
      _secureStore = secureStore ?? SecureStore();

  static const String fileName = 'hr_app_secure.db';

  /// The pre-encryption file. It only held the disposable assignee cache, so it
  /// is removed once when the encrypted database is first opened.
  static const String legacyFileName = 'hr_app.db';

  static const int _version = 4;

  /// The activity assignee directory, cached so the picker keeps working
  /// offline.
  static const String assigneesTable = 'activity_assignees';

  /// Locally-owned medical claims. Unlike the cache tables, these rows are the
  /// source of truth until a medical-claim endpoint exists.
  static const String medicalClaimsTable = 'medical_claims';

  /// Locally-owned reimbursement claims, kept in the same encrypted database.
  static const String reimbursementClaimsTable = 'reimbursement_claims';

  /// Locally-owned sales opportunities and their related rows.
  static const String opportunitiesTable = 'opportunities';
  static const String opportunityTasksTable = 'opportunity_tasks';
  static const String opportunityPartnersTable = 'opportunity_partners';
  static const String opportunityContactsTable = 'opportunity_contacts';

  /// Small key/value flags for the opportunity module, such as the one-time
  /// seed marker so deleted fixtures are not recreated on the next launch.
  static const String opportunityMetaTable = 'opportunity_meta';

  /// Test hook: when set, opens the supplied database instead of the platform
  /// one. `sqflite_common_ffi` uses this for in-memory tests.
  final Future<Database> Function()? _opener;

  final SecureStore _secureStore;

  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final opener = _opener;
    if (opener != null) return opener();

    final base = await getDatabasesPath();
    await _deleteLegacyDatabase(base);

    return openDatabase(
      p.join(base, fileName),
      password: await _databaseKey(),
      version: _version,
      onCreate: (db, _) => createSchema(db),
      onUpgrade: _upgradeSchema,
    );
  }

  /// Removes the plaintext database from builds before SQLCipher. Failures are
  /// ignored: the encrypted database lives at a different path.
  Future<void> _deleteLegacyDatabase(String base) async {
    try {
      await deleteDatabase(p.join(base, legacyFileName));
    } on Object {
      // The old file is a disposable cache; never block the encrypted database.
    }
  }

  /// Returns the SQLCipher passphrase, creating and persisting one on first use.
  Future<String> _databaseKey() async {
    final existing = await _secureStore.read(StorageKeys.databaseKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final key = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _secureStore.write(StorageKeys.databaseKey, key);
    return key;
  }

  /// Creates every table. Exposed so the test database can reuse it.
  static Future<void> createSchema(Database db) async {
    await _createAssignees(db);
    await _createMedicalClaims(db);
    await _createReimbursementClaims(db);
    await _createOpportunities(db);
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) await _createMedicalClaims(db);
    if (oldVersion < 3) await _createReimbursementClaims(db);
    if (oldVersion < 4) await _createOpportunities(db);
  }

  static Future<void> _createAssignees(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $assigneesTable (
        ad_user_id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        employee_number TEXT NOT NULL DEFAULT '',
        username TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        cached_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_assignees_name '
      'ON $assigneesTable(full_name COLLATE NOCASE)',
    );
  }

  static Future<void> _createMedicalClaims(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $medicalClaimsTable (
        id TEXT PRIMARY KEY,
        employee_name TEXT NOT NULL,
        employee_position TEXT NOT NULL DEFAULT '',
        type TEXT NOT NULL,
        facility TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL,
        submitted_at INTEGER NOT NULL,
        status TEXT NOT NULL,
        attachment_name TEXT NOT NULL DEFAULT '',
        attachment_is_pdf INTEGER NOT NULL DEFAULT 1,
        hr_note TEXT NOT NULL DEFAULT '',
        is_own INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_medical_claims_submitted '
      'ON $medicalClaimsTable(submitted_at DESC)',
    );
  }

  static Future<void> _createReimbursementClaims(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $reimbursementClaimsTable (
        id TEXT PRIMARY KEY,
        employee_name TEXT NOT NULL,
        employee_position TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL,
        submitted_at INTEGER NOT NULL,
        status TEXT NOT NULL,
        attachment_name TEXT NOT NULL DEFAULT '',
        attachment_is_pdf INTEGER NOT NULL DEFAULT 1,
        hr_note TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reimbursement_claims_submitted '
      'ON $reimbursementClaimsTable(submitted_at DESC)',
    );
  }

  static Future<void> _createOpportunities(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $opportunitiesTable (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        partner_name TEXT NOT NULL,
        estimated_revenue INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        status TEXT NOT NULL,
        document_number TEXT NOT NULL DEFAULT '',
        organization TEXT NOT NULL DEFAULT '',
        currency TEXT NOT NULL DEFAULT 'IDR',
        target_date INTEGER,
        contact_name TEXT NOT NULL DEFAULT '',
        partner_category TEXT NOT NULL DEFAULT '',
        owner TEXT NOT NULL DEFAULT '',
        co_owner TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_opportunities_created '
      'ON $opportunitiesTable(created_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $opportunityTasksTable (
        id TEXT PRIMARY KEY,
        document_number TEXT NOT NULL DEFAULT '',
        organization TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        status TEXT NOT NULL,
        start_date INTEGER NOT NULL,
        due_date INTEGER NOT NULL,
        start_time TEXT NOT NULL DEFAULT '',
        reminder TEXT NOT NULL DEFAULT '',
        duration TEXT NOT NULL DEFAULT '',
        assignee TEXT NOT NULL DEFAULT '',
        pic TEXT NOT NULL DEFAULT '',
        opportunity_id TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_opportunity_tasks_opportunity '
      'ON $opportunityTasksTable(opportunity_id, created_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $opportunityPartnersTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT '',
        tax_number TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $opportunityContactsTable (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        partner_name TEXT NOT NULL DEFAULT '',
        position TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $opportunityMetaTable (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  /// Clears cached network data on logout. Medical claims and opportunities
  /// are user data and are intentionally left in place. Failures are ignored: a
  /// stale cache is better than blocking sign-out.
  Future<void> clearAll() async {
    try {
      final db = await database;
      await db.delete(assigneesTable);
    } on Object {
      // Cache only; sign-out must still succeed.
    }
  }
}
