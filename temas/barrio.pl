% Tema: vecinos que viven en las casas de una calle.

titulo("La calle").
personas("vecinos").
escenario("viven en ~w casas de una misma calle, numeradas del 1 al ~w de izquierda a derecha").
lugar(casa, casas, f).
en_lugar("vive en").

% categoria(Id, Etiqueta, ConArticulo)
categoria(nombre,  "Nombre",  "un nombre").
categoria(trabajo, "Trabajo", "un lugar de trabajo").
categoria(mascota, "Mascota", "una mascota").
categoria(deporte, "Deporte", "un deporte favorito").
categoria(auto,    "Auto",    "un auto de color").

% valor(Categoria, Id, Corto, Sujeto, Predicado)
valor(nombre, carlos, "Carlos", "Carlos", "es Carlos").
valor(nombre, rosa,   "Rosa",   "Rosa",   "es Rosa").
valor(nombre, tomas,  "Tomás",  "Tomás",  "es Tomás").
valor(nombre, lucia,  "Lucía",  "Lucía",  "es Lucía").
valor(nombre, diego,  "Diego",  "Diego",  "es Diego").
valor(nombre, sara,   "Sara",   "Sara",   "es Sara").

valor(trabajo, hospital,    "hospital",    "quien trabaja en el hospital",    "trabaja en el hospital").
valor(trabajo, escuela,     "escuela",     "quien trabaja en la escuela",     "trabaja en la escuela").
valor(trabajo, taller,      "taller",      "quien trabaja en el taller",      "trabaja en el taller").
valor(trabajo, restaurante, "restaurante", "quien trabaja en el restaurante", "trabaja en el restaurante").
valor(trabajo, banco,       "banco",       "quien trabaja en el banco",       "trabaja en el banco").
valor(trabajo, panaderia,   "panadería",   "quien trabaja en la panadería",   "trabaja en la panadería").

valor(mascota, perro,    "perro",    "quien tiene un perro",    "tiene un perro").
valor(mascota, gato,     "gato",     "quien tiene un gato",     "tiene un gato").
valor(mascota, loro,     "loro",     "quien tiene un loro",     "tiene un loro").
valor(mascota, pez,      "pez",      "quien tiene un pez",      "tiene un pez").
valor(mascota, conejo,   "conejo",   "quien tiene un conejo",   "tiene un conejo").
valor(mascota, tortuga,  "tortuga",  "quien tiene una tortuga", "tiene una tortuga").

valor(deporte, futbol,    "fútbol",    "quien juega fútbol",    "juega fútbol").
valor(deporte, beisbol,   "béisbol",   "quien juega béisbol",   "juega béisbol").
valor(deporte, ajedrez,   "ajedrez",   "quien juega ajedrez",   "juega ajedrez").
valor(deporte, voleibol,  "voleibol",  "quien juega voleibol",  "juega voleibol").
valor(deporte, tenis,     "tenis",     "quien juega tenis",     "juega tenis").
valor(deporte, baloncesto,"baloncesto","quien juega baloncesto","juega baloncesto").

valor(auto, rojo,     "rojo",     "quien tiene un auto rojo",     "tiene un auto rojo").
valor(auto, azul,     "azul",     "quien tiene un auto azul",     "tiene un auto azul").
valor(auto, verde,    "verde",    "quien tiene un auto verde",    "tiene un auto verde").
valor(auto, blanco,   "blanco",   "quien tiene un auto blanco",   "tiene un auto blanco").
valor(auto, negro,    "negro",    "quien tiene un auto negro",    "tiene un auto negro").
valor(auto, amarillo, "amarillo", "quien tiene un auto amarillo", "tiene un auto amarillo").
