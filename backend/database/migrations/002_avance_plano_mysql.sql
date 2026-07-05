CREATE TABLE IF NOT EXISTS partidas (
  id INT PRIMARY KEY AUTO_INCREMENT,
  nombre VARCHAR(100) NOT NULL,
  fecha_inicio DATE NOT NULL,
  fecha_termino DATE NOT NULL,
  proyecto_id INT NOT NULL,
  CONSTRAINT fk_partidas_proyecto
    FOREIGN KEY (proyecto_id) REFERENCES proyectos(id)
);

CREATE TABLE IF NOT EXISTS departamentos (
  id INT PRIMARY KEY AUTO_INCREMENT,
  numero VARCHAR(20) NOT NULL,
  piso INT NOT NULL,
  proyecto_id INT NOT NULL,
  poligono JSON NOT NULL,
  CONSTRAINT fk_departamentos_proyecto
    FOREIGN KEY (proyecto_id) REFERENCES proyectos(id)
);

CREATE TABLE IF NOT EXISTS avance_partidas (
  id INT PRIMARY KEY AUTO_INCREMENT,
  departamento_id INT NOT NULL,
  partida_id INT NOT NULL,
  estado ENUM('sin_datos', 'por_hacer', 'en_proceso', 'realizado') DEFAULT 'sin_datos',
  observacion TEXT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_depto_partida (departamento_id, partida_id),
  CONSTRAINT fk_avance_departamento
    FOREIGN KEY (departamento_id) REFERENCES departamentos(id),
  CONSTRAINT fk_avance_partida
    FOREIGN KEY (partida_id) REFERENCES partidas(id)
);

CREATE TABLE IF NOT EXISTS planos (
  id INT PRIMARY KEY AUTO_INCREMENT,
  proyecto_id INT NOT NULL,
  piso INT NOT NULL,
  nombre VARCHAR(100),
  image_url VARCHAR(500) NOT NULL,
  CONSTRAINT fk_planos_proyecto
    FOREIGN KEY (proyecto_id) REFERENCES proyectos(id)
);
