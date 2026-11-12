:- encoding(utf8).

/*  Exportación a HTML para imprimir.

    La página se describe con la DCG html//1 de SWI-Prolog
    (library(http/html_write)): se escribe un término que dice QUÉ contiene
    la página y la librería produce el HTML con el escapado correcto. Es la
    misma idea que la gramática de las pistas, aplicada a otro lenguaje.

    La página incluye el enunciado, una tabla de trabajo para resolver con
    lápiz y, si se pide, la solución y el razonamiento en una hoja aparte.
*/

:- module(html,
          [ exportar_html/2          % +Archivo, +Documento
          ]).

:- use_module(library(http/html_write)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(salida, [nombre_dificultad/2]).

%!  exportar_html(+Archivo, +Documento) is det.
%   Documento = documento(Enunciado, Partes) donde Enunciado viene de
%   salida:enunciado/3 y Partes es una lista que puede contener:
%     - dificultad(D)
%     - solucion(Encabezado, Filas, Respuesta)    (Respuesta: texto o ninguna)
%     - explicacion(Lineas, Resumen)
exportar_html(Archivo, Documento) :-
    Documento = documento(enunciado(Titulo, _, _, _, _), _),
    phrase(page([ meta([charset('UTF-8')]),
                  meta([name(viewport), content('width=device-width, initial-scale=1')]),
                  title(Titulo),
                  style(\estilo)
                ],
                \cuerpo(Documento)),
           Tokens),
    setup_call_cleanup(
        open(Archivo, write, Flujo, [encoding(utf8)]),
        print_html(Flujo, Tokens),
        close(Flujo)).

%   ------------------------------------------------------------------
%   Estructura de la página
%   ------------------------------------------------------------------

cuerpo(documento(Enunciado, Partes)) -->
    { Enunciado = enunciado(Titulo, Intro, Categorias, Frases, Pregunta) },
    html(main([ header([ h1(Titulo), \datos(Categorias, Frases, Partes) ]),
                p(class(intro), Intro),
                \categorias(Categorias),
                h2('Pistas'),
                ol(class(pistas), \pistas(Frases)),
                \pregunta(Pregunta),
                \tabla_trabajo(Categorias),
                \solucion(Partes),
                \explicacion(Partes)
              ])).

%   "4 posiciones · 3 categorías · 8 pistas · Dificultad: media"
datos(Categorias, Frases, Partes) -->
    { Categorias = [_-Vs|_],
      length(Vs, N),
      length(Categorias, K),
      length(Frases, NP),
      (   memberchk(dificultad(D), Partes),
          nombre_dificultad(D, ND)
      ->  format(string(Dif), " · Dificultad: ~w", [ND])
      ;   Dif = ""
      ),
      format(string(Texto), "~d posiciones · ~d categorías · ~d pistas~s",
             [N, K, NP, Dif]) },
    html(p(class(datos), Texto)).

categorias(Categorias) -->
    html(table(class(categorias),
               \filas_categorias(Categorias))).

filas_categorias([]) --> [].
filas_categorias([Etq-Cortos|Cs]) -->
    { atomic_list_concat(Cortos, ', ', Lista) },
    html(tr([th(Etq), td(Lista)])),
    filas_categorias(Cs).

pistas([]) --> [].
pistas([F|Fs]) -->
    html(li(F)),
    pistas(Fs).

pregunta(ninguna) --> !.
pregunta(Texto) -->
    html(div(class(pregunta),
             [ p([strong('Pregunta: '), Texto]),
               p(class(linea), 'Respuesta: ')
             ])).

%   ------------------------------------------------------------------
%   Tabla de trabajo: filas = valores, columnas = posiciones. Se marca
%   con una X lo que se descarta y con un círculo lo que se confirma.
%   ------------------------------------------------------------------

tabla_trabajo(Categorias) -->
    { Categorias = [_-Vs|_],
      length(Vs, N),
      numlist(1, N, Posiciones),
      Columnas is N + 1 },
    html(section(class(trabajo),
                 [ h2('Tabla de trabajo'),
                   p(class(nota),
                     'Marque con ✗ las posiciones descartadas y con ● la confirmada.'),
                   div(class(desplazable),
                       table(class(rejilla),
                             [ thead(tr([th('') | \encabezados(Posiciones)])),
                               tbody(\bloques(Categorias, Posiciones, Columnas))
                             ]))
                 ])).

encabezados([]) --> [].
encabezados([P|Ps]) -->
    html(th(P)),
    encabezados(Ps).

bloques([], _, _) --> [].
bloques([Etq-Cortos|Cs], Posiciones, Columnas) -->
    html(tr(class(categoria), th(colspan(Columnas), Etq))),
    filas_valores(Cortos, Posiciones),
    bloques(Cs, Posiciones, Columnas).

filas_valores([], _) --> [].
filas_valores([V|Vs], Posiciones) -->
    html(tr([th(V) | \celdas_vacias(Posiciones)])),
    filas_valores(Vs, Posiciones).

celdas_vacias([]) --> [].
celdas_vacias([_|Ps]) -->
    html(td('')),
    celdas_vacias(Ps).

%   ------------------------------------------------------------------
%   Solución y razonamiento (en hoja aparte al imprimir)
%   ------------------------------------------------------------------

solucion(Partes) -->
    { memberchk(solucion(Encabezado, Filas, Respuesta), Partes) },
    !,
    html(section(class(solucion),
                 [ h2('Solución'),
                   div(class(desplazable),
                       table(class(resultado),
                             [ thead(tr(\celdas(th, Encabezado))),
                               tbody(\filas_resultado(Filas))
                             ])),
                   \respuesta(Respuesta)
                 ])).
solucion(_) --> [].

filas_resultado([]) --> [].
filas_resultado([[Pos|Valores]|Fs]) -->
    html(tr([th(Pos) | \celdas(td, Valores)])),
    filas_resultado(Fs).

celdas(_, []) --> [].
celdas(Etiqueta, [X|Xs]) -->
    { Celda =.. [Etiqueta, X] },
    html(Celda),
    celdas(Etiqueta, Xs).

respuesta(ninguna) --> !.
respuesta(Texto) -->
    html(p(class(respuesta), [strong('Respuesta: '), Texto])).

explicacion(Partes) -->
    { memberchk(explicacion(Lineas, Resumen), Partes) },
    !,
    { (   Resumen = resuelto(NP, D)
      ->  nombre_dificultad(D, ND),
          format(string(Final), "Resuelto en ~d pasos. Dificultad: ~w.", [NP, ND])
      ;   Final = "Con estas reglas no se puede avanzar más (dificultad: experto)."
      ) },
    html(section(class(razonamiento),
                 [ h2('Razonamiento paso a paso'),
                   ol(\pasos(Lineas)),
                   p(class(resumen), Final)
                 ])).
explicacion(_) --> [].

pasos([]) --> [].
pasos([paso(_, Dif, Texto)|Ps]) -->
    { nombre_dificultad(Dif, Nombre) },
    html(li([span(class([nivel, Dif]), Nombre), ' ', Texto])),
    pasos(Ps).

%   ------------------------------------------------------------------
%   Estilo
%   ------------------------------------------------------------------

estilo -->
    { css(Lineas),
      atomic_list_concat(['\n'|Lineas], '\n', Texto) },
    [Texto, '\n'].

css([ ':root { --tinta: #1f2328; --suave: #59636e; --linea: #d0d7de;',
      ' --fondo: #ffffff; --resalte: #f6f8fa; }',
      '* { box-sizing: border-box; }',
      'body { margin: 0; background: var(--fondo); color: var(--tinta);',
      ' font: 16px/1.5 Georgia, "Times New Roman", serif; }',
      'main { max-width: 760px; margin: 0 auto; padding: 32px 16px 48px; }',
      'h1 { font-size: 2rem; margin: 0; letter-spacing: .02em; }',
      'h2 { font-size: 1.2rem; margin: 28px 0 8px;',
      ' border-bottom: 1px solid var(--linea); padding-bottom: 4px; }',
      'header { border-bottom: 3px double var(--tinta); padding-bottom: 8px; }',
      '.datos { margin: 4px 0 0; color: var(--suave);',
      ' font: 14px/1.4 system-ui, sans-serif; }',
      '.intro { font-style: italic; }',
      'table { border-collapse: collapse; }',
      '.categorias th { text-align: left; padding: 2px 16px 2px 0; }',
      '.categorias td { padding: 2px 0; }',
      '.pistas li { margin: 4px 0; }',
      '.pregunta { margin-top: 20px; padding: 12px 16px;',
      ' background: var(--resalte); border-left: 4px solid var(--tinta); }',
      '.pregunta p { margin: 0; }',
      '.pregunta .linea { margin-top: 12px; border-bottom: 1px solid var(--suave);',
      ' max-width: 360px; }',
      '.nota { color: var(--suave); font: 14px/1.4 system-ui, sans-serif; }',
      '.trabajo { break-inside: avoid; }',
      '.rejilla { font: 14px/1.2 system-ui, sans-serif; }',
      '.rejilla th, .rejilla td { border: 1px solid var(--linea); padding: 4px 8px; }',
      '.rejilla td { width: 40px; height: 28px; }',
      '.rejilla thead th { text-align: center; }',
      '.rejilla tbody th { text-align: left; font-weight: normal; min-width: 120px; }',
      '.rejilla tr.categoria th { background: var(--resalte); font-weight: bold; }',
      '.resultado th, .resultado td { border: 1px solid var(--linea);',
      ' padding: 4px 12px; text-align: left; }',
      '.resultado thead th { background: var(--resalte); }',
      '.solucion { break-before: page; page-break-before: always; }',
      '.respuesta { margin-top: 16px; }',
      '.razonamiento ol { padding-left: 32px; }',
      '.razonamiento li { margin: 6px 0; }',
      '.nivel { display: inline-block; min-width: 56px; padding: 0 6px;',
      ' border: 1px solid; border-radius: 4px; text-align: center;',
      ' font: 12px/1.6 system-ui, sans-serif; }',
      '.nivel.facil { color: #1a7f37; }',
      '.nivel.media { color: #9a6700; }',
      '.nivel.dificil { color: #cf222e; }',
      '.resumen { font-weight: bold; }',
      '.desplazable { max-width: 100%; overflow-x: auto; }',
      '@media (max-width: 480px) { .rejilla tbody th { min-width: 84px; }',
      ' .rejilla td { width: 32px; } .rejilla th, .rejilla td { padding: 4px 6px; } }',
      '@media print { main { padding: 0; } body { font-size: 12pt; } }'
    ]).
