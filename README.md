# EnigmaLP

Generador de acertijos lógicos con solución única, en Prolog. Proyecto final
de la asignatura Programación Declarativa.

EnigmaLP **crea** acertijos de tipo "Einstein" en español, garantiza que
tienen una única solución y que ninguna pista sobra, y estima su dificultad.
También **lee** acertijos escritos en español, los resuelve y **explica el
razonamiento** paso a paso. La propuesta completa está en
[PROPUESTA.md](PROPUESTA.md).

```
EL LABORATORIO
==============

Cuatro estudiantes trabajan en cuatro computadoras colocadas en fila y
numeradas del 1 al 4, de izquierda a derecha. Cada uno tiene un nombre, un
lenguaje de programación favorito y una asignatura preferida distintos.

Nombre: Ana, Marta, Jorge, Pablo.
Lenguaje: Prolog, Haskell, Python, C.
Asignatura: Lógica, Álgebra, Redes, IA.

Pistas:
  1. Quien programa en Prolog está en algún lugar a la derecha de Marta.
  2. Quien programa en Haskell es Pablo.
  3. Marta usa la segunda computadora.
  ...

Razonamiento paso a paso:
   1. [fácil] Por la pista 3, Marta está en la computadora 2.
   2. [fácil] Como Marta está en la computadora 2, nadie más de su categoría
      puede estar allí: Ana, Jorge y Pablo no están en la computadora 2.
   ...
```

## Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) 9 o superior.

## Uso

```sh
# Generar un acertijo (opciones: todas son opcionales)
./enigma generar --tema laboratorio --tamano 4 --categorias 3 \
                 --dificultad media --semilla 7 --solucion --explicacion

# Guardar un acertijo y resolverlo después
./enigma generar --dificultad dificil > acertijo.txt
./enigma resolver acertijo.txt --explicacion

# Resolver un acertijo escrito a mano
./enigma resolver ejemplos/escrito_a_mano.txt --explicacion

# Página para imprimir (la solución y el razonamiento van en otra hoja)
./enigma generar --dificultad media --solucion --explicacion --html acertijo.html

# Ver los temas disponibles
./enigma temas
```

| Opción | Valores | Por defecto |
|---|---|---|
| `--tema` | `laboratorio`, `barrio`, `portal` | `laboratorio` |
| `--tamano` | número de posiciones, 3–6 | 4 |
| `--categorias` | número de categorías, 2–5 | 3 |
| `--dificultad` | `facil`, `media`, `dificil` | cualquiera |
| `--semilla` | entero (el mismo número da el mismo acertijo) | al azar |
| `--solucion` | muestra la solución y la respuesta | — |
| `--explicacion` | muestra el razonamiento paso a paso | — |
| `--html` | archivo donde guardar una página para imprimir | — |

La página HTML contiene el enunciado, la pregunta con espacio para la
respuesta y una tabla de trabajo para resolver con lápiz. Si se piden la
solución o el razonamiento, van en una hoja aparte al imprimir. Al resolver
un archivo, la página incluye siempre la solución. Hay un ejemplo en
`ejemplos/generado_dificil.html`.

`swipl enigma.pl` (sin argumentos) abre el modo interactivo:

```prolog
?- cargar_tema(laboratorio).
?- generar([tamano(4), dificultad(media), semilla(1)], A).
?- phrase(pista(P), [ana, programa, en, prolog]).        % texto -> pista
?- phrase(pista(izquierda(ana, cafe)), Palabras).        % pista -> texto
?- texto_pista_variado(antes(c, rust), T).
?- pistas_verdaderas([nombre-[ana,luis], bebida-[cafe,te]],
                     [ana-1, luis-2, cafe-2, te-1], Ps).
```

Pruebas:

```sh
swipl -g run_tests -t halt pruebas/pruebas.pl
```

## Cómo funciona

### Una sola definición para cada pista

El significado de cada pista se escribe **una vez**, en `significa/3`
(`src/pistas.pl`), como restricciones CLP(FD) sobre la posición de cada valor:

```prolog
significa(izquierda(A, B), S, _) :- pos(A, S, X), pos(B, S, Y), X + 1 #= Y.
significa(vecinos(A, B), S, _)   :- pos(A, S, X), pos(B, S, Y), abs(X - Y) #= 1.
```

Esa misma definición se usa para:

