:- encoding(utf8).

/*  Razonador que imita a una persona.

    El resolutor CLP(FD) encuentra la solución, pero no explica cómo. Este
    razonador mantiene, para cada valor, el conjunto de posiciones en las
    que todavía puede estar (como la tabla que se dibuja en papel) y lo va
    reduciendo con reglas de deducción de dificultad creciente:

      Nivel 1 (fácil)
        - pista_directa: pistas sobre una sola posición (en, no_en, extremo)
        - ocupado:       si A ya está en P, ningún otro valor de su categoría
                         puede estar en P
        - unico_lugar:   si en una categoría sólo A puede ir en P, A está en P
        - pistas mismo/distinto entre dos valores
      Nivel 2 (media)
        - pistas espaciales (izquierda, antes, vecinos, no_vecinos)
      Nivel 3 (difícil)
        - hipótesis: suponer que A está en P y, si con las reglas de los
          niveles 1 y 2 se llega a una contradicción, descartarlo

    En cada momento se aplica la regla más sencilla posible, y se anota un
    paso con el motivo y los cambios. La dificultad del acertijo es el nivel
    más alto que fue necesario usar (4 = no se pudo resolver así).

    Las reglas de pistas no tienen un caso por cada tipo de pista: usan
    verdadera/3, el mismo significado que emplean el generador y el
    resolutor CLP(FD).
*/

