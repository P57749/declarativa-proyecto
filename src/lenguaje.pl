:- encoding(utf8).

/*  Gramática de las pistas (DCG).

    La misma gramática sirve en los dos sentidos:

      ?- phrase(pista(mismo(ana, prolog)), Palabras).
      Palabras = [ana, programa, en, prolog].

      ?- phrase(pista(P), [ana, programa, en, prolog]).
      P = mismo(ana, prolog).

    Trabaja con palabras normalizadas (ver texto.pl). El vocabulario de los
    valores sale del tema cargado (lexico/4).
*/

:- module(lenguaje,
          [ pista//1,
            texto_pista/2,           % +Pista, -Texto
            texto_pista_variado/2,   % +Pista, -Texto (redacción al azar)
            pista_de_texto/2,        % +Texto, -Pista
            sujeto_texto/2,          % +Valor, -Texto
            lugar_texto/2,           % +Posiciones, -Texto
            lugar_texto/3,           % +Posiciones, +Conjuncion, -Texto
            pregunta_texto/2         % +Valor, -Texto
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(random)).
:- use_module(tema).
:- use_module(texto).

%   ------------------------------------------------------------------
%   Gramática
%   ------------------------------------------------------------------

pista(mismo(A, B)) -->
    sujeto(A), predicado(B),
    { categorias_distintas(A, B) }.
pista(distinto(A, B)) -->
    sujeto(A), [no], predicado(B),
    { categorias_distintas(A, B) }.
pista(en(A, P)) -->
    sujeto(A), en_lugar, posicion(P).
pista(no_en(A, P)) -->
    sujeto(A), [no], en_lugar, posicion(P).
pista(en(A, P)) -->
    [quien], en_lugar, posicion(P), predicado(A).
pista(no_en(A, P)) -->
    [quien], en_lugar, posicion(P), [no], predicado(A).
pista(extremo(A)) -->
    sujeto(A), en_lugar, extremos.
pista(izquierda(A, B)) -->
    sujeto(A), [esta, justo, a, la, izquierda], de(B).
pista(izquierda(B, A)) -->
    sujeto(A), [esta, justo, a, la, derecha], de(B).
pista(antes(A, B)) -->
    sujeto(A), [esta, en, algun, lugar, a, la, izquierda], de(B).
pista(antes(B, A)) -->
    sujeto(A), [esta, en, algun, lugar, a, la, derecha], de(B).
pista(vecinos(A, B)) -->
    sujeto(A), [esta, al, lado], de(B).
pista(no_vecinos(A, B)) -->
    sujeto(A), [no, esta, al, lado], de(B).

%   "Ana", "quien programa en Prolog"
sujeto(V) -->
    { lexico(V, _, Palabras, _) },
    palabras(Palabras).

%   "programa en Prolog", "es Ana"
predicado(V) -->
    { lexico(V, _, _, Palabras) },
    palabras(Palabras).

%   "de Ana", "de quien toma café", "del médico"
de(V) -->
    { lexico(V, _, Palabras, _) },
    de_palabras(Palabras).

de_palabras([el|Resto]) -->
    [del], palabras(Resto).
de_palabras(Palabras) -->
    { Palabras \= [el|_] },
    [de], palabras(Palabras).

%   "usa", "vive en"
en_lugar -->
    { palabras_en_lugar(Palabras) },
    palabras(Palabras).

%   "la tercera computadora", "la computadora 3", "el primer puesto"
posicion(P) -->
    { lugar(Singular, _, Genero), normalizar(Singular, S) },
    articulo(Genero), ordinal(P, Genero), [S].
posicion(P) -->
    { lugar(Singular, _, Genero), normalizar(Singular, S) },
    articulo(Genero), [S], numero(P).

%   "una de las computadoras de los extremos"
extremos -->
    { lugar(_, Plural, Genero), normalizar(Plural, Pl) },
    uno_de(Genero), [Pl, de, los, extremos].

articulo(f) --> [la].
articulo(m) --> [el].

uno_de(f) --> [una, de, las].
uno_de(m) --> [uno, de, los].

ordinal(P, G) --> [W], { ordinal(P, G, W) }.

ordinal(1, f, primera).  ordinal(1, m, primer).
ordinal(2, f, segunda).  ordinal(2, m, segundo).
ordinal(3, f, tercera).  ordinal(3, m, tercer).
ordinal(4, f, cuarta).   ordinal(4, m, cuarto).
ordinal(5, f, quinta).   ordinal(5, m, quinto).
ordinal(6, f, sexta).    ordinal(6, m, sexto).
ordinal(7, f, septima).  ordinal(7, m, septimo).
ordinal(8, f, octava).   ordinal(8, m, octavo).

numero(P) --> [W], { atom_number(W, P), integer(P) }.

palabras([]) --> [].
palabras([W|Ws]) --> [W], palabras(Ws).

categorias_distintas(A, B) :-
    categoria_de(A, CA),
    categoria_de(B, CB),
    CA \== CB.

%   ------------------------------------------------------------------
%   De pistas a texto y de texto a pistas
%   ------------------------------------------------------------------

%!  texto_pista(+Pista, -Texto:string) is semidet.
%   La redacción principal (la primera que da la gramática).
texto_pista(P, Texto) :-
    once(phrase(pista(P), Palabras)),
    frase(Palabras, Texto).

%!  texto_pista_variado(+Pista, -Texto:string) is semidet.
%   Una redacción al azar entre todas las que admite la gramática.
texto_pista_variado(P, Texto) :-
    findall(Ws, phrase(pista(P), Ws), Opciones),
    random_member(Palabras, Opciones),
    frase(Palabras, Texto).

%!  pista_de_texto(+Texto, -Pista) is det.
%   Analiza una frase en español. Lanza un error si no se entiende.
pista_de_texto(Texto, Pista) :-
    palabras(Texto, Palabras),
    (   phrase(pista(P), Palabras)
    ->  Pista = P
    ;   throw(error(enigma(frase_no_entendida(Texto)), _))
    ).

%!  sujeto_texto(+Valor, -Texto:string) is det.
sujeto_texto(V, Texto) :-
    phrase(sujeto(V), Palabras),
    !,
    unir_palabras(Palabras, Texto).

%!  lugar_texto(+Posiciones, -Texto:string) is det.
%   lugar_texto([3], "la computadora 3")
%   lugar_texto([1,3], "las computadoras 1 y 3")
%   lugar_texto([1,3], "ni", "las computadoras 1 ni 3")
lugar_texto(Ps, Texto) :-
    lugar_texto(Ps, "y", Texto).

lugar_texto([P], _, Texto) :- !,
    lugar(S, _, G),
    phrase(articulo(G), [Art]),
    format(string(Texto), "~w ~w ~w", [Art, S, P]).
lugar_texto(Ps, Conjuncion, Texto) :-
    lugar(_, Pl, G),
    (   G == f -> Art = las ; Art = los ),
    enumerar(Ps, Conjuncion, Lista),
    format(string(Texto), "~w ~w ~w", [Art, Pl, Lista]).

%!  pregunta_texto(+Valor, -Texto:string) is det.
%   pregunta_texto(te, "¿Quién toma té?")
pregunta_texto(V, Texto) :-
    lexico(V, _, _, Pred),
    unir_palabras(Pred, P),
    format(string(Texto), "¿Quién ~w?", [P]).
