% Tema: estudiantes en las computadoras de un laboratorio.

titulo("El laboratorio").
personas("estudiantes").
escenario("trabajan en ~w computadoras colocadas en fila y numeradas del 1 al ~w, de izquierda a derecha").
lugar(computadora, computadoras, f).
en_lugar("usa").

% categoria(Id, Etiqueta, ConArticulo)
categoria(nombre,     "Nombre",     "un nombre").
categoria(lenguaje,   "Lenguaje",   "un lenguaje de programación favorito").
categoria(bebida,     "Bebida",     "una bebida preferida").
categoria(asignatura, "Asignatura", "una asignatura preferida").
categoria(sistema,    "Sistema",    "un sistema operativo").

% valor(Categoria, Id, Corto, Sujeto, Predicado)
valor(nombre, ana,    "Ana",    "Ana",    "es Ana").
valor(nombre, luis,   "Luis",   "Luis",   "es Luis").
valor(nombre, marta,  "Marta",  "Marta",  "es Marta").
valor(nombre, jorge,  "Jorge",  "Jorge",  "es Jorge").
valor(nombre, elena,  "Elena",  "Elena",  "es Elena").
valor(nombre, pablo,  "Pablo",  "Pablo",  "es Pablo").

valor(lenguaje, prolog,  "Prolog",  "quien programa en Prolog",  "programa en Prolog").
valor(lenguaje, haskell, "Haskell", "quien programa en Haskell", "programa en Haskell").
valor(lenguaje, python,  "Python",  "quien programa en Python",  "programa en Python").
valor(lenguaje, c,       "C",       "quien programa en C",       "programa en C").
valor(lenguaje, java,    "Java",    "quien programa en Java",    "programa en Java").
valor(lenguaje, rust,    "Rust",    "quien programa en Rust",    "programa en Rust").

valor(bebida, cafe,     "café",     "quien toma café",     "toma café").
valor(bebida, te,       "té",       "quien toma té",       "toma té").
valor(bebida, jugo,     "jugo",     "quien toma jugo",     "toma jugo").
valor(bebida, agua,     "agua",     "quien toma agua",     "toma agua").
valor(bebida, refresco, "refresco", "quien toma refresco", "toma refresco").
valor(bebida, batido,   "batido",   "quien toma batido",   "toma batido").

valor(asignatura, logica,      "Lógica",      "quien prefiere Lógica",      "prefiere Lógica").
valor(asignatura, algebra,     "Álgebra",     "quien prefiere Álgebra",     "prefiere Álgebra").
valor(asignatura, compilacion, "Compilación", "quien prefiere Compilación", "prefiere Compilación").
valor(asignatura, redes,       "Redes",       "quien prefiere Redes",       "prefiere Redes").
valor(asignatura, ia,          "IA",          "quien prefiere IA",          "prefiere IA").
valor(asignatura, grafos,      "Grafos",      "quien prefiere Grafos",      "prefiere Grafos").

valor(sistema, linux,   "Linux",   "quien usa Linux",   "usa Linux").
valor(sistema, windows, "Windows", "quien usa Windows", "usa Windows").
valor(sistema, macos,   "macOS",   "quien usa macOS",   "usa macOS").
valor(sistema, bsd,     "BSD",     "quien usa BSD",     "usa BSD").
valor(sistema, android, "Android", "quien usa Android", "usa Android").
valor(sistema, haiku,   "Haiku",   "quien usa Haiku",   "usa Haiku").
