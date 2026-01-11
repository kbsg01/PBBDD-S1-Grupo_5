/* ============================================================
   INICIO CASO 1
   ============================================================ */

VARIABLE b_run         VARCHAR2(15);

VARIABLE b_tramo_1_max NUMBER;
VARIABLE b_tramo_2_max NUMBER;

VARIABLE b_peso_normal NUMBER;
VARIABLE b_extra_1     NUMBER;
VARIABLE b_extra_2     NUMBER;
VARIABLE b_extra_3     NUMBER;

/* ------------------------------------------------------------
   2) Asignación de valores a BINDs usando EXEC (fuera del bloque)
      - Tramos (paramétricos)
      - Pesos base y extras (paramétricos)
   ------------------------------------------------------------ */
EXEC :b_tramo_1_max := 1000000;
EXEC :b_tramo_2_max := 3000000;

EXEC :b_peso_normal := 1200;
EXEC :b_extra_1     := 100;
EXEC :b_extra_2     := 300;
EXEC :b_extra_3     := 550;

/* ============================================================
   CASO 1 - BLOQUE ANONIMO (EJECUCION 1/5) - CLIENTE NRO 67
   ============================================================ */
BEGIN
  /* Obtiene RUN (NUMRUN-DVRUN) en forma dinámica desde NRO_CLIENTE */
  SELECT TO_CHAR(numrun) || '-' || dvrun
    INTO :b_run
    FROM cliente
   WHERE nro_cliente = 67;
END;
/


DECLARE
  /* ---------------------------
     Constantes y parámetros
     --------------------------- */
  c_divisor_100k CONSTANT NUMBER := 100000;

  v_run         VARCHAR2(15) := :b_run;

  v_tramo_1_max NUMBER := :b_tramo_1_max;
  v_tramo_2_max NUMBER := :b_tramo_2_max;

  v_peso_normal NUMBER := :b_peso_normal;
  v_extra_1     NUMBER := :b_extra_1;
  v_extra_2     NUMBER := :b_extra_2;
  v_extra_3     NUMBER := :b_extra_3;

  /* ---------------------------
     Variables escalares (%TYPE)
     --------------------------- */
  v_numrun      cliente.numrun%TYPE;
  v_dvrun       cliente.dvrun%TYPE;

  v_nro_cliente cliente.nro_cliente%TYPE;

  v_nombre_cliente VARCHAR2(120);
  v_tipo_cliente   tipo_cliente.nombre_tipo_cliente%TYPE;

  v_anio_anterior  NUMBER;

  v_monto_total_anio credito_cliente.monto_solicitado%TYPE := 0;

  v_bloques_100k   NUMBER := 0;
  v_pesos_base     NUMBER := 0;
  v_extra_por_100k NUMBER := 0;
  v_pesos_extra    NUMBER := 0;
  v_pesos_total    NUMBER := 0;

BEGIN
  /* 1) Año anterior dinámico (sin fechas fijas) */
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  /* 2) Parse RUN (formato: 12345678-9) */
  v_numrun := TO_NUMBER(REPLACE(SUBSTR(v_run, 1, INSTR(v_run, '-') - 1), '.', ''));
  v_dvrun  := SUBSTR(v_run, INSTR(v_run, '-') + 1, 1);

  /* 3) Recuperar datos del cliente (SELECT INTO: 1 fila) */
  BEGIN
    SELECT c.nro_cliente,
           TRIM(c.pnombre || ' ' || NVL(c.snombre,'') || ' ' || c.appaterno || ' ' || NVL(c.apmaterno,'')),
           tc.nombre_tipo_cliente
      INTO v_nro_cliente, v_nombre_cliente, v_tipo_cliente
      FROM cliente c
      JOIN tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
     WHERE c.numrun = v_numrun
       AND c.dvrun  = v_dvrun;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      DBMS_OUTPUT.PUT_LINE('CASO 1: No existe cliente para RUN=' || v_run);
      RETURN;
    WHEN TOO_MANY_ROWS THEN
      DBMS_OUTPUT.PUT_LINE('CASO 1: RUN duplicado en CLIENTE. RUN=' || v_run);
      RETURN;
  END;

  /* 4) Suma de montos del año anterior */
  SELECT NVL(SUM(cc.monto_solicitado), 0)
    INTO v_monto_total_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_otorga_cred) = v_anio_anterior;

  /* 5) Cálculo en PL/SQL (NO en el SELECT) */
  v_bloques_100k := FLOOR(v_monto_total_anio / c_divisor_100k);
  v_pesos_base   := v_bloques_100k * v_peso_normal;

  IF v_tipo_cliente = 'Trabajadores independientes' THEN
    IF v_monto_total_anio < v_tramo_1_max THEN
      v_extra_por_100k := v_extra_1;
    ELSIF v_monto_total_anio BETWEEN (v_tramo_1_max + 1) AND v_tramo_2_max THEN
      v_extra_por_100k := v_extra_2;
    ELSE
      v_extra_por_100k := v_extra_3;
    END IF;

    v_pesos_extra := v_bloques_100k * v_extra_por_100k;
  ELSE
    v_pesos_extra := 0;
  END IF;

  v_pesos_total := v_pesos_base + v_pesos_extra;

  /* 6) Re-ejecución segura: borrar registro anterior si existe */
  DELETE FROM cliente_todosuma
   WHERE nro_cliente = v_nro_cliente;

  IF SQL%FOUND THEN
    DBMS_OUTPUT.PUT_LINE('CASO 1: Se eliminó registro previo en CLIENTE_TODOSUMA. Filas=' || SQL%ROWCOUNT);
  END IF;

  /* 7) Insertar resultado */
  INSERT INTO cliente_todosuma
    (nro_cliente, run_cliente, nombre_cliente, tipo_cliente, monto_solic_creditos, monto_pesos_todosuma)
  VALUES
    (v_nro_cliente, v_run, v_nombre_cliente, v_tipo_cliente, v_monto_total_anio, v_pesos_total);

  DBMS_OUTPUT.PUT_LINE('CASO 1: Insert OK. Filas insertadas=' || SQL%ROWCOUNT);

  COMMIT;

  DBMS_OUTPUT.PUT_LINE('CASO 1 OK (1/5) -> ' || v_nombre_cliente ||
                       ' | Año=' || v_anio_anterior ||
                       ' | Monto=' || v_monto_total_anio ||
                       ' | Pesos=' || v_pesos_total);
