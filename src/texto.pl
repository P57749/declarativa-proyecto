:- encoding(utf8).

/*  Utilidades de texto: normalización, división en palabras y
    reconstrucción de frases.

    La gramática trabaja con palabras *normalizadas* (minúsculas y sin
    tildes), de modo que al leer un acertijo da igual escribir "Café" o
    "cafe". Para escribir, cada palabra normalizada se vuelve a su forma
    original (con mayúsculas y tildes) gracias a la tabla forma/2.
*/

:- module(texto,
          [ normalizar/2,            % +Texto, -AtomoNormalizado
            palabras/2,              % +Texto, -Palabras
            registrar_formas/1,      % +Texto
            olvidar_formas/0,
            frase/2,                 % +Palabras, -Texto (con mayúscula y punto)
            unir_palabras/2,         % +Palabras, -Texto
            capitalizar/2,           % +Texto, -Texto
            enumerar/3,              % +Elementos, +Conjuncion, -Texto
            numero_en_letras/2       % +N, -Palabra
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).

%!  forma(?Normalizada, ?Original)
%   Forma original de una palabra cuya versión normalizada es distinta.
:- dynamic forma/2.

%   Palabras de la propia gramática que llevan tilde.
forma_fija(esta,    'está').
forma_fija(algun,   'algún').
forma_fija(septimo, 'séptimo').
forma_fija(septima, 'séptima').

%!  normalizar(+Texto, -Atomo) is det.
%   Minúsculas y sin tildes (la ñ se conserva).
normalizar(Texto, Atomo) :-
    text_to_string(Texto, S),
    string_lower(S, Minus),
    string_chars(Minus, Cs0),
    maplist(sin_tilde, Cs0, Cs),
    atom_chars(Atomo, Cs).

%   string_lower/2 depende de la configuración regional y puede no
%   convertir las mayúsculas acentuadas, así que también se tratan aquí.
sin_tilde('Á', a) :- !.
sin_tilde('É', e) :- !.
sin_tilde('Í', i) :- !.
sin_tilde('Ó', o) :- !.
sin_tilde('Ú', u) :- !.
sin_tilde('Ü', u) :- !.
sin_tilde('Ñ', 'ñ') :- !.
sin_tilde('á', a) :- !.
sin_tilde('é', e) :- !.
sin_tilde('í', i) :- !.
sin_tilde('ó', o) :- !.
sin_tilde('ú', u) :- !.
sin_tilde('ü', u) :- !.
sin_tilde(C, C).

%!  palabras(+Texto, -Palabras:list(atom)) is det.
%   Divide un texto en palabras normalizadas, descartando la puntuación.
palabras(Texto, Palabras) :-
    normalizar(Texto, Norm),
    split_string(Norm, " \t\n\r,;:.¿?¡!()\"", " \t\n\r,;:.¿?¡!()\"", Partes),
    exclude(==(""), Partes, NoVacias),
    maplist(atom_string, Palabras, NoVacias).

%!  registrar_formas(+Texto) is det.
%   Recuerda la forma original de cada palabra de Texto.
registrar_formas(Texto) :-
    split_string(Texto, " ", " ,.", Partes),
    exclude(==(""), Partes, Originales),
    forall(member(O, Originales),
           ( atom_string(Original, O),
             normalizar(Original, Norm),
             (   Norm == Original
             ->  true
             ;   retractall(forma(Norm, _)),
                 assertz(forma(Norm, Original))
             ) )).

olvidar_formas :-
    retractall(forma(_, _)).

forma_original(N, O) :- forma(N, O), !.
forma_original(N, O) :- forma_fija(N, O), !.
forma_original(N, N).

%!  unir_palabras(+Palabras, -Texto:string) is det.
%   Une las palabras restaurando su forma original.
unir_palabras(Palabras, Texto) :-
    maplist(forma_original, Palabras, Originales),
    atomic_list_concat(Originales, ' ', A),
    atom_string(A, Texto).

%!  frase(+Palabras, -Texto:string) is det.
%   Como unir_palabras/2, pero con mayúscula inicial y punto final.
frase(Palabras, Texto) :-
    unir_palabras(Palabras, T0),
    capitalizar(T0, T1),
    string_concat(T1, ".", Texto).

%!  capitalizar(+Texto, -Texto:string) is det.
capitalizar(Texto, Cap) :-
    string_chars(Texto, Cs),
    (   Cs = [C|Resto]
    ->  mayuscula(C, CM),
        string_chars(Cap, [CM|Resto])
    ;   Cap = ""
    ).

mayuscula(C, M) :-
    nth1(I, ['á', 'é', 'í', 'ó', 'ú', 'ñ'], C),
    !,
    nth1(I, ['Á', 'É', 'Í', 'Ó', 'Ú', 'Ñ'], M).
mayuscula(C, M) :-
    upcase_atom(C, A),
    atom_chars(A, [M]).

%!  enumerar(+Elementos, +Conjuncion, -Texto:string) is det.
%   enumerar([a,b,c], "y", "a, b y c").
enumerar([], _, "").
enumerar([X], _, S) :- !,
    format(string(S), "~w", [X]).
enumerar(Xs, Conj, S) :-
    once(append(Init, [Ultimo], Xs)),
    atomic_list_concat(Init, ', ', Primeros),
    format(string(S), "~w ~w ~w", [Primeros, Conj, Ultimo]).

%!  numero_en_letras(+N, -Palabra) is det.
numero_en_letras(N, P) :-
    (   nth1(N, [uno, dos, tres, cuatro, cinco, seis, siete, ocho], P0)
    ->  P = P0
    ;   P = N
    ).
