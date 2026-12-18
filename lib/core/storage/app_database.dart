import 'dart:convert';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import 'secure_store.dart';
import 'storage_keys.dart';

/// Encrypted SQLite storage for the app.
///
/// Every signed-in account gets its own SQLCipher file
/// (`hr_app_secure_<hash>.db`) and its own passphrase in the platform keystore.
/// Account B therefore cannot open or decrypt account A's rows, and switching
/// accounts is a matter of closing one file and opening another.
///
/// The legacy shared file is kept only as a migration source: on the first
/// sign-in after upgrading, its user-owned rows are copied into that account's
/// file and the old file is removed.
class AppDatabase {
  AppDatabase({
    Future<Database> Function()? opener,
    Future<Database> Function(String? accountId)? accountOpener,
    SecureStore? secureStore,
    String? accountId,
  }) : _opener = opener,
       _accountOpener = accountOpener,
       _secureStore = secureStore ?? SecureStore(),
       _accountId = _normalizeAccountId(accountId);

  /// Shared/legacy file name. New builds only use it when no account is bound.
  static const String fileName = 'hr_app_secure.db';

  /// The pre-encryption file. It only held the disposable assignee cache, so it
  /// is removed once when the encrypted database is first opened.
  static const String legacyFileName = 'hr_app.db';

  static const int _version = 6;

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

  /// Locally-owned procurement master data, purchase requests and orders.
  static const String purchaseProductsTable = 'purchase_products';
  static const String purchaseRequestsTable = 'purchase_requests';
  static const String purchaseRequestItemsTable = 'purchase_request_items';
  static const String purchaseOrdersTable = 'purchase_orders';
  static const String purchaseOrderItemsTable = 'purchase_order_items';

  /// Small key/value flags owned by the storage layer.
  static const String appMetaTable = 'app_meta';

  /// GET responses cached for offline display, keyed by request URL.
  static const String responseCacheTable = 'response_cache';

  /// Salary slips stored locally until a payroll endpoint exists.
  static const String payslipsTable = 'payslips';

  /// Test hook: when set, opens the supplied database instead of the platform
  /// one. `sqflite_common_ffi` uses this for in-memory tests.
  final Future<Database> Function()? _opener;

  /// Test hook for account switching: receives the bound account id so a test
  /// can return a different in-memory database per account.
  final Future<Database> Function(String? accountId)? _accountOpener;

  final SecureStore _secureStore;

  Future<Database>? _opening;

  String? _accountId;

  String? get accountId => _accountId;

  Future<Database> get database => _opening ??= _open();

  /// Binds the database to [accountId], closing the previous account's file.
  ///
  /// `null` or blank means "no account bound"; production then falls back to
  /// the shared file only so signed-out code paths never crash.
  Future<void> switchAccount(String? accountId) async {
    final next = _normalizeAccountId(accountId);
    if (next == _accountId) return;

    final pending = _opening;
    _opening = null;
    _accountId = next;

    if (pending == null) return;
    try {
      final db = await pending;
      await db.close();
    } on Object {
      // A database that failed to open needs no closing.
    }
  }

  /// Closes and removes the bound account's encrypted database file and key.
  ///
  /// Used only by the explicit "Hapus data lokal" option on logout; the default
  /// logout keeps the account's encrypted snapshot for the next sign-in.
  Future<void> deleteCurrentAccountData() async {
    final accountId = _accountId;
    final pending = _opening;
    _opening = null;
    if (pending != null) {
      try {
        final db = await pending;
        await db.close();
      } on Object {
        // Nothing to close.
      }
    }
    if (accountId == null) return;

    try {
      final base = await getDatabasesPath();
      await deleteDatabase(p.join(base, fileNameForAccount(accountId)));
    } on Object {
      // The file may not exist or the platform may be unavailable in tests.
    }
    try {
      await _secureStore.delete(
        StorageKeys.accountDatabaseKey(accountHash(accountId)),
      );
    } on Object {
      // Best effort.
    }
  }

  /// Closes the currently bound database, if any.
  Future<void> close() async {
    final pending = _opening;
    _opening = null;
    if (pending == null) return;
    try {
      final db = await pending;
      await db.close();
    } on Object {
      // Nothing to close.
    }
  }

