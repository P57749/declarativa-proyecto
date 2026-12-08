# EnigmaLP: generación de acertijos lógicos con solución única

**Estudiante:** Raciel Pupo Santos
**Asignatura:** Programación Declarativa
**Lenguaje:** SWI-Prolog (probado con 9.0.4 y 11.0.2)

## 1. Introducción

Los acertijos de tipo "Einstein" presentan varias personas en posiciones
consecutivas, cada una con un valor distinto de varias categorías (nombre,
bebida, lenguaje favorito...), y una lista de pistas a partir de las cuales
se deduce qué valor corresponde a cada posición:

> 1. Ana no usa la primera computadora.
> 2. Quien toma té está justo a la derecha de Luis.
> 3. Quien usa Linux está al lado de Marta.

Resolver estos acertijos es un ejercicio clásico de programación lógica.
EnigmaLP aborda el problema inverso: **generarlos**. Un buen acertijo debe
cumplir dos condiciones:

- tener **exactamente una solución**;
- no tener **ninguna pista de sobra**.

Además, el sistema escribe las pistas en español, estima la dificultad del
acertijo y lo explica paso a paso como lo haría una persona. También puede
leer un acertijo escrito a mano, comprobar si está bien planteado y
resolverlo.

La primera propuesta para esta asignatura fue un generador de horarios con
CLP(FD). Como ya había varios proyectos parecidos, la profesora pidió una
idea distinta y se eligió esta. Algunas lecciones de aquella primera versión
aparecen en la sección 9.

## 2. El problema

Un acertijo tiene N posiciones (de 1 a N, de izquierda a derecha) y K
categorías, cada una con N valores. Una solución asigna a cada valor una
posición, de modo que los valores de una misma categoría ocupan posiciones
distintas: es decir, una permutación de 1..N por categoría.

Hay nueve tipos de pista:

| Pista | Significado | Ejemplo |
|---|---|---|
| `mismo(A, B)` | A y B están en la misma posición | Ana programa en Prolog. |
| `distinto(A, B)` | A y B están en posiciones distintas | Ana no toma café. |
| `en(A, P)` | A está en la posición P | Luis usa la primera computadora. |
| `no_en(A, P)` | A no está en la posición P | Luis no usa la computadora 3. |
| `extremo(A)` | A está en la primera o en la última posición | Marta usa una de las computadoras de los extremos. |
| `izquierda(A, B)` | A está justo a la izquierda de B | Quien toma té está justo a la izquierda de Luis. |
| `antes(A, B)` | A está en algún lugar a la izquierda de B | Ana está en algún lugar a la izquierda de quien toma café. |
| `vecinos(A, B)` | A y B están uno al lado del otro | Ana está al lado de quien programa en C. |
| `no_vecinos(A, B)` | A y B no están uno al lado del otro | Ana no está al lado de quien programa en C. |

## 3. Representación

### 3.1 Acertijos y asignaciones

Un acertijo es el término `acertijo(Tema, Categorias, Pistas, Solucion)`:

- `Categorias` es una lista `Categoria-Valores`, por ejemplo
  `[nombre-[ana, luis, marta], bebida-[cafe, te, jugo]]`.
- `Solucion` (y en general cualquier asignación) es una lista
  `Valor-Posicion`, por ejemplo `[ana-1, luis-2, ..., cafe-2, ...]`.

### 3.2 Una sola definición del significado de cada pista

El significado de cada tipo de pista se escribe **una sola vez**, en
`significa/3` (`src/pistas.pl`), como restricciones CLP(FD) sobre las
posiciones:

```prolog
significa(izquierda(A, B), S, _) :-      % A está justo a la izquierda de B
    pos(A, S, X), pos(B, S, Y),
    X + 1 #= Y.
significa(extremo(A), S, N) :-           % A está en la primera o la última
    pos(A, S, X),
    X #= 1 #\/ X #= N.
```

Como es una relación y no un procedimiento, la misma definición se usa de
cuatro maneras:

1. **Comprobar.** Si la asignación tiene posiciones enteras, una restricción
   CLP(FD) sobre enteros simplemente se cumple o falla.
   `verdadera/3` envuelve la llamada en una doble negación (`\+ \+`) para
   comprobar sin dejar ligaduras ni restricciones pendientes.
2. **Generar.** Las pistas verdaderas de una solución se obtienen por
   generar y comprobar (sección 4.1).
3. **Resolver.** Si las posiciones son variables de dominio finito,
   `significa/3` añade restricciones y CLP(FD) busca la solución
   (sección 4.2).
4. **Razonar.** El razonador paso a paso pregunta, con `verdadera/3`, qué
   posiciones siguen siendo compatibles con cada pista (sección 6).

Añadir un tipo de pista nuevo consiste en añadir una cláusula a
`significa/3` y otra a `pista_posible/3`, declararlo en `tipo_pista/1` con
sus pesos para el generador y escribir su redacción en la gramática. El
resolutor y el razonador lo aprovechan sin cambios.

### 3.3 Los temas como base de conocimiento

El vocabulario no está en el código. Cada tema es un archivo de hechos en
`temas/` que declara el escenario, el lugar y su género, las categorías y,
para cada valor, cómo se nombra como sujeto y como predicado:

```prolog
lugar('sillón', sillones, m).
en_lugar("se sienta en").
categoria(juego, "Juego", "un juego favorito").
valor(juego, papalote, "papalotes", "quien empina papalotes", "empina papalotes").
```

`src/tema.pl` lee el archivo con `read_term/3`, comprueba que cada cláusula
pertenece a un predicado conocido y que no hay valores repetidos, y la añade
con `assertz/1`. Después prepara el léxico: las palabras normalizadas de cada
sujeto y predicado para la gramática, y la forma original de cada palabra
para escribirla con tildes y mayúsculas.

Hay tres temas: estudiantes en las computadoras de un laboratorio, vecinos en
las casas de una calle y vecinos cubanos en los sillones de un portal. El
tercero se añadió sin cambiar ninguna línea del programa.

## 4. Generación

`src/generador.pl` construye un acertijo en cinco pasos.

### 4.1 Solución oculta y pistas verdaderas

Se eligen las categorías y N valores de cada una, y se inventa una
permutación aleatoria por categoría: esa es la solución oculta. Luego se
calculan todas las pistas verdaderas con el esquema de generar y comprobar:

```prolog
pistas_verdaderas(Cats, Sol, Pistas) :-
    ...
    findall(P,
            ( pista_posible(Cats, N, P),     % enumera por backtracking
              verdadera(P, Sol, N) ),        % filtra con significa/3
            Pistas).
```

Hay muchas: unas 363 en un acertijo de 4 posiciones y 3 categorías, y unas
2280 en uno de 6 × 5 (sección 8).

### 4.2 ¿Hay una única solución?

`src/resolutor.pl` crea una variable de posición en `1..N` para cada valor,
exige `all_distinct/1` dentro de cada categoría y añade cada pista con
`significa/3`. No hace falta contar todas las soluciones: basta con pedir
como máximo dos con `findnsols/4`. Si no hay ninguna, las pistas se
contradicen; si hay una, el acertijo está bien planteado; si hay dos, faltan
pistas.

### 4.3 Añadir pistas hasta la unicidad

Se añaden pistas al azar hasta que el resolutor encuentra exactamente una
solución. Primero se elige el tipo de pista según unos pesos que dependen de
la dificultad pedida (las pistas `en` facilitan el acertijo y las
espaciales lo complican) y después una pista de ese tipo al azar. Las pistas
simétricas (`mismo(a, b)` y `mismo(b, a)`) se comparan en forma canónica
para no repetirlas.

### 4.4 Quitar las pistas que sobran

Al añadir pistas al azar muchas acaban siendo innecesarias. Por eso se
recorre la lista y se intenta quitar cada una: si sin ella la solución sigue
siendo única, sobraba.