END;
/

/* ============================================================
   CASO 1 - BLOQUE ANONIMO (EJECUCION 2/5) - CLIENTE NRO 85
   ============================================================ */
BEGIN
  SELECT TO_CHAR(numrun) || '-' || dvrun
    INTO :b_run
    FROM cliente
   WHERE nro_cliente = 85;
END;
/

DECLARE
  c_divisor_100k CONSTANT NUMBER := 100000;

  v_run         VARCHAR2(15) := :b_run;

  v_tramo_1_max NUMBER := :b_tramo_1_max;
  v_tramo_2_max NUMBER := :b_tramo_2_max;

  v_peso_normal NUMBER := :b_peso_normal;
  v_extra_1     NUMBER := :b_extra_1;
  v_extra_2     NUMBER := :b_extra_2;
  v_extra_3     NUMBER := :b_extra_3;

  v_numrun      cliente.numrun%TYPE;
  v_dvrun       cliente.dvrun%TYPE;

  v_nro_cliente cliente.nro_cliente%TYPE;

  v_nombre_cliente VARCHAR2(120);
  v_tipo_cliente   tipo_cliente.nombre_tipo_cliente%TYPE;

  v_anio_anterior  NUMBER;

  v_monto_total_anio credito_cliente.monto_solicitado%TYPE := 0;

  v_bloques_100k   NUMBER := 0;
  v_pesos_base     NUMBER := 0;
  v_extra_por_100k NUMBER := 0;
  v_pesos_extra    NUMBER := 0;
  v_pesos_total    NUMBER := 0;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  v_numrun := TO_NUMBER(REPLACE(SUBSTR(v_run, 1, INSTR(v_run, '-') - 1), '.', ''));
  v_dvrun  := SUBSTR(v_run, INSTR(v_run, '-') + 1, 1);

  BEGIN
    SELECT c.nro_cliente,
           TRIM(c.pnombre || ' ' || NVL(c.snombre,'') || ' ' || c.appaterno || ' ' || NVL(c.apmaterno,'')),
           tc.nombre_tipo_cliente
      INTO v_nro_cliente, v_nombre_cliente, v_tipo_cliente
      FROM cliente c
      JOIN tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
     WHERE c.numrun = v_numrun
       AND c.dvrun  = v_dvrun;
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('CASO 1 ERROR (2/5): ' || SQLERRM);
      RETURN;
  END;

  SELECT NVL(SUM(cc.monto_solicitado), 0)
    INTO v_monto_total_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_otorga_cred) = v_anio_anterior;

  v_bloques_100k := FLOOR(v_monto_total_anio / c_divisor_100k);
  v_pesos_base   := v_bloques_100k * v_peso_normal;

  IF v_tipo_cliente = 'Trabajadores independientes' THEN
    IF v_monto_total_anio < v_tramo_1_max THEN
      v_extra_por_100k := v_extra_1;
    ELSIF v_monto_total_anio BETWEEN (v_tramo_1_max + 1) AND v_tramo_2_max THEN
      v_extra_por_100k := v_extra_2;
    ELSE
      v_extra_por_100k := v_extra_3;
    END IF;
    v_pesos_extra := v_bloques_100k * v_extra_por_100k;
  ELSE
    v_pesos_extra := 0;
  END IF;

  v_pesos_total := v_pesos_base + v_pesos_extra;

  DELETE FROM cliente_todosuma WHERE nro_cliente = v_nro_cliente;

  INSERT INTO cliente_todosuma
    (nro_cliente, run_cliente, nombre_cliente, tipo_cliente, monto_solic_creditos, monto_pesos_todosuma)
  VALUES
    (v_nro_cliente, v_run, v_nombre_cliente, v_tipo_cliente, v_monto_total_anio, v_pesos_total);

  COMMIT;

  DBMS_OUTPUT.PUT_LINE('CASO 1 OK (2/5) -> ' || v_nombre_cliente ||
                       ' | Año=' || v_anio_anterior ||
                       ' | Monto=' || v_monto_total_anio ||
                       ' | Pesos=' || v_pesos_total);
