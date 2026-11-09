:- encoding(utf8).

/*  Modelo CLP(FD) del problema.

    Cada clase que hay que impartir se representa con un término

        sesion(Asignatura, Grupo, TipoClase, K, Profesor, Franja, Local)

    donde K numera las sesiones del mismo tipo (1ª conferencia, 2ª...),
    Profesor queda fijado por la base de conocimiento, y Franja y Local son
    variables de dominio finito que el resolutor debe determinar:

        Franja in 1..NumFranjas      (día y turno codificados en un número)
        Local  in {locales aptos}     (índice del local, ver local_indice/2)
*/

:- module(modelo,
          [ construir_sesiones/1,    % -Sesiones
            sesion_campo/3,          % ?Campo, ?Sesion, ?Valor
            local_indice/2,          % ?Indice, ?Local
            num_locales/1,           % -N
            franja_dia/2,            % ?Franja, ?IndiceDia  (restricción)
            locales_aptos/3,         % +Grupo, +TipoClase, -Indices
            lista_a_dominio/2        % +Enteros, -Dominio
          ]).

:- use_module(library(clpfd)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(kb).

%!  construir_sesiones(-Sesiones) is det.
%   Crea una sesión por cada clase requerida en necesita/4.
construir_sesiones(Sesiones) :-
    findall(c(A, G, T, K),
            ( necesita(A, G, T, N),
              between(1, N, K) ),
            Clases),
    maplist(crear_sesion, Clases, Sesiones).

crear_sesion(c(A, G, T, K), sesion(A, G, T, K, P, F, L)) :-
    profesor_asignado(A, G, T, P),
    num_franjas(NF),
    F in 1..NF,
    locales_aptos(G, T, Indices),
    (   Indices == []
    ->  throw(error(horario(sin_local(A, G, T)), _))
    ;   lista_a_dominio(Indices, Dominio),
        L in Dominio
    ).

%!  profesor_asignado(+Asig, +Grupo, +Tipo, -Profesor) is det.
%   El primer profesor que, según la base de conocimiento, imparte ese tipo
%   de clase de la asignatura a ese grupo.
profesor_asignado(A, G, T, P) :-
    (   imparte(P, A, G, T)
    ->  true
    ;   throw(error(horario(sin_profesor(A, G, T)), _))
    ).

%!  locales_aptos(+Grupo, +TipoClase, -Indices) is det.
%   Índices de los locales del tipo adecuado y con capacidad suficiente.
locales_aptos(G, T, Indices) :-
    (   grupo(G, Estudiantes)
    ->  true
    ;   throw(error(horario(grupo_desconocido(G)), _))
    ),
    findall(I,
            ( local_indice(I, Local),
              local(Local, Capacidad, TipoLocal),
              local_apto(T, TipoLocal),
              Capacidad >= Estudiantes ),
            Indices).

%!  local_indice(?Indice, ?Local) is nondet.
%   Numeración 1..N de los locales en el orden de la base de conocimiento.
local_indice(I, Local) :-
    findall(L, local(L, _, _), Locales),
    nth1(I, Locales, Local).

num_locales(N) :-
    aggregate_all(count, local(_, _, _), N).

lista_a_dominio([X|Xs], Dominio) :-
    foldl(unir_dominio, Xs, X, Dominio).

unir_dominio(X, D0, D0 \/ X).

%!  franja_dia(?Franja, ?Dia) is det.
%   Restricción que relaciona una franja con el índice (0..) de su día.
franja_dia(F, D) :-
    num_turnos(NT),
    D #= (F - 1) // NT.

%!  sesion_campo(?Campo, ?Sesion, ?Valor)
%   Acceso por nombre a los campos de una sesión.
sesion_campo(asignatura, sesion(A, _, _, _, _, _, _), A).
sesion_campo(grupo,      sesion(_, G, _, _, _, _, _), G).
sesion_campo(tipo,       sesion(_, _, T, _, _, _, _), T).
sesion_campo(numero,     sesion(_, _, _, K, _, _, _), K).
sesion_campo(profesor,   sesion(_, _, _, _, P, _, _), P).
sesion_campo(franja,     sesion(_, _, _, _, _, F, _), F).
sesion_campo(local,      sesion(_, _, _, _, _, _, L), L).
