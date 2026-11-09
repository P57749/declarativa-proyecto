# Propuesta de Proyecto — Programación Declarativa

**Estudiante:** Raciel Pupo Santos
**Lenguaje:** Prolog (SWI-Prolog)
**Fecha de entrega:** 11 de diciembre (semana 15)

---

## Título

**HorarioLP: Generador de horarios académicos mediante programación lógica con restricciones**

## Descripción

Cada semestre, la facultad debe construir el horario de clases: asignar a cada
asignatura un turno, un día, un local y un profesor, sin que existan choques y
respetando las preferencias y limitaciones de cada parte. Es un problema
combinatorio clásico (NP-difícil) que resulta muy tedioso de resolver a mano.

El proyecto consiste en un sistema en Prolog que **describe** el problema (qué
es un horario válido) en lugar de **programar** cómo construirlo. El usuario
escribe los datos y las reglas en un pequeño lenguaje en español, por ejemplo:

```
asignatura "Programación Declarativa" para grupo C311 con 2 conferencias y 1 clase práctica.
profesor "Ana López" imparte "Programación Declarativa".
profesor "Ana López" no puede los lunes.
local "Aula 3" tiene capacidad 40.
evitar huecos para el grupo C311.
```

y el sistema genera un horario válido (u óptimo según los criterios definidos),
o explica qué restricciones hacen imposible encontrar uno.

## Objetivos

1. Modelar el problema de confección de horarios de forma declarativa.
2. Resolverlo con **CLP(FD)** (programación lógica con restricciones sobre
   dominios finitos).
3. Permitir especificar el problema mediante un lenguaje propio analizado con
   **DCG** (gramáticas de cláusulas definidas).
4. Distinguir entre restricciones **duras** (obligatorias) y **blandas**
   (preferencias) y optimizar estas últimas.
5. Explicar los casos sin solución, indicando el conjunto de restricciones en
   conflicto.

## Conceptos de programación declarativa que se demuestran

| Concepto | Dónde se aplica |
|---|---|
| Hechos y reglas, base de conocimiento | Representación de asignaturas, grupos, profesores, locales |
| Unificación y backtracking | Búsqueda de asignaciones y consultas sobre el horario |
| Recursión y procesamiento de listas | Construcción y recorrido de las sesiones |
| CLP(FD): `all_different`, `#\=`, `global_cardinality`, `labeling` | Restricciones de no solapamiento, capacidad, disponibilidad |
| Optimización declarativa (`labeling([min(Costo)])`) | Minimizar huecos y violaciones de preferencias |
| DCG (gramáticas) | Analizador del lenguaje de especificación en español |
| Metaprogramación (`assert`, `call`, meta-predicados) | Carga dinámica de la especificación y reglas genéricas |
| Negación por fallo | Detección y explicación de conflictos |

## Funcionalidades

**Alcance mínimo (garantizado):**

- Base de conocimiento con asignaturas, grupos, profesores, locales y turnos.
- Restricciones duras:
  - un profesor no puede estar en dos lugares a la vez;
  - un grupo no puede tener dos clases a la vez;
  - un local no puede usarse dos veces en el mismo turno;
  - la capacidad del local debe ser suficiente para el grupo;
  - disponibilidad de los profesores.
- Generación del horario y su visualización como tabla en consola.
- Consultas sobre el horario generado (¿qué clases tiene el grupo X el martes?,
  ¿qué locales están libres el jueves en el tercer turno?).

**Alcance extendido:**

- Lenguaje de especificación en español analizado con DCG.
- Restricciones blandas con pesos (evitar huecos, preferencia de turnos,
  no más de N turnos seguidos) y optimización.
- Explicación de infactibilidad (subconjunto mínimo de restricciones en
  conflicto).
- Exportación del horario a HTML.

## Arquitectura

```
especificación (.hor)  ──►  parser (DCG)  ──►  base de conocimiento
                                                      │
                                                      ▼
                                   modelo CLP(FD): variables y restricciones
                                                      │
                                                      ▼
                                       búsqueda / optimización (labeling)
                                                      │
                                                      ▼
                         horario  ──►  consultas · tabla en consola · HTML
```

Módulos previstos: `parser.pl`, `modelo.pl`, `restricciones.pl`,
`optimizacion.pl`, `explicacion.pl`, `consultas.pl`, `salida.pl`, más un
conjunto de ejemplos y pruebas unitarias (`plunit`).

## Cronograma

| Semana | Actividad |
|---|---|
| 10 (9–15 nov) | Aprobación de la propuesta. Base de conocimiento y modelo de datos. |
| 11 (16–22 nov) | Restricciones duras con CLP(FD) y generación del horario. |
| 12 (23–29 nov) | Visualización y consultas. Lenguaje de especificación (DCG). |
| 13 (30 nov–6 dic) | Restricciones blandas, optimización y explicación de conflictos. |
| 14–15 (7–11 dic) | Pruebas, documentación, ejemplos y preparación de la exposición. |

## Por qué este proyecto

- Es un problema real y cercano (el propio horario de la carrera).
- Muestra la ventaja central del paradigma: se describe **qué** es una solución
  y el motor de inferencia se encarga de **cómo** encontrarla.
- Combina varias técnicas del curso (lógica, recursión, gramáticas,
  restricciones) en una sola aplicación coherente.