END;
/

/* ============================================================
   CASO 1 - BLOQUE ANONIMO (EJECUCION 3/5) - CLIENTE NRO 62
   ============================================================ */
BEGIN
  SELECT TO_CHAR(numrun) || '-' || dvrun
    INTO :b_run
    FROM cliente
   WHERE nro_cliente = 62;
END;
/


DECLARE
  c_divisor_100k CONSTANT NUMBER := 100000;
  v_run         VARCHAR2(15) := :b_run;

  v_tramo_1_max NUMBER := :b_tramo_1_max;
  v_tramo_2_max NUMBER := :b_tramo_2_max;

  v_peso_normal NUMBER := :b_peso_normal;
  v_extra_1     NUMBER := :b_extra_1;
  v_extra_2     NUMBER := :b_extra_2;
  v_extra_3     NUMBER := :b_extra_3;

  v_numrun      cliente.numrun%TYPE;
  v_dvrun       cliente.dvrun%TYPE;

  v_nro_cliente cliente.nro_cliente%TYPE;
  v_nombre_cliente VARCHAR2(120);
  v_tipo_cliente   tipo_cliente.nombre_tipo_cliente%TYPE;

  v_anio_anterior  NUMBER;
  v_monto_total_anio credito_cliente.monto_solicitado%TYPE := 0;

  v_bloques_100k   NUMBER := 0;
  v_pesos_base     NUMBER := 0;
  v_extra_por_100k NUMBER := 0;
  v_pesos_extra    NUMBER := 0;
  v_pesos_total    NUMBER := 0;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  v_numrun := TO_NUMBER(REPLACE(SUBSTR(v_run, 1, INSTR(v_run, '-') - 1), '.', ''));
  v_dvrun  := SUBSTR(v_run, INSTR(v_run, '-') + 1, 1);

  SELECT c.nro_cliente,
         TRIM(c.pnombre || ' ' || NVL(c.snombre,'') || ' ' || c.appaterno || ' ' || NVL(c.apmaterno,'')),
         tc.nombre_tipo_cliente
    INTO v_nro_cliente, v_nombre_cliente, v_tipo_cliente
    FROM cliente c
    JOIN tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
   WHERE c.numrun = v_numrun
     AND c.dvrun  = v_dvrun;

  SELECT NVL(SUM(cc.monto_solicitado), 0)
    INTO v_monto_total_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_otorga_cred) = v_anio_anterior;

  v_bloques_100k := FLOOR(v_monto_total_anio / c_divisor_100k);
  v_pesos_base   := v_bloques_100k * v_peso_normal;

  IF v_tipo_cliente = 'Trabajadores independientes' THEN
    IF v_monto_total_anio < v_tramo_1_max THEN
      v_extra_por_100k := v_extra_1;
    ELSIF v_monto_total_anio BETWEEN (v_tramo_1_max + 1) AND v_tramo_2_max THEN
      v_extra_por_100k := v_extra_2;
    ELSE
      v_extra_por_100k := v_extra_3;
    END IF;
    v_pesos_extra := v_bloques_100k * v_extra_por_100k;
  ELSE
    v_pesos_extra := 0;
  END IF;

  v_pesos_total := v_pesos_base + v_pesos_extra;

  DELETE FROM cliente_todosuma WHERE nro_cliente = v_nro_cliente;
  INSERT INTO cliente_todosuma
    (nro_cliente, run_cliente, nombre_cliente, tipo_cliente, monto_solic_creditos, monto_pesos_todosuma)
  VALUES
    (v_nro_cliente, v_run, v_nombre_cliente, v_tipo_cliente, v_monto_total_anio, v_pesos_total);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('CASO 1 OK (3/5) -> ' || v_nombre_cliente);
