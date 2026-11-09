:- encoding(utf8).

/*  Base de conocimiento de HorarioLP.

    Aquí se declaran los predicados que describen el problema (grupos,
    locales, asignaturas, profesores...) y se cargan desde un archivo de
    datos. Los datos son hechos -o reglas- de Prolog corrientes, por lo que
    se pueden usar variables anónimas para expresar "cualquier valor":

        imparte(ana, pd, _, conferencia).   % Ana da las conferencias de PD
                                            % a todos los grupos
        no_disponible(ana, lunes, _).       % Ana no puede ningún turno del lunes
        no_disponible(luis, _, T) :- T >= 5. % Luis no puede por la tarde
*/

:- module(kb,
          [ cargar_datos/1,          % +Archivo
            limpiar_datos/0,
            agregar_hecho/1,         % +Clausula
            dias_semana/1,           % -Dias
            turnos_dia/1,            % -Turnos
            num_turnos/1,            % -N
            num_franjas/1,           % -N
            franja/3,                % ?Franja, ?Dia, ?Turno
            nombre_dia/2,            % +Dia, -Nombre
            tipo_clase/1,            % ?Tipo
            local_apto/2,            % ?TipoClase, ?TipoLocal
            % Predicados de la base de conocimiento
            grupo/2,
            local/3,
            asignatura/2,
            necesita/4,
            profesor/2,
            imparte/4,
            no_disponible/3,
            dias/1,
            turnos/1,
            max_clases_dia/1
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).

%!  grupo(?Grupo, ?Estudiantes)
%!  local(?Local, ?Capacidad, ?TipoLocal)          TipoLocal: aula | laboratorio
%!  asignatura(?Asignatura, ?Nombre)
%!  necesita(?Asignatura, ?Grupo, ?TipoClase, ?Cantidad)
%!  profesor(?Profesor, ?Nombre)
%!  imparte(?Profesor, ?Asignatura, ?Grupo, ?TipoClase)
%!  no_disponible(?Profesor, ?Dia, ?Turno)
%!  dias(?ListaDias)                                (opcional)
%!  turnos(?ListaHorasDeInicio)                     (opcional)
%!  max_clases_dia(?N)     máximo de clases de un grupo en un día (opcional)

:- dynamic
    grupo/2,
    local/3,
    asignatura/2,
    necesita/4,
    profesor/2,
    imparte/4,
    no_disponible/3,
    dias/1,
    turnos/1,
    max_clases_dia/1.

predicado_kb(grupo/2).
predicado_kb(local/3).
predicado_kb(asignatura/2).
predicado_kb(necesita/4).
predicado_kb(profesor/2).
predicado_kb(imparte/4).
predicado_kb(no_disponible/3).
predicado_kb(dias/1).
predicado_kb(turnos/1).
predicado_kb(max_clases_dia/1).

%!  tipo_clase(?Tipo) is nondet.
tipo_clase(conferencia).
tipo_clase(clase_practica).
tipo_clase(laboratorio).

%!  local_apto(?TipoClase, ?TipoLocal) is nondet.
%   Qué tipo de local sirve para cada tipo de clase.
local_apto(conferencia,    aula).
local_apto(clase_practica, aula).
local_apto(laboratorio,    laboratorio).

%!  limpiar_datos is det.
limpiar_datos :-
    forall(predicado_kb(N/A),
           ( functor(Cabeza, N, A), retractall(Cabeza) )).

%!  cargar_datos(+Archivo) is det.
%   Sustituye la base de conocimiento por el contenido de Archivo.
cargar_datos(Archivo) :-
    limpiar_datos,
    setup_call_cleanup(
        open(Archivo, read, Flujo, [encoding(utf8)]),
        leer_clausulas(Flujo),
        close(Flujo)).

leer_clausulas(Flujo) :-
    read_term(Flujo, Clausula, []),
    (   Clausula == end_of_file
    ->  true
    ;   agregar_hecho(Clausula),
        leer_clausulas(Flujo)
    ).

%!  agregar_hecho(+Clausula) is det.
%   Valida y añade un hecho o una regla a la base de conocimiento.
agregar_hecho(Clausula) :-
    cabeza(Clausula, Cabeza),
    callable(Cabeza),
    functor(Cabeza, N, A),
    predicado_kb(N/A),
    !,
    validar(Clausula),
    assertz(Clausula).
agregar_hecho(Clausula) :-
    throw(error(horario(clausula_desconocida(Clausula)), _)).

cabeza((Cabeza :- _), Cabeza) :- !.
cabeza(Cabeza, Cabeza).

%   Comprobaciones de tipo sobre los hechos (las reglas se aceptan tal cual).
validar((_ :- _)) :- !.
validar(local(_, C, T)) :- !,
    comprobar(integer(C), local_capacidad(C)),
    comprobar(local_apto(_, T), tipo_local(T)).
validar(grupo(_, E)) :- !,
    comprobar(integer(E), grupo_estudiantes(E)).
validar(necesita(_, _, T, C)) :- !,
    comprobar(tipo_clase(T), tipo_clase(T)),
    comprobar((integer(C), C > 0), cantidad(C)).
validar(imparte(_, _, _, T)) :- !,
    comprobar((var(T) ; tipo_clase(T)), tipo_clase(T)).
validar(max_clases_dia(N)) :- !,
    comprobar((integer(N), N > 0), max_clases_dia(N)).
validar(_).

comprobar(Condicion, _) :- call(Condicion), !.
comprobar(_, Error) :- throw(error(horario(dato_invalido(Error)), _)).

%   ------------------------------------------------------------------
%   Calendario: días, turnos y franjas horarias
%   ------------------------------------------------------------------

%!  dias_semana(-Dias) is det.
dias_semana(Dias) :-
    (   dias(Dias) -> true
    ;   Dias = [lunes, martes, miercoles, jueves, viernes]
    ).

%!  turnos_dia(-Turnos) is det.
%   Lista con la hora de inicio de cada turno.
turnos_dia(Turnos) :-
    (   turnos(Turnos) -> true
    ;   Turnos = ['8:00', '9:30', '11:00', '12:30', '14:00', '15:30']
    ).

num_turnos(N) :- turnos_dia(Ts), length(Ts, N).

num_franjas(N) :-
    dias_semana(Ds), length(Ds, ND),
    num_turnos(NT),
    N is ND * NT.

%!  franja(?Franja, ?Dia, ?Turno) is nondet.
%   Una franja es un número 1..N que identifica un par (día, turno).
%   Franja = (IndiceDia - 1) * TurnosPorDia + Turno.
franja(F, Dia, Turno) :-
    dias_semana(Ds),
    num_turnos(NT),
    (   integer(F)
    ->  I is (F - 1) // NT + 1,
        Turno is (F - 1) mod NT + 1,
        nth1(I, Ds, Dia)
    ;   nth1(I, Ds, Dia),
        between(1, NT, Turno),
        F is (I - 1) * NT + Turno
    ).

%!  nombre_dia(+Dia, -Nombre) is det.
nombre_dia(lunes,     'Lunes') :- !.
nombre_dia(martes,    'Martes') :- !.
nombre_dia(miercoles, 'Miércoles') :- !.
nombre_dia(jueves,    'Jueves') :- !.
nombre_dia(viernes,   'Viernes') :- !.
nombre_dia(sabado,    'Sábado') :- !.
nombre_dia(Dia, Dia).
