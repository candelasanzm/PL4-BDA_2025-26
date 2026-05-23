---------- CONFIGURACIÓN PREVIA ----------

-- En la cmd como administrador ejecutamos lo siguiente
    -- mkdir "C:\PostgreSQL_data\maestro1"
-- mkdir "C:\PostgreSQL_data\maestro2"
-- mkdir "C:\PostgreSQL_data\esclavo1"
-- mkdir "C:\PostgreSQL_data\esclavo2"
-- "C:\Program Files\PostgreSQL\17\bin\initdb.exe" -D "C:\PostgreSQL_data\maestro1" -U postgres --pwprompt
-- "C:\Program Files\PostgreSQL\17\bin\initdb.exe" -D "C:\PostgreSQL_data\maestro2" -U postgres --pwprompt
-- "C:\Program Files\PostgreSQL\17\bin\initdb.exe" -D "C:\PostgreSQL_data\esclavo1" -U postgres --pwprompt
-- "C:\Program Files\PostgreSQL\17\bin\initdb.exe" -D "C:\PostgreSQL_data\esclavo2" -U postgres --pwprompt

-- Configuración postgresql.conf de cada nodo:
-- maestro1: port=5433, log_statement='mod', log_duration=off, logging_collector=on
--           log_directory='C:/PostgreSQL_logs/PL4/maestro1'
--           log_line_prefix='DNI=70962132W, 03215327L host=%r fecha=%m '
--           listen_addresses='*'
-- igual para maestro2 port=5434, esclavo1 port=5435, esclavo2 port=5436

-- Desde la cmd como administrador ejecutamos los cuatro nodos:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" -o "-p 5433" start
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro2" -o "-p 5434" start
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" -o "-p 5435" start
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo2" -o "-p 5436" start

-- Abrimos cada DataSource con el nombre que toque:
-- maestro1 con puerto 5433, contraseña maestro1
-- maestro2 con puerto 5434, contraseña maestro2
-- esclavo1 con puerto 5435, contraseña esclavo1
-- esclavo2 con puerto 5436, contraseña esclavo2

-- En maestro1 ejecuto
CREATE DATABASE musicos1;
-- En el datasource de maestro1 cambiamos la database a musicos1

-- En maestro2 ejecuto
CREATE DATABASE musicos2;
-- En el datasource de maestro2 cambiamos la database a musicos2

-- Ejecutamos lo siguiente tanto en maestro1
-- Eliminamos las tablas en caso de que existan para evitar errores
DROP TABLE IF EXISTS public."Grupo" CASCADE;
DROP TABLE IF EXISTS public."Musicos" CASCADE;
DROP TABLE IF EXISTS public."Discos" CASCADE;
DROP TABLE IF EXISTS public."Canciones" CASCADE;

-- Creamos las tablas como en otros trabajos.
CREATE TABLE public."Grupo" (
    "Codigo_grupo" integer NOT NULL,
    "Nombre" text NOT NULL,
    "Genero_musical" text NOT NULL,
    "Pais" text NOT NULL,
    "Sitio_web" text NOT NULL,
    CONSTRAINT "Grupo_pk" PRIMARY KEY ("Codigo_grupo")
);

