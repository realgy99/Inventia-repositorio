DROP VIEW IF EXISTS vw_balance_financiero CASCADE;
DROP VIEW IF EXISTS vw_productos_stock_bajo CASCADE;
DROP TRIGGER IF EXISTS trg_transaccion_elimina_stock ON transacciones;
DROP TRIGGER IF EXISTS trg_transaccion_actualiza_stock ON transacciones;
DROP TRIGGER IF EXISTS trg_productos_updated_at ON productos;
DROP FUNCTION IF EXISTS fn_revertir_stock_transaccion() CASCADE;
DROP FUNCTION IF EXISTS fn_gestionar_stock_transaccion() CASCADE;
DROP FUNCTION IF EXISTS fn_actualizar_timestamp() CASCADE;
DROP TABLE IF EXISTS lista_compras CASCADE;
DROP TABLE IF EXISTS transacciones CASCADE;
DROP TABLE IF EXISTS productos CASCADE;
DROP TABLE IF EXISTS grupos CASCADE;
DROP INDEX IF EXISTS idx_usuarios_email;
DROP TABLE IF EXISTS usuarios CASCADE;
DROP TYPE IF EXISTS tipo_movimiento CASCADE;

CREATE TYPE tipo_movimiento AS ENUM ('COMPRA', 'VENTA');

CREATE TABLE usuarios (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    nombre_negocio  VARCHAR(150) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    fecha_registro  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ultimo_acceso   TIMESTAMPTZ
);

CREATE INDEX idx_usuarios_email ON usuarios(email);


CREATE TABLE grupos (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id      BIGINT NOT NULL,
    nombre          VARCHAR(100) NOT NULL,
    descripcion     TEXT,
    fecha_creacion  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_grupos_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE,

    CONSTRAINT uq_usuario_grupo_nombre UNIQUE (usuario_id, nombre)
);

CREATE INDEX idx_grupos_usuario ON grupos(usuario_id);


