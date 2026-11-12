:- encoding(utf8).

/*  Resolución con CLP(FD).

    Se crea una variable de posición (1..N) para cada valor, se exige que
    los valores de una misma categoría ocupen posiciones distintas y se
    añaden las restricciones de las pistas tal como las define
    significa/3. El número de soluciones dice si el acertijo está bien
    planteado (exactamente una).
*/

:- module(resolutor,
          [ soluciones/4,            % +Categorias, +Pistas, +Max, -Soluciones
            num_soluciones/4,        % +Categorias, +Pistas, +Max, -Cuantas
            solucion_unica/3,        % +Categorias, +Pistas, -Solucion
            resolver/3               % +Categorias, +Pistas, -Solucion
          ]).

:- use_module(library(clpfd)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(library(pairs)).
:- use_module(pistas).

%!  soluciones(+Categorias, +Pistas, +Max, -Soluciones) is det.
%   Hasta Max soluciones (listas Valor-Posicion) del acertijo.
soluciones(Cats, Pistas, Max, Soluciones) :-
    (   once(findnsols(Max, Asig, resolver(Cats, Pistas, Asig), Soluciones0))
    ->  Soluciones = Soluciones0
    ;   Soluciones = []
    ).

%!  num_soluciones(+Categorias, +Pistas, +Max, -Cuantas) is det.
num_soluciones(Cats, Pistas, Max, N) :-
    soluciones(Cats, Pistas, Max, Sols),
    length(Sols, N).

%!  solucion_unica(+Categorias, +Pistas, -Solucion) is semidet.
solucion_unica(Cats, Pistas, Solucion) :-
    soluciones(Cats, Pistas, 2, [Solucion]).

%!  resolver(+Categorias, +Pistas, -Asignacion) is nondet.
%   Enumera las soluciones por backtracking.
resolver(Cats, Pistas, Asig) :-
    asignacion(Cats, N, Asig, Vars),
    maplist(restringir(Asig, N), Pistas),
    labeling([ff], Vars).

asignacion(Cats, N, Asig, Vars) :-
    Cats = [_-Vs0|_],
    length(Vs0, N),
    maplist(variables_categoria(N), Cats, Partes),
    append(Partes, Asig),
    pairs_values(Asig, Vars).

%   Los valores de una categoría forman una permutación de 1..N.
variables_categoria(N, _-Valores, Pares) :-
    length(Valores, N),
    length(Xs, N),
    Xs ins 1..N,
    all_distinct(Xs),
    pairs_keys_values(Pares, Valores, Xs).

restringir(Asig, N, Pista) :-
    significa(Pista, Asig, N).