```prolog
quitar_sobrantes([P|Ps], Necesarias, Cats, Minimas) :-
    append(Necesarias, Ps, SinP),
    (   num_soluciones(Cats, SinP, 2, 1)
    ->  quitar_sobrantes(Ps, Necesarias, Cats, Minimas)    % P sobra
    ;   quitar_sobrantes(Ps, [P|Necesarias], Cats, Minimas)
    ).
```

**El resultado es irredundante.** Si una pista P se conserva es porque, sin
ella, el conjunto S formado por las pistas que quedaban en ese momento tenía
más de una solución. El conjunto final F es un subconjunto de S. Como quitar
restricciones nunca reduce el número de soluciones, F sin P tiene al menos
tantas soluciones como S sin P, es decir, más de una. Por tanto P sigue
siendo necesaria al final. Una prueba automática lo comprueba quitando cada
pista de varios acertijos generados.

Irredundante no significa mínimo: puede existir otro conjunto de pistas más
pequeño. Encontrarlo exigiría explorar subconjuntos, y no es necesario para
que el acertijo sea bueno.

### 4.5 Dificultad pedida

Si se pide una dificultad, el orden en que se intenta quitar las pistas
también depende de ella: para un acertijo difícil se intenta quitar primero
las pistas de posición, y para uno fácil, las espaciales. Después el
razonador (sección 6) clasifica el resultado, y si no es de la dificultad
pedida se vuelve a empezar, hasta 30 intentos.

## 5. Lenguaje

### 5.1 Una gramática en los dos sentidos

`src/lenguaje.pl` contiene una gramática DCG sobre listas de palabras:

```prolog
pista(mismo(A, B))     --> sujeto(A), predicado(B).
pista(izquierda(A, B)) --> sujeto(A), [esta, justo, a, la, izquierda], de(B).
pista(izquierda(B, A)) --> sujeto(A), [esta, justo, a, la, derecha], de(B).
```

La misma gramática genera y analiza:

```prolog
?- phrase(pista(mismo(ana, prolog)), W).
W = [ana, programa, en, prolog].

?- phrase(pista(P), [ana, programa, en, prolog]).
P = mismo(ana, prolog).
```

Para que funcione en los dos sentidos, cada no terminal toma las palabras de
un valor del léxico del tema (`lexico/4`) antes de consumirlas. Al analizar,
el backtracking prueba los valores del tema hasta encontrar el que encaja.

### 5.2 Detalles del español

- **Varias redacciones.** Una pista puede tener varias: "A está justo a la
  izquierda de B" y "B está justo a la derecha de A"; "la tercera
  computadora" y "la computadora 3"; "Ana usa la tercera computadora" y
  "Quien usa la tercera computadora es Ana". Al generar se elige una al
  azar.
- **Normalización.** Al leer, el texto se pasa a minúsculas y sin tildes,
  así que da igual escribir "Café" o "cafe". Al escribir, cada palabra
  recupera su forma original gracias a una tabla de formas.
- **Concordancia de género.** El tema declara el género del lugar, y la
  gramática concuerda el artículo y el ordinal: "la tercera computadora",
  pero "el tercer sillón".
- **Contracción.** Si el sujeto empieza por "el", "de el" se escribe "del".

### 5.3 Lectura de acertijos escritos

`src/lector.pl` lee un archivo de texto con líneas de categorías
("Bebida: café, té, jugo.") y pistas numeradas. Si no se indica el tema,
prueba con cada tema disponible hasta encontrar uno cuyo vocabulario encaje:
es otra vez backtracking, ahora sobre los temas. El formato coincide con el
que escribe el programa, de modo que un acertijo generado se puede guardar y
volver a leer.

## 6. Razonador paso a paso

CLP(FD) encuentra la solución, pero no explica cómo. `src/razonador.pl`
resuelve como una persona con lápiz y papel: guarda, para cada valor, el
conjunto de posiciones en las que todavía puede estar (un conjunto ordenado)
y lo va reduciendo. En cada momento aplica la regla más sencilla que
produzca algún cambio y anota un paso con el motivo.

