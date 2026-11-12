% Tema: vecinos cubanos sentados en los sillones de un portal.
%
% A diferencia de los otros temas, el lugar es masculino ("el primer
% sillón", "uno de los sillones de los extremos").

titulo("El portal").
personas("vecinos").
escenario("se sientan a coger fresco en ~w sillones del portal, numerados del 1 al ~w de izquierda a derecha").
lugar('sillón', sillones, m).
en_lugar("se sienta en").

% categoria(Id, Etiqueta, ConArticulo)
categoria(nombre,    "Nombre",    "un nombre").
categoria(provincia, "Provincia", "una provincia de origen").
categoria(bebida,    "Bebida",    "una bebida preferida").
categoria(musica,    "Música",    "una música favorita").
categoria(juego,     "Juego",     "un juego favorito").
categoria(comida,    "Comida",    "una comida favorita").

% valor(Categoria, Id, Corto, Sujeto, Predicado)
valor(nombre, yunior,  "Yunior",  "Yunior",  "es Yunior").
valor(nombre, yaima,   "Yaima",   "Yaima",   "es Yaima").
valor(nombre, yusniel, "Yusniel", "Yusniel", "es Yusniel").
valor(nombre, daylin,  "Daylín",  "Daylín",  "es Daylín").
valor(nombre, reinier, "Reinier", "Reinier", "es Reinier").
valor(nombre, odalys,  "Odalys",  "Odalys",  "es Odalys").

valor(provincia, santiago,   "Santiago",      "quien es de Santiago",      "es de Santiago").
valor(provincia, camaguey,   "Camagüey",      "quien es de Camagüey",      "es de Camagüey").
valor(provincia, pinar,      "Pinar del Río", "quien es de Pinar del Río", "es de Pinar del Río").
valor(provincia, holguin,    "Holguín",       "quien es de Holguín",       "es de Holguín").
valor(provincia, matanzas,   "Matanzas",      "quien es de Matanzas",      "es de Matanzas").
valor(provincia, cienfuegos, "Cienfuegos",    "quien es de Cienfuegos",    "es de Cienfuegos").

valor(bebida, cafe,     "café",             "quien toma café",             "toma café").
valor(bebida, guarapo,  "guarapo",          "quien toma guarapo",          "toma guarapo").
valor(bebida, malta,    "malta",            "quien toma malta",            "toma malta").
valor(bebida, mamey,    "batido de mamey",  "quien toma batido de mamey",  "toma batido de mamey").
valor(bebida, guayaba,  "jugo de guayaba",  "quien toma jugo de guayaba",  "toma jugo de guayaba").
valor(bebida, coco,     "agua de coco",     "quien toma agua de coco",     "toma agua de coco").

valor(musica, son,      "son",      "quien oye son",      "oye son").
valor(musica, salsa,    "salsa",    "quien oye salsa",    "oye salsa").
valor(musica, trova,    "trova",    "quien oye trova",    "oye trova").
valor(musica, timba,    "timba",    "quien oye timba",    "oye timba").
valor(musica, danzon,   "danzón",   "quien oye danzón",   "oye danzón").
valor(musica, regueton, "reguetón", "quien oye reguetón", "oye reguetón").

valor(juego, domino,   "dominó",     "quien juega dominó",      "juega dominó").
valor(juego, pelota,   "pelota",     "quien juega pelota",      "juega pelota").
valor(juego, papalote, "papalotes",  "quien empina papalotes",  "empina papalotes").
valor(juego, parchis,  "parchís",    "quien juega parchís",     "juega parchís").
valor(juego, bolas,    "bolas",      "quien juega a las bolas", "juega a las bolas").
valor(juego, cartas,   "cartas",     "quien juega cartas",      "juega cartas").

valor(comida, congri,    "congrí",        "quien prefiere congrí",        "prefiere congrí").
valor(comida, ropavieja, "ropa vieja",    "quien prefiere ropa vieja",    "prefiere ropa vieja").
valor(comida, tostones,  "tostones",      "quien prefiere tostones",      "prefiere tostones").
valor(comida, yuca,      "yuca con mojo", "quien prefiere yuca con mojo", "prefiere yuca con mojo").
valor(comida, tamal,     "tamales",       "quien prefiere tamales",       "prefiere tamales").
valor(comida, croquetas, "croquetas",     "quien prefiere croquetas",     "prefiere croquetas").
