:- encoding(utf8).

/*  Presentación del horario en la consola.
*/

:- module(salida,
          [ mostrar_horarios/0,
            mostrar_horario_grupo/1,      % +Grupo
            mostrar_horario_profesor/1,   % +Profesor
            mostrar_resumen/0
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(kb).
:- use_module(resolver).
:- use_module(consultas).

ancho_turno(7).
ancho_celda(17).

%!  mostrar_horarios is det.
%   Muestra el horario de todos los grupos y el resumen.
mostrar_horarios :-
    forall(grupo(G, _), mostrar_horario_grupo(G)),
    mostrar_leyenda,
    mostrar_resumen.

%!  mostrar_horario_grupo(+Grupo) is det.
mostrar_horario_grupo(G) :-
    grupo(G, Estudiantes),
    upcase_atom(G, Nombre),
    format("~nGrupo ~w (~w estudiantes)~n", [Nombre, Estudiantes]),
    tabla(celda_grupo(G)).

%!  mostrar_horario_profesor(+Profesor) is det.
mostrar_horario_profesor(P) :-
    profesor(P, Nombre),
    carga_profesor(P, N),
    format("~nProfesor(a) ~w — ~w clases semanales~n", [Nombre, N]),
    tabla(celda_profesor(P)).

celda_grupo(G, Dia, Turno, Texto) :-
    (   asignada(A, G, T, _, _, Dia, Turno, L)
    ->  abreviar(A, T, Clase),
        format(atom(Texto), "~w ~w", [Clase, L])
    ;   Texto = ''
    ).

celda_profesor(P, Dia, Turno, Texto) :-
    (   asignada(A, G, T, _, P, Dia, Turno, L)
    ->  abreviar(A, T, Clase),
        upcase_atom(G, NG),
        format(atom(Texto), "~w ~w ~w", [Clase, NG, L])
    ;   no_disponible(P, Dia, Turno)
    ->  Texto = '  ---'
    ;   Texto = ''
    ).

abreviar(A, T, Texto) :-
    upcase_atom(A, NA),
    abreviatura(T, AT),
    format(atom(Texto), "~w-~w", [NA, AT]).

abreviatura(conferencia,    'C').
abreviatura(clase_practica, 'CP').
abreviatura(laboratorio,    'L').

%   ------------------------------------------------------------------
%   Tabla genérica: filas = turnos, columnas = días. Celda es un
%   predicado celda(Dia, Turno, Texto).
%   ------------------------------------------------------------------

tabla(Celda) :-
    dias_semana(Dias),
    turnos_dia(Horas),
    encabezado(Dias),
    separador(Dias),
    forall(nth1(Turno, Horas, Hora),
           fila(Celda, Dias, Turno, Hora)).

encabezado(Dias) :-
    ancho_turno(AT),
    format("~w~t~*|", ['Hora', AT]),
    forall(member(D, Dias),
           ( nombre_dia(D, N), columna(N) )),
    nl.

separador(Dias) :-
    ancho_turno(AT),
    ancho_celda(AC),
    length(Dias, ND),
    Total is AT + ND * (AC + 1),
    format("~`-t~*|~n", [Total]).

fila(Celda, Dias, Turno, Hora) :-
    ancho_turno(AT),
    format("~w~t~*|", [Hora, AT]),
    forall(member(D, Dias),
           ( call(Celda, D, Turno, Texto), columna(Texto) )),
    nl.

%   Cada celda se formatea por separado en un átomo, para que las paradas
%   de columna de format/2 se cuenten desde el inicio de la celda.
columna(Texto) :-
    ancho_celda(AC),
    format(atom(Celda), "~w~t~*|", [Texto, AC]),
    format("|~w", [Celda]).

%   ------------------------------------------------------------------
%   Leyenda y resumen
%   ------------------------------------------------------------------

mostrar_leyenda :-
    format("~nLeyenda: C = conferencia, CP = clase práctica, L = laboratorio~n"),
    forall(asignatura(A, Nombre),
           ( upcase_atom(A, NA), format("  ~w~t~8|~w~n", [NA, Nombre]) )).

%!  mostrar_resumen is det.
mostrar_resumen :-
    format("~nCarga docente~n"),
    forall(carga_profesor(P, N),
           ( profesor(P, Nombre),
             format("  ~w~t~28|~w clases~n", [Nombre, N]) )),
    format("~nOcupación de locales~n"),
    forall(ocupacion_local(L, Porcentaje),
           ( local(L, Capacidad, Tipo),
             format("  ~w (~w, ~w plazas)~t~34|~w %~n",
                    [L, Tipo, Capacidad, Porcentaje]) )).