| Nivel | Reglas |
|---|---|
| 1, fácil | Pistas de una sola posición; si un valor ya tiene posición, nadie más de su categoría puede ocuparla; si en una categoría solo un valor puede ir en una posición, va ahí; pistas `mismo` y `distinto` |
| 2, media | Pistas espaciales: `izquierda`, `antes`, `vecinos`, `no_vecinos` |
| 3, difícil | Reducción al absurdo: suponer que un valor está en una posición, aplicar las reglas de los niveles 1 y 2 y, si se llega a una contradicción, descartar esa posición |

La dificultad del acertijo es el nivel más alto que hizo falta. Si ni
siquiera la reducción al absurdo permite avanzar, el acertijo se clasifica
como "experto".

**Las reglas de pistas son genéricas.** No hay un caso por cada tipo de
pista. Una posición p de A se conserva si existe alguna posición q de B tal
que la pista se cumple con A en p y B en q, y eso se pregunta a
`verdadera/3`. Es la consistencia de arco de la propagación de
restricciones, hecha a mano para poder explicarla.

**Las reglas son correctas.** Cada regla de los niveles 1 y 2 solo descarta
posiciones que no pueden formar parte de ninguna solución compatible con las
pistas. La regla del nivel 3 solo descarta una posición si suponerla lleva,
con reglas correctas, a una contradicción. Por tanto la solución verdadera
nunca se descarta. Una prueba automática lo comprueba en ocho acertijos
generados: ningún paso descarta la posición verdadera de un valor, y cuando
el razonador termina llega a la misma solución que CLP(FD).

Ejemplo real de un paso difícil (`ejemplos/portal_dificil.txt`):

> Supongamos que Odalys estuviera en el sillón 3. Tras 19 deducciones, quien
> oye danzón no tendría ningún lugar posible, lo cual es imposible. Por
> tanto, Odalys no está en el sillón 3.

## 7. Salida y exportación a HTML

`src/salida.pl` separa el contenido de su presentación: unos predicados
calculan qué se dice (las frases del enunciado, la tabla de la solución, los
pasos del razonamiento) y otros lo escriben en la consola. `src/html.pl`
usa los mismos datos para generar una página para imprimir con la DCG
`html//1` de SWI-Prolog (`library(http/html_write)`): se describe la página
como un término y la biblioteca produce el HTML, escapando los caracteres
especiales. La página incluye una tabla de trabajo para resolver con lápiz y,
si se piden, la solución y el razonamiento en una hoja aparte.

## 8. Resultados

Las cifras salen de `pruebas/estadisticas.pl`, que genera 30 acertijos del
tema laboratorio por tamaño con una semilla fija. Los conteos son siempre
los mismos; los tiempos dependen de la máquina. El resultado completo está en
`resultados/estadisticas.md`.

**Pistas en cada fase** (pesos de dificultad media):

| Tamaño | Pistas verdaderas | Al ser única | Tras minimizar (mín.–máx.) | Tiempo medio |
|---|---:|---:|---:|---:|
| 4 × 3 | 363 | 14,7 | 8,0 (6–9) | 0,09 s |
| 5 × 4 | 1012 | 30,2 | 13,9 (12–16) | 0,37 s |
| 6 × 5 | 2280 | 48,6 | 21,1 (18–24) | 1,22 s |

La minimización quita aproximadamente la mitad de las pistas. Generar un
acertijo grande tarda poco más de un segundo.

**Dificultad asignada** (30 acertijos por tamaño, pesos de dificultad media):

| Tamaño | Fácil | Media | Difícil | Experto |
|---|---:|---:|---:|---:|
| 4 × 3 | 0 | 11 | 19 | 0 |
| 5 × 4 | 0 | 12 | 18 | 0 |
| 6 × 5 | 0 | 5 | 25 | 0 |

