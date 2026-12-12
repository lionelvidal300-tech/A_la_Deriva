# La ciudad en pausa · x0.2.0

| Área | Verificación |
| --- | --- |
| Campaña individual | Cinco partidas automatizadas, una por Pilar. Alcanzan los tres desenlaces en el día 300. Una recorre también los nueve desvíos. |
| Combate | Turnos, carga de Resonancia, gasto de energía, efectos de cartas y derrotas recuperables dentro de la simulación. Rechazo de índices y movimientos inválidos. |
| Guardado | Relectura, ranuras independientes y recuperación de la copia anterior al invalidar el archivo principal. |
| Red local | Dos procesos nativos conectados por ENet en loopback. Rechazo de Pilar duplicado, anotación remota, alternancia de turnos, carta del invitado, guardado en el anfitrión y reconexión. |
| Interfaz | 34 rutas previas. Nuevas vistas del selector, andén, pistas, rutas, diario, mazo, combate y sala en 1280 × 720, 1440 × 900 y 1500 × 675, con escala normal y al 125 %. Se revisaron escritorio y modo táctil en Linux. |
| Exportación | APK de prueba firmado y ejecutable Windows x64. La ejecución en Android físico y Windows físico queda pendiente. |

La campaña usa escenas y desvíos seleccionables. Los 300 días son el calendario de la historia. El cooperativo admite dos participantes en red local. Las ilustraciones de combate se basan en el Pilar elegido. El editor conserva la identidad ilustrada para el lobby y las pantallas de presentación.

## Revisiones anteriores

# Revisión de interfaces x0.1.1

- Se fijó la actividad Android en horizontal desde el manifiesto y se volvió a solicitar ese modo al iniciar y al recuperar la aplicación. El título cinematográfico se compone en una sola línea y el arranque permite omitir la transición.
- El diseño táctil usa áreas que se ajustan a la densidad de Android, controles de alto contraste, navegación móvil con menos altura de cabecera y filtros desplegables para la colección.
- Cinco retratos pintados y fichas de contexto se utilizan en la selección, la enciclopedia y el lobby. El editor reconstruye las identidades mediante piezas WebP de cuerpo, rostro, cabello, prendas y accesorios.
- El combate visual tiene cinco Pilares y tres enemigos. Los ocho actores presentan guardia, preparación y golpe. La demostración reproduce efectos y sonidos de cada movimiento y sigue bloqueando los turnos jugables.
- Pasaron las 34 rutas del proyecto con la disposición de escritorio y la táctil, y se verificó el render horizontal en 960 × 432, 960 × 540 y 1280 × 800. La prueba de sprites comprueba las tres poses por actor, sustitución de capas y pulsaciones consecutivas.

# Estado de la prueba x0.1

| Área | Resultado |
| --- | --- |
| Apertura | Carga, presentación de estudio, alejamiento, fragmentación con UV, omisión y disolución alternativa. La portada y el monograma originales tienen sus rutas de importación; la prueba utiliza una pantalla tipográfica identificada. |
| Identidad | Selector de cinco orígenes, editor visual modular, deshacer y rehacer, restauración, guardado local y representación coherente al abrir el lobby. |
| Campaña | Prólogo de 16 escenas con texto progresivo, pausa, avance, historial y transición al editor. Espacios de guardado vacíos. |
| LAN | Formularios, búsqueda vacía, validación de IP y puerto, y sala local de demostración con hasta cinco identidades de origen distinto. |
| Archivo | Cuadrícula, búsqueda, filtros, inspección, fichas diferenciadas y borradores persistentes. Las entradas cuyos datos oficiales siguen pendientes están identificadas. |
| Vistas técnicas | Sinergias, beneficio, desgracias y fatiga, habilidades naturales, exploración y dimensiones, mapa, diálogos y decisiones, diario, coleccionables, compañeros, combate, resultados y pausa. |
| Preferencias | Perfiles gráficos, audio, accesibilidad, navegación, datos locales y confirmación de cambios de pantalla. Opciones como narración grabada y asignaciones de mando quedan pendientes. |
| Bloqueos | Campaña jugable, red real, resolución de combate, progresión, exploración transitable, viajes de dimensión y recompensas. |

## Comprobaciones

- Prueba automatizada de 34 rutas en Godot. Verifica apertura y regreso, bloqueos, creación de identidad, actualización visual, deshacer y rehacer, persistencia, filtro, borrador y ajustes.
- Renderizado de las 34 rutas en Linux con Compatibility en 1280 × 720, 1366 × 768, 1440 × 900 y 1500 × 675. Revisión de ancho con escala de texto normal y al 125 %.
- Reproducción completa de la apertura en renderizado nativo con el fondo de prueba. Recuento de 48 fragmentos en calidad media y verificación de la alternativa de movimiento reducido.
- Exportación de APK de prueba y validación de firma, manifiesto, bibliotecas nativas y archivos incluidos. Exportación y comprobación del binario PE x86-64 de Windows. La ejecución de estas exportaciones en dispositivos Android y Windows físicos queda por verificar.
- FPS objetivo en dispositivos físicos, recortes de pantalla, suspensión de Android y precisión de los gestos quedan pendientes de validación en dispositivos.

## Pendientes de contenido

Consulta [Recursos y procedencia](recursos.md) para el estado de las dos imágenes originales, las vistas de los viajeros y el catálogo detallado de cartas. Las cantidades teóricas, los valores de estadísticas marcados como X y los resultados de mecánicas futuras están separados de las demostraciones.
