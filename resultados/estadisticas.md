# Estadísticas de la generación

Tema `laboratorio`, 30 acertijos por tamaño, semilla 2026. Generado con `swipl pruebas/estadisticas.pl 30 2026`.

## Pistas en cada fase (pesos de dificultad media)

| Tamaño | Pistas verdaderas | Al ser única | Tras minimizar (mín.–máx.) | Tiempo medio | Tiempo máximo |
|---|---:|---:|---:|---:|---:|
| 4 × 3 | 363 | 14,7 | 8,0 (6–9) | 0,09 s | 0,15 s |
| 5 × 4 | 1012 | 30,2 | 13,9 (12–16) | 0,37 s | 0,61 s |
| 6 × 5 | 2280 | 48,6 | 21,1 (18–24) | 1,22 s | 1,95 s |

Tamaño = posiciones × categorías. El tiempo es el de generar y minimizar, sin clasificar la dificultad.

## Dificultad que asigna el razonador (pesos de dificultad media)

| Tamaño | Fácil | Media | Difícil | Experto |
|---|---:|---:|---:|---:|
| 4 × 3 | 0 | 11 | 19 | 0 |
| 5 × 4 | 0 | 12 | 18 | 0 |
| 6 × 5 | 0 | 5 | 25 | 0 |

## Un solo intento acierta la dificultad pedida

| Tamaño | Fácil | Media | Difícil |
|---|---:|---:|---:|
| 4 × 3 | 30 % | 37 % | 73 % |
| 5 × 4 | 37 % | 27 % | 83 % |
| 6 × 5 | 13 % | 23 % | 97 % |

El generador repite hasta 30 intentos, así que un porcentaje bajo solo significa que tarda más.
