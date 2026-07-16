class EmpresaModel {
  const EmpresaModel({
    required this.id,
    required this.nombre,
    required this.dominio,
    required this.plan,
    this.activa = true,
  });

  final String id;
  final String nombre;
  final String dominio;
  final String plan;
  final bool activa;
}
