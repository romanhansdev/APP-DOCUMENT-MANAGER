import '../models/empresa_model.dart';

class EmpresasRepository {
  EmpresasRepository._internal();

  static final EmpresasRepository instance = EmpresasRepository._internal();

  final List<EmpresaModel> _empresas = const [
    EmpresaModel(
      id: 'empresa-demo-001',
      nombre: 'Constructora Los Sauces SpA',
      dominio: 'lossauces.cl',
      plan: 'Demo SaaS',
    ),
  ];

  List<EmpresaModel> get todas => List.unmodifiable(_empresas);

  EmpresaModel? obtenerPorId(String empresaId) {
    for (final empresa in _empresas) {
      if (empresa.id == empresaId) {
        return empresa;
      }
    }
    return null;
  }
}
