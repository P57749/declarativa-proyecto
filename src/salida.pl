:- encoding(utf8).

/*  Presentación de acertijos, soluciones y explicaciones.

    Se separa el contenido de su presentación: enunciado/3, tabla_solucion/4,
    respuesta/4 y explicacion/4 calculan QUÉ se dice (textos y tablas), y
    los predicados escribir_* lo muestran en la consola. El exportador HTML
    (html.pl) usa los mismos datos, así que ambos formatos dicen lo mismo.

    El enunciado de texto se escribe en un formato que lector.pl sabe volver
    a leer, de modo que un acertijo generado se puede guardar en un archivo
    y resolver después.
*/

:- module(salida,
          [ enunciado/3,             % +Acertijo, +Pregunta, -Enunciado
            enunciado/4,             % +Acertijo, +Pregunta, ?Frases, -Enunciado
            tabla_solucion/4,        % +Categorias, +Solucion, -Encabezado, -Filas
            respuesta/4,             % +Categorias, +Solucion, +Pregunta, -Texto
            explicacion/4,           % +Categorias, +Pistas, -Lineas, -Resumen
            escribir_enunciado/1,    % +Enunciado
            escribir_acertijo/2,     % +Acertijo, +Pregunta
            escribir_solucion/3,     % +Acertijo, +Solucion, +Pregunta
            escribir_explicacion/2,  % +Categorias, +Pistas
            elegir_pregunta/2,       % +Acertijo, -Pregunta
            nombre_dificultad/2      % ?Dificultad, ?Nombre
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

%!  enunciado(+Acertijo, +Pregunta, -Enunciado) is det.
%   Enunciado = enunciado(Titulo, Introduccion, Categorias, Pistas, Pregunta)
%   con todos los textos ya redactados. Categorias es una lista
%   Etiqueta-ValoresCortos y Pistas una lista de frases. La redacción de
%   cada pista se elige al azar entre las que admite la gramática.
%
%   Con enunciado/4 se pueden dar ya redactadas las frases de las pistas
%   (por ejemplo, las de un acertijo leído de un archivo).
enunciado(Acertijo, Pregunta, Enunciado) :-
    enunciado(Acertijo, Pregunta, _, Enunciado).

enunciado(acertijo(_, Cats, Pistas, _), Pregunta, Frases,
          enunciado(Titulo, Intro, Categorias, Frases, TextoPregunta)) :-
    Cats = [_-Vs|_],
    length(Vs, N),
    titulo(Titulo),
    introduccion(Cats, N, Intro),
    findall(Etq-Cortos,
            ( member(C-Valores, Cats),
              categoria(C, Etq, _),
              maplist(corto, Valores, Cortos) ),
            Categorias),
    (   var(Frases)
    ->  maplist(texto_pista_variado, Pistas, Frases)
    ;   true
    ),
    (   Pregunta == ninguna
    ->  TextoPregunta = ninguna
    ;   pregunta_texto(Pregunta, TextoPregunta)
    ).

%!  escribir_enunciado(+Enunciado) is det.
escribir_enunciado(enunciado(Titulo, Intro, Categorias, Frases, Pregunta)) :-
    string_upper(Titulo, Mayus),
    string_length(Mayus, L),
    format("~s~n~`=t~*|~n~n", [Mayus, L]),
    format("~s~n~n", [Intro]),
    forall(member(Etq-Cortos, Categorias),
           ( atomic_list_concat(Cortos, ', ', Lista),
             format("~s: ~w.~n", [Etq, Lista]) )),
    format("~nPistas:~n"),
    forall(nth1(I, Frases, F),
           format("~t~d~3|. ~s~n", [I, F])),
    (   Pregunta == ninguna
    ->  true
    ;   format("~nPregunta: ~s~n", [Pregunta])
    ).

%!  escribir_acertijo(+Acertijo, +Pregunta) is det.
escribir_acertijo(Acertijo, Pregunta) :-
    enunciado(Acertijo, Pregunta, Enunciado),
    escribir_enunciado(Enunciado).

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

%!  tabla_solucion(+Categorias, +Solucion, -Encabezado, -Filas) is det.
%   Encabezado = ["", "Nombre", "Bebida", ...]
%   Filas      = [["Computadora 1", "Ana", "café", ...], ...]
tabla_solucion(Cats, Sol, [""|Etiquetas], Filas) :-
    Cats = [_-Vs|_],
    length(Vs, N),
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
            Filas).

%!  respuesta(+Categorias, +Solucion, +Pregunta, -Texto) is semidet.
%   "Rosa tiene un gato." Falla si no hay pregunta.
respuesta(Cats, Sol, Pregunta, Texto) :-
    Pregunta \== ninguna,
    Cats = [_-Nombres|_],
    memberchk(Pregunta-PosP, Sol),
    member(Nombre, Nombres),
    memberchk(Nombre-PosP, Sol),
    !,
    texto_pista(mismo(Nombre, Pregunta), Texto).

%!  escribir_solucion(+Acertijo, +Solucion, +Pregunta) is det.
escribir_solucion(acertijo(_, Cats, _, _), Sol, Pregunta) :-
    format("~nSolución:~n~n"),
    tabla_solucion(Cats, Sol, Encabezado, Filas),
    tabla(Encabezado, Filas),
    (   respuesta(Cats, Sol, Pregunta, Texto)
    ->  format("~nRespuesta: ~s~n", [Texto])
    ;   true
    ).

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

%!  explicacion(+Categorias, +Pistas, -Lineas, -Resumen) is det.
%   Razona como una persona y redacta cada paso.
%   Lineas  = [paso(Numero, Dificultad, Texto), ...]
%   Resumen = resuelto(NumPasos, Dificultad) | bloqueado(NumPasos)
explicacion(Cats, Pistas, Lineas, Resumen) :-
    razonar(Cats, Pistas, Pasos, Resultado),
    Cats = [_-Vs|_],
    length(Vs, N),
    numlist(1, N, Todas),
    findall(V-Todas, ( member(_-Xs, Cats), member(V, Xs) ), E0),
    foldl(redactar_paso, Pasos, Lineas, 1-E0, _),
    length(Pasos, NumPasos),
    (   Resultado = resuelto(_)
    ->  foldl(nivel_max, Pasos, 1, Nivel),
        nivel_nombre(Nivel, Dificultad),
        Resumen = resuelto(NumPasos, Dificultad)
    ;   Resumen = bloqueado(NumPasos)
    ).

%!  escribir_explicacion(+Categorias, +Pistas) is det.
escribir_explicacion(Cats, Pistas) :-
    explicacion(Cats, Pistas, Lineas, Resumen),
    format("~nRazonamiento paso a paso:~n~n"),
    forall(member(paso(K, Dif, Texto), Lineas),
           ( nombre_dificultad(Dif, Etiqueta),
             format("~t~d~4|. [~w] ~s~n", [K, Etiqueta, Texto]) )),
    (   Resumen = resuelto(NumPasos, Dif)
    ->  nombre_dificultad(Dif, NombreDif),
        format("~nResuelto en ~d pasos. Dificultad: ~w.~n", [NumPasos, NombreDif])
    ;   format("~nCon estas reglas no se puede avanzar más (dificultad: experto).~n")
    ).

nivel_max(paso(N, _, _), M0, M) :- M is max(N, M0).

%!  nombre_dificultad(?Dificultad, ?Nombre) is nondet.
nombre_dificultad(facil,   'fácil').
nombre_dificultad(media,   'media').
nombre_dificultad(dificil, 'difícil').
nombre_dificultad(experto, 'experto').

redactar_paso(paso(Nivel, Motivo, Cambios), paso(K, Dif, Texto), K-E0, K1-E) :-
    foldl(efecto_cambio, Cambios, Efectos, E0, E),
    describir_efectos(Efectos, TextoCambios),
    motivo(Motivo, TextoCambios, Texto0),
    capitalizar(Texto0, Texto),
    nivel_nombre(Nivel, Dif),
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