  Future<Database> _open() async {
    final opener = _opener;
    if (opener != null) return opener();

    final accountOpener = _accountOpener;
    if (accountOpener != null) return accountOpener(_accountId);

    final base = await getDatabasesPath();
    await _deleteLegacyDatabase(base);

    final accountId = _accountId;
    if (accountId == null) {
      return openDatabase(
        p.join(base, fileName),
        password: await _databaseKey(StorageKeys.databaseKey),
        version: _version,
        onCreate: (db, _) => createSchema(db),
        onUpgrade: _upgradeSchema,
      );
    }

    final path = p.join(base, fileNameForAccount(accountId));
    final keyName = StorageKeys.accountDatabaseKey(accountHash(accountId));
    final key = await _databaseKey(keyName);
    var db = await openDatabase(
      path,
      password: key,
      version: _version,
      onCreate: (db, _) => createSchema(db),
      onUpgrade: _upgradeSchema,
    );

    db = await _verifyAccount(db, path, key, accountId);
    await _importLegacyIfNeeded(db, base, accountId);
    return db;
  }

  /// Ensures the file really belongs to [accountId]. A mismatch (for example a
  /// copied or renamed file) is discarded instead of leaking another account's
  /// rows.
  Future<Database> _verifyAccount(
    Database db,
    String path,
    String key,
    String accountId,
  ) async {
    final rows = await db.query(
      appMetaTable,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['account_id'],
      limit: 1,
    );
    if (rows.isEmpty) {
      await db.insert(appMetaTable, {
        'key': 'account_id',
        'value': accountId,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return db;
    }
    if (rows.first['value'] == accountId) return db;

    await db.close();
    await deleteDatabase(path);
    final fresh = await openDatabase(
      path,
      password: key,
      version: _version,
      onCreate: (db, _) => createSchema(db),
      onUpgrade: _upgradeSchema,
    );
    await fresh.insert(appMetaTable, {
      'key': 'account_id',
      'value': accountId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return fresh;
  }

  /// Copies user-owned rows from the legacy shared database into the first
  /// account database that opens after the upgrade, then removes the old file.
  Future<void> _importLegacyIfNeeded(
    Database db,
    String base,
    String accountId,
  ) async {
    try {
      final marker = await db.query(
        appMetaTable,
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['legacy_imported'],
        limit: 1,
      );
      if (marker.isNotEmpty) return;

      final legacyPath = p.join(base, fileName);
      final accountPath = p.join(base, fileNameForAccount(accountId));
      if (legacyPath != accountPath && await databaseExists(legacyPath)) {
        final legacyKey = await _secureStore.read(StorageKeys.databaseKey);
        if (legacyKey != null && legacyKey.isNotEmpty) {
          Database? legacy;
          try {
            legacy = await openDatabase(
              legacyPath,
              password: legacyKey,
              readOnly: true,
            );
            await _copyLegacyTables(legacy, db);
            await legacy.close();
            legacy = null;
            await deleteDatabase(legacyPath);
            await _secureStore.delete(StorageKeys.databaseKey);
          } on Object {
            // Keep the legacy file when copying failed; the next launch retries.
            return;
          } finally {
            if (legacy != null) {
              try {
                await legacy.close();
              } on Object {
                // Best effort.
              }
            }
          }
        }
      }

      await db.insert(appMetaTable, {
        'key': 'legacy_imported',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } on Object {
      // Migration is best effort; never block opening the account database.
    }
  }

  static const List<String> _legacyUserTables = [
    assigneesTable,
    medicalClaimsTable,
    reimbursementClaimsTable,
    opportunitiesTable,
    opportunityTasksTable,
    opportunityPartnersTable,
    opportunityContactsTable,
    opportunityMetaTable,
  ];

  Future<void> _copyLegacyTables(Database from, Database to) async {
    final existing = await from.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = {
      for (final row in existing)
        if (row['name'] is String) row['name'] as String,
    };

    for (final table in _legacyUserTables) {
      if (!names.contains(table)) continue;
      final rows = await from.query(table);
      if (rows.isEmpty) continue;
      final batch = to.batch();
      for (final row in rows) {
        batch.insert(table, row, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await batch.commit(noResult: true);
    }
  }

  /// Deterministic, filename-safe 16-hex-char hash of the account id.
  static String accountHash(String accountId) {
    final normalized = accountId.trim();
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (final unit in normalized.codeUnits) {
      h1 = ((h1 ^ unit) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 + unit) * 0x85EBCA6B) & 0xFFFFFFFF;
    }
    String hex(int value) => value.toRadixString(16).padLeft(8, '0');
    return '${hex(h1)}${hex(h2)}';
  }

  static String fileNameForAccount(String accountId) =>
      'hr_app_secure_${accountHash(accountId)}.db';

  static String? _normalizeAccountId(String? accountId) {
    final trimmed = accountId?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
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

  /// Returns the SQLCipher passphrase for [keyName], creating and persisting
  /// one on first use.
  Future<String> _databaseKey(String keyName) async {
    final existing = await _secureStore.read(keyName);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final key = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _secureStore.write(keyName, key);
    return key;
  }

  /// Creates every table. Exposed so the test database can reuse it.
  static Future<void> createSchema(Database db) async {
    await _createAssignees(db);
    await _createMedicalClaims(db);
    await _createReimbursementClaims(db);
    await _createOpportunities(db);
    await _createProcurement(db);
    await _createAppMeta(db);
    await _createResponseCache(db);
    await _createPayslips(db);
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) await _createMedicalClaims(db);
    if (oldVersion < 3) await _createReimbursementClaims(db);
    if (oldVersion < 4) await _createOpportunities(db);
    if (oldVersion < 5) {
      await _createAppMeta(db);
      await _createResponseCache(db);
      await _createPayslips(db);
    }
    if (oldVersion < 6) await _createProcurement(db);
  }

  static Future<void> _createAppMeta(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $appMetaTable (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createResponseCache(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $responseCacheTable (
        cache_key TEXT PRIMARY KEY,
        path TEXT NOT NULL,
        payload TEXT NOT NULL,
        status_code INTEGER NOT NULL,
        fetched_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_response_cache_fetched '
      'ON $responseCacheTable(fetched_at)',
    );
  }

  static Future<void> _createPayslips(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $payslipsTable (
        id TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        issued_at INTEGER NOT NULL,
        stored_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_payslips_issued '
      'ON $payslipsTable(issued_at DESC)',
    );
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

  static Future<void> _createProcurement(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $purchaseProductsTable (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $purchaseRequestsTable (
        id TEXT PRIMARY KEY,
        number TEXT NOT NULL,
        title TEXT NOT NULL,
        requester TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        needed_date INTEGER NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_requests_created '
      'ON $purchaseRequestsTable(created_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $purchaseRequestItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        request_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        product_code TEXT NOT NULL DEFAULT '',
        unit TEXT NOT NULL DEFAULT '',
        quantity INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_request_items_request '
      'ON $purchaseRequestItemsTable(request_id, sort_order)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $purchaseOrdersTable (
        id TEXT PRIMARY KEY,
        number TEXT NOT NULL,
        vendor TEXT NOT NULL,
        order_date INTEGER NOT NULL,
        delivery_date INTEGER NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_orders_order_date '
      'ON $purchaseOrdersTable(order_date DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $purchaseOrderItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT NOT NULL,
        line_number INTEGER NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        product_code TEXT NOT NULL DEFAULT '',
        unit TEXT NOT NULL DEFAULT '',
        quantity INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchase_order_items_order '
      'ON $purchaseOrderItemsTable(order_id, sort_order)',
    );
  }

  /// Clears the disposable assignee cache on logout. User-owned rows (medical
  /// claims, opportunities, payslips) stay in the account's encrypted file, and
  /// the response cache is already isolated per account. Failures are ignored:
  /// a stale cache is better than blocking sign-out.
  Future<void> clearAll() async {
    try {
      final db = await database;
      await db.delete(assigneesTable);
    } on Object {
      // Cache only; sign-out must still succeed.
    }
  }
}
