:- encoding(utf8).

/*  EnigmaLP — generador de acertijos lógicos con solución única.

    Línea de comandos (ver también el script ./enigma):

        ./enigma generar [--tema T] [--tamano N] [--categorias K]
                         [--dificultad facil|media|dificil] [--semilla S]
                         [--solucion] [--explicacion] [--html PAGINA.html]
        ./enigma resolver ARCHIVO [--tema T] [--explicacion] [--html PAGINA.html]
        ./enigma temas

    Modo interactivo:

        $ swipl enigma.pl
        ?- cargar_tema(laboratorio),
           generar([tamano(4), dificultad(media)], A),
           A = acertijo(_, Cats, Pistas, Sol).
*/

:- use_module(src/texto).
:- use_module(src/tema).
:- use_module(src/pistas).
:- use_module(src/resolutor).
:- use_module(src/generador).
:- use_module(src/razonador).
:- use_module(src/lenguaje).
:- use_module(src/lector).
:- use_module(src/salida).
:- use_module(src/html).

:- use_module(library(option)).
:- use_module(library(lists)).

:- initialization(main, main).

main :-
    set_stream(user_output, encoding(utf8)),
    set_stream(user_error, encoding(utf8)),
    current_prolog_flag(argv, Argumentos),
    (   Argumentos == []
    ->  bienvenida,
        prolog
    ;   catch(ejecutar(Argumentos), Error,
              ( print_message(error, Error), halt(1) ))
    ).

bienvenida :-
    format("EnigmaLP — generador de acertijos lógicos~n~n"),
    format("Ejemplos de consultas:~n"),
    format("  ?- cargar_tema(laboratorio).~n"),
    format("  ?- generar([tamano(4), dificultad(media), semilla(1)], A).~n"),
    format("  ?- phrase(pista(P), [ana, programa, en, prolog]).~n"),
    format("  ?- texto_pista(izquierda(ana, cafe), T).~n~n").

ejecutar([Orden|Resto]) :-
    opciones(Resto, Opciones),
    (   orden(Orden, Opciones)
    ->  true
    ;   uso,
        halt(1)
    ).

%   ------------------------------------------------------------------
%   Órdenes
%   ------------------------------------------------------------------

orden(generar, Os) :-
    option(tema(Tema), Os, laboratorio),
    cargar_tema(Tema),
    option(tamano(N), Os, 4),
    option(categorias(K), Os, 3),
    comprobar_rango(tamano, N, 3, 6),
    comprobar_rango(categorias, K, 2, 5),
    generar(Os, Acertijo),
    elegir_pregunta(Acertijo, Pregunta),
    enunciado(Acertijo, Pregunta, Enunciado),
    escribir_enunciado(Enunciado),
    Acertijo = acertijo(_, Cats, Pistas, Sol),
    (   option(solucion(true), Os)
    ->  escribir_solucion(Acertijo, Sol, Pregunta)
    ;   true
    ),
    (   option(explicacion(true), Os)
    ->  escribir_explicacion(Cats, Pistas)
    ;   true
    ),
    exportar_si_se_pide(Os, Acertijo, Sol, Pregunta, Enunciado).
orden(resolver, Os) :-
    (   option(archivo(Archivo), Os)
    ->  true
    ;   throw(error(enigma(falta_archivo), _))
    ),
    leer_acertijo(Archivo, Os, Acertijo, Pregunta, Frases),
    Acertijo = acertijo(Tema, Cats, Pistas, _),
    length(Pistas, NP),
    format("Tema: ~w. ~d pistas leídas.~n", [Tema, NP]),
    soluciones(Cats, Pistas, 2, Sols),
    (   Sols == []
    ->  format("~nEl acertijo no tiene solución: las pistas se contradicen.~n")
    ;   Sols = [Sol]
    ->  format("El acertijo tiene una única solución.~n"),
        escribir_solucion(Acertijo, Sol, Pregunta),
        (   option(explicacion(true), Os)
        ->  escribir_explicacion(Cats, Pistas)
        ;   true
        ),
        %   Al resolver, la solución siempre va en el HTML.
        enunciado(Acertijo, Pregunta, Frases, Enunciado),
        exportar_si_se_pide([solucion(true)|Os], Acertijo, Sol, Pregunta, Enunciado)
    ;   Sols = [Sol|_],
        format("~nEl acertijo tiene más de una solución; por ejemplo:~n"),
        escribir_solucion(Acertijo, Sol, ninguna)
    ).
orden(temas, _) :-
    temas_disponibles(Temas),
    forall(member(T, Temas),
           ( cargar_tema(T),
             titulo(Titulo),
             findall(E, categoria(_, E, _), Es),
             atomic_list_concat(Es, ', ', Cs),
             format("~w~t~16|~s (~w)~n", [T, Titulo, Cs]) )).