END;
/

/* ============================================================
   CASO 1 - BLOQUE ANONIMO (EJECUCION 4/5) - CLIENTE NRO 34
   ============================================================ */
BEGIN
  SELECT TO_CHAR(numrun) || '-' || dvrun
    INTO :b_run
    FROM cliente
   WHERE nro_cliente = 34;
END;
/


DECLARE
  c_divisor_100k CONSTANT NUMBER := 100000;
  v_run         VARCHAR2(15) := :b_run;

  v_tramo_1_max NUMBER := :b_tramo_1_max;
  v_tramo_2_max NUMBER := :b_tramo_2_max;

  v_peso_normal NUMBER := :b_peso_normal;
  v_extra_1     NUMBER := :b_extra_1;
  v_extra_2     NUMBER := :b_extra_2;
  v_extra_3     NUMBER := :b_extra_3;

  v_numrun      cliente.numrun%TYPE;
  v_dvrun       cliente.dvrun%TYPE;

  v_nro_cliente cliente.nro_cliente%TYPE;
  v_nombre_cliente VARCHAR2(120);
  v_tipo_cliente   tipo_cliente.nombre_tipo_cliente%TYPE;

  v_anio_anterior  NUMBER;
  v_monto_total_anio credito_cliente.monto_solicitado%TYPE := 0;

  v_bloques_100k   NUMBER := 0;
  v_pesos_base     NUMBER := 0;
  v_extra_por_100k NUMBER := 0;
  v_pesos_extra    NUMBER := 0;
  v_pesos_total    NUMBER := 0;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  v_numrun := TO_NUMBER(REPLACE(SUBSTR(v_run, 1, INSTR(v_run, '-') - 1), '.', ''));
  v_dvrun  := SUBSTR(v_run, INSTR(v_run, '-') + 1, 1);

  SELECT c.nro_cliente,
         TRIM(c.pnombre || ' ' || NVL(c.snombre,'') || ' ' || c.appaterno || ' ' || NVL(c.apmaterno,'')),
         tc.nombre_tipo_cliente
    INTO v_nro_cliente, v_nombre_cliente, v_tipo_cliente
    FROM cliente c
    JOIN tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
   WHERE c.numrun = v_numrun
     AND c.dvrun  = v_dvrun;

  SELECT NVL(SUM(cc.monto_solicitado), 0)
    INTO v_monto_total_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_otorga_cred) = v_anio_anterior;

  v_bloques_100k := FLOOR(v_monto_total_anio / c_divisor_100k);
  v_pesos_base   := v_bloques_100k * v_peso_normal;

  IF v_tipo_cliente = 'Trabajadores independientes' THEN
    IF v_monto_total_anio < v_tramo_1_max THEN
      v_extra_por_100k := v_extra_1;
    ELSIF v_monto_total_anio BETWEEN (v_tramo_1_max + 1) AND v_tramo_2_max THEN
      v_extra_por_100k := v_extra_2;
    ELSE
      v_extra_por_100k := v_extra_3;
    END IF;
    v_pesos_extra := v_bloques_100k * v_extra_por_100k;
  ELSE
    v_pesos_extra := 0;
  END IF;

  v_pesos_total := v_pesos_base + v_pesos_extra;

  DELETE FROM cliente_todosuma WHERE nro_cliente = v_nro_cliente;
  INSERT INTO cliente_todosuma
    (nro_cliente, run_cliente, nombre_cliente, tipo_cliente, monto_solic_creditos, monto_pesos_todosuma)
  VALUES
    (v_nro_cliente, v_run, v_nombre_cliente, v_tipo_cliente, v_monto_total_anio, v_pesos_total);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('CASO 1 OK (4/5) -> ' || v_nombre_cliente);
END;
/

/* ============================================================
   CASO 1 - BLOQUE ANONIMO (EJECUCION 5/5) - CLIENTE NRO 41
   ============================================================ */
BEGIN
  SELECT TO_CHAR(numrun) || '-' || dvrun
    INTO :b_run
    FROM cliente
   WHERE nro_cliente = 41;
END;
/


