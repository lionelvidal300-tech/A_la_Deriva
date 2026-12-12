# Recursos y procedencia

| Recurso | Estado |
| --- | --- |
| Portada original aportada como imagen en el chat | Ruta de importación `assets/covers/cover_origen.png`. Falta una copia binaria accesible en el entorno. |
| Monograma original de Creative Revveal aportado en el chat | Ruta de importación `assets/branding/creative_revveal_logo.png`. Falta una copia binaria accesible en el entorno. |
| Título e icono | Composición tipográfica e icono provisional originales de la prueba. |
| Escenarios, retrato de Número 0 y láminas del prólogo | Arte provisional generado para este proyecto. Se distribuye por separado de los originales. |
| Cinco viajeros humanos individuales | Estudios de cuerpo completo basados en sus siluetas y prendas de la portada. La relación entre una figura y un año queda por confirmar. |
| Cuerpos astrales e identidades editables | Cuatro bases humanas pintadas. Godot superpone imágenes WebP de rostros, manos, prendas, cabello, accesorios, calzado y auras. El color astral permanece vinculado al año. |
| Retratos por origen y sprites | Cinco retratos pintados de los Pilares. Veinticuatro sprites laterales en tres poses por actor, cinco Pilares y tres enemigos. Los nombres de las acciones y las fichas de contexto corresponden a la demostración visual. |
| Fondo sonoro y señales de interfaz | Audio original sintetizado localmente. |
| DejaVu Serif y Sans | Fuente redistribuida bajo las condiciones de Bitstream Vera y DejaVu. Véase [la licencia incluida](../assets/fonts/LICENSE.txt). |
| Windows, Linux y Android | Distribuciones con Godot Engine. Véase [la licencia del motor](https://godotengine.org/license/). |

## Datos

`data/pillars.json` conserva los cinco años, su especialidad y sus colores. Los campos de estadísticas que no aparecen en la ficha permanecen por definir. `data/cards.json` reserva la estructura de 30 registros de origen, 10 primordiales y 5 N/Card. Falta el catálogo desglosado con los nombres, costes, rangos, probabilidades y descripciones oficiales, por lo que estos espacios se identifican como pendientes. `data/abilities.json` conserva las cuatro habilidades naturales y la información de interfaz que consta en las fichas.

`data/lore.json` es una adaptación en 16 escenas basada en el texto de referencia del chat y la secuencia de las fichas. Mantiene la visión de las vidas alternativas y la revelación de que la vida en la Tierra sigue adelante. Las ilustraciones correspondientes permanecen provisionales.

## Organización del arte de la revisión

- `assets/characters/pillars/` contiene las cinco ilustraciones que aparecen en el lobby, el selector y las fichas de origen.
- `assets/characters/identity/` contiene capas pintadas independientes. El editor guarda los índices y tintes del perfil para reconstruir la misma identidad en las pantallas de presentación.
- `assets/characters/combat/` contiene tres imágenes por actor. Las vistas de combate utilizan las poses pintadas propias del Pilar seleccionado. La personalización por capas se utiliza en el editor y las preportadas.
- `assets/backgrounds/battle.webp` es la arena urbana pintada de la demostración. `scripts/ui/battle_stage.gd` coordina poses, desplazamiento y efectos de cada actor.


## La expedición de x0.2.0

- `station.webp`, `suspended.webp` y `threshold.webp` son nuevas ilustraciones generadas para el andén, la ciudad suspendida y el cruce final. El fondo de algunas escenas cambia al alternar entre Vigilia y Deriva.
- `data/expeditions.json` reúne la campaña original de tres capítulos, nueve desvíos, acertijos, encuentros y decisiones.
- `data/expedition_cards.json` contiene las 33 cartas que se juegan en la campaña. La colección de 45 fichas de las primeras iteraciones sigue disponible en el archivo histórico de diseños.
