import 'package:hive_flutter/hive_flutter.dart';
import 'models/siswa.dart';
import 'models/guru.dart';
import 'models/jadwal.dart';
import 'models/nilai.dart';
import 'models/pengumuman.dart';
import 'models/user.dart';

Future<void> initHive() async {
  try {
    print('🔄 Initializing Hive...');
    await Hive.initFlutter();
    print('✅ Hive initialized');

    // TEMPORARY FIX: Clear all corrupted data (comment out after first successful run)
    // print('🔄 Clearing old corrupted data...');
    // try {
    //   await Hive.deleteFromDisk();
    //   print('✅ Old data cleared');
    // } catch (e) {
    //   print('⚠️  Could not clear old data: $e');
    // }

    // Register Adapters with duplicate check
    print('🔄 Registering adapters...');
    try {
      if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(SiswaAdapter());
      if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(GuruAdapter());
      if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(JadwalAdapter());
      if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(NilaiAdapter());
      if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(PengumumanAdapter());
      if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(UserAdapter());
      print('✅ Adapters registered');
    } catch (e) {
      print('❌ Error registering adapters: $e');
      rethrow;
    }

    // Open Boxes with error recovery
    print('🔄 Opening boxes...');
    
    await _openBoxSafely<Siswa>('siswa');
    await _openBoxSafely<Guru>('guru');
    await _openBoxSafely<Jadwal>('jadwal');
    await _openBoxSafely<Nilai>('nilai');
    await _openBoxSafely<Pengumuman>('pengumuman');
    await _openBoxSafely<User>('users');

    print('✅ All boxes opened successfully');

    // Ensure initial admin user exists
    final userBox = Hive.box<User>('users');
    if (userBox.isEmpty) {
      await userBox.add(User(
        nomorInduk: 'admin',
        password: 'admin123',
        role: 'Admin',
        email: 'admin@example.com',
        isPasswordSet: true,
      ));
      print('✅ Admin user created');
    }

    print('✅ Hive initialization complete');
  } catch (e, stackTrace) {
    print('❌ Fatal error in initHive: $e');
    print('Stack trace: $stackTrace');
    rethrow;
  }
}

Future<void> _openBoxSafely<T>(String boxName) async {
  try {
    if (!Hive.isBoxOpen(boxName)) {
      await Hive.openBox<T>(boxName);
    }
    print('✅ $boxName box opened');
  } catch (e) {
    print('❌ Error opening $boxName box: $e');
    print('🔄 Attempting to recover by deleting corrupted box...');
    try {
      // Close box first if it's open
      if (Hive.isBoxOpen(boxName)) {
        await Hive.box(boxName).close();
      }
      // Delete and recreate
      await Hive.deleteBoxFromDisk(boxName);
      await Hive.openBox<T>(boxName);
      print('✅ $boxName box recovered and opened');
    } catch (recoveryError) {
      print('❌ Failed to recover $boxName box: $recoveryError');
      // Just open new box anyway
      try {
        await Hive.openBox<T>(boxName);
        print('✅ $boxName box opened (fresh)');
      } catch (finalError) {
        print('❌ Complete failure for $boxName: $finalError');
        rethrow;
      }
    }
  }
}