DECLARE
  c_divisor_100k CONSTANT NUMBER := 100000;
  v_run         VARCHAR2(15) := :b_run;

  v_tramo_1_max NUMBER := :b_tramo_1_max;
  v_tramo_2_max NUMBER := :b_tramo_2_max;

  v_peso_normal NUMBER := :b_peso_normal;
  v_extra_1     NUMBER := :b_extra_1;
  v_extra_2     NUMBER := :b_extra_2;
  v_extra_3     NUMBER := :b_extra_3;

  v_numrun      cliente.numrun%TYPE;
  v_dvrun       cliente.dvrun%TYPE;

  v_nro_cliente cliente.nro_cliente%TYPE;
  v_nombre_cliente VARCHAR2(120);
  v_tipo_cliente   tipo_cliente.nombre_tipo_cliente%TYPE;

  v_anio_anterior  NUMBER;
  v_monto_total_anio credito_cliente.monto_solicitado%TYPE := 0;

  v_bloques_100k   NUMBER := 0;
  v_pesos_base     NUMBER := 0;
  v_extra_por_100k NUMBER := 0;
  v_pesos_extra    NUMBER := 0;
  v_pesos_total    NUMBER := 0;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  v_numrun := TO_NUMBER(REPLACE(SUBSTR(v_run, 1, INSTR(v_run, '-') - 1), '.', ''));
  v_dvrun  := SUBSTR(v_run, INSTR(v_run, '-') + 1, 1);

  SELECT c.nro_cliente,
         TRIM(c.pnombre || ' ' || NVL(c.snombre,'') || ' ' || c.appaterno || ' ' || NVL(c.apmaterno,'')),
         tc.nombre_tipo_cliente
    INTO v_nro_cliente, v_nombre_cliente, v_tipo_cliente
    FROM cliente c
    JOIN tipo_cliente tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
   WHERE c.numrun = v_numrun
     AND c.dvrun  = v_dvrun;

  SELECT NVL(SUM(cc.monto_solicitado), 0)
    INTO v_monto_total_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_otorga_cred) = v_anio_anterior;

  v_bloques_100k := FLOOR(v_monto_total_anio / c_divisor_100k);
  v_pesos_base   := v_bloques_100k * v_peso_normal;

  IF v_tipo_cliente = 'Trabajadores independientes' THEN
    IF v_monto_total_anio < v_tramo_1_max THEN
      v_extra_por_100k := v_extra_1;
    ELSIF v_monto_total_anio BETWEEN (v_tramo_1_max + 1) AND v_tramo_2_max THEN
      v_extra_por_100k := v_extra_2;
    ELSE
      v_extra_por_100k := v_extra_3;
    END IF;
    v_pesos_extra := v_bloques_100k * v_extra_por_100k;
  ELSE
    v_pesos_extra := 0;
  END IF;

  v_pesos_total := v_pesos_base + v_pesos_extra;

  DELETE FROM cliente_todosuma WHERE nro_cliente = v_nro_cliente;
  INSERT INTO cliente_todosuma
    (nro_cliente, run_cliente, nombre_cliente, tipo_cliente, monto_solic_creditos, monto_pesos_todosuma)
  VALUES
    (v_nro_cliente, v_run, v_nombre_cliente, v_tipo_cliente, v_monto_total_anio, v_pesos_total);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('CASO 1 OK (5/5) -> ' || v_nombre_cliente);
END;
/


/* Verificación rápida */
PROMPT --- RESULTADO CASO 1 (CLIENTE_TODOSUMA) ---
SELECT * FROM cliente_todosuma ORDER BY nro_cliente;

/* ============================================================
   FIN CASO 1
   ============================================================ */



/* ============================================================
   INICIO CASO 2
   ============================================================ */
VARIABLE b2_nro_cliente       NUMBER
VARIABLE b2_nro_solic_credito NUMBER
VARIABLE b2_cant_postergar    NUMBER


/* ============================================================
   CASO 2 - BLOQUE ANONIMO (EJECUCION 1/3) - SEBASTIAN / 2001 / 2
   ============================================================ */
BEGIN
  SELECT nro_cliente
    INTO :b2_nro_cliente
    FROM cliente
   WHERE pnombre = 'SEBASTIAN'
     AND appaterno = 'QUINTANA'
     AND apmaterno = 'BERRIOS';

  :b2_nro_solic_credito := 2001;
  :b2_cant_postergar    := 2;
END;
/