- **comprobar** una pista en una solución (con posiciones enteras);
- **generar** todas las pistas verdaderas de una solución (generar y
  comprobar);
- **resolver** el acertijo con CLP(FD) (con posiciones variables);
- **razonar** como una persona: el razonador comprueba qué posiciones
  siguen siendo compatibles con cada pista.

### Generación

1. Se inventa al azar una solución oculta.
2. Se calculan todas las pistas verdaderas en esa solución.
3. Se añaden pistas al azar, con pesos que dependen de la dificultad, hasta
   que el resolutor encuentra **exactamente una** solución.
4. Se quitan una a una las pistas que sobran (si sin ella la solución sigue
   siendo única). El resultado es **irredundante**.
5. Si se pidió una dificultad, se repite hasta que el razonador clasifica
   el acertijo en ese nivel.

### Gramática bidireccional

`src/lenguaje.pl` contiene una gramática DCG que se usa en los dos sentidos:
para escribir las pistas en español y para entender pistas escritas por una
persona. Admite varias redacciones de la misma pista ("A está justo a la
izquierda de B" / "B está justo a la derecha de A", "la tercera computadora"
/ "la computadora 3"), contrae "de el" en "del" y no distingue mayúsculas ni
tildes al leer.

### Exportación a HTML

`src/html.pl` describe la página con la DCG `html//1` de SWI-Prolog
(`library(http/html_write)`): se escribe un término que dice qué contiene la
página y la librería genera el HTML, escapando los caracteres especiales. El
contenido (frases, tablas, pasos del razonamiento) lo calcula `src/salida.pl`
una sola vez, así que la consola y la página dicen exactamente lo mismo.

### Razonador y dificultad

`src/razonador.pl` resuelve como lo haría una persona con lápiz y papel:
mantiene las posiciones posibles de cada valor y aplica siempre la regla más
sencilla que permita avanzar.

| Nivel | Reglas |
|---|---|
| Fácil | Pistas sobre una posición; un lugar ocupado no puede tener otro valor de la misma categoría; único lugar posible; pistas "mismo" y "distinto" |
| Media | Pistas espaciales: izquierda, antes, al lado, no al lado |
| Difícil | Reducción al absurdo: suponer una posición y llegar a una contradicción |
| Experto | No se puede resolver con las reglas anteriores |

La dificultad del acertijo es el nivel más alto que hizo falta.

## Temas

Un tema es un archivo de hechos en `temas/` con el escenario, las categorías
y la forma de nombrar cada valor en español:

```prolog
lugar(computadora, computadoras, f).
en_lugar("usa").
categoria(bebida, "Bebida", "una bebida preferida").
valor(bebida, cafe, "café", "quien toma café", "toma café").
```

Para añadir un tema nuevo basta con crear otro archivo con la misma
estructura; no hay que tocar el código.

| Tema | Escenario | Categorías |
|---|---|---|
| `laboratorio` | Estudiantes en las computadoras de un laboratorio | nombre, lenguaje, bebida, asignatura, sistema operativo |
| `barrio` | Vecinos en las casas de una calle | nombre, trabajo, mascota, deporte, auto |
| `portal` | Vecinos cubanos en los sillones de un portal | nombre, provincia, bebida, música, juego, comida |

El tema `portal` usa un lugar masculino ("Yaima se sienta en el tercer
sillón"), mientras que los otros dos usan lugares femeninos ("la tercera
computadora"). La gramática concuerda el artículo y el ordinal con el género
que declara el tema.

## Estructura

```
enigma.pl            punto de entrada (línea de comandos y modo interactivo)
enigma               script de ejecución
src/pistas.pl        significado de las pistas y pistas posibles
src/resolutor.pl     resolución y conteo de soluciones con CLP(FD)
src/generador.pl     generación, unicidad, minimización y dificultad
src/razonador.pl     razonamiento paso a paso y clasificación por dificultad
src/lenguaje.pl      gramática DCG bidireccional
src/lector.pl        lectura de acertijos escritos en español
src/salida.pl        contenido del enunciado, solución y explicación; salida en texto
src/html.pl          exportación a HTML para imprimir
src/tema.pl          carga de temas
src/texto.pl         normalización y división en palabras
temas/               vocabularios (laboratorio, barrio, portal)
ejemplos/            acertijos de ejemplo
pruebas/pruebas.pl   pruebas unitarias (plunit)
```
