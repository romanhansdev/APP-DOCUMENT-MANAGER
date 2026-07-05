import { Injectable, NotFoundException } from '@nestjs/common';

export type EstadoAvance =
  | 'sin_datos'
  | 'por_hacer'
  | 'en_proceso'
  | 'realizado';

export interface PuntoPlano {
  x: number;
  y: number;
}

export interface Plano {
  id: number;
  proyectoId: number;
  piso: number;
  nombre: string;
  imageUrl: string;
}

export interface Departamento {
  id: number;
  numero: string;
  piso: number;
  proyectoId: number;
  poligono: PuntoPlano[];
}

export interface Partida {
  id: number;
  nombre: string;
  fechaInicio: string;
  fechaTermino: string;
  proyectoId: number;
}

export interface AvancePartida {
  id: number;
  departamentoId: number;
  partidaId: number;
  estado: EstadoAvance;
  updatedAt: string;
  observacion?: string | null;
}

@Injectable()
export class AvanceService {
  private planos: Plano[] = [
    {
      id: 1,
      proyectoId: 1,
      piso: 1,
      nombre: 'Torre 2 Pocuro',
      imageUrl: '/assets/torre_2_pocuro.png',
    },
  ];

  private departamentos: Departamento[] = [];

  private partidas: Partida[] = [
    {
      id: 1,
      nombre: 'Yeso',
      fechaInicio: '2026-07-01',
      fechaTermino: '2026-07-10',
      proyectoId: 1,
    },
    {
      id: 2,
      nombre: 'Pasta',
      fechaInicio: '2026-07-11',
      fechaTermino: '2026-07-20',
      proyectoId: 1,
    },
    {
      id: 3,
      nombre: 'Aparejo',
      fechaInicio: '2026-07-21',
      fechaTermino: '2026-07-30',
      proyectoId: 1,
    },
  ];

  private avances: AvancePartida[] = [];

  listarPlanos(proyectoId: number) {
    return this.planos.filter((plano) => plano.proyectoId === proyectoId);
  }

  listarDepartamentos(planoId: number) {
    const plano = this.planos.find((item) => item.id === planoId);
    if (!plano) {
      throw new NotFoundException('Plano no encontrado');
    }

    return this.departamentos.filter(
      (departamento) =>
        departamento.proyectoId === plano.proyectoId &&
        departamento.piso === plano.piso,
    );
  }

  listarPartidas(proyectoId: number) {
    return this.partidas.filter((partida) => partida.proyectoId === proyectoId);
  }

  obtenerAvanceDepartamento(departamentoId: number) {
    const departamento = this.departamentos.find(
      (item) => item.id === departamentoId,
    );
    if (!departamento) {
      throw new NotFoundException('Departamento no encontrado');
    }

    return this.partidas
      .filter((partida) => partida.proyectoId === departamento.proyectoId)
      .map((partida) => {
        const avance = this.avances.find(
          (item) =>
            item.departamentoId === departamentoId && item.partidaId === partida.id,
        );

        return (
          avance ?? {
            id: 0,
            departamentoId,
            partidaId: partida.id,
            estado: 'sin_datos' as EstadoAvance,
            updatedAt: new Date().toISOString(),
            observacion: null,
          }
        );
      });
  }

  actualizarAvance(
    departamentoId: number,
    partidaId: number,
    estado: EstadoAvance,
    observacion?: string | null,
  ) {
    const existente = this.avances.find(
      (item) =>
        item.departamentoId === departamentoId && item.partidaId === partidaId,
    );
    const updatedAt = new Date().toISOString();

    if (existente) {
      existente.estado = estado;
      existente.updatedAt = updatedAt;
      existente.observacion = observacion ?? null;
      return existente;
    }

    const nuevo = {
      id: this.avances.length + 1,
      departamentoId,
      partidaId,
      estado,
      updatedAt,
      observacion: observacion ?? null,
    };
    this.avances.push(nuevo);
    return nuevo;
  }