DECLARE
  v_nro_cliente       cliente.nro_cliente%TYPE := :b2_nro_cliente;
  v_nro_solic_credito credito_cliente.nro_solic_credito%TYPE := :b2_nro_solic_credito;
  v_cant_postergar    NUMBER := :b2_cant_postergar;

  v_anio_anterior NUMBER;

  v_cod_credito credito_cliente.cod_credito%TYPE;
  v_nombre_credito credito.nombre_credito%TYPE;

  v_ultima_cuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_ultima_cuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_ultima_cuota_valor cuota_credito_cliente.valor_cuota%TYPE;

  v_tasa_interes NUMBER := 0;

  v_count_creditos_anio NUMBER := 0;

  v_nuevacuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_nuevacuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_nuevacuota_valor cuota_credito_cliente.valor_cuota%TYPE;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  /* 1) Validar crédito y obtener tipo */
  SELECT cc.cod_credito
    INTO v_cod_credito
    FROM credito_cliente cc
   WHERE cc.nro_solic_credito = v_nro_solic_credito
     AND cc.nro_cliente       = v_nro_cliente;

  SELECT c.nombre_credito
    INTO v_nombre_credito
    FROM credito c
   WHERE c.cod_credito = v_cod_credito;

  /* 2) Obtener última cuota del crédito */
  SELECT MAX(q.nro_cuota)
    INTO v_ultima_cuota_nro
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito;

  SELECT q.fecha_venc_cuota, q.valor_cuota
    INTO v_ultima_cuota_fecha, v_ultima_cuota_valor
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito
     AND q.nro_cuota         = v_ultima_cuota_nro;

  /* 3) Determinar tasa en PL/SQL (sin cálculos en SELECT) */
  IF UPPER(v_nombre_credito) LIKE '%HIPOTEC%' THEN
    IF v_cant_postergar = 1 THEN
      v_tasa_interes := 0;
    ELSIF v_cant_postergar = 2 THEN
      v_tasa_interes := 0.005;
    ELSE
      RAISE_APPLICATION_ERROR(-20001, 'Hipotecario permite postergar 1 o 2 cuotas.');
    END IF;

  ELSIF UPPER(v_nombre_credito) LIKE '%CONSUMO%' THEN
    IF v_cant_postergar = 1 THEN
      v_tasa_interes := 0.01;
    ELSE
      RAISE_APPLICATION_ERROR(-20002, 'Consumo permite postergar solo 1 cuota.');
    END IF;

  ELSIF UPPER(v_nombre_credito) LIKE '%AUTOMOTR%' THEN
    IF v_cant_postergar = 1 THEN
      v_tasa_interes := 0.02;
    ELSE
      RAISE_APPLICATION_ERROR(-20003, 'Automotriz permite postergar solo 1 cuota.');
    END IF;

  ELSE
    RAISE_APPLICATION_ERROR(-20004, 'Tipo de crédito no aplica a este proceso.');
  END IF;

  /* 4) Si el cliente tuvo >1 crédito el año anterior, condonar última cuota original */
  SELECT COUNT(*)
    INTO v_count_creditos_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_solic_cred) = v_anio_anterior;

  IF v_count_creditos_anio > 1 THEN
    UPDATE cuota_credito_cliente q
       SET q.fecha_pago_cuota = q.fecha_venc_cuota,
           q.monto_pagado     = q.valor_cuota,
           q.saldo_por_pagar  = 0,
           q.cod_forma_pago   = NULL
     WHERE q.nro_solic_credito = v_nro_solic_credito
       AND q.nro_cuota         = v_ultima_cuota_nro;

    DBMS_OUTPUT.PUT_LINE('CASO 2: Condona última cuota. Filas actualizadas=' || SQL%ROWCOUNT);
  END IF;

  /* 5) Generar nuevas cuotas */
  FOR i IN 1 .. v_cant_postergar LOOP
    v_nuevacuota_nro   := v_ultima_cuota_nro + i;
    v_nuevacuota_fecha := ADD_MONTHS(v_ultima_cuota_fecha, i);
    v_nuevacuota_valor := ROUND(v_ultima_cuota_valor + (v_ultima_cuota_valor * v_tasa_interes));

    INSERT INTO cuota_credito_cliente
      (nro_solic_credito, nro_cuota, fecha_venc_cuota, valor_cuota,
       fecha_pago_cuota, monto_pagado, saldo_por_pagar, cod_forma_pago)
    VALUES
      (v_nro_solic_credito, v_nuevacuota_nro, v_nuevacuota_fecha, v_nuevacuota_valor,
       NULL, NULL, NULL, NULL);
  END LOOP;

  COMMIT;

  DBMS_OUTPUT.PUT_LINE('CASO 2 OK (1/3) -> Cliente=' || v_nro_cliente ||
                       ' Solic=' || v_nro_solic_credito ||
                       ' Post=' || v_cant_postergar ||
                       ' Tipo=' || v_nombre_credito);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('CASO 2 ERROR (1/3): No se encontraron datos para el crédito/cliente.');
    ROLLBACK;
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('CASO 2 ERROR (1/3): ' || SQLERRM);
    ROLLBACK;
END;
/

/* ============================================================
   CASO 2 - BLOQUE ANONIMO (EJECUCION 2/3) - KAREN(67) / 3004 / 1
   ============================================================ */
EXEC :b2_nro_cliente := 67;
EXEC :b2_nro_solic_credito := 3004;
EXEC :b2_cant_postergar := 1;

