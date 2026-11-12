:- encoding(utf8).

/*  Temas: el vocabulario con el que se escriben los acertijos.

    Un tema es un archivo de hechos en temas/ que describe el escenario
    (estudiantes en computadoras, vecinos en casas...), las categorías y,
    para cada valor, cómo se nombra en español:

        valor(Categoria, Id, Corto, Sujeto, Predicado).
        valor(lenguaje, prolog, "Prolog", "quien programa en Prolog",
              "programa en Prolog").

    Sujeto se usa al principio de una pista ("Quien programa en Prolog
    ...") y Predicado al final ("... programa en Prolog").
*/

:- module(tema,
          [ cargar_tema/1,           % +Nombre
            tema_actual/1,           % -Nombre
            temas_disponibles/1,     % -Nombres
            titulo/1,
            personas/1,
            escenario/1,
            lugar/3,                 % ?Singular, ?Plural, ?Genero
            en_lugar/1,
            categoria/3,             % ?Id, ?Etiqueta, ?ConArticulo
            valor/5,                 % ?Cat, ?Id, ?Corto, ?Sujeto, ?Predicado
            lexico/4,                % ?Id, ?Cat, ?PalabrasSujeto, ?PalabrasPredicado
            palabras_en_lugar/1,     % -Palabras
            categoria_de/2,          % ?Valor, ?Categoria
            corto/2                  % ?Valor, ?Corto
          ]).

:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(texto).

:- dynamic
    tema_actual/1,
    titulo/1,
    personas/1,
    escenario/1,
    lugar/3,
    en_lugar/1,
    categoria/3,
    valor/5,
    lexico/4,
    palabras_en_lugar/1,
    dir_temas/1.

:- prolog_load_context(directory, Src),
   file_directory_name(Src, Raiz),
   directory_file_path(Raiz, temas, Dir),
   assertz(dir_temas(Dir)).

predicado_tema(titulo/1).
predicado_tema(personas/1).
predicado_tema(escenario/1).
predicado_tema(lugar/3).
predicado_tema(en_lugar/1).
predicado_tema(categoria/3).
predicado_tema(valor/5).

%!  temas_disponibles(-Nombres) is det.
temas_disponibles(Nombres) :-
    dir_temas(Dir),
    directory_files(Dir, Archivos),
    findall(N,
            ( member(A, Archivos),
              file_name_extension(N, pl, A),
              N \== '' ),
            Ns),
    msort(Ns, Nombres).

%!  cargar_tema(+Nombre) is det.
%   Nombre es el nombre de un archivo de temas/ (sin extensión) o la ruta
%   de un archivo de tema.
cargar_tema(Nombre) :-
    ruta_tema(Nombre, Ruta),
    limpiar,
    setup_call_cleanup(
        open(Ruta, read, Flujo, [encoding(utf8)]),
        leer_clausulas(Flujo),
        close(Flujo)),
    file_base_name(Ruta, Base),
    file_name_extension(Id, _, Base),
    assertz(tema_actual(Id)),
    validar_tema,
    construir_lexico.

ruta_tema(Nombre, Ruta) :-
    dir_temas(Dir),
    format(atom(Candidata), "~w/~w.pl", [Dir, Nombre]),
    (   exists_file(Candidata)
    ->  Ruta = Candidata
    ;   exists_file(Nombre)
    ->  Ruta = Nombre
    ;   throw(error(enigma(tema_desconocido(Nombre)), _))
    ).

limpiar :-
    retractall(tema_actual(_)),
    forall(predicado_tema(N/A),
           ( functor(C, N, A), retractall(C) )),
    retractall(lexico(_, _, _, _)),
    retractall(palabras_en_lugar(_)),
    olvidar_formas.

leer_clausulas(Flujo) :-
    read_term(Flujo, C, []),
    (   C == end_of_file
    ->  true
    ;   functor(C, N, A),
        (   predicado_tema(N/A)
        ->  assertz(C)
        ;   throw(error(enigma(clausula_desconocida(C)), _))
        ),
        leer_clausulas(Flujo)
    ).

validar_tema :-
    forall(member(P, [titulo(_), personas(_), escenario(_), lugar(_, _, _),
                      en_lugar(_)]),
           (   call(P) -> true
           ;   throw(error(enigma(falta_en_tema(P)), _))
           )),
    findall(Id, valor(_, Id, _, _, _), Ids),
    (   msort(Ids, Ord), sort(Ids, Ord)
    ->  true
    ;   throw(error(enigma(valores_repetidos), _))
    ),
    forall(valor(C, Id, _, _, _),
           (   categoria(C, _, _) -> true
           ;   throw(error(enigma(categoria_desconocida(C, Id)), _))
           )).

%   Prepara las palabras normalizadas de cada valor para la gramática y
%   registra sus formas originales para poder escribirlas después.
construir_lexico :-
    forall(valor(C, Id, Corto, Suj, Pred),
           ( palabras(Suj, PS),
             palabras(Pred, PP),
             assertz(lexico(Id, C, PS, PP)),
             maplist(registrar_formas, [Corto, Suj, Pred]) )),
    en_lugar(EL),
    palabras(EL, PEL),
    assertz(palabras_en_lugar(PEL)),
    lugar(S, P, _),
    maplist(registrar_formas, [S, P]).

%!  categoria_de(?Valor, ?Categoria) is nondet.
categoria_de(V, C) :- valor(C, V, _, _, _).

%!  corto(?Valor, ?Corto) is nondet.
corto(V, Corto) :- valor(_, V, Corto, _, _).
