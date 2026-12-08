:- encoding(utf8).

/*  Lectura de un acertijo escrito en español.

    Formato (el mismo que produce salida.pl):

        Nombre: Ana, Luis, Marta.          <- una línea por categoría
        Bebida: café, té, jugo.
        1. Ana toma café.                  <- pistas numeradas
        2. Quien toma té está al lado de Luis.

    Las demás líneas (título, introducción, pregunta) se ignoran. Si no se
    indica el tema, se prueba con cada tema disponible hasta encontrar uno
    cuyo vocabulario encaje con las categorías del archivo.
*/

:- module(lector,
          [ leer_acertijo/4,         % +Archivo, +Opciones, -Acertijo, -Pregunta
            leer_acertijo/5,         % +Archivo, +Opciones, -Acertijo, -Pregunta, -Frases
            texto_acertijo/4,        % +Texto, +Opciones, -Acertijo, -Pregunta
            texto_acertijo/5         % +Texto, +Opciones, -Acertijo, -Pregunta, -Frases
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(option)).
:- use_module(tema).
:- use_module(texto).
:- use_module(lenguaje).
:- use_module(pistas).

%!  leer_acertijo(+Archivo, +Opciones, -Acertijo, -Pregunta) is det.
leer_acertijo(Archivo, Opciones, Acertijo, Pregunta) :-
    leer_acertijo(Archivo, Opciones, Acertijo, Pregunta, _).

%!  leer_acertijo(+Archivo, +Opciones, -Acertijo, -Pregunta, -Frases) is det.
%   Frases son las pistas tal como estaban escritas en el archivo.
leer_acertijo(Archivo, Opciones, Acertijo, Pregunta, Frases) :-
    read_file_to_string(Archivo, Texto, [encoding(utf8)]),
    texto_acertijo(Texto, Opciones, Acertijo, Pregunta, Frases).

%!  texto_acertijo(+Texto, +Opciones, -Acertijo, -Pregunta) is det.
%   Acertijo = acertijo(Tema, Categorias, Pistas, _). Pregunta es el valor
%   por el que se pregunta ("¿Quién toma té?" -> te) o ninguna.
texto_acertijo(Texto, Opciones, Acertijo, Pregunta) :-
    texto_acertijo(Texto, Opciones, Acertijo, Pregunta, _).

texto_acertijo(Texto, Opciones, acertijo(Tema, Cats, Pistas, _), Pregunta, Frases) :-
    split_string(Texto, "\n", " \t\r", Lineas),
    clasificar(Lineas, Encabezados, Frases),
    (   Encabezados == []
    ->  throw(error(enigma(sin_categorias), _))
    ;   true
    ),
    (   option(tema(T), Opciones)
    ->  Candidatos = [T]
    ;   temas_disponibles(Candidatos)
    ),
    (   member(Tema, Candidatos),
        cargar_tema(Tema),
        maplist(interpretar_encabezado, Encabezados, Cats)
    ->  true
    ;   throw(error(enigma(tema_no_reconocido), _))
    ),
    tamano_uniforme(Cats, N),
    maplist(pista_de_texto, Frases, Pistas),
    categorias_valores(Cats, Valores),
    maplist(comprobar_pista(Valores, N), Frases, Pistas),
    (   member(L, Lineas),
        palabras(L, [pregunta, quien|Predicado]),
        lexico(Pregunta0, _, _, Predicado),
        memberchk(Pregunta0, Valores)
    ->  Pregunta = Pregunta0
    ;   Pregunta = ninguna
    ).

%   ------------------------------------------------------------------
%   Clasificación de líneas
%   ------------------------------------------------------------------

%   Lo que viene después de la solución o del razonamiento (que también
%   tiene líneas numeradas) no forma parte del enunciado.
clasificar([], [], []).
clasificar([L|_], [], []) :-
    fin_del_enunciado(L),
    !.
clasificar([L|Ls], Es, Fs) :-
    (   pista_numerada(L, Frase)
    ->  Fs = [Frase|Fs1], Es = Es1
    ;   encabezado(L, Etiqueta, Valores)
    ->  Es = [Etiqueta-Valores|Es1], Fs = Fs1
    ;   Es = Es1, Fs = Fs1
    ),
    clasificar(Ls, Es1, Fs1).

fin_del_enunciado(Linea) :-
    palabras(Linea, [Primera|_]),
    memberchk(Primera, [solucion, razonamiento, respuesta]).

%   "12. Ana toma café."  ->  "Ana toma café."
pista_numerada(Linea, Frase) :-
    string_codes(Linea, Cs),
    append(Digitos, [Sep|Resto], Cs),
    Digitos \== [],
    maplist(digito, Digitos),
    memberchk(Sep, `.)`),
    !,
    string_codes(F0, Resto),
    normalize_space(string(Frase), F0),
    Frase \== "".

digito(C) :- code_type(C, digit).

%   "Bebida: café, té, jugo."  ->  "Bebida" - ["café", "té", "jugo"]
encabezado(Linea, Etiqueta, Valores) :-
    sub_string(Linea, Antes, 1, Despues, ":"),
    !,
    sub_string(Linea, 0, Antes, _, Etiqueta),
    sub_string(Linea, _, Despues, 0, Resto),
    split_string(Resto, ",", " .\t", Valores0),
    exclude(==(""), Valores0, Valores),
    Valores = [_, _|_].

%   ------------------------------------------------------------------
%   Interpretación con el vocabulario de un tema
%   ------------------------------------------------------------------

interpretar_encabezado(Etiqueta-Textos, C-Valores) :-
    normalizar(Etiqueta, NE),
    categoria(C, E, _),
    normalizar(E, NE),
    !,
    maplist(valor_de_texto(C), Textos, Valores).

valor_de_texto(C, Texto, V) :-
    normalizar(Texto, N),
    valor(C, V, Corto, _, _),
    normalizar(Corto, N),
    !.

tamano_uniforme(Cats, N) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    (   forall(member(_-Xs, Cats), length(Xs, N))
    ->  true
    ;   throw(error(enigma(tamanos_distintos), _))
    ).

comprobar_pista(Valores, N, Frase, Pista) :-
    valores_pista(Pista, Vs),
    (   subset(Vs, Valores)
    ->  true
    ;   throw(error(enigma(valor_ajeno(Frase)), _))
    ),
    (   arg(2, Pista, P), integer(P), \+ between(1, N, P)
    ->  throw(error(enigma(posicion_invalida(Frase)), _))
    ;   true
    ).
