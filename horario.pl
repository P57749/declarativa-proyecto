:- encoding(utf8).

/*  HorarioLP — generador de horarios académicos con programación lógica
    con restricciones.

    Uso interactivo:

        $ swipl horario.pl
        ?- cargar_datos('ejemplos/facultad.pl').
        ?- generar_horario.
        ?- mostrar_horarios.
        ?- clases_grupo_dia(c311, martes, Clases).

    Uso desde la línea de comandos:

        $ ./horariolp ejemplos/facultad.pl
*/

:- use_module(src/kb).
:- use_module(src/modelo).
:- use_module(src/restricciones).
:- use_module(src/resolver).
:- use_module(src/consultas).
:- use_module(src/salida).

:- initialization(main, main).

%   Sin argumentos se abre el intérprete para hacer consultas; con un
%   archivo de datos se genera y muestra el horario directamente.
main :-
    set_stream(user_output, encoding(utf8)),
    set_stream(user_error, encoding(utf8)),
    current_prolog_flag(argv, Argumentos),
    (   Argumentos = [Archivo|_]
    ->  catch(ejecutar(Archivo), Error,
              ( print_message(error, Error), halt(1) ))
    ;   format("HorarioLP — escriba, por ejemplo:~n"),
        format("  ?- cargar_datos('ejemplos/facultad.pl'), generar_horario, mostrar_horarios.~n~n"),
        prolog
    ).

%!  ejecutar(+Archivo) is det.
%   Carga los datos, genera el horario y lo muestra.
ejecutar(Archivo) :-
    cargar_datos(Archivo),
    (   generar_horario
    ->  mostrar_horarios
    ;   print_message(error, horario(sin_solucion)),
        halt(2)
    ).

%   ------------------------------------------------------------------
%   Mensajes de error
%   ------------------------------------------------------------------

:- multifile prolog:message//1.

prolog:message(horario(sin_solucion)) -->
    [ 'No existe ningún horario que cumpla todas las restricciones.' ].
prolog:message(error(horario(E), _)) -->
    mensaje(E).

mensaje(sin_profesor(A, G, T)) -->
    [ 'Nadie imparte ~w de ~w al grupo ~w (falta un hecho imparte/4).'-[T, A, G] ].
mensaje(sin_local(A, G, T)) -->
    [ 'No hay ningún local apto para ~w de ~w del grupo ~w (tipo o capacidad).'-[T, A, G] ].
mensaje(grupo_desconocido(G)) -->
    [ 'El grupo ~w no está declarado con grupo/2.'-[G] ].
mensaje(clausula_desconocida(C)) -->
    [ 'Cláusula no reconocida en el archivo de datos: ~q'-[C] ].
mensaje(dato_invalido(E)) -->
    [ 'Dato inválido: ~q'-[E] ].
