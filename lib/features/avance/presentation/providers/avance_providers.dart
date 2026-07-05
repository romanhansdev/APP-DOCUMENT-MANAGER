import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/avance_estado.dart';
import '../../data/models/avance_partida_model.dart';
import '../../data/models/departamento_model.dart';
import '../../data/models/partida_model.dart';
import '../../data/models/plano_model.dart';
import '../../data/models/resumen_avance_model.dart';
import '../../data/repositories/avance_repository.dart';

final avanceRepositoryProvider = Provider<AvanceRepository>((ref) {
  return AvanceRepository();
});

final planosProvider = FutureProvider.family<List<PlanoModel>, int>((
  ref,
  proyectoId,
) {
  return ref.watch(avanceRepositoryProvider).listarPlanos(proyectoId);
});

final departamentosProvider =
    FutureProvider.family<List<DepartamentoModel>, int>((ref, planoId) {
  return ref.watch(avanceRepositoryProvider).listarDepartamentos(planoId);
});

final partidasProvider = FutureProvider.family<List<PartidaModel>, int>((
  ref,
  proyectoId,
) {
  return ref.watch(avanceRepositoryProvider).listarPartidas(proyectoId);
});

final resumenAvanceProvider =
    FutureProvider.family<List<ResumenAvanceModel>, int>((ref, proyectoId) {
  return ref.watch(avanceRepositoryProvider).obtenerResumen(proyectoId);
});

final avanceDeptoProvider = StateNotifierProvider.family<AvanceNotifier,
    AsyncValue<List<AvancePartidaModel>>, int>((ref, departamentoId) {
  return AvanceNotifier(
    repository: ref.watch(avanceRepositoryProvider),
    departamentoId: departamentoId,
  )..cargar();
});

class AvanceNotifier
    extends StateNotifier<AsyncValue<List<AvancePartidaModel>>> {
  AvanceNotifier({
    required AvanceRepository repository,
    required this.departamentoId,
  })  : _repository = repository,
        super(const AsyncValue.loading());

  final AvanceRepository _repository;
  final int departamentoId;

  Future<void> cargar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repository.obtenerAvanceDepartamento(departamentoId),
    );
  }

  Future<void> actualizarEstado(
    int partidaId,
    AvanceEstado estado, {
    String? observacion,
  }) async {
    final anterior = state;
    final valores = anterior.valueOrNull ?? const <AvancePartidaModel>[];
    state = AsyncValue.data([
      for (final avance in valores)
        if (avance.partidaId == partidaId)
          avance.copyWith(
            estado: estado,
            observacion: observacion,
          )
        else
          avance,
    ]);

    try {
      final actualizado = await _repository.actualizarEstado(
        departamentoId: departamentoId,
        partidaId: partidaId,
        estado: estado,
        observacion: observacion,
      );
      state = AsyncValue.data([
        for (final avance in state.valueOrNull ?? valores)
          if (avance.partidaId == partidaId) actualizado else avance,
      ]);
    } catch (error, stackTrace) {
      state = anterior;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
