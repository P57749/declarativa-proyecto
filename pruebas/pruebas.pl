:- encoding(utf8).

/*  Pruebas unitarias de EnigmaLP.

    Ejecutar con:   swipl -g run_tests -t halt pruebas/pruebas.pl
*/

:- use_module('../src/texto').
:- use_module('../src/tema').
:- use_module('../src/pistas').
:- use_module('../src/resolutor').
:- use_module('../src/generador').
:- use_module('../src/razonador').
:- use_module('../src/lenguaje').
:- use_module('../src/lector').
:- use_module('../src/salida').
:- use_module('../src/html').
:- use_module(library(plunit)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(aggregate)).
:- use_module(library(http/html_write)).

%   Un acertijo pequeño escrito a mano: 3 posiciones, 2 categorías.
cats_ejemplo([nombre-[ana, luis, marta], bebida-[cafe, te, jugo]]).

semillas([1, 2, 3, 4, 5, 6, 7, 8]).

generado(Semilla, Opciones, Acertijo) :-
    cargar_tema(laboratorio),
    generar([semilla(Semilla)|Opciones], Acertijo).

%   ------------------------------------------------------------------

:- begin_tests(texto).

test(normalizar) :-
    normalizar("Álgebra y CAFÉ", N),
    N == 'algebra y cafe'.

test(palabras) :-
    palabras("¿Quién toma té? Ana, claro.", Ps),
    Ps == [quien, toma, te, ana, claro].

test(enumerar) :-
    enumerar([a, b, c], "y", S),
    S == "a, b y c".

:- end_tests(texto).

%   ------------------------------------------------------------------

:- begin_tests(pistas).

test(comprobar_en_solucion) :-
    S = [ana-1, luis-2, cafe-2, te-1],
    verdadera(mismo(luis, cafe), S, 2),
    verdadera(izquierda(ana, luis), S, 2),
    verdadera(extremo(te), S, 2),
    \+ verdadera(vecinos(ana, te), S, 2),
    \+ verdadera(antes(luis, ana), S, 2).

test(generar_y_comprobar) :-
    cats_ejemplo(Cats),
    S = [ana-1, luis-2, marta-3, cafe-2, te-3, jugo-1],
    pistas_verdaderas(Cats, S, Pistas),
    memberchk(mismo(luis, cafe), Pistas),
    memberchk(en(marta, 3), Pistas),
    memberchk(izquierda(jugo, cafe), Pistas),
    \+ memberchk(mismo(ana, cafe), Pistas),
    forall(member(P, Pistas), verdadera(P, S, 3)).

test(canonica) :-
    canonica(mismo(te, ana), C1), C1 == mismo(ana, te),
    canonica(izquierda(te, ana), C2), C2 == izquierda(te, ana).

:- end_tests(pistas).

%   ------------------------------------------------------------------

:- begin_tests(resolutor).

test(unica) :-
    cats_ejemplo(Cats),
    solucion_unica(Cats, [en(ana, 1), izquierda(luis, marta), mismo(ana, jugo),
                          vecinos(te, ana)], S),
    msort(S, Ord),
    Ord == [ana-1, cafe-3, jugo-1, luis-2, marta-3, te-2].

test(sin_solucion) :-
    cats_ejemplo(Cats),
    num_soluciones(Cats, [en(ana, 1), en(ana, 2)], 2, 0).

test(varias_soluciones) :-
    cats_ejemplo(Cats),
    num_soluciones(Cats, [en(ana, 1)], 2, 2).

:- end_tests(resolutor).

%   ------------------------------------------------------------------

:- begin_tests(lenguaje, [setup(cargar_tema(laboratorio))]).

test(generar_frase) :-
    texto_pista(mismo(ana, prolog), T),
    T == "Ana programa en Prolog.".

test(analizar_frase) :-
    pista_de_texto("quien toma CAFE esta justo a la derecha de Luis", P),
    P == izquierda(luis, cafe).

test(posicion_como_sujeto) :-
    pista_de_texto("Quien usa la computadora 3 no es Marta.", P),
    P == no_en(marta, 3).

test(frase_desconocida, [throws(error(enigma(frase_no_entendida(_)), _))]) :-
    pista_de_texto("Ana baila salsa.", _).

%   Propiedad: para TODA pista posible y TODA redacción que da la
%   gramática, al analizar el texto se recupera la misma pista.
test(ida_y_vuelta) :-
    Cats = [nombre-[ana, luis, marta, jorge], lenguaje-[prolog, c, rust, java],
            bebida-[cafe, te, jugo, agua]],
    forall(pista_posible(Cats, 4, P),
           forall(phrase(pista(P), Palabras),
                  ( frase(Palabras, Texto),
                    pista_de_texto(Texto, P2),
                    canonica(P, C), canonica(P2, C) ))).