:- module(razonador,
          [ razonar/4,               % +Categorias, +Pistas, -Pasos, -Resultado
            dificultad/2,            % +Acertijo, ?Dificultad
            nivel_acertijo/2,        % +Acertijo, -Nivel
            nivel_nombre/2           % ?Nivel, ?Nombre
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(ordsets)).
:- use_module(pistas).

%!  nivel_nombre(?Nivel, ?Nombre) is nondet.
nivel_nombre(1, facil).
nivel_nombre(2, media).
nivel_nombre(3, dificil).
nivel_nombre(4, experto).

%!  nivel_pista(+Tipo, -Nivel) is det.
nivel_pista(T, 1) :- memberchk(T, [en, no_en, extremo, mismo, distinto]), !.
nivel_pista(_, 2).

%!  razonar(+Categorias, +Pistas, -Pasos, -Resultado) is det.
%   Pasos = lista de paso(Nivel, Motivo, Cambios).
%   Resultado = resuelto(Solucion) | bloqueado(Estado) | contradiccion(R).
razonar(Cats, Pistas, Pasos, Resultado) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    numlist(1, N, Todas),
    categorias_valores(Cats, Valores),
    findall(V-Todas, member(V, Valores), E0),
    findall(I-P, nth1(I, Pistas, P), Numeradas),
    Ctx = ctx(Cats, N, Numeradas),
    bucle(Ctx, E0, Pasos, Resultado).

bucle(Ctx, E, Pasos, Resultado) :-
    (   contradiccion(Ctx, E, Razon)
    ->  Pasos = [], Resultado = contradiccion(Razon)
    ;   resuelto(E, Sol)
    ->  Pasos = [], Resultado = resuelto(Sol)
    ;   siguiente_paso(Ctx, 3, E, Paso, E1)
    ->  Pasos = [Paso|Resto],
        bucle(Ctx, E1, Resto, Resultado)
    ;   Pasos = [], Resultado = bloqueado(E)
    ).

%!  siguiente_paso(+Ctx, +NivelMax, +Estado, -Paso, -Estado1) is semidet.
%   La primera regla (en orden de dificultad) que produce algún cambio.
siguiente_paso(Ctx, NivelMax, E, paso(Nivel, Motivo, Cambios), E1) :-
    between(1, NivelMax, Nivel),
    regla(Nivel, Ctx, E, Motivo, Cambios),
    Cambios \== [],
    !,
    foldl(aplicar, Cambios, E, E1).

%   ------------------------------------------------------------------
%   Reglas
%   ------------------------------------------------------------------

%   Nivel 1: pista sobre un solo valor.
regla(1, ctx(_, N, Pistas), E, pista(I), [quitar(A, Quitar)]) :-
    member(I-P, Pistas),
    valores_pista(P, [A]),
    dominio(A, E, D),
    include(admite_unaria(P, A, N), D, Validas),
    ord_subtract(D, Validas, Quitar),
    Quitar \== [].

%   Nivel 1: la posición de A ya se conoce; nadie más de su categoría
%   puede ocuparla.
regla(1, ctx(Cats, _, _), E, ocupado(A, P), Cambios) :-
    member(_-Vs, Cats),
    member(A, Vs),
    dominio(A, E, [P]),
    findall(quitar(B, [P]),
            ( member(B, Vs), B \== A,
              dominio(B, E, DB), ord_memberchk(P, DB) ),
            Cambios),
    Cambios \== [].

%   Nivel 1: en la categoría de A, A es el único valor que puede ir en P.
regla(1, ctx(Cats, N, _), E, unico_lugar(A, P), [quitar(A, Quitar)]) :-
    member(_-Vs, Cats),
    between(1, N, P),
    findall(X, ( member(X, Vs), dominio(X, E, DX), ord_memberchk(P, DX) ), [A]),
    dominio(A, E, D),
    ord_subtract(D, [P], Quitar),
    Quitar \== [].

%   Niveles 1 y 2: pistas entre dos valores.
regla(Nivel, Ctx, E, pista(I), Cambios) :-
    Ctx = ctx(_, _, Pistas),
    member(I-P, Pistas),
    tipo_de(P, T),
    nivel_pista(T, Nivel),
    valores_pista(P, [_, _]),
    propagar(Ctx, E, P, Cambios),
    Cambios \== [].

%   Nivel 3: reducción al absurdo.
regla(3, Ctx, E, hipotesis(A, P, Razon, Pasos), [quitar(A, [P])]) :-
    candidatos_hipotesis(E, Candidatos),
    member(A, Candidatos),
    dominio(A, E, D),
    member(P, D),
    fijar(A, P, E, E1),
    cierre(Ctx, E1, 0, contradiccion(Razon), Pasos).

%   Primero los valores con menos posibilidades: es lo que haría una persona.
candidatos_hipotesis(E, Candidatos) :-
    findall(L-V,
            ( member(V-D, E), length(D, L), L > 1 ),
            Pares),
    keysort(Pares, Ordenados),
    pairs_values(Ordenados, Candidatos).

%!  cierre(+Ctx, +Estado, +Pasos0, -Resultado, -Pasos) is det.
%   Aplica reglas de nivel 1 y 2 hasta llegar a una contradicción o a un
%   estado en el que ya no cambia nada.
cierre(Ctx, E, K, Resultado, Pasos) :-
    (   contradiccion(Ctx, E, Razon)
    ->  Resultado = contradiccion(Razon), Pasos = K
    ;   siguiente_paso(Ctx, 2, E, _, E1)
    ->  K1 is K + 1,
        cierre(Ctx, E1, K1, Resultado, Pasos)
    ;   Resultado = estable, Pasos = K
    ).

%   ------------------------------------------------------------------
%   Propagación genérica de una pista entre dos valores
%
%   Una posición p de A se conserva si existe alguna posición q de B tal
%   que la pista se cumple con A en p y B en q (y, si A y B son de la
%   misma categoría, p \= q). Igual en sentido contrario.
%   ------------------------------------------------------------------

propagar(ctx(Cats, N, _), E, P, Cambios) :-
    valores_pista(P, [A, B]),
    dominio(A, E, DA),
    dominio(B, E, DB),
    (   misma_categoria(Cats, A, B) -> Distintas = true ; Distintas = false ),
    include(con_apoyo(P, N, Distintas, A, B, DB), DA, ValA),
    include(con_apoyo_inverso(P, N, Distintas, A, B, DA), DB, ValB),
    ord_subtract(DA, ValA, QA),
    ord_subtract(DB, ValB, QB),
    exclude(sin_cambio, [quitar(A, QA), quitar(B, QB)], Cambios).

con_apoyo(P, N, Distintas, A, B, DB, PA) :-
    member(PB, DB),
    compatibles(Distintas, PA, PB),
    verdadera(P, [A-PA, B-PB], N),
    !.

con_apoyo_inverso(P, N, Distintas, A, B, DA, PB) :-
    member(PA, DA),
    compatibles(Distintas, PA, PB),
    verdadera(P, [A-PA, B-PB], N),
    !.

compatibles(true, X, Y) :- X =\= Y.
compatibles(false, _, _).

sin_cambio(quitar(_, [])).

admite_unaria(P, A, N, Pos) :-
    verdadera(P, [A-Pos], N).

misma_categoria(Cats, A, B) :-
    member(_-Vs, Cats),
    memberchk(A, Vs),
    !,
    memberchk(B, Vs).

%   ------------------------------------------------------------------
%   Estado
%   ------------------------------------------------------------------

dominio(V, E, D) :-
    memberchk(V-D, E).

aplicar(quitar(V, Ps), E0, E) :-
    selectchk(V-D0, E0, V-D, E),
    ord_subtract(D0, Ps, D).

fijar(V, P, E0, E) :-
    selectchk(V-_, E0, V-[P], E).

resuelto(E, Sol) :-
    maplist(unica_posicion, E, Sol).

unica_posicion(V-[P], V-P).

%!  contradiccion(+Ctx, +Estado, -Razon) is semidet.
contradiccion(_, E, sin_lugar(V)) :-
    member(V-[], E),
    !.
contradiccion(ctx(Cats, N, _), E, lugar_vacio(C, P)) :-
    member(C-Vs, Cats),
    between(1, N, P),
    \+ ( member(V, Vs), dominio(V, E, D), ord_memberchk(P, D) ),
    !.

%   ------------------------------------------------------------------
%   Dificultad
%   ------------------------------------------------------------------

%!  nivel_acertijo(+Acertijo, -Nivel) is det.
nivel_acertijo(acertijo(_, Cats, Pistas, _), Nivel) :-
    razonar(Cats, Pistas, Pasos, Resultado),
    (   Resultado = resuelto(_)
    ->  foldl(nivel_max, Pasos, 1, Nivel)
    ;   Nivel = 4
    ).

nivel_max(paso(N, _, _), M0, M) :- M is max(N, M0).

%!  dificultad(+Acertijo, ?Dificultad) is det.
dificultad(Acertijo, Dificultad) :-
    nivel_acertijo(Acertijo, Nivel),
    nivel_nombre(Nivel, Dificultad).
