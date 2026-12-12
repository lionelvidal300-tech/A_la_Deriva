# La expedición de x0.2.0

## El primer cruce

En **Campaña**, elige un Pilar y uno de los tres espacios. Explora **Vigilia** y **Deriva** y anota una pista en cada vista. Cuando coincidan las señales, podrás avanzar o resolver la pregunta de la escena. Abre **Rutas** para ver los desvíos disponibles y descansar. Descansar consume una provisión y adelanta tres días de la expedición.

La historia va del día 1 al 300 y se divide en tres capítulos. El calendario marca el avance de los sucesos. Los desvíos se desbloquean según el día y tienen un coste de viaje. Toma decisiones para encontrar cartas diferentes y descubrir otros desenlaces. El tercer final requiere dejar señales que otra persona pueda sostener.

## Tu mazo

Los Pilares de 2022 a 2026 empiezan con estilos distintos. La expedición tiene 33 cartas jugables repartidas entre cartas básicas, cartas de origen y hallazgos exclusivos de ciertas rutas. Cambia una carta equipada por otra que hayas encontrado desde **Mazo**. Equipa diez cartas y conserva al menos cuatro de impacto para tener una forma de vencer.

Al comenzar un combate, lee el movimiento anunciado. **Interrumpe** anula el próximo movimiento, **Marca** aumenta el siguiente impacto que causes y **Atraviesa guardia** evita el escudo enemigo. **Eco** añade la mitad del último impacto propio. Al jugar cinco cartas puedes liberar **Resonancia**. **Consultar mano e historial** muestra la descripción completa y los últimos movimientos. Si caes, puedes recuperarte y volver al mismo encuentro.

## Jugar con otra persona

En ambos equipos abre **Multijugador LAN** y elige un Pilar distinto. En uno selecciona **Crear sala**. En el otro escribe la IP que muestra el anfitrión y pulsa **Unirme por IP**. Los dos deben usar esta versión y estar en la misma red local. Si el anfitrión tiene un firewall, permite recibir UDP en el puerto 41842 para el juego.

Ambos viajeros pueden anotar pistas. El anfitrión confirma las elecciones y gestiona el mazo. Durante el combate se alternan los turnos y el invitado recibe su carta de origen cuando le toca jugar. El estado se guarda en el equipo anfitrión. **Reabrir partida guardada** permite continuar en otra sesión. Si uno se desconecta, la partida espera a que vuelva a conectarse.

## Archivos de partida

`user://expedition-1.json` a `user://expedition-3.json` contienen los espacios individuales y `user://expedition-lan.json` contiene la sala compartida. El guardado se actualiza después de cada acción aceptada. Si el archivo principal deja de ser válido, el juego intenta recuperar la última copia. Los perfiles y opciones existentes siguen usándose desde `user://origen.json`.