Ningún acertijo quedó sin resolver por el razonador: las tres reglas
bastaron siempre. Con los pesos de dificultad media la mayoría acaba siendo
difícil, porque basta un solo paso de reducción al absurdo para que el
acertijo entero se clasifique así.

**Un solo intento acierta la dificultad pedida:**

| Tamaño | Fácil | Media | Difícil |
|---|---:|---:|---:|
| 4 × 3 | 30 % | 37 % | 73 % |
| 5 × 4 | 37 % | 27 % | 83 % |
| 6 × 5 | 13 % | 23 % | 97 % |

Los acertijos fáciles son los más costosos de obtener en tamaños grandes:
con muchas pistas, es probable que alguna exija una deducción espacial. En
las pruebas realizadas (todos los tamaños y dificultades) el generador
siempre lo consiguió dentro de los 30 intentos. Con un 13 % de acierto por
intento, la probabilidad de fallar 30 veces seguidas en 6 × 5 es de
alrededor del 1,5 %; en ese caso el programa lo dice y sugiere otro tamaño.

## 9. Problemas encontrados y lo aprendido

1. **Las restricciones se pierden al copiar términos.** En la primera
   versión del proyecto (el generador de horarios), un experimento con
   lambdas de `yall` parecía resolver el problema al instante. En realidad
   la lambda copiaba sus variables libres y las restricciones se aplicaban a
   copias. Lo mismo ocurre con `findall/3`, `forall/2` y `assert/1`. Desde
   entonces las restricciones se añaden con `maplist/2` y predicados
   auxiliares, y para comprobar sin efectos se usa la doble negación de
   forma deliberada.
2. **Una restricción redundante puede ser decisiva.** En aquel generador de
   horarios la búsqueda no terminaba porque la restricción de locales
   propagaba poco. Una restricción redundante (en ninguna franja puede haber
   más clases que locales aptos, la condición de Hall) hizo que pasara de no
   terminar a resolverse en alrededor de un segundo.
3. **`string_lower/2` depende de la configuración regional.** Con la
   configuración C no convierte "Á" en "á", así que "Álgebra" no se
   normalizaba. Lo detectó una prueba unitaria; la solución fue tratar las
   mayúsculas acentuadas en la propia tabla de normalización.
4. **Una tabla de formas global tiene efectos inesperados.** Al registrar
   también las etiquetas de las categorías, la palabra "auto" se restauraba
   siempre como "Auto" y aparecían frases como "un Auto azul". Ahora solo se
   registran las palabras de los valores.
5. **Las opciones de la línea de comandos normalizaban las rutas.** Al
   añadir `--html`, el nombre del archivo se convertía a minúsculas y sin
   tildes. Ahora solo se normalizan las opciones cuyo valor es una palabra
   (tema y dificultad).
6. **Los pasos del razonamiento se leían como pistas.** Un acertijo guardado
   con `--explicacion` no se podía volver a leer, porque los pasos también
   están numerados. Lo detectó la prueba de la línea de comandos de la
   integración continua. Ahora el lector se detiene en la solución o en el
   razonamiento, y hay una prueba de regresión.
7. **El género masculino no estaba probado.** Los dos primeros temas usaban
   lugares femeninos. El tema del portal ("el tercer sillón") fue el primero
   en usar el masculino, y se añadieron pruebas de ida y vuelta para él.
8. **plunit avisa de los puntos de elección.** Varias pruebas "pasaban con
   punto de elección", señal de predicados que no eran deterministas
   (por ejemplo, `append/3` usado para separar el último elemento). Se
   corrigieron con `once/1`, y la integración continua falla si aparece
   algún aviso.

## 10. Pruebas

- **53 pruebas unitarias** con plunit en `pruebas/pruebas.pl`, agrupadas
  por módulo: texto, pistas, resolutor, lenguaje, generador, razonador,
  lector y HTML. Tardan unos 4 segundos.
