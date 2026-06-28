# Laboratorio 6

**Universidad de Costa Rica**  
**Escuela de Ciencias de la Computación en Informática**  
**CI-0127 Bases de datos | G02**  
**2026 | I**  
**Jeshua Kantrell Reyes Camona | C06447**  


## Paso 1
Se crea la base de datos.
{{script 1}}
{{ss 1}}

## Paso 2
Se crean las tablas correspondientes.
{{script 2}}
{{ss 2}}

## Paso 3
Se hace la inserción de nuevos jugadores y sus estadísticas.
{{script 3}}
{{ss 3}}

## Paso 4
Se corrobora si el nivel de aislamiento SNAPSHOT está habilitado en esta base de datos.
{{script 4}}
{{ss 4}}

## Paso 5
La sentencia anterior devolvió 0. Por lo que no hace falta tomar acción.

## Paso 6


### Escenario 1: Nivel de aislamiento read uncommitted
Se abren dos sesiones diferentes, A y B, en la base de datos.
{{ss 6-1}}

#### Paso 6.1.1
Paso seguido, se ejecuta el siguiente script en la pestaña A:
{{script 6.1.1.a}}
{{ss 6-2}}

##### Explicación

- {{script 6.1.1.a.2}} Establece la conexión actual en modo auto-commit; lo que significa que cada sentencia se vuelve su propia transacción, mientras no haya un `BEGIN TRANSACTION` explícito.

- {{script 6.1.1.a.3}} Establece las transacciones de la conexión en el nivel de aislamiento `READ UNCOMMITTED`. Esto permite a las transacciones leer registros modificados por otras transacciones, aunque dichas transacciones no hayan hecho `COMMIT`.

- `PRINT @@TRANCOUNT` imprime el valor `1`.  Esta variable muestra en qué nivel de anidamiento se encuentra la transacción actual. `0` indica que no se está en ninguna transacción. Valores `1+` indican una transacción activa en `n` niveles de profundidad.

#### Paso 6.1.2

Luego se ejecuta el siguiente script en la pestaña B:
{{script 6.1.1.b}}
{{ss 6-3}}

##### Explicación

- `PRINT @@TRANCOUNT` en este caso muestra `1`. A pesar de que la transacción `t1` sigue abierta, `t2` no se anida porque está en una sesión separada.

- {{script 6.1.1.b.4}} Devuelve en cada fila una sesión cuyo `open_tran` es igual a `1`, es decir, sesiones en un nivel de transacción `1`. La consulta devolvió dos filas, cada una corresponde a las sesiones abiertas en las pestañas A y B. `sys.sysprocesses` devuelve las siguientes columnas:
    - `spid`: id de la sesión o proceso.
    - `loginame`: el nombre del dueño de la sesión.
    - `hostname`: máquina dueña de la sesión.
    - `program_name`: aplicación que abrió la sesión.
    - `dbid`: id de la base de datos.
    - `status`: el estado de la sesión. Por ejemplo, `running`, `runnable`, o `sleeping`.
    - `cmd`: comando ejecutándose.
    - `blocked`: id de otra sesión que bloquea esta sesión.
    - `last_batch`: último instante en que la sesión ejecutó trabajo.
    - `open_tran`: nivel de profundidad de transacciones activas.
    - `waitresource`: recurso que la sesión está esperando adquirir.
    - `lastwaittype`: tipo de espera más reciente experimentado por la sesión.
    - entre otros.
- {{script 6.1.1.a.5}} actualizó dos columnas en la tabla `EstadisticasPorJugador`, aumentando en uno el valor de `PartidosJugados` cuando este ya era `>=50`.

#### Paso 6.1.3

Ahora al ejecutar el siguiente script desde la sesión A:
{{script 6.1.2.a}}

Se pueden observar los cambios hechos desde la sesión B. El resultado es `245`. Los dos nuevos partidos jugados añadidos están presentes.
{{ss 6-4}}

Este comportamiento es el esperado dado el nivel de aislamiento previamente establecido para la sesión A (`READ UNCOMMITTED`). Si la transacción `t2`, en la cual los nuevos dos juegos fueron añadidos, hace rollback, esta selección resultaría en datos falsos.

#### Paso 6.1.4

El siguiente script, ejecutado en la sesión B, deshace la transacción `t2`.
{{script 6.1.3.b}}
{{ss 6-5}}

#### Paso 6.1.5

Ahora, al ejecutar nuevamente el siguiente script en A:
{{script 6.1.4.a}}

Una vez más se aprecia que el resultado es `243`.
{{ss 6-6}}

Los cambios hechos en la transacción `t2` en la sesión B fueron revertidos.

### Escenario 2: Nivel de aislamiento read committed

#### Paso 6.2.1
Se ejecuta el siguiente script en la pestaña A:
{{script 6.2.1.a}}
{{ss 6-7}}

