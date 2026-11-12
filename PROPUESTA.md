# Propuesta de Proyecto — Programación Declarativa

**Estudiante:** Raciel Pupo Santos
**Lenguaje:** Prolog (SWI-Prolog)
**Fecha de entrega:** 11 de diciembre (semana 15)

---

## Título

**EnigmaLP: generador de acertijos lógicos con solución única**

## Descripción

Los acertijos de tipo "Einstein" (o "de la cebra") presentan un grupo de
personas en posiciones consecutivas y una serie de pistas como:

> Ana programa en Prolog.
> Quien toma café está justo a la izquierda de quien programa en Haskell.
> Luis no usa la primera computadora.

A partir de las pistas hay que deducir qué atributos corresponden a cada
posición. Lo habitual es escribir programas que **resuelven** estos acertijos;
este proyecto los **genera**: construye acertijos nuevos, en español, que
tienen **una única solución** y un número **mínimo** de pistas, y estima su
dificultad. Además, el mismo sistema puede leer un acertijo escrito en español,
resolverlo y **explicar paso a paso** el razonamiento que lleva a la solución.

## Objetivos

1. Definir el significado de cada tipo de pista una sola vez y usar esa misma
   definición para **comprobar**, **generar** y **resolver**.
2. Generar acertijos con solución única y conjunto de pistas irredundante
   (si se quita cualquier pista, deja de haber una única solución).
3. Traducir las pistas a español y el español a pistas con **una única
   gramática DCG** usada en ambos sentidos.
4. Resolver los acertijos como lo haría una persona, con reglas de deducción
   de distinta dificultad, y producir una explicación legible.
5. Clasificar los acertijos por dificultad (fácil, media, difícil) y permitir
   generar uno del nivel pedido.

## Funcionamiento

```
             tema (vocabulario)                   texto en español
                    │                                   │
                    ▼                                   ▼
   solución aleatoria ──► pistas verdaderas      analizador (DCG)
                                │                       │
                                ▼                       ▼
            añadir pistas hasta que la solución sea única (CLP(FD))
                                │
                                ▼
          eliminar pistas redundantes ──► acertijo mínimo
                                │
                ┌───────────────┼────────────────┐
                ▼               ▼                ▼
        texto en español   razonador humano   solución
            (DCG)          (explicación y
                            dificultad)
```

1. **Solución oculta:** se elige al azar una asignación de valores a
   posiciones (una permutación por categoría).
2. **Pistas candidatas:** se enumeran todas las pistas posibles y se filtran
   las que son verdaderas en la solución (generar y comprobar).
3. **Unicidad:** se añaden pistas al azar hasta que el resolutor CLP(FD)
   encuentra exactamente una solución.
4. **Minimización:** se intenta quitar cada pista; si la solución sigue siendo
   única, la pista sobraba y se elimina.
5. **Dificultad:** un razonador que imita a una persona intenta resolver el
   acertijo con reglas de nivel creciente. El nivel más alto necesario
   determina la dificultad.

## Tipos de pistas

| Pista | Ejemplo en español |
|---|---|
| `mismo(A, B)` | Ana programa en Prolog. |
| `distinto(A, B)` | Ana no toma café. |
| `en(A, P)` / `no_en(A, P)` | Luis (no) usa la primera computadora. |
| `extremo(A)` | Marta usa una de las computadoras de los extremos. |
| `izquierda(A, B)` | Quien toma té está justo a la izquierda de Luis. |
| `antes(A, B)` | Ana está en algún lugar a la izquierda de quien toma café. |
| `vecinos(A, B)` / `no_vecinos(A, B)` | Ana (no) está al lado de quien programa en C. |

## Razonamiento explicado

| Nivel | Reglas | Ejemplo de explicación |
|---|---|---|
| Fácil | Pistas directas, eliminación en filas y columnas | "Por la pista 3, Luis no usa la computadora 1." |
| Media | Propagación de pistas relacionales | "Por la pista 5, quien toma té no puede estar en la computadora 4, porque a su derecha no puede haber nadie que programe en C." |
| Difícil | Razonamiento por reducción al absurdo | "Si Ana usara la computadora 2, entonces… contradicción. Por tanto, Ana no usa la computadora 2." |

## Conceptos de programación declarativa que se demuestran

| Concepto | Dónde se aplica |
|---|---|
| Relaciones reversibles | Un mismo predicado comprueba, genera y restringe pistas |
| Generar y comprobar, backtracking | Enumeración de pistas verdaderas |
| CLP(FD) | Comprobación de solución única y resolución |
| DCG bidireccional | Pistas ↔ español con la misma gramática |
| Metaprogramación | Reglas de deducción como datos, registro de la explicación |
| Recursión y listas, conjuntos ordenados | Razonador, dominios de posibilidades |
| Negación por fallo | Minimización (una pista sobra si *no* hay otra solución sin ella) |

## Alcance

**Mínimo (garantizado):**

- Generación de acertijos con solución única y pistas irredundantes.
- Resolución con CLP(FD).
- Pistas en español (generación) mediante DCG.
- Al menos dos temas (vocabularios) distintos.
- Pruebas unitarias.

**Extendido:**

- Análisis de acertijos escritos en español (la misma DCG en sentido inverso).
- Razonador con explicación paso a paso y clasificación por dificultad.
- Generación de acertijos de una dificultad pedida.
- Exportación del acertijo para imprimir (HTML).

## Cronograma

| Semana | Actividad |
|---|---|
| 11 (12–15 nov) | Aprobación. Representación, significado de las pistas, resolutor CLP(FD). |
| 12 (16–22 nov) | Generador: unicidad y minimización. Gramática DCG y temas. |
| 13 (23–29 nov) | Razonador con explicaciones y clasificación por dificultad. |
| 14 (30 nov–6 dic) | Lectura de acertijos en español, exportación y pruebas. |
| 15 (7–11 dic) | Documentación, ejemplos y preparación de la exposición. |
