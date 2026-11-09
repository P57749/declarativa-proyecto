% Ejemplo sin solución: la profesora Rosa sólo puede los lunes por la
% mañana (2 turnos), pero tiene que dar 3 clases.
%
% Ejecutar con:   ./horariolp ejemplos/imposible.pl

grupo(c111, 20).

local(aula1, 30, aula).

asignatura(md, "Matemática Discreta").

necesita(md, c111, conferencia,    2).
necesita(md, c111, clase_practica, 1).

profesor(rosa, "Rosa Álvarez").

imparte(rosa, md, _, _).

no_disponible(rosa, Dia, _) :- Dia \== lunes.
no_disponible(rosa, lunes, T) :- T > 2.