%   Con --html ARCHIVO se guarda además una página para imprimir. La
%   solución y el razonamiento se incluyen si se pidieron con --solucion y
%   --explicacion (van en una hoja aparte).
exportar_si_se_pide(Os, Acertijo, Sol, Pregunta, Enunciado) :-
    (   option(html(Archivo), Os)
    ->  Acertijo = acertijo(_, Cats, Pistas, _),
        dificultad(Acertijo, Dificultad),
        Partes0 = [dificultad(Dificultad)],
        (   option(solucion(true), Os)
        ->  tabla_solucion(Cats, Sol, Encabezado, Filas),
            (   respuesta(Cats, Sol, Pregunta, R) -> true ; R = ninguna ),
            Partes1 = [solucion(Encabezado, Filas, R)|Partes0]
        ;   Partes1 = Partes0
        ),
        (   option(explicacion(true), Os)
        ->  explicacion(Cats, Pistas, Lineas, Resumen),
            Partes = [explicacion(Lineas, Resumen)|Partes1]
        ;   Partes = Partes1
        ),
        exportar_html(Archivo, documento(Enunciado, Partes)),
        format(user_error, "Página para imprimir guardada en ~w~n", [Archivo])
    ;   true
    ).

comprobar_rango(Nombre, V, Min, Max) :-
    (   integer(V), between(Min, Max, V)
    ->  true
    ;   throw(error(enigma(fuera_de_rango(Nombre, V, Min, Max)), _))
    ).

%   --nombre valor  ->  nombre(valor);  --solucion  ->  solucion(true);
%   cualquier otro argumento es el archivo.
opciones([], []).
opciones([A|As], [O|Os]) :-
    atom_concat('--', Nombre0, A),
    !,
    normalizar(Nombre0, Nombre),
    (   bandera(Nombre)
    ->  O =.. [Nombre, true],
        Resto = As
    ;   As = [Valor0|Resto]
    ->  (   atom_number(Valor0, Valor) -> true
        ;   opcion_de_palabra(Nombre) -> normalizar(Valor0, Valor)
        ;   Valor = Valor0                       % rutas de archivo, tal cual
        ),
        O =.. [Nombre, Valor]
    ;   throw(error(enigma(falta_valor(Nombre)), _))
    ),
    opciones(Resto, Os).
opciones([A|As], [archivo(A)|Os]) :-
    opciones(As, Os).

bandera(solucion).
bandera(explicacion).

%   Opciones cuyo valor es una palabra: se acepta "Fácil", "facil", ...
opcion_de_palabra(tema).
opcion_de_palabra(dificultad).

uso :-
    format(user_error, "Uso:~n", []),
    format(user_error, "  ./enigma generar [--tema T] [--tamano N] [--categorias K]~n", []),
    format(user_error, "                   [--dificultad facil|media|dificil] [--semilla S]~n", []),
    format(user_error, "                   [--solucion] [--explicacion] [--html PAGINA.html]~n", []),
    format(user_error, "  ./enigma resolver ARCHIVO [--tema T] [--explicacion] [--html PAGINA.html]~n", []),
    format(user_error, "  ./enigma temas~n", []).

%   ------------------------------------------------------------------
%   Mensajes de error
%   ------------------------------------------------------------------

:- multifile prolog:message//1.

prolog:message(error(enigma(E), _)) -->
    mensaje(E).

mensaje(tema_desconocido(T)) -->
    [ 'No existe el tema ~w. Use "./enigma temas" para ver los disponibles.'-[T] ].
mensaje(clausula_desconocida(C)) -->
    [ 'Cláusula no reconocida en el archivo de tema: ~q'-[C] ].
mensaje(falta_en_tema(P)) -->
    [ 'Al tema le falta el hecho ~q.'-[P] ].
mensaje(valores_repetidos) -->
    [ 'El tema tiene identificadores de valores repetidos.' ].
mensaje(categoria_desconocida(C, V)) -->
    [ 'El valor ~w usa la categoría ~w, que no está declarada.'-[V, C] ].
mensaje(pocas_categorias(K, N)) -->
    [ 'El tema no tiene ~w categorías con al menos ~w valores.'-[K, N] ].
mensaje(dificultad_desconocida(D)) -->
    [ 'Dificultad desconocida: ~w (use facil, media o dificil).'-[D] ].
mensaje(dificultad_no_alcanzada(D, I)) -->
    [ 'No se consiguió un acertijo de dificultad ~w en ~w intentos. Pruebe con otro tamaño.'-[D, I] ].
mensaje(fuera_de_rango(Nombre, V, Min, Max)) -->
    [ 'El valor de --~w debe estar entre ~w y ~w (se recibió ~w).'-[Nombre, Min, Max, V] ].
mensaje(falta_valor(Nombre)) -->
    [ 'Falta el valor de la opción --~w.'-[Nombre] ].
mensaje(falta_archivo) -->
    [ 'Indique el archivo con el acertijo.' ].
mensaje(sin_categorias) -->
    [ 'El archivo no tiene líneas de categorías (por ejemplo "Nombre: Ana, Luis, Marta.").' ].
mensaje(tema_no_reconocido) -->
    [ 'Las categorías o valores del archivo no coinciden con ningún tema.' ].
mensaje(tamanos_distintos) -->
    [ 'Todas las categorías deben tener el mismo número de valores.' ].
mensaje(frase_no_entendida(F)) -->
    [ 'No se entiende la pista: "~s"'-[F] ].
mensaje(valor_ajeno(F)) -->
    [ 'La pista menciona un valor que no está en las categorías: "~s"'-[F] ].
mensaje(posicion_invalida(F)) -->
    [ 'La pista menciona una posición que no existe: "~s"'-[F] ].
