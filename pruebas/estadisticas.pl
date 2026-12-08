:- encoding(utf8).

/*  Estadísticas de la generación de acertijos.

    Ejecutar con:   swipl pruebas/estadisticas.pl [Acertijos] [Semilla]

    Genera acertijos al azar del tema laboratorio en tres tamaños y mide,
    paso a paso, cuántas pistas hay en cada fase de la generación, cuánto
    tarda y qué dificultad les asigna el razonador. También mide con qué
    frecuencia un solo intento con los pesos de una dificultad produce un
    acertijo de esa dificultad (el generador repite hasta acertar).

    Escribe la tabla en la salida y en resultados/estadisticas.md. Con la
    misma semilla los conteos son siempre iguales; los tiempos dependen de
    la máquina.
*/

:- use_module('../src/tema').
:- use_module('../src/pistas').
:- use_module('../src/generador').
:- use_module('../src/razonador').
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(random)).
:- use_module(library(aggregate)).

:- initialization(main, main).

tamanos([4-3, 5-4, 6-5]).

main :-
    set_stream(user_output, encoding(utf8)),
    current_prolog_flag(argv, Args),
    argumento(Args, 1, 30, Acertijos),
    argumento(Args, 2, 2026, Semilla),
    cargar_tema(laboratorio),
    tamanos(Tamanos),
    maplist(fases(Acertijos, Semilla), Tamanos, FilasFases),
    maplist(aciertos(Acertijos, Semilla), Tamanos, FilasAciertos),
    with_output_to(string(Md),
                   informe(Acertijos, Semilla, FilasFases, FilasAciertos)),
    write(Md),
    source_file(main, Este),
    file_directory_name(Este, Dir),
    format(atom(Salida), "~w/../resultados/estadisticas.md", [Dir]),
    setup_call_cleanup(open(Salida, write, F, [encoding(utf8)]),
                       write(F, Md),
                       close(F)),
    format(user_error, "Guardado en resultados/estadisticas.md~n", []).

argumento(Args, I, Defecto, Valor) :-
    (   nth1(I, Args, A), atom_number(A, V)
    ->  Valor = V
    ;   Valor = Defecto
    ).

%   ------------------------------------------------------------------
%   Fases de la generación (pesos de dificultad media)
%   ------------------------------------------------------------------

fases(Acertijos, Semilla, N-K, fila(N, K, Verdaderas, Unicas, Minimas, Tiempo, Niveles)) :-
    findall(r(V, U, M, T, Nivel),
            ( between(1, Acertijos, I),
              S is Semilla + I,
              una_generacion(N, K, S, V, U, M, T, Nivel) ),
            Rs),
    columna(1, Rs, Verdaderas),
    columna(2, Rs, Unicas),
    columna(3, Rs, Minimas),
    columna(4, Rs, Tiempo),
    findall(L, member(r(_, _, _, _, L), Rs), Ls),
    msort(Ls, Ord),
    clumped(Ord, Niveles).

una_generacion(N, K, Semilla, NV, NU, NM, T, Nivel) :-
    set_random(seed(Semilla)),
    statistics(cputime, T0),
    elegir_categorias(K, N, Cats),
    solucion_aleatoria(Cats, Sol),
    pistas_verdaderas(Cats, Sol, Verdaderas),
    acumular(media, Cats, Verdaderas, [], Suficientes),
    minimizar(media, Cats, Suficientes, Minimas),
    statistics(cputime, T1),
    T is T1 - T0,
    length(Verdaderas, NV),
    length(Suficientes, NU),
    length(Minimas, NM),
    nivel_acertijo(acertijo(laboratorio, Cats, Minimas, Sol), Nivel).

columna(I, Rs, estad(Media, Min, Max)) :-
    findall(X, ( member(R, Rs), arg(I, R, X) ), Xs),
    sum_list(Xs, Suma),
    length(Xs, L),
    Media is Suma / L,
    min_list(Xs, Min),
    max_list(Xs, Max).

%   ------------------------------------------------------------------
%   Un intento con los pesos de D, ¿da un acertijo de dificultad D?
%   ------------------------------------------------------------------