Este es casi idéntico al script en el paso 6.1.1, salvo que el nivel de aislamiento se estableció a `READ COMMITTED`.

#### Paso 6.2.2

Luego se ejecuta el siguiente script en la pestaña B:
{{script 6.2.1.b}}
{{ss 6-8}}

El resultado es `243`.

#### Paso 6.2.3

Al ejecutar el siguiente script desde la sesión A:
{{script 6.2.2.a}}

La consulta queda congelada.
{{ss 6-9}}

Esto es comportamiento esperado, ya que en este escenario, se le definió un nivel de aislamiento `READ COMMITTED` a la sesión A. Como la transacción `t2` en la sesión B modificó `PartidosJugados`, la transacción `t1` en A queda colgada, esperando a que `t2` termine.

#### Paso 6.2.4

El siguiente script, ejecutado en la sesión B, hace `COMMIT` en la transacción `t2`.
{{script 6.2.3.b}}
{{ss 6-10}}

E inmediatamente, `t1` en la sesión A se descuelga.
{{ss 6-11}}

En este caso el resultado es `245`. Los cambios hechos por `t2` son devueltos solamente hasta que la transacción termine.

`sys.sysprocesses` sigue devolviendo dos filas, puesto que ambas sesiones tienen un nivel `1` de transacciones activas.

Las columnas `waitresource` y `lastwaittype` en `sys.sysprocesses` nos dan datos interesantes.

`waitresource` para la sesión A identifica a un recurso correspondiente a los datos de la tabla `PartidosJugados`, mientras que B no se encuentra a la espera de ningún recurso.

`lastwaittype` tiene un valor de `LCK_M_S` para la sesión A, lo cual indica que se encontraba a la espera de un lock, el cual corresponde a la transacción `t2`, la cual retenía `PartidosJugados`.

#### Paso 6.2.5
Finalmente se cierra la transacción en A.
{{script 6.2.4.a}}
{{ss 6-12}}

**¿Es este schedule equivalente a algún schedule serial de las transacciones t1 y t2?**

No. Esto se debe a que, para que el schedule haya sido equivalente a uno serial, todas las ejecuciones de `t1` se debieron haber ejecutado una vez que `t2` terminara, o viceversa.

Sin embargo, en este escenario, primero A declara una transacción y lee `PartidosJugados`, luego B declara otra y actualiza `PartidosJugados`, pero no se espera a que `t1` termine.

### Escenario 3: Nivel de aislamiento repeatable read

#### Paso 6.3.1

En la sesión A, se ejecuta:
{{script 6.3.1.a}}
{{ss 6-13}}

Este script desactiva las transacciones implícitas, establece el nivel de aislamiento a `REPEATABLE READ`, inicia una nueva transacción `t5`, y selecciona la cantidad total de `PartidosJugados` en `EstadisticasPorJugador`.

#### Paso 6.3.2

En la sesión B, se ejecuta:
{{script 6.3.2.b}}
{{ss 6-14}}

Este comando retorna inmediatamente. No modifica ninguna de las tuplas que `t5` tiene adquiridas.

El nivel de aislamiento de `t5` bloquea tuplas leídas durante la transacción. El `INSERT` en `t6` se permite porque no toca tuplas que `t5` tiene bloqueadas.

Si `t6`, en lugar de insertar, hubiera intentado correr un `UPDATE` sobre alguna tupla leída por `t5`, el comportamiento esperado sería que `t6` quede colgada hasta que `t5` termine.

#### Paso 6.3.3

A continuación el siguiente script en la sesión B finaliza `t6`.
{{script 6.3.3.b}}
{{ss 6-15}}

#### Paso 6.3.4

En la sesión A, se selecciona nuevamente la suma de partidos, y se culmina la transacción.
{{script 6.3.4.a}}
{{ss 6-16}}

El resultado obtenido es `246`.

En este caso, observamos algo que parece un error de concurrencia non-repeatable read. Una selección de `sum(PartidosJugados)` sobre `EstadisticasPorJugador` fue ejecutada ambas veces en `t5`, y se leyeron dos resultados diferentes durante la misma transacción.

El problema radica en la naturaleza de la función agregadora `sum()`. Esta suma todas las filas seleccionadas (toda la tabla, en nuestro caso). Esto resulta en un bloqueo teórico de toda la tabla, pero no previene inserts, puesto que el bloqueo sigue siendo a nivel tupla.

Como `REPEATABLE READ` bloquea filas leídas, y no la tabla completa, un `INSERT` es completamente legal y permitido.

Cuando `t5` vuelve a seleccionar `sum(PartidosJugados)`, lee nuevamente toda la tabla, y la nueva fila insertada en `t6` se cuela en el resultado.

