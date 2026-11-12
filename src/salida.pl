:- encoding(utf8).

/*  Presentación de acertijos, soluciones y explicaciones en texto.

    El enunciado se escribe en un formato que lector.pl sabe volver a leer,
    de modo que un acertijo generado se puede guardar en un archivo y
    resolver después.
*/

:- module(salida,
          [ escribir_acertijo/2,     % +Acertijo, +Pregunta
            escribir_solucion/3,     % +Acertijo, +Solucion, +Pregunta
            escribir_explicacion/2,  % +Categorias, +Pistas
            elegir_pregunta/2        % +Acertijo, -Pregunta
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(random)).
:- use_module(library(ordsets)).
:- use_module(tema).
:- use_module(texto).
:- use_module(lenguaje).
:- use_module(razonador).

%   ------------------------------------------------------------------
%   Enunciado
%   ------------------------------------------------------------------

%!  escribir_acertijo(+Acertijo, +Pregunta) is det.
escribir_acertijo(acertijo(_, Cats, Pistas, _), Pregunta) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    titulo(Titulo),
    string_upper(Titulo, Mayus),
    string_length(Mayus, L),
    format("~s~n~`=t~*|~n~n", [Mayus, L]),
    introduccion(Cats, N, Intro),
    format("~s~n~n", [Intro]),
    forall(member(C-Valores, Cats), escribir_categoria(C, Valores)),
    format("~nPistas:~n"),
    forall(nth1(I, Pistas, P),
           ( texto_pista_variado(P, T),
             format("~t~d~3|. ~s~n", [I, T]) )),
    pregunta_texto(Pregunta, TP),
    format("~nPregunta: ~s~n", [TP]).

introduccion(Cats, N, Texto) :-
    personas(Personas),
    escenario(Escenario),
    numero_en_letras(N, Letras),
    format(string(Escena), Escenario, [Letras, N]),
    findall(A, ( member(C-_, Cats), categoria(C, _, A) ), Atributos),
    enumerar(Atributos, "y", ListaAtributos),
    format(string(T0), "~w ~w ~w. Cada uno tiene ~w distintos.",
           [Letras, Personas, Escena, ListaAtributos]),
    capitalizar(T0, Texto).

escribir_categoria(C, Valores) :-
    categoria(C, Etiqueta, _),
    maplist(corto, Valores, Cortos),
    atomic_list_concat(Cortos, ', ', Lista),
    format("~s: ~w.~n", [Etiqueta, Lista]).

%!  elegir_pregunta(+Acertijo, -Valor) is det.
%   Se pregunta "¿Quién ...?" por un valor que no sea un nombre.
%   Se evitan los valores cuya respuesta dice directamente una pista
%   ("Ana toma té" haría trivial la pregunta "¿Quién toma té?").
elegir_pregunta(acertijo(_, [_-Nombres|Otras], Pistas, _), V) :-
    findall(X, ( member(_-Xs, Otras), member(X, Xs) ), Todos),
    exclude(respondida(Nombres, Pistas), Todos, Interesantes),
    (   Interesantes == [] -> Candidatos = Todos ; Candidatos = Interesantes ),
    random_member(V, Candidatos).

respondida(Nombres, Pistas, V) :-
    member(P, Pistas),
    (   P = mismo(V, N) ; P = mismo(N, V) ),
    memberchk(N, Nombres),
    !.

%   ------------------------------------------------------------------
%   Solución
%   ------------------------------------------------------------------

%!  escribir_solucion(+Acertijo, +Solucion, +Pregunta) is det.
escribir_solucion(acertijo(_, Cats, _, _), Sol, Pregunta) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    format("~nSolución:~n~n"),
    lugar(Lugar, _, _),
    capitalizar(Lugar, LugarM),
    findall(Etq, ( member(C-_, Cats), categoria(C, Etq, _) ), Etiquetas),
    findall([Pos|Fila],
            ( between(1, N, P),
              format(string(Pos), "~s ~d", [LugarM, P]),
              findall(Corto,
                      ( member(_-Valores, Cats),
                        member(V, Valores),
                        memberchk(V-P, Sol),
                        corto(V, Corto) ),
                      Fila) ),
            Filas),
    tabla([""|Etiquetas], Filas),
    escribir_respuesta(Cats, Sol, Pregunta).

escribir_respuesta(_, _, ninguna) :- !.
escribir_respuesta(Cats, Sol, Pregunta) :-
    Cats = [_-Nombres|_],
    memberchk(Pregunta-PosP, Sol),
    member(Nombre, Nombres),
    memberchk(Nombre-PosP, Sol),
    !,
    texto_pista(mismo(Nombre, Pregunta), Respuesta),
    format("~nRespuesta: ~s~n", [Respuesta]).

tabla(Encabezado, Filas) :-
    maplist(longitudes, [Encabezado|Filas], Longs),
    transponer(Longs, PorColumna),
    maplist(max_list, PorColumna, Anchos),
    escribir_fila(Anchos, Encabezado),
    maplist(separador, Anchos, Seps),
    atomic_list_concat(Seps, '-+-', Linea),
    format("~w~n", [Linea]),
    forall(member(F, Filas), escribir_fila(Anchos, F)).

longitudes(Fila, Ls) :-
    maplist(string_length, Fila, Ls).

transponer([[]|_], []) :- !.
transponer(Filas, [Col|Cols]) :-
    maplist(cabeza_cola, Filas, Col, Restos),
    transponer(Restos, Cols).

cabeza_cola([X|Xs], X, Xs).

separador(Ancho, S) :-
    length(Cs, Ancho),
    maplist(=(0'-), Cs),
    atom_codes(S, Cs).

escribir_fila(Anchos, Celdas) :-
    maplist(celda, Anchos, Celdas, Textos),
    atomic_list_concat(Textos, ' | ', Linea),
    format("~w~n", [Linea]).

celda(Ancho, Texto, Celda) :-
    format(atom(Celda), "~w~t~*|", [Texto, Ancho]).

%   ------------------------------------------------------------------
%   Explicación
%   ------------------------------------------------------------------

%!  escribir_explicacion(+Categorias, +Pistas) is det.
%   Razona como una persona y narra cada paso.
escribir_explicacion(Cats, Pistas) :-
    razonar(Cats, Pistas, Pasos, Resultado),
    format("~nRazonamiento paso a paso:~n~n"),
    Cats = [_-Vs|_],
    length(Vs, N),
    numlist(1, N, Todas),
    findall(V-Todas, ( member(_-Xs, Cats), member(V, Xs) ), E0),
    foldl(narrar_paso, Pasos, 1-E0, _),
    length(Pasos, NumPasos),
    (   Resultado = resuelto(_)
    ->  foldl(nivel_max, Pasos, 1, Nivel),
        nivel_nombre(Nivel, Nombre),
        nombre_dificultad(Nombre, Dif),
        format("~nResuelto en ~d pasos. Dificultad: ~w.~n", [NumPasos, Dif])
    ;   format("~nCon estas reglas no se puede avanzar más (dificultad: experto).~n")
    ).

nivel_max(paso(N, _, _), M0, M) :- M is max(N, M0).

nombre_dificultad(facil,   'fácil').
nombre_dificultad(media,   'media').
nombre_dificultad(dificil, 'difícil').
nombre_dificultad(experto, 'experto').

narrar_paso(paso(Nivel, Motivo, Cambios), K-E0, K1-E) :-
    foldl(efecto_cambio, Cambios, Efectos, E0, E),
    describir_efectos(Efectos, TextoCambios),
    motivo(Motivo, TextoCambios, Texto0),
    capitalizar(Texto0, Texto),
    nivel_nombre(Nivel, NN),
    nombre_dificultad(NN, Etiqueta),
    format("~t~d~4|. [~w] ~s~n", [K, Etiqueta, Texto]),
    K1 is K + 1.

%   Un cambio deja el valor en una sola posición (fija(V, P)) o sólo
%   descarta algunas (descarta(Posiciones, V)).
efecto_cambio(quitar(V, Quitar), Efecto, E0, E) :-
    selectchk(V-D0, E0, V-D, E),
    ord_subtract(D0, Quitar, D),
    (   D = [P]
    ->  Efecto = fija(V, P)
    ;   Efecto = descarta(Quitar, V)
    ).

%   Los descartes de las mismas posiciones se agrupan:
%   "Ana, Jorge y Pablo no están en la computadora 2".
describir_efectos(Efectos, Texto) :-
    include(es_fija, Efectos, Fijas),
    maplist(texto_fija, Fijas, TF),
    exclude(es_fija, Efectos, Descartes),
    agrupar_descartes(Descartes, Grupos),
    maplist(texto_descarte, Grupos, TD),
    append(TF, TD, Textos),
    enumerar(Textos, "y", Texto).

es_fija(fija(_, _)).

texto_fija(fija(V, P), Texto) :-
    sujeto_texto(V, Suj),
    lugar_texto([P], L),
    format(string(Texto), "~s está en ~s", [Suj, L]).

%   Agrupa los descartes por posiciones, conservando el orden.
agrupar_descartes([], []).
agrupar_descartes([descarta(Ps, V)|Ds], [Ps-[V|Vs]|Gs]) :-
    partition(mismas_posiciones(Ps), Ds, Iguales, Resto),
    findall(X, member(descarta(_, X), Iguales), Vs),
    agrupar_descartes(Resto, Gs).

mismas_posiciones(Ps, descarta(Ps, _)).

texto_descarte(Ps-Vs, Texto) :-
    maplist(sujeto_texto, Vs, Sujs),
    enumerar(Sujs, "y", Sujetos),
    (   Vs = [_] -> Verbo = "está" ; Verbo = "están" ),
    lugar_texto(Ps, "ni", L),
    format(string(Texto), "~s no ~s en ~s", [Sujetos, Verbo, L]).

motivo(pista(I), Cambios, Texto) :-
    format(string(Texto), "por la pista ~d, ~s.", [I, Cambios]).
motivo(ocupado(A, P), Cambios, Texto) :-
    sujeto_texto(A, Suj),
    lugar_texto([P], L),
    format(string(Texto), "como ~s está en ~s, nadie más de su categoría puede estar allí: ~s.",
           [Suj, L, Cambios]).
motivo(unico_lugar(A, P), Cambios, Texto) :-
    categoria_de(A, C),
    categoria(C, Etiqueta, _),
    lugar_texto([P], L),
    format(string(Texto), "en ~s tiene que haber algún valor de «~s» y solo queda una posibilidad: ~s.",
           [L, Etiqueta, Cambios]).
motivo(hipotesis(A, P, Razon, K), Cambios, Texto) :-
    sujeto_texto(A, Suj),
    lugar_texto([P], L),
    razon(Razon, TR),
    format(string(Texto), "supongamos que ~s estuviera en ~s. Tras ~d deducciones, ~s, lo cual es imposible. Por tanto, ~s.",
           [Suj, L, K, TR, Cambios]).

razon(sin_lugar(V), Texto) :-
    sujeto_texto(V, Suj),
    format(string(Texto), "~s no tendría ningún lugar posible", [Suj]).
razon(lugar_vacio(C, P), Texto) :-
    categoria(C, Etiqueta, _),
    lugar_texto([P], L),
    format(string(Texto), "ningún valor de «~s» podría estar en ~s", [Etiqueta, L]).