-- Repite el mismo bloque CASO 2 (2/3)
DECLARE
  v_nro_cliente       cliente.nro_cliente%TYPE := :b2_nro_cliente;
  v_nro_solic_credito credito_cliente.nro_solic_credito%TYPE := :b2_nro_solic_credito;
  v_cant_postergar    NUMBER := :b2_cant_postergar;

  v_anio_anterior NUMBER;
  v_cod_credito credito_cliente.cod_credito%TYPE;
  v_nombre_credito credito.nombre_credito%TYPE;

  v_ultima_cuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_ultima_cuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_ultima_cuota_valor cuota_credito_cliente.valor_cuota%TYPE;

  v_tasa_interes NUMBER := 0;
  v_count_creditos_anio NUMBER := 0;

  v_nuevacuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_nuevacuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_nuevacuota_valor cuota_credito_cliente.valor_cuota%TYPE;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  SELECT cc.cod_credito
    INTO v_cod_credito
    FROM credito_cliente cc
   WHERE cc.nro_solic_credito = v_nro_solic_credito
     AND cc.nro_cliente       = v_nro_cliente;

  SELECT c.nombre_credito
    INTO v_nombre_credito
    FROM credito c
   WHERE c.cod_credito = v_cod_credito;

  SELECT MAX(q.nro_cuota)
    INTO v_ultima_cuota_nro
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito;

  SELECT q.fecha_venc_cuota, q.valor_cuota
    INTO v_ultima_cuota_fecha, v_ultima_cuota_valor
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito
     AND q.nro_cuota         = v_ultima_cuota_nro;

  IF UPPER(v_nombre_credito) LIKE '%HIPOTEC%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0;
    ELSIF v_cant_postergar = 2 THEN v_tasa_interes := 0.005;
    ELSE RAISE_APPLICATION_ERROR(-20001, 'Hipotecario permite 1 o 2.');
    END IF;
  ELSIF UPPER(v_nombre_credito) LIKE '%CONSUMO%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0.01;
    ELSE RAISE_APPLICATION_ERROR(-20002, 'Consumo solo 1.');
    END IF;
  ELSIF UPPER(v_nombre_credito) LIKE '%AUTOMOTR%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0.02;
    ELSE RAISE_APPLICATION_ERROR(-20003, 'Automotriz solo 1.');
    END IF;
  ELSE
    RAISE_APPLICATION_ERROR(-20004, 'Tipo no aplica.');
  END IF;

  SELECT COUNT(*)
    INTO v_count_creditos_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_solic_cred) = v_anio_anterior;

  IF v_count_creditos_anio > 1 THEN
    UPDATE cuota_credito_cliente q
       SET q.fecha_pago_cuota = q.fecha_venc_cuota,
           q.monto_pagado     = q.valor_cuota,
           q.saldo_por_pagar  = 0,
           q.cod_forma_pago   = NULL
     WHERE q.nro_solic_credito = v_nro_solic_credito
       AND q.nro_cuota         = v_ultima_cuota_nro;
  END IF;

  FOR i IN 1 .. v_cant_postergar LOOP
    v_nuevacuota_nro   := v_ultima_cuota_nro + i;
    v_nuevacuota_fecha := ADD_MONTHS(v_ultima_cuota_fecha, i);
    v_nuevacuota_valor := ROUND(v_ultima_cuota_valor + (v_ultima_cuota_valor * v_tasa_interes));

    INSERT INTO cuota_credito_cliente
      (nro_solic_credito, nro_cuota, fecha_venc_cuota, valor_cuota,
       fecha_pago_cuota, monto_pagado, saldo_por_pagar, cod_forma_pago)
    VALUES
      (v_nro_solic_credito, v_nuevacuota_nro, v_nuevacuota_fecha, v_nuevacuota_valor,
       NULL, NULL, NULL, NULL);
  END LOOP;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('CASO 2 OK (2/3) -> Cliente=' || v_nro_cliente || ' Solic=' || v_nro_solic_credito);
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('CASO 2 ERROR (2/3): ' || SQLERRM);
    ROLLBACK;
END;
/

/* ============================================================
   CASO 2 - BLOQUE ANONIMO (EJECUCION 3/3) - JULIAN / 2004 / 1
   ============================================================ */
BEGIN
  SELECT nro_cliente
    INTO :b2_nro_cliente
    FROM cliente
   WHERE pnombre = 'JULIAN'
     AND appaterno = 'ARRIAGADA'
     AND apmaterno = 'LUJAN';

  :b2_nro_solic_credito := 2004;
  :b2_cant_postergar    := 1;
END;
/

