class AppUser {
  final int id;
  final String username;
  final String nombre;
  final String tipo; // 'admin' o 'user'
  final String dependencia; // 'ITSA' o 'OTRO', por ejemplo

  AppUser({
    required this.id,
    required this.username,
    required this.nombre,
    required this.tipo,
    required this.dependencia,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as int,
      username: map['username'] as String,
      nombre: map['nombre'] as String,
      tipo: map['tipo'] as String,
      dependencia: map['dependencia'] as String,
    );
  }
}
