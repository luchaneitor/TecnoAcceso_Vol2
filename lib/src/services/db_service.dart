import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DBService {
  static Database? _db;

  static Future<void> init() async {
    await database;
  }

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final path = join(docsDir.path, 'tecnoacceso.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        // Tabla de usuarios
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE,
            password TEXT,
            tipo TEXT,
            nombre TEXT,
            dependencia TEXT
          )
        ''');

        // Tabla de movimientos del elevador
        await db.execute('''
          CREATE TABLE movimientos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT,
            accion TEXT,
            usuario TEXT,
            dependencia TEXT,
            piso INTEGER,
            detalle TEXT
          )
        ''');

        // Usuarios iniciales (admin + 2 usuarios)
        await db.insert('users', {
          'username': 'admin',
          'password': 'admin123',
          'tipo': 'admin',
          'nombre': 'Administrador',
          'dependencia': 'ITSA',
        });

        await db.insert('users', {
          'username': 'juan',
          'password': '12345',
          'tipo': 'user',
          'nombre': 'Juan Pérez',
          'dependencia': 'ITSA',
        });

        await db.insert('users', {
          'username': 'maria',
          'password': 'abcde',
          'tipo': 'user',
          'nombre': 'María López',
          'dependencia': 'OTRO',
        });
      },
    );
  }

  // LOGIN: busca usuario por username, password y dependencia
  static Future<Map<String, dynamic>?> getUser(
      String username, String password, String dependencia) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'username = ? AND password = ? AND dependencia = ?',
      whereArgs: [username, password, dependencia],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  // Insertar movimiento en historial
  static Future<int> insertMovimiento({
    required String accion,
    required String usuario,
    required String dependencia,
    required int piso,
    String? detalle,
  }) async {
    final db = await database;
    return db.insert('movimientos', {
      'timestamp': DateTime.now().toIso8601String(),
      'accion': accion,
      'usuario': usuario,
      'dependencia': dependencia,
      'piso': piso,
      'detalle': detalle ?? '',
    });
  }

  // Últimos movimientos (admin ve todos; usuario puede filtrar por nombre si quieres)
  static Future<List<Map<String, dynamic>>> getUltimosMovimientos({
    String? usuarioFiltrado, // si null → todos
    int limit = 50,
  }) async {
    final db = await database;

    if (usuarioFiltrado == null) {
      return db.query(
        'movimientos',
        orderBy: 'id DESC',
        limit: limit,
      );
    } else {
      return db.query(
        'movimientos',
        where: 'usuario = ?',
        whereArgs: [usuarioFiltrado],
        orderBy: 'id DESC',
        limit: limit,
      );
    }
  }

  static Future<int> clearMovimientos() async {
    final db = await database;
    return db.delete('movimientos');
  }
}