-- Repite el mismo bloque CASO 2 (3/3)
DECLARE
  v_nro_cliente       cliente.nro_cliente%TYPE := :b2_nro_cliente;
  v_nro_solic_credito credito_cliente.nro_solic_credito%TYPE := :b2_nro_solic_credito;
  v_cant_postergar    NUMBER := :b2_cant_postergar;

  v_anio_anterior NUMBER;
  v_cod_credito credito_cliente.cod_credito%TYPE;
  v_nombre_credito credito.nombre_credito%TYPE;

  v_ultima_cuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_ultima_cuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_ultima_cuota_valor cuota_credito_cliente.valor_cuota%TYPE;

  v_tasa_interes NUMBER := 0;
  v_count_creditos_anio NUMBER := 0;

  v_nuevacuota_nro   cuota_credito_cliente.nro_cuota%TYPE;
  v_nuevacuota_fecha cuota_credito_cliente.fecha_venc_cuota%TYPE;
  v_nuevacuota_valor cuota_credito_cliente.valor_cuota%TYPE;
BEGIN
  v_anio_anterior := EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12));

  SELECT cc.cod_credito
    INTO v_cod_credito
    FROM credito_cliente cc
   WHERE cc.nro_solic_credito = v_nro_solic_credito
     AND cc.nro_cliente       = v_nro_cliente;

  SELECT c.nombre_credito
    INTO v_nombre_credito
    FROM credito c
   WHERE c.cod_credito = v_cod_credito;

  SELECT MAX(q.nro_cuota)
    INTO v_ultima_cuota_nro
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito;

  SELECT q.fecha_venc_cuota, q.valor_cuota
    INTO v_ultima_cuota_fecha, v_ultima_cuota_valor
    FROM cuota_credito_cliente q
   WHERE q.nro_solic_credito = v_nro_solic_credito
     AND q.nro_cuota         = v_ultima_cuota_nro;

  IF UPPER(v_nombre_credito) LIKE '%HIPOTEC%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0;
    ELSIF v_cant_postergar = 2 THEN v_tasa_interes := 0.005;
    ELSE RAISE_APPLICATION_ERROR(-20001, 'Hipotecario permite 1 o 2.');
    END IF;
  ELSIF UPPER(v_nombre_credito) LIKE '%CONSUMO%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0.01;
    ELSE RAISE_APPLICATION_ERROR(-20002, 'Consumo solo 1.');
    END IF;
  ELSIF UPPER(v_nombre_credito) LIKE '%AUTOMOTR%' THEN
    IF v_cant_postergar = 1 THEN v_tasa_interes := 0.02;
    ELSE RAISE_APPLICATION_ERROR(-20003, 'Automotriz solo 1.');
    END IF;
  ELSE
    RAISE_APPLICATION_ERROR(-20004, 'Tipo no aplica.');
  END IF;

  SELECT COUNT(*)
    INTO v_count_creditos_anio
    FROM credito_cliente cc
   WHERE cc.nro_cliente = v_nro_cliente
     AND EXTRACT(YEAR FROM cc.fecha_solic_cred) = v_anio_anterior;

  IF v_count_creditos_anio > 1 THEN
    UPDATE cuota_credito_cliente q
       SET q.fecha_pago_cuota = q.fecha_venc_cuota,
           q.monto_pagado     = q.valor_cuota,
           q.saldo_por_pagar  = 0,
           q.cod_forma_pago   = NULL
     WHERE q.nro_solic_credito = v_nro_solic_credito
       AND q.nro_cuota         = v_ultima_cuota_nro;
  END IF;

  FOR i IN 1 .. v_cant_postergar LOOP
    v_nuevacuota_nro   := v_ultima_cuota_nro + i;
    v_nuevacuota_fecha := ADD_MONTHS(v_ultima_cuota_fecha, i);
    v_nuevacuota_valor := ROUND(v_ultima_cuota_valor + (v_ultima_cuota_valor * v_tasa_interes));

    INSERT INTO cuota_credito_cliente
      (nro_solic_credito, nro_cuota, fecha_venc_cuota, valor_cuota,
       fecha_pago_cuota, monto_pagado, saldo_por_pagar, cod_forma_pago)
    VALUES
      (v_nro_solic_credito, v_nuevacuota_nro, v_nuevacuota_fecha, v_nuevacuota_valor,
       NULL, NULL, NULL, NULL);
  END LOOP;

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('CASO 2 OK (3/3) -> Cliente=' || v_nro_cliente || ' Solic=' || v_nro_solic_credito);
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('CASO 2 ERROR (3/3): ' || SQLERRM);
    ROLLBACK;
END;
/

/* Verificación rápida */
PROMPT --- RESULTADO CASO 2 (CUOTAS)  ---
SELECT * FROM cuota_credito_cliente
 WHERE nro_solic_credito IN (2001,3004,2004)
 ORDER BY nro_solic_credito, nro_cuota;

 /* ============================================================
   FIN CASO 2
   ============================================================ */