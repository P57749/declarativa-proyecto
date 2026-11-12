:- encoding(utf8).

/*  Significado de las pistas.

    significa/3 es la ÚNICA definición de lo que quiere decir cada pista.
    Se expresa con restricciones CLP(FD) sobre la posición de cada valor, y
    gracias a eso sirve para tres cosas distintas:

      - comprobar una pista en una solución conocida (posiciones enteras):
        las restricciones sobre enteros simplemente se cumplen o fallan;
      - generar todas las pistas verdaderas de una solución (generar y
        comprobar con pista_posible/3 + verdadera/3);
      - resolver un acertijo (posiciones como variables de dominio finito).

    Una asignación es una lista Valor-Posicion. Las posiciones van de 1 a N,
    de izquierda a derecha.
*/

:- module(pistas,
          [ significa/3,             % +Pista, +Asignacion, +N
            verdadera/3,             % +Pista, +Asignacion, +N
            pista_posible/3,         % +Categorias, +N, -Pista
            tipo_pista/1,            % ?Tipo
            tipo_de/2,               % +Pista, -Tipo
            valores_pista/2,         % +Pista, -Valores
            canonica/2,              % +Pista, -PistaCanonica
            categorias_valores/2     % +Categorias, -Valores
          ]).

:- use_module(library(clpfd)).
:- use_module(library(lists)).
:- use_module(library(pairs)).

%!  tipo_pista(?Tipo) is nondet.
tipo_pista(mismo).
tipo_pista(distinto).
tipo_pista(en).
tipo_pista(no_en).
tipo_pista(extremo).
tipo_pista(izquierda).
tipo_pista(antes).
tipo_pista(vecinos).
tipo_pista(no_vecinos).

%!  significa(+Pista, +Asignacion, +N) is semidet.
significa(mismo(A, B), S, _) :-          % A y B están en la misma posición
    pos(A, S, X), pos(B, S, Y),
    X #= Y.
significa(distinto(A, B), S, _) :-       % A y B están en posiciones distintas
    pos(A, S, X), pos(B, S, Y),
    X #\= Y.
significa(en(A, P), S, _) :-             % A está en la posición P
    pos(A, S, X),
    X #= P.
significa(no_en(A, P), S, _) :-          % A no está en la posición P
    pos(A, S, X),
    X #\= P.
significa(extremo(A), S, N) :-           % A está en la primera o la última
    pos(A, S, X),
    X #= 1 #\/ X #= N.
significa(izquierda(A, B), S, _) :-      % A está justo a la izquierda de B
    pos(A, S, X), pos(B, S, Y),
    X + 1 #= Y.
significa(antes(A, B), S, _) :-          % A está en algún lugar a la izquierda de B
    pos(A, S, X), pos(B, S, Y),
    X #< Y.
significa(vecinos(A, B), S, _) :-        % A y B están uno al lado del otro
    pos(A, S, X), pos(B, S, Y),
    abs(X - Y) #= 1.
significa(no_vecinos(A, B), S, _) :-     % A y B no están uno al lado del otro
    pos(A, S, X), pos(B, S, Y),
    abs(X - Y) #\= 1.

pos(V, S, X) :-
    memberchk(V-X, S).

%!  verdadera(+Pista, +Asignacion, +N) is semidet.
%   La pista se cumple. No deja ligaduras ni restricciones pendientes.
verdadera(P, S, N) :-
    \+ \+ significa(P, S, N).

%!  pista_posible(+Categorias, +N, -Pista) is nondet.
%   Enumera todas las pistas que tiene sentido formular sobre los valores
%   de Categorias (lista Categoria-Valores) con N posiciones, sean
%   verdaderas o no.
pista_posible(Cats, _, mismo(A, B)) :-
    de_categorias_distintas(Cats, A, B).
pista_posible(Cats, _, distinto(A, B)) :-
    de_categorias_distintas(Cats, A, B).
pista_posible(Cats, N, en(A, P)) :-
    un_valor(Cats, A),
    between(1, N, P).
pista_posible(Cats, N, no_en(A, P)) :-
    un_valor(Cats, A),
    between(1, N, P).
pista_posible(Cats, _, extremo(A)) :-
    un_valor(Cats, A).
pista_posible(Cats, _, Pista) :-
    member(Tipo, [izquierda, antes, vecinos, no_vecinos]),
    dos_valores(Cats, A, B),
    Pista =.. [Tipo, A, B].

un_valor(Cats, V) :-
    member(_-Vs, Cats),
    member(V, Vs).

dos_valores(Cats, A, B) :-
    un_valor(Cats, A),
    un_valor(Cats, B),
    A \== B.

de_categorias_distintas(Cats, A, B) :-
    member(C1-Vs1, Cats),
    member(C2-Vs2, Cats),
    C1 \== C2,
    member(A, Vs1),
    member(B, Vs2).

%!  tipo_de(+Pista, -Tipo) is det.
tipo_de(P, T) :-
    functor(P, T, _).

%!  valores_pista(+Pista, -Valores) is det.
%   Los valores (no las posiciones) que menciona la pista.
valores_pista(en(A, _), [A]) :- !.
valores_pista(no_en(A, _), [A]) :- !.
valores_pista(extremo(A), [A]) :- !.
valores_pista(P, [A, B]) :-
    P =.. [_, A, B].

%!  canonica(+Pista, -Canonica) is det.
%   Forma única para las pistas simétricas (mismo(a,b) = mismo(b,a)).
canonica(P, C) :-
    P =.. [T, A, B],
    simetrica(T),
    !,
    msort([A, B], [X, Y]),
    C =.. [T, X, Y].
canonica(P, P).

simetrica(mismo).
simetrica(distinto).
simetrica(vecinos).
simetrica(no_vecinos).

%!  categorias_valores(+Categorias, -Valores) is det.
categorias_valores(Cats, Valores) :-
    pairs_values(Cats, Listas),
    append(Listas, Valores).
