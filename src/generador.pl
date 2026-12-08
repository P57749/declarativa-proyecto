:- encoding(utf8).

/*  Generación de acertijos.

    1. Se eligen las categorías y los valores, y se inventa al azar una
       solución oculta.
    2. Se enumeran todas las pistas verdaderas en esa solución
       (generar y comprobar: pista_posible/3 + verdadera/3).
    3. Se añaden pistas al azar hasta que la solución es la única posible.
    4. Se quitan las pistas que sobran: una pista sobra si sin ella la
       solución sigue siendo única. El resultado es irredundante.
    5. Si se pidió una dificultad, se repite hasta que el razonador
       clasifica el acertijo en ese nivel.
*/

:- module(generador,
          [ generar/2,               % +Opciones, -Acertijo
            elegir_categorias/3,     % +K, +N, -Categorias
            solucion_aleatoria/2,    % +Categorias, -Solucion
            pistas_verdaderas/3,     % +Categorias, +Solucion, -Pistas
            acumular/5,              % +Dificultad, +Categorias, +Candidatas, +Pistas0, -Pistas
            minimizar/4              % +Dificultad, +Categorias, +Pistas, -Minimas
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(random)).
:- use_module(library(option)).
:- use_module(library(aggregate)).
:- use_module(tema).
:- use_module(pistas).
:- use_module(resolutor).
:- use_module(razonador).

%!  generar(+Opciones, -Acertijo) is det.
%   Acertijo = acertijo(Tema, Categorias, Pistas, Solucion).
%   Opciones: tamano(N), categorias(K), dificultad(D), intentos(I),
%   semilla(S). D es facil, media, dificil o cualquiera.
generar(Opciones, Acertijo) :-
    option(tamano(N), Opciones, 4),
    option(categorias(K), Opciones, 3),
    option(dificultad(D), Opciones, cualquiera),
    option(intentos(Intentos), Opciones, 30),
    (   option(semilla(S), Opciones)
    ->  set_random(seed(S))
    ;   true
    ),
    comprobar_dificultad(D),
    (   D == cualquiera
    ->  un_acertijo(N, K, media, Acertijo)
    ;   (   between(1, Intentos, _),
            un_acertijo(N, K, D, Acertijo),
            dificultad(Acertijo, D)
        ->  true
        ;   throw(error(enigma(dificultad_no_alcanzada(D, Intentos)), _))
        )
    ).

comprobar_dificultad(D) :-
    (   memberchk(D, [facil, media, dificil, cualquiera])
    ->  true
    ;   throw(error(enigma(dificultad_desconocida(D)), _))
    ).

un_acertijo(N, K, D, acertijo(Tema, Cats, Pistas, Sol)) :-
    tema_actual(Tema),
    elegir_categorias(K, N, Cats),
    solucion_aleatoria(Cats, Sol),
    pistas_verdaderas(Cats, Sol, Candidatas),
    acumular(D, Cats, Candidatas, [], Suficientes),
    minimizar(D, Cats, Suficientes, Minimas),
    random_permutation(Minimas, Pistas).

%!  elegir_categorias(+K, +N, -Categorias) is det.
%   La primera categoría del tema (los nombres) siempre se incluye; las
%   demás se eligen al azar. De cada una se toman N valores al azar.
elegir_categorias(K, N, Cats) :-
    findall(C,
            ( categoria(C, _, _),
              aggregate_all(count, valor(C, _, _, _, _), M),
              M >= N ),
            [Primera|Resto]),
    K1 is K - 1,
    length(Resto, Disponibles),
    (   Disponibles >= K1
    ->  true
    ;   throw(error(enigma(pocas_categorias(K, N)), _))
    ),
    tomar_al_azar(K1, Resto, Otras),
    maplist(elegir_valores(N), [Primera|Otras], Cats).

elegir_valores(N, C, C-Valores) :-
    findall(V, valor(C, V, _, _, _), Todos),
    tomar_al_azar(N, Todos, Valores).

%   Toma K elementos al azar, conservando el orden original.
tomar_al_azar(K, Lista, Elegidos) :-
    random_permutation(Lista, Mezcla),
    length(Prefijo, K),
    append(Prefijo, _, Mezcla),
    include(miembro_de(Prefijo), Lista, Elegidos).

miembro_de(L, X) :- memberchk(X, L).

%!  solucion_aleatoria(+Categorias, -Solucion) is det.
%   Cada categoría recibe una permutación aleatoria de las posiciones.
solucion_aleatoria(Cats, Sol) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    numlist(1, N, Posiciones),
    maplist(permutar(Posiciones), Cats, Partes),
    append(Partes, Sol).

permutar(Posiciones, _-Valores, Pares) :-
    random_permutation(Posiciones, Ps),
    pairs_keys_values(Pares, Valores, Ps).

%!  pistas_verdaderas(+Categorias, +Solucion, -Pistas) is det.
%   Generar y comprobar: de todas las pistas posibles, las verdaderas.
pistas_verdaderas(Cats, Sol, Pistas) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    findall(P,
            ( pista_posible(Cats, N, P),
              verdadera(P, Sol, N) ),
            Pistas).

%!  acumular(+Dificultad, +Categorias, +Candidatas, +Pistas0, -Pistas) is det.
%   Añade pistas al azar (según los pesos de la dificultad) hasta que la
%   solución es única.
acumular(D, Cats, Candidatas, Pistas0, Pistas) :-
    (   num_soluciones(Cats, Pistas0, 2, 1)
    ->  Pistas = Pistas0
    ;   elegir_ponderada(D, Candidatas, P, Resto),
        canonica(P, CP),
        (   member(Q, Pistas0), canonica(Q, CP)
        ->  Pistas1 = Pistas0
        ;   Pistas1 = [P|Pistas0]
        ),
        acumular(D, Cats, Resto, Pistas1, Pistas)
    ).

%   Elige primero el tipo de pista según su peso y luego una pista de ese
%   tipo al azar.
elegir_ponderada(D, Candidatas, P, Resto) :-
    findall(T-W,
            ( tipo_pista(T),
              peso(D, T, W), W > 0,
              memberchk_tipo(T, Candidatas) ),
            Pesos),
    (   Pesos == []
    ->  random_select(P, Candidatas, Resto)
    ;   tipo_ponderado(Pesos, T),
        include(es_tipo(T), Candidatas, DeTipo),
        random_member(P, DeTipo),
        selectchk(P, Candidatas, Resto)
    ).

memberchk_tipo(T, Ps) :- member(P, Ps), tipo_de(P, T), !.

es_tipo(T, P) :- tipo_de(P, T).

tipo_ponderado(Pesos, T) :-
    pairs_values(Pesos, Ws),
    sum_list(Ws, Total),
    R is random_float * Total,
    escoger(Pesos, R, T).

escoger([T-W|Ps], R, Tipo) :-
    (   R < W ; Ps == [] ),
    !,
    Tipo = T.
escoger([_-W|Ps], R, T) :-
    R1 is R - W,
    escoger(Ps, R1, T).

%   peso(Dificultad, Tipo, Peso): frecuencia relativa con que se eligen
%   las pistas de cada tipo. Las pistas de posición (en) hacen el
%   acertijo más fácil; las relacionales, más difícil.
peso(facil,   mismo, 6).  peso(media,   mismo, 5).  peso(dificil, mismo, 4).
peso(facil,   en, 4).     peso(media,   en, 1).     peso(dificil, en, 0).
peso(facil,   distinto, 2). peso(media, distinto, 2). peso(dificil, distinto, 3).
peso(facil,   no_en, 2).  peso(media,   no_en, 2).  peso(dificil, no_en, 1).
peso(facil,   extremo, 1). peso(media,  extremo, 1). peso(dificil, extremo, 1).
peso(facil,   izquierda, 2). peso(media, izquierda, 3). peso(dificil, izquierda, 3).
peso(facil,   vecinos, 1). peso(media,  vecinos, 2). peso(dificil, vecinos, 3).
peso(facil,   antes, 1).  peso(media,   antes, 2).  peso(dificil, antes, 3).
peso(facil,   no_vecinos, 0). peso(media, no_vecinos, 1). peso(dificil, no_vecinos, 2).

%!  minimizar(+Dificultad, +Categorias, +Pistas, -Minimas) is det.
%   Quita una a una las pistas que sobran. Se intenta quitar primero las
%   que más facilitan (si se busca dificultad) o las que más complican (si
%   se busca facilidad).
minimizar(D, Cats, Pistas, Minimas) :-
    random_permutation(Pistas, Mezcla),
    map_list_to_pairs(prioridad_quitar(D), Mezcla, Pares),
    keysort(Pares, Ordenados),
    pairs_values(Ordenados, Orden),
    quitar_sobrantes(Orden, [], Cats, Minimas).

quitar_sobrantes([], Necesarias, _, Necesarias).
quitar_sobrantes([P|Ps], Necesarias, Cats, Minimas) :-
    append(Necesarias, Ps, SinP),
    (   num_soluciones(Cats, SinP, 2, 1)
    ->  quitar_sobrantes(Ps, Necesarias, Cats, Minimas)    % P sobra
    ;   quitar_sobrantes(Ps, [P|Necesarias], Cats, Minimas)
    ).

prioridad_quitar(facil, P, K) :- !,
    tipo_de(P, T),
    nth0(K, [[no_vecinos, antes], [vecinos, izquierda],
             [distinto, no_en, extremo], [mismo], [en]], Grupo),
    memberchk(T, Grupo), !.
prioridad_quitar(dificil, P, K) :- !,
    tipo_de(P, T),
    nth0(K, [[en], [mismo, no_en, extremo], [distinto],
             [izquierda, vecinos, antes, no_vecinos]], Grupo),
    memberchk(T, Grupo), !.
prioridad_quitar(_, _, 0).