Este comportamiento no se corresponde a un nivel de aislamiento `SERIALIZABLE`, puesto que `t6` es capaz de ejecutar el `INSERT` aunque `t5` no hubiese terminado.

#### Paso 6.3.5

Se ejecuta nuevamente el script en el paso 6.3.1, en la sesión A.
{{script 6.3.5.a}}
{{ss 6-17}}

#### Paso 6.3.6

En la sesión B, se ejecuta el siguiente script:
{{script 6.3.6.b}}

En este caso, la transacción `t6` queda colgada.
{{ss 6-18}}

Esta vez, `t6` está modificando una tupla que ya fue leída por `t5`. Como `t5` tiene un nivel de aislamiento `REPEATABLE READ`, dicha tupla está bloqueada hasta que `t5` termine.

#### Paso 6.3.7

En la sesión B, se ejecuta el siguiente script:
{{script 6.3.7.a}}

La transacción es terminada, y el `SELECT` retorna el mismo resultado que en el paso 6.3.5.
{{ss 6-19}}

Inmediatamente, `t6` en la sesión B retorna.
{{ss 6-20}}

#### Paso 6.3.8

Se hace `COMMIT` en la transacción `t6` en la sesión B.
{{script 6.3.8.b}}
{{ss 6-21}}

#### Paso 6.3.9

Finalmente se vuelve a ejecutar la selección de suma de partidos.
{{script 6.3.9.a}}

Las modificaciones efectuadas por la ya cerrada transacción `t6` en la sesión B ya son visibles.
{{ss 6-22}}

### Escenario 4: Nivel de aislamiento Serializable

#### Paso 6.4.1

Se ejecuta el siguiente script en la sesión A.
{{script 6.4.1.a}}
{{ss 6-23}}

De esta forma se seleccionan nuevamente todos los partidos jugados. El resultado es `255`. Aún muestra los cambios realizados en el escenario anterior.

#### Paso 6.4.2

A continuación se ejecuta en B un script equivalente al ejecutado en el paso 6.3.2.
{{script 6.3.2.b}}

Pero en esta ocasión, la sesión queda colgando.
{{ss 6-24}}

Como `t7` es una transacción con nivel de aislamiento `SERIALIZABLE`, y esta está en ejecución, bloquea la transacción `t8`.

#### Paso 6.4.3

Al ejecutar el siguiente script en A:
{{script 6.4.3.a}}

Se puede observar que la inserción que se empezó a ejecutar en `t8` no tuvo efectos en el resultado. Este sigue siendo `255`.
{{ss 6-25}}

#### Paso 6.4.5

Tras ejecutar el paso anterior, `t8` termina inmediatamente.
{{ss 6-26}}

Luego al ejecutar el siguiente script:
{{script 6.4.5.b}}

La transacción `t8` termina. El nuevo `SELECT` de la suma muestra el efecto del `INSERT` en el paso 6.4.2; resultando en `256`.

## Paso 7

Se ejecuta el siguiente script para establecer el valor de `READ_COMMITTED_SNAPSHOT` en la base de datos a `ON`.
{{script 7}}
{{ss 7}}

## Paso 8: Diferencias en nivel de aislamiento `READ COMMITTED` según el estado de `READ_COMMITTED_SNAPSHOT`

El nivel de aislamiento `READ COMMITTED` siempre evita *dirty reads*: una transacción no debe leer cambios que otra transacción todavía no ha confirmado. La diferencia cuando `READ_COMMITTED_SNAPSHOT` está en `ON` o en `OFF` radica en cómo SQL Server obtiene esos datos confirmados.

Cuando `READ_COMMITTED_SNAPSHOT` está en `OFF`, `READ COMMITTED` funciona con locks. Si una transacción intenta leer una fila que otra transacción modificó pero todavía no ha confirmado, la lectura queda bloqueada hasta que la transacción que escribe haga `COMMIT` o `ROLLBACK`. Por eso, en el escenario del paso 6.2, la sesión A quedó colgada mientras la sesión B mantenía abierta la transacción que actualizó `PartidosJugados`.

Cuando `READ_COMMITTED_SNAPSHOT` está en `ON`, `READ COMMITTED` usa versionamiento de filas. En lugar de esperar por el lock de escritura, la consulta lee la última versión confirmada de la fila al momento en que empezó la sentencia. Esto significa que la consulta no lee datos sucios y tampoco queda bloqueada por una actualización no confirmada.

### Ejemplo

#### Paso 8.1

Se ejecuta el siguiente script en la sesión A.
{{script 8.1.a}}

Con esto se confirma que `READ_COMMITTED_SNAPSHOT` está en `ON`, se abre la transacción `t9` con nivel de aislamiento `READ COMMITTED`, y se lee el valor actual de `PartidosJugados`.
{{ss 8-1}}

#### Paso 8.2

