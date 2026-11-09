% Ejemplo: tercer año de Ciencias de la Computación, primer semestre.
%
% Ejecutar con:   ./horariolp ejemplos/facultad.pl

% ---- Reglas generales -------------------------------------------------
max_clases_dia(4).          % ningún grupo tiene más de 4 turnos de clase al día

% ---- Grupos: grupo(Id, Estudiantes) -----------------------------------
grupo(c311, 30).
grupo(c312, 28).
grupo(c313, 24).

% ---- Locales: local(Id, Capacidad, Tipo) -------------------------------
local(aula1, 40, aula).
local(aula2, 35, aula).
local(aula3, 30, aula).
local(lab1,  25, laboratorio).
local(lab2,  32, laboratorio).

% ---- Asignaturas -------------------------------------------------------
asignatura(pd,  "Programación Declarativa").
asignatura(so,  "Sistemas Operativos").
asignatura(bd,  "Bases de Datos II").
asignatura(ia,  "Inteligencia Artificial").
asignatura(est, "Estadística").

% ---- Plan de clases: necesita(Asignatura, Grupo, Tipo, Cantidad) --------
% Todas las asignaturas tienen el mismo plan para los tres grupos, así que
% se escribe una vez por grupo.
necesita(pd,  G, conferencia,    2) :- grupo(G, _).
necesita(pd,  G, laboratorio,    1) :- grupo(G, _).
necesita(so,  G, conferencia,    2) :- grupo(G, _).
necesita(so,  G, clase_practica, 1) :- grupo(G, _).
necesita(so,  G, laboratorio,    1) :- grupo(G, _).
necesita(bd,  G, conferencia,    1) :- grupo(G, _).
necesita(bd,  G, laboratorio,    2) :- grupo(G, _).
necesita(ia,  G, conferencia,    2) :- grupo(G, _).
necesita(ia,  G, clase_practica, 1) :- grupo(G, _).
necesita(est, G, conferencia,    1) :- grupo(G, _).
necesita(est, G, clase_practica, 2) :- grupo(G, _).

% ---- Profesores --------------------------------------------------------
profesor(ana,    "Ana López").
profesor(luis,   "Luis Fernández").
profesor(marta,  "Marta Díaz").
profesor(jorge,  "Jorge Pérez").
profesor(elena,  "Elena Rodríguez").
profesor(pablo,  "Pablo García").
profesor(sofia,  "Sofía Hernández").
profesor(raul,   "Raúl Martínez").

% ---- Quién imparte qué: imparte(Profesor, Asignatura, Grupo, Tipo) ------
% La variable anónima "_" significa "cualquier grupo".
imparte(ana,   pd,  _,    conferencia).
imparte(luis,  pd,  _,    laboratorio).
imparte(marta, so,  _,    conferencia).
imparte(jorge, so,  _,    clase_practica).
imparte(jorge, so,  _,    laboratorio).
imparte(elena, bd,  _,    conferencia).
imparte(luis,  bd,  c311, laboratorio).
imparte(raul,  bd,  _,    laboratorio).
imparte(pablo, ia,  _,    conferencia).
imparte(sofia, ia,  _,    clase_practica).
imparte(sofia, est, _,    conferencia).
imparte(raul,  est, _,    clase_practica).

% ---- Disponibilidad: no_disponible(Profesor, Dia, Turno) ---------------
no_disponible(ana,   lunes,   _).           % Ana no trabaja los lunes
no_disponible(marta, viernes, _).
no_disponible(pablo, _,       T) :- T >= 5. % Pablo solo por la mañana
no_disponible(elena, martes,  T) :- T =< 2.
no_disponible(raul,  miercoles, _).
