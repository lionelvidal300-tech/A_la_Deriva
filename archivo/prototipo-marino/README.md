# A la Deriva

RPG de cartas y combate por turnos. En el Bajo del Silencio, la tripulación de Mara cruza un puente tomado por la marea y decide cómo usar la última carga del faro. Cada carta elegida se convierte en una acción visible en el escenario.

La primera expedición es jugable de principio a fin en solitario o de a dos por LAN. Incluye dos combates, una decisión con dos desenlaces y una carta distinta según la ruta elegida. La referencia visual original se usó para definir la composición del combate, con la mano abajo y las acciones en una vista lateral.

## Arranque rápido

Necesitás [Node.js 22 o posterior](https://nodejs.org/) y un navegador moderno. El proyecto funciona con las APIs de Node y del navegador, así que podés arrancar sin instalar paquetes.

```sh
git clone https://github.com/lionelvidal300-tech/A_la_Deriva.git
cd A_la_Deriva/archivo/prototipo-marino
npm start
```

Entrá en [http://localhost:3000](http://localhost:3000). `npm test` ejecuta las pruebas del combate, la campaña y las salas.

## Campaña

1. Elegí una carta, tocá su objetivo en el escenario y confirmá con **Jugar carta**.
2. Usá la intención enemiga arriba del adversario para decidir cuándo atacar o defenderte.
3. Tocá **Terminar turno**. El ataque enemigo cierra la ronda. Al empezar la siguiente recibís 3 de energía y una nueva mano de hasta 5 cartas.
4. Ganá el primer combate y elegí qué hacer con la baliza. La decisión cambia el mazo, la apertura del segundo combate y el desenlace.

El avance en solitario se guarda en el navegador después de cada acción.

## Cooperativo por LAN

1. En una computadora de la red, iniciá `npm start`. La terminal muestra las direcciones `LAN`, por ejemplo `http://192.168.1.23:3000`.
2. Abrí la misma dirección LAN en los dos dispositivos. Ambos deben estar en la misma red local y poder comunicarse. Si el sistema pide acceso para Node.js, habilitalo para esa red privada.
3. Desde cualquiera de los dos navegadores, elegí **Cooperativo LAN → Crear sala**. En el otro, ingresá el código y elegí **Unirme**. Se puede crear desde PC o celular usando el mismo servidor Node.
4. Cada tripulante juega su turno. El enemigo actúa después de que terminen los tripulantes que sigan en pie. Quien creó la sala elige la ruta de la expedición.

Si recargás la página, volvé a **Cooperativo LAN** para recuperar tu lugar en el mismo navegador. Si un tripulante sale de la sala, la partida se cierra para ambos. Las salas se mantienen en memoria y se pierden al reiniciar el servidor. Una sala se vence después de seis horas de inactividad.

## Estructura

| Ruta | Contenido |
| --- | --- |
| `public/game.js` | Reglas, cartas, encuentros y decisiones compartidos por navegador y servidor |
| `public/app.js` | Interfaz en español, selección de carta y objetivo, guardado local y conexión a salas |
| `public/style.css` | Adaptación a PC y celular, animaciones y reducción de movimiento |
| `public/assets/` | Arte original del prototipo en WebP |
| `server.mjs` | Servidor HTTP y estado autoritativo de las partidas LAN |
| `test/` | Pruebas de regresión con el runner de Node |

El diseño de esta base está centrado en una expedición. Las invocaciones, las trampas persistentes, una campaña de varios capítulos y las salas para más de dos jugadores quedan como posibilidades de diseño.