- **Pruebas de propiedades**, además de casos concretos:
  - toda pista posible, en cada una de sus redacciones, se vuelve a leer como
    la misma pista (en los tres temas, incluido el lugar masculino);
  - el razonador nunca descarta la posición verdadera y coincide con CLP(FD);
  - las pistas generadas son irredundantes;
  - un acertijo escrito y vuelto a leer es exactamente el mismo, también con
    la solución y el razonamiento añadidos;
  - con la misma semilla se genera el mismo acertijo.
- **Integración continua** en GitHub Actions con la última versión estable
  de SWI-Prolog (11.0.2): pruebas unitarias, que fallan también si hay
  avisos, y una prueba de la línea de comandos con los tres temas y todos los
  ejemplos.
- **Estadísticas reproducibles** con `pruebas/estadisticas.pl` (sección 8).

El código tiene unas 2 100 líneas en `src/` y `enigma.pl`, unas 490 de
pruebas y estadísticas, y unas 160 de temas.

## 11. Relación con el temario

| Concepto | Dónde se usa |
|---|---|
| Hechos, reglas y unificación | Temas como archivos de hechos; acceso a las asignaciones por unificación |
| Relaciones reversibles | `significa/3` (comprobar, generar, resolver, razonar) y la gramática (escribir y leer) |
| Backtracking, generar y comprobar | Pistas verdaderas; análisis de frases; detección del tema; hipótesis del razonador |
| CLP(FD) | Unicidad y resolución: `ins`, `all_distinct`, `#=`, `#\/`, `labeling`, `findnsols` |
| Gramáticas DCG | Pistas en español en los dos sentidos; página HTML con `html//1` |
| Negación por fallo | `\+ \+` en `verdadera/3`; comprobaciones con `\+` |
| Metaprogramación | Lectura y validación de cláusulas de los temas; `call/N`; `=..` para construir pistas y celdas |
| Recursión, listas y conjuntos ordenados | Razonador (dominios con `ordsets`); minimización |
| Corte y control | `once/1` y `->` para que los predicados sean deterministas |

## 12. Limitaciones y trabajo futuro

- Solo hay disposiciones lineales. No hay mesas redondas ni rejillas.
- Los nueve tipos de pista no incluyen "entre", "a dos lugares de",
  disyunciones ("Ana o Luis toma café") ni pistas condicionales.
- La reducción al absurdo tiene un solo nivel. Un acertijo que exigiera
  hipótesis anidadas se clasificaría como "experto" (no apareció ninguno en
  las estadísticas).
- La dificultad tiene tres niveles y depende solo de la regla más difícil
  usada. Podría tener en cuenta también cuántos pasos difíciles hacen falta.
- La minimización da un conjunto irredundante, pero no necesariamente el más
  pequeño posible.
- Los acertijos fáciles de tamaño grande necesitan varios intentos.
- Cada pista es una sola frase en español. No hay pronombres ni frases que
  combinen varias pistas, ni otros idiomas.
- El tamaño máximo es 6, porque los temas tienen 6 valores por categoría.

## 13. Anexo: uso

```sh
swipl enigma.pl -- generar [--tema T] [--tamano N] [--categorias K]
                           [--dificultad facil|media|dificil] [--semilla S]
                           [--solucion] [--explicacion] [--html PAGINA.html]
swipl enigma.pl -- resolver ARCHIVO [--tema T] [--explicacion] [--html PAGINA.html]
swipl enigma.pl -- temas
swipl enigma.pl                                    modo interactivo
swipl -g run_tests -t halt pruebas/pruebas.pl      pruebas
swipl pruebas/estadisticas.pl [acertijos] [semilla]   estadísticas
```

Estructura: `pistas.pl` (significado de las pistas) → `resolutor.pl`
(CLP(FD)) → `generador.pl` (generación y minimización) → `razonador.pl`
(explicación y dificultad); `tema.pl` y `texto.pl` (vocabulario),
`lenguaje.pl` y `lector.pl` (español), `salida.pl` y `html.pl`
(presentación); `enigma.pl` es el punto de entrada.