test(ida_y_vuelta_barrio, [setup(cargar_tema(barrio)), cleanup(cargar_tema(laboratorio))]) :-
    Cats = [nombre-[rosa, tomas], oficio-[medico, pintor], auto-[rojo, azul]],
    forall(pista_posible(Cats, 2, P),
           forall(phrase(pista(P), Palabras),
                  ( frase(Palabras, Texto),
                    pista_de_texto(Texto, P2),
                    canonica(P, C), canonica(P2, C) ))).

%   El tema del portal usa un lugar masculino ("el primer sillón").
test(ida_y_vuelta_portal, [setup(cargar_tema(portal)), cleanup(cargar_tema(laboratorio))]) :-
    Cats = [nombre-[yunior, yaima, odalys], provincia-[pinar, camaguey, santiago],
            juego-[domino, bolas, papalote]],
    forall(pista_posible(Cats, 3, P),
           forall(phrase(pista(P), Palabras),
                  ( frase(Palabras, Texto),
                    pista_de_texto(Texto, P2),
                    canonica(P, C), canonica(P2, C) ))).

test(lugar_masculino, [setup(cargar_tema(portal)), cleanup(cargar_tema(laboratorio))]) :-
    findall(T, ( phrase(pista(en(yaima, 3)), Ws), frase(Ws, T) ), Ts),
    Ts == ["Yaima se sienta en el tercer sillón.",
           "Yaima se sienta en el sillón 3.",
           "Quien se sienta en el tercer sillón es Yaima.",
           "Quien se sienta en el sillón 3 es Yaima."],
    texto_pista(extremo(odalys), E),
    E == "Odalys se sienta en uno de los sillones de los extremos.",
    pista_de_texto("quien es de PINAR DEL RIO juega domino", P),
    P == mismo(pinar, domino).

:- end_tests(lenguaje).

%   ------------------------------------------------------------------

:- begin_tests(generador).

test(solucion_unica_y_correcta, [forall((semillas(Ss), member(S, Ss)))]) :-
    generado(S, [tamano(4), categorias(3)], acertijo(_, Cats, Pistas, Sol)),
    solucion_unica(Cats, Pistas, Unica),
    msort(Unica, U), msort(Sol, U).

%   Irredundancia: si se quita cualquier pista, deja de haber una única
%   solución.
test(irredundante, [forall(member(S, [1, 2, 3]))]) :-
    generado(S, [tamano(4), categorias(3)], acertijo(_, Cats, Pistas, _)),
    forall(select(_, Pistas, Resto),
           num_soluciones(Cats, Resto, 2, 2)).

test(reproducible) :-
    generado(42, [tamano(5), categorias(4)], A1),
    generado(42, [tamano(5), categorias(4)], A2),
    A1 == A2.

test(dificultad_pedida, [forall(member(D, [facil, media, dificil]))]) :-
    generado(7, [tamano(4), categorias(3), dificultad(D)], A),
    dificultad(A, D).

test(tema_portal) :-
    cargar_tema(portal),
    generar([semilla(1), tamano(6), categorias(5), dificultad(media)],
            acertijo(portal, Cats, Pistas, Sol)),
    solucion_unica(Cats, Pistas, U),
    msort(U, X), msort(Sol, X),
    cargar_tema(laboratorio).

test(tema_barrio) :-
    cargar_tema(barrio),
    generar([semilla(1), tamano(5), categorias(5)], acertijo(barrio, Cats, Pistas, _)),
    length(Cats, 5),
    solucion_unica(Cats, Pistas, _).

:- end_tests(generador).

%   ------------------------------------------------------------------

:- begin_tests(razonador).

%   Corrección: el razonador nunca descarta la posición verdadera de un
%   valor, y cuando termina llega a la misma solución que CLP(FD).
test(nunca_descarta_la_verdad, [forall((semillas(Ss), member(S, Ss)))]) :-
    generado(S, [tamano(5), categorias(4)], acertijo(_, Cats, Pistas, Sol)),
    razonar(Cats, Pistas, Pasos, Resultado),
    forall(( member(paso(_, _, Cambios), Pasos), member(quitar(V, Ps), Cambios) ),
           ( memberchk(V-P, Sol), \+ memberchk(P, Ps) )),
    (   Resultado = resuelto(R)
    ->  msort(R, X), msort(Sol, X)
    ;   Resultado = bloqueado(_)
    ).

test(hipotesis_en_dificiles) :-
    generado(7, [tamano(5), categorias(4), dificultad(dificil)],
             acertijo(_, Cats, Pistas, _)),
    razonar(Cats, Pistas, Pasos, resuelto(_)),
    once(member(paso(3, hipotesis(_, _, _, _), _), Pasos)).

