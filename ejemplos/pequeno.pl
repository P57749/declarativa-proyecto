% Ejemplo mínimo: un grupo, dos asignaturas, dos locales.
%
% Ejecutar con:   ./horariolp ejemplos/pequeno.pl

dias([lunes, martes, miercoles]).
turnos(['8:00', '9:30', '11:00']).

grupo(c111, 20).

local(aula1, 30, aula).
local(lab1,  20, laboratorio).

asignatura(md, "Matemática Discreta").
asignatura(p1, "Programación I").

necesita(md, c111, conferencia,    2).
necesita(md, c111, clase_practica, 1).
necesita(p1, c111, conferencia,    2).
necesita(p1, c111, laboratorio,    2).

profesor(rosa,  "Rosa Álvarez").
profesor(tomas, "Tomás Ruiz").

imparte(rosa,  md, _, _).                 % Rosa da todo Matemática Discreta
imparte(tomas, p1, _, _).                 % Tomás da todo Programación I

no_disponible(rosa, lunes, _).
