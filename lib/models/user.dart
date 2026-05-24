class User {
  final int id;
  final String nome;
  final String usuario;
  final String tokenAuth;
  final int conectividade;

  User({
    required this.id,
    required this.nome,
    required this.usuario,
    required this.tokenAuth,
    required this.conectividade,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      nome: json['nome'] ?? '',
      usuario: json['usuario'] ?? '',
      tokenAuth: json['tokenAuth'] ?? '',
      conectividade: json['conectividade'] ?? 0,
    );
  }
}