test(facil_sin_relaciones) :-
    cats_ejemplo(Cats),
    nivel_acertijo(acertijo(_, Cats, [en(ana, 1), en(luis, 2), mismo(ana, cafe),
                                      en(te, 2)], _), 1).

:- end_tests(razonador).

%   ------------------------------------------------------------------

:- begin_tests(lector).

%   Lo que escribe salida.pl lo vuelve a leer lector.pl.
test(texto_ida_y_vuelta, [forall(member(S, [1, 2, 3]))]) :-
    generado(S, [tamano(4), categorias(4)], A),
    A = acertijo(_, Cats, Pistas, _),
    elegir_pregunta(A, Pregunta),
    with_output_to(string(Texto), escribir_acertijo(A, Pregunta)),
    texto_acertijo(Texto, [], acertijo(Tema, Cats2, Pistas2, _), Pregunta2),
    Tema == laboratorio,
    Cats2 == Cats,
    Pregunta2 == Pregunta,
    maplist(canonica, Pistas, C1),
    maplist(canonica, Pistas2, C2),
    C1 == C2.

%   Con --solucion y --explicacion la salida tiene más líneas numeradas
%   (los pasos del razonamiento): no deben leerse como pistas.
test(ignora_solucion_y_razonamiento) :-
    generado(3, [tamano(4), categorias(3)], A),
    A = acertijo(_, Cats, Pistas, Sol),
    elegir_pregunta(A, Pregunta),
    with_output_to(string(Texto),
                   ( escribir_acertijo(A, Pregunta),
                     escribir_solucion(A, Sol, Pregunta),
                     escribir_explicacion(Cats, Pistas) )),
    texto_acertijo(Texto, [], acertijo(_, _, Pistas2, _), _),
    Pistas2 == Pistas.

test(detecta_tema) :-
    Texto = "Nombre: Rosa, Tomás.\nMascota: perro, gato.\n1. Rosa tiene un gato.\n",
    texto_acertijo(Texto, [], acertijo(Tema, Cats, Pistas, _), ninguna),
    Tema == barrio,
    Cats == [nombre-[rosa, tomas], mascota-[perro, gato]],
    Pistas == [mismo(rosa, gato)].

test(valor_ajeno, [throws(error(enigma(valor_ajeno(_)), _))]) :-
    Texto = "Nombre: Ana, Luis.\nBebida: café, té.\n1. Marta toma café.\n",
    texto_acertijo(Texto, [], _, _).

:- end_tests(lector).

%   ------------------------------------------------------------------

:- begin_tests(html).

exportar_ejemplo(Partes, Html) :-
    generado(5, [tamano(4), categorias(3)], A),
    A = acertijo(_, Cats, Pistas, Sol),
    elegir_pregunta(A, Pregunta),
    enunciado(A, Pregunta, E),
    tabla_solucion(Cats, Sol, Enc, Filas),
    respuesta(Cats, Sol, Pregunta, R),
    explicacion(Cats, Pistas, Lineas, Resumen),
    include(pedida(Partes),
            [ dificultad(media), solucion(Enc, Filas, R),
              explicacion(Lineas, Resumen) ],
            Incluidas),
    tmp_file_stream(text, Archivo, F0), close(F0),
    exportar_html(Archivo, documento(E, Incluidas)),
    read_file_to_string(Archivo, Html, [encoding(utf8)]),
    delete_file(Archivo).

contiene(Texto, Sub) :- once(sub_string(Texto, _, _, _, Sub)).

pedida(Partes, P) :- functor(P, N, _), memberchk(N, Partes).

contar(Sub, Texto, N) :-
    aggregate_all(count, sub_string(Texto, _, _, _, Sub), N).

test(enunciado_completo) :-
    generado(5, [tamano(4), categorias(3)], acertijo(_, _, Pistas, _)),
    exportar_ejemplo([], Html),
    length(Pistas, NP),
    contiene(Html, "<title>El laboratorio</title>"),
    contiene(Html, "Tabla de trabajo"),
    contar("<li>", Html, NP),
    \+ contiene(Html, "Solución").

test(con_solucion_y_razonamiento) :-
    exportar_ejemplo([solucion, explicacion], Html),
    contiene(Html, "Solución"),
    contiene(Html, "Respuesta: "),
    contiene(Html, "Razonamiento paso a paso").

test(escapa_html) :-
    phrase(html(li("a < b & c")), Ts),
    with_output_to(string(S), print_html(Ts)),
    contiene(S, "a &lt; b &amp; c").

:- end_tests(html).
