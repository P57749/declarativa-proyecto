:- encoding(utf8).

/*  Resolución: construye el modelo, aplica las restricciones, busca una
    asignación con labeling/2 y guarda el horario obtenido como hechos
    asignada/8, sobre los que luego se hacen las consultas.
*/

:- module(resolver,
          [ generar_horario/0,
            generar_horario/1,       % +Opciones
            asignada/8,              % ?Asig, ?Grupo, ?Tipo, ?K, ?Prof, ?Dia, ?Turno, ?Local
            hay_horario/0
          ]).

:- use_module(library(clpfd)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(kb).
:- use_module(modelo).
:- use_module(restricciones).

%!  asignada(?Asignatura, ?Grupo, ?Tipo, ?K, ?Profesor, ?Dia, ?Turno, ?Local)
%   Una clase del horario generado.
:- dynamic asignada/8.

%!  hay_horario is semidet.
hay_horario :- asignada(_, _, _, _, _, _, _, _), !.

%!  generar_horario is semidet.
%!  generar_horario(+Opciones) is semidet.
%   Genera un horario que cumple todas las restricciones duras y lo guarda.
%   Falla si no existe ninguno. Opciones de labeling/2 por defecto: [ff].
%
%   Primero se eligen las franjas (la parte difícil) y después los locales.
%   Gracias a la restricción capacidad_locales, una vez fijadas las franjas
%   casi siempre queda un reparto de locales posible.
generar_horario :-
    generar_horario([ff]).

generar_horario(Opciones) :-
    retractall(asignada(_, _, _, _, _, _, _, _)),
    construir_sesiones(Sesiones),
    aplicar_restricciones(Sesiones),
    maplist(sesion_campo(franja), Sesiones, Franjas),
    maplist(sesion_campo(local), Sesiones, Locales),
    once(( labeling(Opciones, Franjas),
           labeling([ff], Locales) )),
    guardar(Sesiones).

guardar(Sesiones) :-
    maplist(guardar_sesion, Sesiones).

guardar_sesion(sesion(A, G, T, K, P, F, I)) :-
    franja(F, Dia, Turno),
    local_indice(I, Local),
    assertz(asignada(A, G, T, K, P, Dia, Turno, Local)).