  guardarDepartamento(body: Record<string, unknown>) {
    const id = typeof body.id === 'number' ? body.id : undefined;
    const existente = id
      ? this.departamentos.find((departamento) => departamento.id === id)
      : undefined;

    if (existente) {
      Object.assign(existente, body);
      return existente;
    }

    const poligono = Array.isArray(body.poligono)
      ? body.poligono.map((punto) => {
          const data = punto as Record<string, unknown>;
          return {
            x: Number(data.x ?? 0),
            y: Number(data.y ?? 0),
          };
        })
      : [];

    const nuevo = {
      id: this.departamentos.length + 1,
      numero: String(body.numero ?? 'S/N'),
      piso: Number(body.piso ?? 1),
      proyectoId: Number(body.proyectoId ?? 1),
      poligono,
    };
    this.departamentos.push(nuevo);
    return nuevo;
  }

  eliminarDepartamento(departamentoId: number) {
    const existe = this.departamentos.some((item) => item.id === departamentoId);
    if (!existe) {
      throw new NotFoundException('Departamento no encontrado');
    }
    this.departamentos = this.departamentos.filter(
      (item) => item.id !== departamentoId,
    );
    this.avances = this.avances.filter(
      (avance) => avance.departamentoId !== departamentoId,
    );
    return { ok: true };
  }

  guardarPartida(body: Record<string, unknown>) {
    const id = typeof body.id === 'number' ? body.id : undefined;
    const existente = id
      ? this.partidas.find((partida) => partida.id === id)
      : undefined;

    if (existente) {
      existente.nombre = String(body.nombre ?? existente.nombre);
      existente.fechaInicio = String(body.fechaInicio ?? existente.fechaInicio);
      existente.fechaTermino = String(
        body.fechaTermino ?? existente.fechaTermino,
      );
      existente.proyectoId = Number(body.proyectoId ?? existente.proyectoId);
      return existente;
    }

    const nuevo = {
      id: this.partidas.length
        ? Math.max(...this.partidas.map((partida) => partida.id)) + 1
        : 1,
      nombre: String(body.nombre ?? 'Nueva partida'),
      fechaInicio: String(body.fechaInicio ?? new Date().toISOString()),
      fechaTermino: String(body.fechaTermino ?? new Date().toISOString()),
      proyectoId: Number(body.proyectoId ?? 1),
    };
    this.partidas.push(nuevo);
    return nuevo;
  }

  eliminarPartida(partidaId: number) {
    const existe = this.partidas.some((item) => item.id === partidaId);
    if (!existe) {
      throw new NotFoundException('Partida no encontrada');
    }
    this.partidas = this.partidas.filter((item) => item.id !== partidaId);
    this.avances = this.avances.filter(
      (avance) => avance.partidaId !== partidaId,
    );
    return { ok: true };
  }

  subirImagenPlano(planoId: number) {
    const plano = this.planos.find((item) => item.id === planoId);
    if (!plano) {
      throw new NotFoundException('Plano no encontrado');
    }

    return plano;
  }

  resumenAvance(proyectoId: number) {
    const departamentos = this.departamentos.filter(
      (departamento) => departamento.proyectoId === proyectoId,
    );
    const totalDepartamentos = Math.max(departamentos.length, 1);

    return this.listarPartidas(proyectoId).map((partida) => {
      const realizados = departamentos.filter((departamento) =>
        this.avances.some(
          (avance) =>
            avance.departamentoId === departamento.id &&
            avance.partidaId === partida.id &&
            avance.estado === 'realizado',
        ),
      ).length;

      return {
        partidaId: partida.id,
        nombre: partida.nombre,
        fechaInicio: partida.fechaInicio,
        fechaTermino: partida.fechaTermino,
        porcentaje: Math.round((realizados / totalDepartamentos) * 100),
      };
    });
  }
}