aciertos(Acertijos, Semilla, N-K, aciertos(N, K, Porcentajes)) :-
    findall(D-P,
            ( member(D, [facil, media, dificil]),
              aggregate_all(count,
                            ( between(1, Acertijos, I),
                              S is Semilla + 1000 + I,
                              un_intento(N, K, D, S, D) ),
                            Exitos),
              P is round(100 * Exitos / Acertijos) ),
            Porcentajes).

un_intento(N, K, D, Semilla, Nombre) :-
    set_random(seed(Semilla)),
    elegir_categorias(K, N, Cats),
    solucion_aleatoria(Cats, Sol),
    pistas_verdaderas(Cats, Sol, Verdaderas),
    acumular(D, Cats, Verdaderas, [], Suficientes),
    minimizar(D, Cats, Suficientes, Minimas),
    dificultad(acertijo(laboratorio, Cats, Minimas, Sol), Nombre).

%   ------------------------------------------------------------------
%   Tablas en Markdown
%   ------------------------------------------------------------------

informe(Acertijos, Semilla, FilasFases, FilasAciertos) :-
    format("# Estadísticas de la generación~n~n"),
    format("Tema `laboratorio`, ~d acertijos por tamaño, semilla ~d. ", [Acertijos, Semilla]),
    format("Generado con `swipl pruebas/estadisticas.pl ~d ~d`.~n~n", [Acertijos, Semilla]),
    format("## Pistas en cada fase (pesos de dificultad media)~n~n"),
    format("| Tamaño | Pistas verdaderas | Al ser única | Tras minimizar (mín.–máx.) | Tiempo medio | Tiempo máximo |~n"),
    format("|---|---:|---:|---:|---:|---:|~n"),
    forall(member(fila(N, K, estad(V, _, _), estad(U, _, _), estad(M, MinM, MaxM),
                      estad(T, _, TMax), _), FilasFases),
           ( decimal(V, 0, SV), decimal(U, 1, SU), decimal(M, 1, SM),
             decimal(T, 2, ST), decimal(TMax, 2, STM),
             format("| ~d × ~d | ~w | ~w | ~w (~d–~d) | ~w s | ~w s |~n",
                    [N, K, SV, SU, SM, MinM, MaxM, ST, STM]) )),
    format("~nTamaño = posiciones × categorías. El tiempo es el de generar y minimizar, sin clasificar la dificultad.~n~n"),
    format("## Dificultad que asigna el razonador (pesos de dificultad media)~n~n"),
    format("| Tamaño | Fácil | Media | Difícil | Experto |~n"),
    format("|---|---:|---:|---:|---:|~n"),
    forall(member(fila(N, K, _, _, _, _, Niveles), FilasFases),
           ( maplist(cuenta_nivel(Niveles), [1, 2, 3, 4], Cs),
             format("| ~d × ~d | ~d | ~d | ~d | ~d |~n", [N, K|Cs]) )),
    format("~n## Un solo intento acierta la dificultad pedida~n~n"),
    format("| Tamaño | Fácil | Media | Difícil |~n"),
    format("|---|---:|---:|---:|~n"),
    forall(member(aciertos(N, K, Ps), FilasAciertos),
           ( maplist(porcentaje(Ps), [facil, media, dificil], Xs),
             format("| ~d × ~d | ~w % | ~w % | ~w % |~n", [N, K|Xs]) )),
    format("~nEl generador repite hasta 30 intentos, así que un porcentaje bajo solo significa que tarda más.~n").

cuenta_nivel(Niveles, L, C) :-
    (   memberchk(L-C0, Niveles) -> C = C0 ; C = 0 ).

porcentaje(Ps, D, P) :-
    memberchk(D-P, Ps).

%   Número con coma decimal: decimal(15.07, 1, "15,1").
decimal(X, Decimales, Texto) :-
    format(string(T0), "~*f", [Decimales, X]),
    split_string(T0, ".", "", Partes),
    atomic_list_concat(Partes, ',', A),
    atom_string(A, Texto).
