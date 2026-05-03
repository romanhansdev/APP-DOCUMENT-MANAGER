import '../models/casa_model.dart';

class CasasRepository {
  CasasRepository._internal();

  static final CasasRepository instance = CasasRepository._internal();

  final List<CasaModel> _casas = const [
    CasaModel(
      id: 'casa-071',
      numero: '71',
      tipo: 'Tipo A',
      estadoGeneral: EstadoGeneralCasa.enProceso,
      planoId: 'plano-tipo-a',
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'latex',
        'esmalte',
        'esmalte-maderas',
      ],
    ),
    CasaModel(
      id: 'casa-073',
      numero: '73',
      tipo: 'Tipo A',
      estadoGeneral: EstadoGeneralCasa.observada,
      planoId: 'plano-tipo-a',
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'latex',
        'esmalte',
        'esmalte-maderas',
      ],
    ),
    CasaModel(
      id: 'casa-075',
      numero: '75',
      tipo: 'Tipo B',
      estadoGeneral: EstadoGeneralCasa.pendiente,
      planoId: 'plano-tipo-a',
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'latex',
        'esmalte',
        'esmalte-maderas',
      ],
    ),
  ];

  List<CasaModel> get todas => List.unmodifiable(_casas);

  CasaModel? obtenerPorId(String casaId) {
    for (final casa in _casas) {
      if (casa.id == casaId) {
        return casa;
      }
    }
    return null;
  }
}
