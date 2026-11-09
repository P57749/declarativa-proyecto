:- encoding(utf8).

/*  Restricciones duras del horario.

    Cada restricción se enuncia sobre la lista de sesiones del modelo; el
    resolutor CLP(FD) se encarga de propagarlas y de buscar una asignación
    que las cumpla todas.
*/

:- module(restricciones,
          [ aplicar_restricciones/1,   % +Sesiones
            restriccion/1              % ?Nombre
          ]).

:- use_module(library(clpfd)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(library(pairs)).
:- use_module(library(pairs)).
:- use_module(kb).
:- use_module(modelo).

%!  restriccion(?Nombre) is nondet.
%   Catálogo de restricciones duras, en el orden en que se aplican. La
%   disponibilidad va primero porque sólo reduce dominios y abarata la
%   propagación de las restricciones globales que vienen después.
restriccion(disponibilidad_profesores).
restriccion(grupo_sin_choques).
restriccion(profesor_sin_choques).
restriccion(local_sin_choques).
restriccion(capacidad_locales).
restriccion(dias_distintos).
restriccion(limite_diario).
restriccion(orden_sesiones).

%!  aplicar_restricciones(+Sesiones) is det.
%   No se puede usar forall/2: deshace las ligaduras y con ellas las
%   restricciones. Se recorre el catálogo con findall + maplist.
aplicar_restricciones(Sesiones) :-
    findall(R, restriccion(R), Rs),
    maplist(aplicar(Sesiones), Rs).

aplicar(Sesiones, R) :-
    call(R, Sesiones).

%!  grupo_sin_choques(+Sesiones)
%   Un grupo no puede recibir dos clases en la misma franja.
grupo_sin_choques(Sesiones) :-
    franjas_distintas_por(grupo, Sesiones).

%!  profesor_sin_choques(+Sesiones)
%   Un profesor no puede impartir dos clases en la misma franja.
profesor_sin_choques(Sesiones) :-
    franjas_distintas_por(profesor, Sesiones).

franjas_distintas_por(Campo, Sesiones) :-
    agrupar_por(Campo, Sesiones, Grupos),
    pairs_values(Grupos, Listas),
    maplist(franjas_distintas, Listas).

franjas_distintas(Sesiones) :-
    maplist(sesion_campo(franja), Sesiones, Franjas),
    all_distinct(Franjas).

%!  local_sin_choques(+Sesiones)
%   Un local no puede albergar dos clases en la misma franja: el par
%   (Franja, Local) debe ser distinto para todas las sesiones. Se codifica
%   el par en un único número para usar una sola restricción global.
local_sin_choques(Sesiones) :-
    num_locales(NL),
    maplist(clave_franja_local(NL), Sesiones, Claves),
    all_different(Claves).

clave_franja_local(NL, S, Clave) :-
    sesion_campo(franja, S, F),
    sesion_campo(local, S, L),
    Clave #= F * NL + L.

%!  capacidad_locales(+Sesiones)
%   Restricción redundante (no cambia las soluciones, pero acelera mucho la
%   búsqueda). Si un conjunto de sesiones sólo puede usar los K locales de
%   un conjunto A, en ninguna franja puede haber más de K de ellas a la vez
%   (condición de Hall). Sin ella, local_sin_choques/1 sólo detecta el
%   conflicto al asignar los locales y el resolutor retrocede a ciegas.
capacidad_locales(Sesiones) :-
    maplist(con_locales_aptos, Sesiones, Pares),
    pairs_keys(Pares, Conjuntos0),
    sort(Conjuntos0, Conjuntos),
    maplist(limitar_por_franja(Pares), Conjuntos).

con_locales_aptos(S, Aptos-S) :-
    sesion_campo(grupo, S, G),
    sesion_campo(tipo, S, T),
    locales_aptos(G, T, Aptos).

limitar_por_franja(Pares, Conjunto) :-
    include(aptos_dentro_de(Conjunto), Pares, Incluidos),
    pairs_values(Incluidos, Sesiones),
    length(Conjunto, K),
    length(Sesiones, N),
    (   N =< K
    ->  true
    ;   maplist(sesion_campo(franja), Sesiones, Franjas),
        (   K =:= 1
        ->  all_distinct(Franjas)
        ;   num_franjas(NF),
            numlist(1, NF, Todas),
            maplist(a_lo_sumo(K), Todas, Cuentas),
            global_cardinality(Franjas, Cuentas)
        )
    ).

aptos_dentro_de(Conjunto, Aptos-_) :-
    subset(Aptos, Conjunto).

a_lo_sumo(K, Franja, Franja-Cuenta) :-
    Cuenta in 0..K.

%!  disponibilidad_profesores(+Sesiones)
%   Ninguna sesión se coloca en una franja en la que su profesor no puede.
disponibilidad_profesores(Sesiones) :-
    maplist(respetar_disponibilidad, Sesiones).

respetar_disponibilidad(S) :-
    sesion_campo(profesor, S, P),
    sesion_campo(franja, S, F),
    franjas_permitidas(P, Permitidas),
    (   Permitidas == []
    ->  fail
    ;   lista_a_dominio(Permitidas, Dominio),
        F in Dominio
    ).

franjas_permitidas(P, Permitidas) :-
    findall(F,
            ( franja(F, Dia, Turno),
              \+ no_disponible(P, Dia, Turno) ),
            Permitidas).

%!  dias_distintos(+Sesiones)
%   Las sesiones del mismo tipo de una asignatura para un grupo (p. ej. las
%   dos conferencias de PD del C311) se reparten en días diferentes.
dias_distintos(Sesiones) :-
    agrupar_por(clase, Sesiones, Grupos),
    pairs_values(Grupos, Listas),
    maplist(en_dias_distintos, Listas).

en_dias_distintos(Sesiones) :-
    maplist(sesion_campo(franja), Sesiones, Franjas),
    maplist(franja_dia, Franjas, Dias),
    all_distinct(Dias).

%!  limite_diario(+Sesiones)
%   Si se declara max_clases_dia(N), ningún grupo recibe más de N clases en
%   un mismo día. Se expresa con global_cardinality/2 sobre los días.
limite_diario(Sesiones) :-
    (   max_clases_dia(Max)
    ->  agrupar_por(grupo, Sesiones, Grupos),
        pairs_values(Grupos, Listas),
        maplist(limitar_dia(Max), Listas)
    ;   true
    ).

limitar_dia(Max, Sesiones) :-
    maplist(sesion_campo(franja), Sesiones, Franjas),
    maplist(franja_dia, Franjas, Dias),
    dias_semana(Ds),
    length(Ds, ND),
    Ultimo is ND - 1,
    numlist(0, Ultimo, Indices),
    maplist(a_lo_sumo(Max), Indices, Cuentas),
    global_cardinality(Dias, Cuentas).

%!  orden_sesiones(+Sesiones)
%   Rotura de simetrías: la 1ª conferencia va antes que la 2ª, etc.
%   No elimina soluciones esencialmente distintas, pero evita explorar
%   permutaciones equivalentes.
orden_sesiones(Sesiones) :-
    agrupar_por(clase, Sesiones, Grupos),
    pairs_values(Grupos, Listas),
    maplist(en_orden, Listas).

en_orden(Sesiones) :-
    maplist(sesion_campo(franja), Sesiones, Franjas),
    chain(Franjas, #<).

%   ------------------------------------------------------------------
%   Utilidades
%   ------------------------------------------------------------------

%!  agrupar_por(+Criterio, +Sesiones, -Grupos:list(Clave-list(Sesion)))
agrupar_por(Criterio, Sesiones, Grupos) :-
    maplist(con_clave(Criterio), Sesiones, Pares),
    agrupar_pares(Pares, Grupos).

con_clave(clase, S, A-G-T-S) :- !,
    sesion_campo(asignatura, S, A),
    sesion_campo(grupo, S, G),
    sesion_campo(tipo, S, T).
con_clave(Campo, S, V-S) :-
    sesion_campo(Campo, S, V).

%   Agrupa pares Clave-Valor con claves iguales, conservando el orden de
%   aparición. No usa sort/2 sobre los pares porque los valores contienen
%   variables con restricciones.
agrupar_pares([], []).
agrupar_pares([K-V|Ps], [K-[V|Vs]|Gs]) :-
    misma_clave(Ps, K, Vs, Resto),
    agrupar_pares(Resto, Gs).

misma_clave([], _, [], []).
misma_clave([K1-V|Ps], K, Vs, Resto) :-
    (   K1 == K
    ->  Vs = [V|Vs1],
        misma_clave(Ps, K, Vs1, Resto)
    ;   Resto = [K1-V|Resto1],
        misma_clave(Ps, K, Vs, Resto1)
    ).