En la sesión B, se ejecuta:
{{script 8.2.b}}

La transacción `t10` actualiza la misma fila, pero no hace `COMMIT`. La sesión B sí puede ver su propio cambio dentro de la transacción.
{{ss 8-2}}

#### Paso 8.3

Luego, en la sesión A, se vuelve a consultar la misma fila.
{{script 8.3.a}}

A diferencia del paso 6.2, la consulta no queda colgando. Como `READ_COMMITTED_SNAPSHOT` está en `ON`, se lee la última versión confirmada de la fila.
{{ss 8-3}}

Nótese como la sesión A ve el resultado `35`, mientras que B ve `45`.

#### Paso 8.4

En la sesión B se hace `COMMIT` en la transacción.
{{script 8.4.b}}

De esta forma, el cambio hecho por `t10` queda confirmado.

#### Paso 8.5

Se consulta nuevamente desde la sesión A.
{{script 8.5.a}}

El resultado corresponde al valor confirmado de la fila. Ahora la sesión A sí puede ver el cambio de B.
{{ss 8-5}}

## Paso 9: Nivel de aislamiento `SNAPSHOT`

El nivel de aislamiento `SNAPSHOT` usa versionamiento de filas para que una transacción trabaje con un *snapshot* consistente de los datos. Este *snapshot* se toma al momento en que empieza la transacción, no cada vez que se ejecuta una consulta. Por eso, las lecturas hechas dentro de la misma transacción siguen viendo los mismos valores aunque otra sesión confirme cambios después.

Esto evita *dirty reads*, *non-repeatable reads* y *phantom reads* dentro de la transacción. Además, al igual que `READ COMMITTED` con `READ_COMMITTED_SNAPSHOT` en `ON`, las lecturas no quedan bloqueadas por escrituras no confirmadas y las escrituras no quedan bloqueadas por esas lecturas.

La diferencia principal con `READ COMMITTED` cuando `READ_COMMITTED_SNAPSHOT` está en `ON` es el alcance de la versión leída. Con `READ COMMITTED`, cada sentencia lee la última versión confirmada al momento en que empieza esa sentencia. En cambio, con `SNAPSHOT`, toda la transacción lee la versión confirmada que existía al momento en que empezó la transacción. Por eso, en el paso 8 la sesión A pudo ver el cambio de B después del `COMMIT`; en `SNAPSHOT`, la sesión A sigue viendo el valor anterior hasta que termina su transacción.

También hay una diferencia al escribir. En `SNAPSHOT`, si una transacción intenta modificar una fila que otra transacción cambió y confirmó después de que empezó la fotografía, SQL Server detecta un conflicto de actualización y cancela la operación. Esto protege la consistencia de la fotografía transaccional.

### Ejemplo

#### Paso 9.1

Se ejecuta el siguiente script en la sesión A.
{{script 9.1.a}}

Con esto se habilita `SNAPSHOT` en la base de datos, se abre la transacción `t11` con nivel de aislamiento `SNAPSHOT`, y se lee el valor actual de `PartidosJugados`.
{{ss 9-1}}

El resultado es `45`.

#### Paso 9.2

En la sesión B, se ejecuta:
{{script 9.2.b}}

La transacción `t12` actualiza la misma fila, pero todavía no hace `COMMIT`. La sesión B sí puede ver su propio cambio dentro de la transacción.
{{ss 9-2}}

El resultado es `55`, luego de los cambios en esta sesión.

#### Paso 9.3

Luego, en la sesión A, se vuelve a consultar la misma fila.
{{script 9.3.a}}

La consulta no queda colgando porque `SNAPSHOT` usa versionamiento de filas. La sesión A sigue viendo el valor que existía cuando empezó `t11`, aunque B ya modificó la fila dentro de `t12`.
{{ss 9-3}}

El resultado se mantiene en `45`.

#### Paso 9.4

En la sesión B, se hace `COMMIT` en la transacción `t12`.
{{script 9.4.b}}

De esta forma, el cambio hecho por `t12` queda confirmado.
{{ss 9-4}}

#### Paso 9.5

Se consulta nuevamente desde la sesión A.
{{script 9.5.a}}

A diferencia de `READ COMMITTED` con `READ_COMMITTED_SNAPSHOT` en `ON`, la sesión A todavía no ve el cambio confirmado por B. Como `t11` está en `SNAPSHOT`, conserva la fotografía de datos tomada al iniciar la transacción.
{{ss 9-5}}

El resultado se mantiene en `45`.

#### Paso 9.6

Finalmente se termina la transacción de la sesión A y se consulta otra vez.
{{script 9.6.a}}

Después del `COMMIT`, la siguiente consulta ya pertenece a una nueva transacción de una sola sentencia. Por eso ahora sí se lee el valor confirmado por la sesión B.
{{ss 9-6}}