CREATE TABLE public."Musicos" (
    codigo_musico integer NOT NULL,
    "DNI" char(10) NOT NULL,
    "Nombre" text NOT NULL,
    "Direccion" text NOT NULL,
    "Codigo_Postal" integer NOT NULL,
    "Ciudad" text NOT NULL,
    "Provincia" text NOT NULL,
    telefono integer NOT NULL,
    "Instrumentos" text NOT NULL,
    "Codigo_grupo_Grupo" integer NOT NULL,
    CONSTRAINT "Musicos_pk" PRIMARY KEY (codigo_musico),
    CONSTRAINT "Unique_DNI" UNIQUE ("DNI"),
    CONSTRAINT "Grupo_fk" FOREIGN KEY ("Codigo_grupo_Grupo")
        REFERENCES public."Grupo" ("Codigo_grupo")
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public."Discos" (
    "Codigo_disco" integer NOT NULL,
    "Titulo" text NOT NULL,
    "Fecha_edicion" date NOT NULL,
    "Genero" text NOT NULL,
    "Formato" text NOT NULL,
    "Codigo_grupo_Grupo" integer NOT NULL,
    CONSTRAINT "Discos_pk" PRIMARY KEY ("Codigo_disco"),
    CONSTRAINT "Grupo_fk" FOREIGN KEY ("Codigo_grupo_Grupo")
        REFERENCES public."Grupo" ("Codigo_grupo")
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public."Canciones" (
    "Codigo_cancion" integer NOT NULL,
    "Nombre" text NOT NULL,
    "Compositor" text NOT NULL,
    "Fecha_grabacion" date NOT NULL,
    "Duracion" time NOT NULL,
    "Codigo_disco_Discos" integer NOT NULL,
    CONSTRAINT "Canciones_pk" PRIMARY KEY ("Codigo_cancion"),
    CONSTRAINT "Discos_fk" FOREIGN KEY ("Codigo_disco_Discos")
        REFERENCES public."Discos" ("Codigo_disco")
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

-- En maestro2 ejecutamos

-- Eliminamos las tablas en caso de que existan para evitar errores
DROP TABLE IF EXISTS public."Conciertos" CASCADE;
DROP TABLE IF EXISTS public."Grupos_Tocan_Conciertos" CASCADE;
DROP TABLE IF EXISTS public."Entradas" CASCADE;

-- Creamos las tablas como en otros trabajos
-- Nota: se elimina la FK hacia Grupo porque dicha tabla está en MAESTRO1. En bases de datos distribuidas no se pueden
-- mantener FKs entre tablas distintos nodos. La integridad referencial entre nodos se gestiona a nivel de aplicación.
CREATE TABLE public."Conciertos" (
    "Codigo_concierto" integer NOT NULL,
    "Fecha_realizacion" date NOT NULL,
    "Pais" text NOT NULL,
    "Ciudad" text NOT NULL,
    "Recinto" text NOT NULL,
    CONSTRAINT "Conciertos_pk" PRIMARY KEY ("Codigo_concierto")
);

CREATE TABLE public."Entradas" (
    "Codigo_entrada" integer NOT NULL,
    "Localidad" text NOT NULL,
    "Precio" money NOT NULL,
    "Usuario" text NOT NULL,
    "Codigo_concierto_Conciertos" integer NOT NULL,
    CONSTRAINT "Entradas_pk" PRIMARY KEY ("Codigo_entrada"),
    CONSTRAINT "Conciertos_fk" FOREIGN KEY ("Codigo_concierto_Conciertos")
        REFERENCES public."Conciertos" ("Codigo_concierto")
        ON DELETE RESTRICT ON UPDATE RESTRICT
);

CREATE TABLE public."Grupos_Tocan_Conciertos" (
    "Codigo_grupo_Grupo" integer NOT NULL,
    "Codigo_concierto_Conciertos" integer NOT NULL,
    CONSTRAINT "Grupos_Tocan_Conciertos_pk" PRIMARY KEY ("Codigo_grupo_Grupo","Codigo_concierto_Conciertos"),
    CONSTRAINT "Conciertos_fk" FOREIGN KEY ("Codigo_concierto_Conciertos")
        REFERENCES public."Conciertos" ("Codigo_concierto")
        ON DELETE CASCADE ON UPDATE CASCADE
);

------------------------------------------

---------- Cuestión 1
-- Tenemos que crear una conexión remota entre ambos maestros

----- En la consola de maestro1
-- Activamos la extensión de postgres_fdw
CREATE EXTENSION postgres_fdw;

-- Creamos el servidor remoto apuntando a maestro2
CREATE SERVER maestro2_server FOREIGN DATA WRAPPER postgres_fdw OPTIONS (host 'localhost', port '5434', dbname 'musicos2');

-- Creamos el mapeo de usuario
CREATE USER MAPPING FOR postgres SERVER maestro2_server OPTIONS (user 'postgres', password 'maestro2');

-- Crear las tablas externas que están en maestro2
CREATE FOREIGN TABLE public."Conciertos_remote" (
    "Codigo_concierto" integer NOT NULL,
    "Fecha_realizacion" date NOT NULL,
    "Pais" text NOT NULL,
    "Ciudad" text NOT NULL,
    "Recinto" text NOT NULL
) SERVER maestro2_server OPTIONS (schema_name 'public', table_name 'Conciertos');

CREATE FOREIGN TABLE public."Entradas_remote" (
    "Codigo_entrada" integer NOT NULL,
    "Localidad" text NOT NULL,
    "Precio" money NOT NULL,
    "Usuario" text NOT NULL,
    "Codigo_concierto_Conciertos" integer NOT NULL
) SERVER maestro2_server OPTIONS (schema_name 'public', table_name 'Entradas');

CREATE FOREIGN TABLE public."Grupos_Tocan_Conciertos_remote" (
    "Codigo_grupo_Grupo" integer NOT NULL,
    "Codigo_concierto_Conciertos" integer NOT NULL
) SERVER maestro2_server OPTIONS (schema_name 'public', table_name 'Grupos_Tocan_Conciertos');

-- Verificamos que funciona
SELECT * FROM public."Conciertos_remote";

----- En la consola de maestro2
-- Activamos la extensión de postgres_fdw
CREATE EXTENSION postgres_fdw;

-- Creamos el servidor remoto apuntando a maestro1
CREATE SERVER maestro1_server FOREIGN DATA WRAPPER postgres_fdw OPTIONS (host 'localhost', port '5433', dbname 'musicos1');

-- Creamos el mapeo de usuario
CREATE USER MAPPING FOR postgres SERVER maestro1_server OPTIONS (user 'postgres', password 'maestro1');

-- Crear las tablas externas que están en maestro1
CREATE FOREIGN TABLE public."Grupo_remote" (
    "Codigo_grupo" integer NOT NULL,
    "Nombre" text NOT NULL,
    "Genero_musical" text NOT NULL,
    "Pais" text NOT NULL,
    "Sitio_web" text NOT NULL
) SERVER maestro1_server OPTIONS (schema_name 'public', table_name 'Grupo');

CREATE FOREIGN TABLE public."Musicos_remote" (
    codigo_musico integer NOT NULL,
    "DNI" char(10) NOT NULL,
    "Nombre" text NOT NULL,
    "Direccion" text NOT NULL,
    "Codigo_Postal" integer NOT NULL,
    "Ciudad" text NOT NULL,
    "Provincia" text NOT NULL,
    telefono integer NOT NULL,
    "Instrumentos" text NOT NULL,
    "Codigo_grupo_Grupo" integer NOT NULL
) SERVER maestro1_server OPTIONS (schema_name 'public', table_name 'Musicos');

CREATE FOREIGN TABLE public."Discos_remote" (
    "Codigo_disco" integer NOT NULL,
    "Titulo" text NOT NULL,
    "Fecha_edicion" date NOT NULL,
    "Genero" text NOT NULL,
    "Formato" text NOT NULL,
    "Codigo_grupo_Grupo" integer NOT NULL
) SERVER maestro1_server OPTIONS (schema_name 'public', table_name 'Discos');

CREATE FOREIGN TABLE public."Canciones_remote" (
    "Codigo_cancion" integer NOT NULL,
    "Nombre" text NOT NULL,
    "Compositor" text NOT NULL,
    "Fecha_grabacion" date NOT NULL,
    "Duracion" time NOT NULL,
    "Codigo_disco_Discos" integer NOT NULL
) SERVER maestro1_server OPTIONS (schema_name 'public', table_name 'Canciones');

-- Verificamos que funciona
SELECT * FROM public."Canciones_remote";

---------- Cuestión 2

-- Insertamos los datos en maestro1

INSERT INTO public."Grupo" VALUES (1, 'Grupo1', 'pop', 'España', 'www.grupo1.com');
INSERT INTO public."Grupo" VALUES (2, 'Grupo2', 'rock', 'Fracia', 'www.grupo2.com');
INSERT INTO public."Grupo" VALUES (3, 'Grupo3', 'rap', 'Italia', 'www.grupo3.com');

INSERT INTO public."Musicos" VALUES (1, '111111111A', 'musico1', 'musico1 10', '11111', 'Madrid', 'Madrid', '678123456', 'Piano', '1');
INSERT INTO public."Musicos" VALUES (2, '111111112B', 'musico2', 'musico2 23', '11112', 'Santander', 'Cantabria', '678479865', 'Guitarra', '2');
INSERT INTO public."Musicos" VALUES (3, '111111113C', 'musico3', 'musico3 15', '11113', 'Badajoz', 'Extremadura', '678557689', 'Bajo', '3');
INSERT INTO public."Musicos" VALUES (4, '111111114D', 'musico4', 'musico4 65', '11114', 'Lugo', 'Galicia', '678907685', 'Bateria', '3');

INSERT INTO public."Discos" VALUES (1, 'Disco1', '2015-10-09', 'pop', 'Vinilo', '2');
INSERT INTO public."Discos" VALUES (2, 'Disco2', '2005-01-29', 'balada', 'CD', '1');

INSERT INTO public."Canciones" VALUES (1, 'cancion1', 'musico2', '2002-10-05', '00:02:45', 2);
INSERT INTO public."Canciones" VALUES (2, 'cancion2', 'musico3', '1992-10-05', '00:04:45', 1);

-- Insertamos los datos en maestro2

INSERT INTO public."Conciertos" VALUES (1, '2013-10-20', 'España', 'Madrid', 'Riyadh Air Metropolitano');
INSERT INTO public."Conciertos" VALUES (2, '2019-05-20', 'Inglaterra', 'Londres', 'Emirates Estadium');
INSERT INTO public."Conciertos" VALUES (3, '1983-03-05', 'Francia', 'París', 'Parque de los Príncipes');
INSERT INTO public."Conciertos" VALUES (4, '2006-11-30', 'Portugal', 'Lisboa', 'Estadio da Luz');

INSERT INTO public."Grupos_Tocan_Conciertos" VALUES (1, 1);
INSERT INTO public."Grupos_Tocan_Conciertos" VALUES (2, 2);
INSERT INTO public."Grupos_Tocan_Conciertos" VALUES (3, 2);
INSERT INTO public."Grupos_Tocan_Conciertos" VALUES (2, 3);
INSERT INTO public."Grupos_Tocan_Conciertos" VALUES (2, 1);

INSERT INTO public."Entradas" VALUES (1, 'Pista', 30, 'usuario1', 1);
INSERT INTO public."Entradas" VALUES (2, 'Pista', 50, 'usuario2', 1);

-- Hacemos la consulta distribuida en maestro1
SELECT
    g."Nombre" AS grupo,
    COUNT(DISTINCT ca."Codigo_cancion") AS total_canciones,
    COUNT(DISTINCT gtc."Codigo_concierto_Conciertos") AS total_conciertos
FROM public."Grupo" g
LEFT JOIN public."Discos" d ON g."Codigo_grupo" = d."Codigo_grupo_Grupo"
LEFT JOIN public."Canciones" ca ON d."Codigo_disco" = ca."Codigo_disco_Discos"
LEFT JOIN public."Grupos_Tocan_Conciertos_remote" gtc ON g."Codigo_grupo" = gtc."Codigo_grupo_Grupo"
GROUP BY g."Nombre"
ORDER BY g."Nombre";

-- Para obtener el plan de ejecución hacemos la misma consulta en maestro1, pero con EXPLAIN
EXPLAIN
SELECT
    g."Nombre" AS grupo,
    COUNT(DISTINCT ca."Codigo_cancion") AS total_canciones,
    COUNT(DISTINCT gtc."Codigo_concierto_Conciertos") AS total_conciertos
FROM public."Grupo" g
LEFT JOIN public."Discos" d ON g."Codigo_grupo" = d."Codigo_grupo_Grupo"
LEFT JOIN public."Canciones" ca ON d."Codigo_disco" = ca."Codigo_disco_Discos"
LEFT JOIN public."Grupos_Tocan_Conciertos_remote" gtc ON g."Codigo_grupo" = gtc."Codigo_grupo_Grupo"
GROUP BY g."Nombre"
ORDER BY g."Nombre";

---------- Cuestión 3

-- PASO 1: En C:\PostgreSQL_data\maestro1\postgresql.conf añadir:
-- wal_level = replica
-- max_wal_senders = 3
-- wal_keep_size = 64
-- hot_standby = on

-- PASO 2: En C:\PostgreSQL_data\maestro1\pg_hba.conf añadir al final:
-- host replication replicator 127.0.0.1/32 md5

-- PASO 3: Creamos el usuario de replicación en maestro1 y en maestro2
CREATE USER replicator WITH REPLICATION PASSWORD 'replicator';

-- PASO 4: Desde cmd de administrador reiniciamos maestro1 y hacemos el basebackup de esclavo1:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" restart
-- rmdir /S /Q "C:\PostgreSQL_data\esclavo1" (vaciar desde Explorador de Windows)
-- "C:\Program Files\PostgreSQL\17\bin\pg_basebackup.exe" -h localhost -p 5433 -U replicator -D "C:\PostgreSQL_data\esclavo1" -Fp -Xs -P -R
-- Configurar C:\PostgreSQL_data\esclavo1\postgresql.conf:
-- port = 5435
-- hot_standby = on
-- log_statement = 'mod'
-- log_duration = off
-- log_min_duration_statement = -1
-- logging_collector = on
-- log_directory = 'C:/PostgreSQL_logs/PL4/esclavo1'
-- log_line_prefix = 'DNI=70962132W, 03215327L host=%r fecha=%m '
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" -o "-p 5435" start

-- PASO 5: Verificamos que la replicación funciona en maestro1
SELECT * FROM pg_stat_replication;

-- Lo mismo para maestro2 y esclavo2 cambiando los puertos 5433->5434 y 5435->5436

---------- Cuestión 4

----- Situación 1: Caída del esclavo

-- Desde la cmd como administrador paramos esclavo1: "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" stop

-- Ejecutamos en esclavo1 para verificar que solo acepta lectura
SELECT * FROM public."Grupo";
INSERT INTO public."Grupo" VALUES (80, 'cuestion4', 'pop', 'España', 'www.cuestion4.com');

-- En maestro1 comprobamos que la replicación se ha interrumpido
SELECT * FROM pg_stat_replication;

-- Comprobamos que maestro1 sigue funcionando con normalidad
INSERT INTO public."Grupo" VALUES (10, 'GrupoCaida', 'pop', 'España', 'www.grupocaida.com');
SELECT * FROM public."Grupo";

-- Desde cmd de administrador recuperamos esclavo1: "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" -o "-p 5435" start

-- Verificamos que la replicación se ha recuperado en maestro1
SELECT * FROM pg_stat_replication;

-- Verificamos que esclavo1 tiene el dato insertado durante la caída
SELECT * FROM public."Grupo";

----- Situación 2: Caída del maestro

-- Desde cmd de administrador paramos maestro1: "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" stop
-- Ver log de esclavo1 para observar los mensajes: type "C:\PostgreSQL_logs\PL4\esclavo1\*.log"

-- Desde cmd de administrador recuperamos maestro1: "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" -o "-p 5433" start

-- Verificamos que la replicación se ha recuperado en maestro1
SELECT * FROM pg_stat_replication;

---------- Cuestión 5

-- PASO 1: En C:\PostgreSQL_data\maestro1\postgresql.conf cambiar:
-- wal_level = logical
-- Reiniciar maestro1 desde cmd:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" restart

-- PASO 2: En C:\PostgreSQL_data\maestro2\postgresql.conf cambiar:
-- wal_level = logical
-- Reiniciar maestro2 desde cmd:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro2" restart

----- En la consola de maestro1
-- Creamos la publicación con las tablas de maestro1
CREATE PUBLICATION pub_musicos1 FOR TABLE
    public."Grupo",
    public."Musicos",
    public."Discos",
    public."Canciones";

----- En la consola de maestro2
-- Creamos la publicación con las tablas de maestro2
CREATE PUBLICATION pub_musicos2 FOR TABLE
    public."Conciertos",
    public."Entradas",
    public."Grupos_Tocan_Conciertos";

-- PASO 3: Promovemos esclavo1 y esclavo2 a servidores independientes desde cmd:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" promote
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo2" promote

----- En la consola de esclavo1
-- Creamos la suscripción apuntando a maestro1
CREATE SUBSCRIPTION sub_musicos1
    CONNECTION 'host=localhost port=5433 dbname=musicos1 user=postgres password=maestro1'
    PUBLICATION pub_musicos1;

-- Verificamos que los datos se han replicado
SELECT * FROM public."Grupo";
SELECT * FROM public."Canciones";

----- En la consola de esclavo2
-- Creamos la suscripción apuntando a maestro2
CREATE SUBSCRIPTION sub_musicos2
    CONNECTION 'host=localhost port=5434 dbname=musicos2 user=postgres password=maestro2'
    PUBLICATION pub_musicos2;

-- Verificamos que los datos se han replicado
SELECT * FROM public."Conciertos";
SELECT * FROM public."Grupos_Tocan_Conciertos";
SELECT * FROM public."Entradas";

-- Verificamos el estado de las suscripciones en esclavo1 y esclavo2
SELECT * FROM pg_stat_subscription;

---------- Cuestión 6

----- Tipos de operaciones en cada nodo

-- En esclavo1 verificamos que acepta lectura y escritura
SELECT * FROM public."Grupo";
INSERT INTO public."Grupo" VALUES (99, 'GrupoTest', 'pop', 'España', 'www.test.com');

-- En maestro1 verificamos que acepta cualquier operación
SELECT * FROM public."Grupo";
INSERT INTO public."Grupo" VALUES (11, 'GrupoCaidaLogica', 'trap', 'España', 'www.grupocaidalogica.com');

----- Situación 1: Caída de esclavo1

-- Desde cmd de administrador paramos esclavo1:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" stop

-- Insertamos datos en maestro1 mientras esclavo1 está caído
INSERT INTO public."Grupo" VALUES (12, 'GrupoCaidaLogica', 'jazz', 'España', 'www.grupocaidalogica.com');

-- Desde cmd de administrador recuperamos esclavo1:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\esclavo1" -o "-p 5435" start

-- Verificamos que esclavo1 tiene el dato insertado durante la caída
SELECT * FROM public."Grupo";

----- Situación 2: Caída de maestro1

-- Desde cmd de administrador paramos maestro1:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" stop
-- Ver log de esclavo1 para observar los mensajes:
-- type "C:\PostgreSQL_logs\PL4\esclavo1\*.log"

-- Desde cmd de administrador recuperamos maestro1:
-- "C:\Program Files\PostgreSQL\17\bin\pg_ctl.exe" -D "C:\PostgreSQL_data\maestro1" -o "-p 5433" start

-- Verificamos que la suscripción se ha recuperado en esclavo1
SELECT * FROM pg_stat_subscription;