CREATE TABLE productos (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id          BIGINT NOT NULL,
    grupo_id            BIGINT NOT NULL,
    nombre              VARCHAR(150) NOT NULL,
    caracteristicas     TEXT,
    precio_compra       NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (precio_compra >= 0),
    precio_venta        NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (precio_venta >= 0),
    stock_actual        INTEGER NOT NULL DEFAULT 0 CHECK (stock_actual >= 0),
    stock_minimo        INTEGER NOT NULL DEFAULT 5 CHECK (stock_minimo >= 0),
    alerta_activa       BOOLEAN NOT NULL DEFAULT TRUE,
    codigo_qr           VARCHAR(120),
    imagen_url          TEXT,
    fecha_creacion      TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_productos_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_productos_grupo
        FOREIGN KEY (grupo_id)
        REFERENCES grupos(id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_usuario_codigo_qr UNIQUE (usuario_id, codigo_qr)
);

CREATE INDEX idx_productos_usuario ON productos(usuario_id);
CREATE INDEX idx_productos_grupo ON productos(grupo_id);
CREATE INDEX idx_productos_qr ON productos(usuario_id, codigo_qr);
CREATE INDEX idx_productos_nombre ON productos(usuario_id, nombre);


CREATE TABLE transacciones (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id          BIGINT NOT NULL,
    producto_id         BIGINT NOT NULL,
    tipo                tipo_movimiento NOT NULL,
    cantidad            INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario     NUMERIC(12, 2) NOT NULL CHECK (precio_unitario >= 0),
    importe_total       NUMERIC(14, 2) GENERATED ALWAYS AS (cantidad * precio_unitario) STORED,
    notas               TEXT,
    fecha_transaccion   TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_transacciones_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_transacciones_producto
        FOREIGN KEY (producto_id)
        REFERENCES productos(id)
        ON DELETE RESTRICT
);

CREATE INDEX idx_transacciones_usuario_fecha ON transacciones(usuario_id, fecha_transaccion DESC);
CREATE INDEX idx_transacciones_producto ON transacciones(producto_id);
CREATE INDEX idx_transacciones_tipo ON transacciones(usuario_id, tipo);


CREATE TABLE lista_compras (
    id                   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id           BIGINT NOT NULL,
    producto_id          BIGINT,
    nombre_personalizado VARCHAR(150),
    cantidad_deseada     INTEGER NOT NULL DEFAULT 1 CHECK (cantidad_deseada > 0),
    completado           BOOLEAN NOT NULL DEFAULT FALSE,
    fecha_agregado       TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_lista_usuario
        FOREIGN KEY (usuario_id)
        REFERENCES usuarios(id)
        ON DELETE CASCADE,

    CONSTRAINT fk_lista_producto
        FOREIGN KEY (producto_id)
        REFERENCES productos(id)
        ON DELETE CASCADE,

    CONSTRAINT chk_producto_o_nombre CHECK (
        producto_id IS NOT NULL OR (nombre_personalizado IS NOT NULL AND LENGTH(TRIM(nombre_personalizado)) > 0)
    )
);

CREATE INDEX idx_lista_compras_usuario ON lista_compras(usuario_id, completado);



CREATE OR REPLACE FUNCTION fn_actualizar_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.fecha_actualizacion = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_productos_updated_at
    BEFORE UPDATE ON productos
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE OR REPLACE FUNCTION fn_gestionar_stock_transaccion()
RETURNS TRIGGER AS $$
DECLARE
    v_stock_actual INTEGER;
BEGIN
    IF NEW.tipo = 'COMPRA' THEN
        UPDATE productos
        SET stock_actual = stock_actual + NEW.cantidad,
            precio_compra = NEW.precio_unitario
        WHERE id = NEW.producto_id;

    ELSIF NEW.tipo = 'VENTA' THEN
        SELECT stock_actual INTO v_stock_actual
        FROM productos
        WHERE id = NEW.producto_id
        FOR UPDATE;

        IF v_stock_actual < NEW.cantidad THEN
            RAISE EXCEPTION 'Stock insuficiente para el producto ID %. Disponible: %, Solicitado: %',
                NEW.producto_id, v_stock_actual, NEW.cantidad;
        END IF;

        UPDATE productos
        SET stock_actual = stock_actual - NEW.cantidad
        WHERE id = NEW.producto_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_transaccion_actualiza_stock
    AFTER INSERT ON transacciones
    FOR EACH ROW
    EXECUTE FUNCTION fn_gestionar_stock_transaccion();

CREATE OR REPLACE FUNCTION fn_revertir_stock_transaccion()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.tipo = 'COMPRA' THEN
        UPDATE productos
        SET stock_actual = GREATEST(0, stock_actual - OLD.cantidad)
        WHERE id = OLD.producto_id;
    ELSIF OLD.tipo = 'VENTA' THEN
        UPDATE productos
        SET stock_actual = stock_actual + OLD.cantidad
        WHERE id = OLD.producto_id;
    END IF;

    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_transaccion_elimina_stock
    AFTER DELETE ON transacciones
    FOR EACH ROW
    EXECUTE FUNCTION fn_revertir_stock_transaccion();


CREATE OR REPLACE VIEW vw_productos_stock_bajo AS
SELECT
    p.id,
    p.usuario_id,
    g.nombre AS grupo,
    p.nombre AS producto,
    p.stock_actual,
    p.stock_minimo,
    p.codigo_qr
FROM productos p
JOIN grupos g ON p.grupo_id = g.id
WHERE p.alerta_activa = TRUE
  AND p.stock_actual <= p.stock_minimo;

CREATE OR REPLACE VIEW vw_balance_financiero AS
SELECT
    usuario_id,
    COALESCE(SUM(CASE WHEN tipo = 'VENTA' THEN importe_total ELSE 0 END), 0) AS total_ventas,
    COALESCE(SUM(CASE WHEN tipo = 'COMPRA' THEN importe_total ELSE 0 END), 0) AS total_compras,
    COALESCE(SUM(CASE WHEN tipo = 'VENTA' THEN importe_total ELSE -importe_total END), 0) AS balance_neto
FROM transacciones
GROUP BY usuario_id;


INSERT INTO usuarios (nombre, nombre_negocio, email, password_hash)
VALUES ('Administrador', 'Tienda El Barrio', 'admin@inventia.com', '$2a$10$EjemploHashSeguroBcrypt1234567890');

INSERT INTO grupos (usuario_id, nombre, descripcion)
VALUES
    (1, 'Bebidas', 'Refrescos, aguas y zumos'),
    (1, 'Panadería', 'Pan diario y bollería');

INSERT INTO productos (usuario_id, grupo_id, nombre, caracteristicas, precio_compra, precio_venta, stock_actual, stock_minimo, codigo_qr)
VALUES
    (1, 1, 'Agua Mineral 1.5L', 'Botella de plástico sin gas', 0.35, 0.80, 24, 6, 'INV-AGUA-1500'),
    (1, 2, 'Barra de Pan Tradicional', '250g horneada del día', 0.40, 0.95, 4, 5, 'INV-PAN-001');

INSERT INTO transacciones (usuario_id, producto_id, tipo, cantidad, precio_unitario)
VALUES (1, 1, 'VENTA', 2, 0.80);