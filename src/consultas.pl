:- encoding(utf8).

/*  Consultas sobre el horario generado y verificación independiente.

    Una vez generado, el horario es simplemente un conjunto de hechos
    asignada/8, así que las consultas son reglas de Prolog ordinarias que
    se apoyan en la unificación y el backtracking.
*/

:- module(consultas,
          [ clase/6,                 % ?Grupo, ?Dia, ?Turno, ?Asig, ?Tipo, ?Local
            clases_grupo_dia/3,      % +Grupo, +Dia, -Clases
            clases_profesor/2,       % +Profesor, -Clases
            locales_libres/3,        % +Dia, +Turno, -Locales
            grupo_libre/3,           % ?Grupo, ?Dia, ?Turno
            profesor_libre/3,        % ?Profesor, ?Dia, ?Turno
            carga_profesor/2,        % ?Profesor, -NumClases
            ocupacion_local/2,       % ?Local, -Porcentaje
            violacion/1,             % -Violacion
            horario_valido/0
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(aggregate)).
:- use_module(library(pairs)).
:- use_module(kb).
:- use_module(modelo).
:- use_module(resolver).

%!  clase(?Grupo, ?Dia, ?Turno, ?Asignatura, ?Tipo, ?Local) is nondet.
%   Vista simplificada de asignada/8.
clase(G, Dia, Turno, A, T, L) :-
    asignada(A, G, T, _, _, Dia, Turno, L).

%!  clases_grupo_dia(+Grupo, +Dia, -Clases) is det.
%   Clases = lista ordenada de Turno-Asignatura-Tipo-Local.
clases_grupo_dia(G, Dia, Clases) :-
    findall(Turno-A-T-L, clase(G, Dia, Turno, A, T, L), Cs),
    msort(Cs, Clases).

%!  clases_profesor(+Profesor, -Clases) is det.
%   Clases = lista de c(Dia, Turno, Asignatura, Tipo, Grupo, Local) en
%   orden cronológico.
clases_profesor(P, Clases) :-
    findall(F-c(Dia, Turno, A, T, G, L),
            ( asignada(A, G, T, _, P, Dia, Turno, L),
              franja(F, Dia, Turno) ),
            Pares),
    keysort(Pares, Ordenados),
    pairs_values(Ordenados, Clases).

%!  locales_libres(+Dia, +Turno, -Locales) is det.
locales_libres(Dia, Turno, Libres) :-
    findall(L,
            ( local(L, _, _),
              \+ asignada(_, _, _, _, _, Dia, Turno, L) ),
            Libres).

%!  grupo_libre(?Grupo, ?Dia, ?Turno) is nondet.
grupo_libre(G, Dia, Turno) :-
    grupo(G, _),
    franja(_, Dia, Turno),
    \+ asignada(_, G, _, _, _, Dia, Turno, _).

%!  profesor_libre(?Profesor, ?Dia, ?Turno) is nondet.
%   El profesor no tiene clase y además está disponible.
profesor_libre(P, Dia, Turno) :-
    profesor(P, _),
    franja(_, Dia, Turno),
    \+ asignada(_, _, _, _, P, Dia, Turno, _),
    \+ no_disponible(P, Dia, Turno).

%!  carga_profesor(?Profesor, -NumClases) is nondet.
carga_profesor(P, N) :-
    profesor(P, _),
    aggregate_all(count, asignada(_, _, _, _, P, _, _, _), N).

%!  ocupacion_local(?Local, -Porcentaje) is nondet.
ocupacion_local(L, Porcentaje) :-
    local(L, _, _),
    num_franjas(NF),
    aggregate_all(count, asignada(_, _, _, _, _, _, _, L), Usos),
    Porcentaje is round(100 * Usos / NF).

%   ------------------------------------------------------------------
%   Verificación
%
%   Comprueba el horario guardado contra las reglas, sin usar CLP(FD).
%   Sirve como prueba independiente de que el resolutor es correcto.
%   ------------------------------------------------------------------

%!  violacion(-Violacion) is nondet.
%   Enumera las reglas que el horario incumple.
violacion(choque_grupo(G, Dia, Turno)) :-
    asignada(A1, G, T1, K1, _, Dia, Turno, _),
    asignada(A2, G, T2, K2, _, Dia, Turno, _),
    c(A1, T1, K1) @< c(A2, T2, K2).
violacion(choque_profesor(P, Dia, Turno)) :-
    asignada(A1, G1, T1, K1, P, Dia, Turno, _),
    asignada(A2, G2, T2, K2, P, Dia, Turno, _),
    c(A1, G1, T1, K1) @< c(A2, G2, T2, K2).
violacion(choque_local(L, Dia, Turno)) :-
    asignada(A1, G1, T1, K1, _, Dia, Turno, L),
    asignada(A2, G2, T2, K2, _, Dia, Turno, L),
    c(A1, G1, T1, K1) @< c(A2, G2, T2, K2).
violacion(capacidad(L, G)) :-
    asignada(_, G, _, _, _, _, _, L),
    local(L, Capacidad, _),
    grupo(G, Estudiantes),
    Capacidad < Estudiantes.
violacion(tipo_local(L, T)) :-
    asignada(_, _, T, _, _, _, _, L),
    local(L, _, TipoLocal),
    \+ local_apto(T, TipoLocal).
violacion(no_disponible(P, Dia, Turno)) :-
    asignada(_, _, _, _, P, Dia, Turno, _),
    no_disponible(P, Dia, Turno).
violacion(mismo_dia(A, G, T, Dia)) :-
    asignada(A, G, T, K1, _, Dia, _, _),
    asignada(A, G, T, K2, _, Dia, _, _),
    K1 < K2.
violacion(clases_faltantes(A, G, T)) :-
    necesita(A, G, T, N),
    aggregate_all(count, asignada(A, G, T, _, _, _, _, _), M),
    M =\= N.
violacion(profesor_incorrecto(A, G, T, P)) :-
    asignada(A, G, T, _, P, _, _, _),
    \+ imparte(P, A, G, T).

%!  horario_valido is semidet.
horario_valido :-
    hay_horario,
    \+ violacion(_).
