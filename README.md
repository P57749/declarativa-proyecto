# HorarioLP

Generador de horarios académicos mediante programación lógica con
restricciones. Proyecto final de la asignatura Programación Declarativa.

El programa no dice *cómo* construir un horario: describe *qué* es un horario
válido (sin choques de grupo, profesor ni local, respetando capacidades y
disponibilidad...) y deja que el motor de Prolog y CLP(FD) encuentren una
solución. Ver la propuesta completa en [PROPUESTA.md](PROPUESTA.md).

## Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) 9 o superior.

## Uso

Generar y mostrar el horario de un archivo de datos:

```sh
./horariolp ejemplos/facultad.pl
# equivalente a:  swipl horario.pl -- ejemplos/facultad.pl
```

Modo interactivo, para hacer consultas sobre el horario generado:

```sh
swipl horario.pl
```

```prolog
?- cargar_datos('ejemplos/facultad.pl'), generar_horario.
?- mostrar_horario_grupo(c311).
?- mostrar_horario_profesor(ana).
?- clases_grupo_dia(c312, martes, Clases).
?- locales_libres(jueves, 3, Libres).
?- profesor_libre(sofia, Dia, Turno).
?- carga_profesor(P, N).
?- clase(G, viernes, T, pd, conferencia, L).
?- horario_valido.
```

Ejecutar las pruebas:

```sh
swipl -g run_tests -t halt pruebas/pruebas.pl
```

## Archivos de datos

Son hechos de Prolog. También se admiten reglas y variables anónimas, lo que
permite escribir los datos de forma compacta:

```prolog
max_clases_dia(4).                      % opcional
dias([lunes, martes, miercoles]).       % opcional (por defecto lunes-viernes)
turnos(['8:00', '9:30', '11:00']).      % opcional (por defecto 6 turnos)

grupo(c311, 30).                        % grupo(Id, Estudiantes)
local(aula1, 40, aula).                 % local(Id, Capacidad, aula|laboratorio)
asignatura(pd, "Programación Declarativa").
profesor(ana, "Ana López").

% necesita(Asignatura, Grupo, Tipo, Cantidad)
% Tipo: conferencia | clase_practica | laboratorio
necesita(pd, G, conferencia, 2) :- grupo(G, _).   % para todos los grupos

% imparte(Profesor, Asignatura, Grupo, Tipo)
imparte(ana, pd, _, conferencia).       % "_" = a cualquier grupo

% no_disponible(Profesor, Dia, Turno)
no_disponible(ana, lunes, _).           % ningún turno del lunes
no_disponible(ana, _, T) :- T >= 5.     % nunca por la tarde
```

Ejemplos incluidos:

| Archivo | Contenido |
|---|---|
| `ejemplos/facultad.pl` | Tercer año: 3 grupos, 5 asignaturas, 8 profesores, 5 locales |
| `ejemplos/pequeno.pl` | Un grupo con calendario reducido |
| `ejemplos/imposible.pl` | Caso sin solución |

## Restricciones

| Restricción | Formulación en CLP(FD) |
|---|---|
| Disponibilidad de profesores | Reducción del dominio de la franja (`in`) |
| Un grupo no tiene dos clases a la vez | `all_distinct/1` sobre las franjas del grupo |
| Un profesor no da dos clases a la vez | `all_distinct/1` sobre las franjas del profesor |
| Un local no se usa dos veces a la vez | `all_different/1` sobre la clave `Franja * NumLocales + Local` |
| Tipo y capacidad del local | Dominio de la variable `Local` |
| Sesiones del mismo tipo en días distintos | `all_distinct/1` sobre `(Franja - 1) // TurnosPorDía` |
| Máximo de clases por día | `global_cardinality/2` sobre los días |
| Capacidad de locales por franja (redundante) | `global_cardinality/2` (condición de Hall) |
| Rotura de simetrías | `chain/2` con `#<` |

## Estructura

```
horario.pl            punto de entrada (línea de comandos y modo interactivo)
horariolp             script de ejecución
src/kb.pl             base de conocimiento, carga y validación de datos, calendario
src/modelo.pl         variables de decisión (franja y local de cada sesión)
src/restricciones.pl  restricciones duras
src/resolver.pl       búsqueda (labeling) y almacenamiento del horario
src/consultas.pl      consultas y verificador independiente del horario
src/salida.pl         tablas en consola
ejemplos/             archivos de datos
pruebas/pruebas.pl    pruebas unitarias (plunit)
```
