:- encoding(utf8).

/*  Pruebas unitarias de HorarioLP.

    Ejecutar con:   swipl -g run_tests -t halt pruebas/pruebas.pl
*/

:- use_module('../src/kb').
:- use_module('../src/modelo').
:- use_module('../src/restricciones').
:- use_module('../src/resolver').
:- use_module('../src/consultas').
:- use_module(library(plunit)).
:- use_module(library(lists)).

ejemplo(Nombre, Ruta) :-
    source_file(ejemplo(_, _), Este),
    file_directory_name(Este, Dir),
    format(atom(Ruta), "~w/../ejemplos/~w.pl", [Dir, Nombre]).

cargar(Nombre) :-
    ejemplo(Nombre, Ruta),
    cargar_datos(Ruta).

con_datos(Clausulas) :-
    limpiar_datos,
    maplist(agregar_hecho, Clausulas).

%   ------------------------------------------------------------------

:- begin_tests(calendario).

test(franja_ida_y_vuelta, [nondet]) :-
    limpiar_datos,
    franja(F, martes, 3),
    F == 9,
    franja(9, Dia, Turno),
    Dia == martes, Turno == 3.

test(num_franjas_por_defecto) :-
    limpiar_datos,
    num_franjas(30).

test(calendario_propio) :-
    cargar(pequeno),
    num_franjas(9).

:- end_tests(calendario).

%   ------------------------------------------------------------------

:- begin_tests(carga).

test(clausula_desconocida, [throws(error(horario(clausula_desconocida(foo(1))), _))]) :-
    agregar_hecho(foo(1)).

test(tipo_de_clase_invalido, [throws(error(horario(dato_invalido(_)), _))]) :-
    agregar_hecho(necesita(md, c111, seminario, 1)).

test(reglas_en_los_datos, [nondet]) :-
    cargar(imposible),
    no_disponible(rosa, martes, 1),
    no_disponible(rosa, lunes, 3),
    \+ no_disponible(rosa, lunes, 1).

:- end_tests(carga).

%   ------------------------------------------------------------------

:- begin_tests(generacion).

test(ejemplo_pequeno) :-
    cargar(pequeno),
    generar_horario,
    horario_valido.

test(ejemplo_facultad) :-
    cargar(facultad),
    generar_horario,
    horario_valido.

test(ejemplo_imposible, [fail]) :-
    cargar(imposible),
    generar_horario.

test(sin_profesor, [throws(error(horario(sin_profesor(md, c111, conferencia)), _))]) :-
    con_datos([ grupo(c111, 20),
                local(aula1, 30, aula),
                necesita(md, c111, conferencia, 1) ]),
    generar_horario.

test(sin_local_por_capacidad, [throws(error(horario(sin_local(md, c111, conferencia)), _))]) :-
    con_datos([ grupo(c111, 50),
                local(aula1, 30, aula),
                profesor(rosa, "Rosa"),
                imparte(rosa, md, _, _),
                necesita(md, c111, conferencia, 1) ]),
    generar_horario.

test(laboratorio_en_laboratorio) :-
    cargar(pequeno),
    generar_horario,
    forall(asignada(_, _, laboratorio, _, _, _, _, L),
           local(L, _, laboratorio)).

test(disponibilidad_respetada) :-
    cargar(pequeno),
    generar_horario,
    \+ asignada(_, _, _, _, rosa, lunes, _, _).

test(limite_diario) :-
    con_datos([ max_clases_dia(1),
                dias([lunes, martes]),
                grupo(g, 10),
                local(a, 10, aula),
                profesor(p, "P"),
                imparte(p, x, _, _),
                necesita(x, g, conferencia, 1),
                necesita(x, g, clase_practica, 1) ]),
    generar_horario,
    \+ ( asignada(_, g, _, K1, _, D, _, _),
         asignada(_, g, _, K2, _, D, _, _),
         K1 \== K2 ).

test(limite_diario_imposible, [fail]) :-
    con_datos([ max_clases_dia(1),
                dias([lunes]),
                grupo(g, 10),
                local(a, 10, aula),
                profesor(p, "P"),
                imparte(p, x, _, _),
                necesita(x, g, conferencia, 1),
                necesita(x, g, clase_practica, 1) ]),
    generar_horario.

test(un_solo_local_para_dos_grupos) :-
    con_datos([ dias([lunes]),
                turnos(['8:00', '9:30']),
                grupo(g1, 10),
                grupo(g2, 10),
                local(a, 20, aula),
                profesor(p1, "P1"),
                profesor(p2, "P2"),
                imparte(p1, x, g1, _),
                imparte(p2, x, g2, _),
                necesita(x, g1, conferencia, 1),
                necesita(x, g2, conferencia, 1) ]),
    generar_horario,
    horario_valido.

test(un_solo_local_insuficiente, [fail]) :-
    con_datos([ dias([lunes]),
                turnos(['8:00']),
                grupo(g1, 10),
                grupo(g2, 10),
                local(a, 20, aula),
                profesor(p1, "P1"),
                profesor(p2, "P2"),
                imparte(p1, x, g1, _),
                imparte(p2, x, g2, _),
                necesita(x, g1, conferencia, 1),
                necesita(x, g2, conferencia, 1) ]),
    generar_horario.

:- end_tests(generacion).

%   ------------------------------------------------------------------

:- begin_tests(consultas).

test(clases_por_dia) :-
    cargar(pequeno),
    generar_horario,
    findall(N, ( member(D, [lunes, martes, miercoles]),
                 clases_grupo_dia(c111, D, Cs),
                 length(Cs, N) ),
            Ns),
    sum_list(Ns, 7).

test(carga_docente) :-
    cargar(pequeno),
    generar_horario,
    carga_profesor(rosa, 3),
    carga_profesor(tomas, 4).

test(locales_libres) :-
    cargar(pequeno),
    generar_horario,
    forall(( member(D, [lunes, martes, miercoles]), between(1, 3, T) ),
           ( locales_libres(D, T, Libres),
             aggregate_all(count, asignada(_, _, _, _, _, D, T, _), Ocupados),
             length(Libres, NL),
             NL + Ocupados =:= 2 )).

test(verificador_detecta_choque, [nondet]) :-
    cargar(pequeno),
    generar_horario,
    asignada(A, G, T, K, _, D, Tu, _),
    asignada(A2, G, T2, K2, _, D2, Tu2, _),
    c(A, T, K) \== c(A2, T2, K2),
    % Se fuerza un choque moviendo una clase a la franja de otra.
    retract(asignada(A2, G, T2, K2, P2, D2, Tu2, L2)),
    assertz(asignada(A2, G, T2, K2, P2, D, Tu, L2)),
    violacion(choque_grupo(G, D, Tu)),
    \+ horario_valido.

:- end_tests(consultas).
