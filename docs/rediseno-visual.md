# DOJO · Piloto visual de Hoy

La pantalla Hoy toma como referencia la composición, la iluminación y los materiales de las dos láminas conceptuales. El piloto combina un dojo japonés al atardecer, superficies de obsidiana y un anillo de oro champán. El saludo, la foto, el día del camino, el cinturón, el XP y las misiones se leen de los datos existentes.

## Simulación web

Abre `simulacion.html` desde una copia de la rama `codex/visual` para cargar las imágenes locales del catálogo. También puedes levantar un servidor estático con `python3 -m http.server 3000` desde la raíz y abrir [la simulación](http://localhost:3000/simulacion.html). La simulación usa datos de demostración y conserva sus pruebas simuladas de cámara y GPS.

La comparativa muestra la misma simulación antes y después en Chromium.

![Simulación de Hoy antes y después del rediseño](hoy-antes-despues.jpg)

## Arquitectura y alcance

- `DojoApp.swift` mantiene las cinco pestañas nativas. El botón «Ver tareas» de Hoy selecciona la pestaña Tareas existente. El perfil sigue disponible desde el avatar.
- `HoyView.swift` combina las consultas SwiftData con los ajustes de perfil y rango. Muestra hasta tres pendientes con el orden previo por vencimiento y abre el flujo `CompletarTareaView`. Conserva el check-in, la reflexión nocturna, los vencimientos, Sensei, el plan de mañana, los accesos a Familia, Jiu Jitsu y Logros, el entrenamiento, los requisitos de cinturón y el registro de tiempo.
- `Componentes.swift`, `ArteDojo.swift` y `Visuales.swift` definen la paleta, las superficies, la presión háptica, el indicador radial, las partículas y el medallón. El arco representa la fracción de la meta establecida por `Game.metaDiaria`. La cifra sigue mostrando el valor completo cuando se supera la meta. Las partículas se limitan a 24 fps y se detienen al pasar la app a segundo plano. Con Reducir movimiento, el halo es estático y el indicador prescinde de la transición numérica animada.
- `Cinturones.swift` aplica la nueva representación textil a Hoy, el camino del perfil y la ceremonia con los grados del rango actual. La ceremonia ofrece su estado final, sin destellos ni giros, con Reducir movimiento. `ModulosVistas.swift` reutiliza el medallón en las tarjetas de Logros y distingue con un candado y estado accesible las medallas bloqueadas.
- El catálogo añade una escena JPEG de 1024 × 1536, cinco cinturones de 440 px de ancho en PNG transparente y un medallón PNG transparente de 252 × 256. Los siete recursos suman aproximadamente 849 KiB. Son imágenes generadas individualmente a partir de la dirección artística y se usan como arte detrás de controles y texto nativos.
- `Models.swift`, `Game.swift`, los datos de módulos y los servicios de cámara, GPS, notificaciones, Salud, widgets, Siri, Face ID y respaldos conservan su implementación. El rediseño integral de Tareas, Jiu Jitsu, Logros, Perfil y los demás módulos corresponde a otra fase.

## Validación

- Chromium y Playwright verificaron el límite de tres misiones, el acceso al listado, foto y ubicación simuladas, XP y meta completada, estado vacío, cronómetro de sesión, perfil, apertura y cierre de la ceremonia y movimiento reducido. Se comprobó el desbordamiento horizontal a 320, 390, 430, 470 y 1280 px.
- Se verificaron la sintaxis de los siete archivos Swift modificados o nuevos, la lectura de los recursos gráficos y los cambios con `git diff --check`.
- El flujo existente «Dojo iOS» genera en GitHub Actions el proyecto Xcode y compila para iPhone. La revisión en simulador o dispositivo sigue pendiente, incluida la comprobación de VoiceOver, tamaños de letra de accesibilidad, hápticas, consumo y funcionamiento de los permisos e integraciones.

## DOJO Cinematic V2

La comparativa web muestra el piloto inicial a la izquierda y V2 a la derecha.

![Hoy en Chromium con DOJO Cinematic V1 y V2](hoy-v1-v2.jpg)

![Tarjeta Sensei en V2](sensei-v2.jpg)

- El anillo combina un bisel con reflejos, un arco proporcional, un destello en el extremo y un número de mayor tamaño. Al ganar XP, el arco y el número se actualizan con una animación. El cruce de la meta vigente de 100 XP activa una onda de luz y la respuesta háptica de éxito en iOS.
- El cinturón creció y ahora muestra la barra de grados sobre la tela. Tocar la pieza abre los requisitos calculados con la misma progresión. El Sensei conserva sus consejos y acciones con un retrato nuevo.
- La escena separa el dojo, las brasas y el primer plano de sakura. Las capas se desplazan a ritmos distintos al hacer scroll. La barra de pestañas nativa mantiene sus destinos y resalta la selección. La llama, estrella y escudo provienen de imágenes independientes.
- Se añadieron un JPEG de 336 × 430 para Sensei, un PNG transparente de 320 × 398 para sakura y tres PNG transparentes de 112 × 112 para las estadísticas. Suman unos 189 KiB. Reducir movimiento detiene el paralaje y las transiciones. Las partículas nativas se actualizan como máximo a 24 fps durante un intervalo breve y se pausan en segundo plano. Falta medir el objetivo de 60 FPS y el consumo en iPhone.
- En Chromium se verificaron los recursos, cinco anchos, el arco con XP negativa, cero, parcial y por encima de la meta, la celebración al pasar de 85 a 110 XP, el acceso a requisitos, la ceremonia de demostración y el modo de movimiento reducido.

## Tareas, Jiu Jitsu, Logros y Perfil

Las cuatro pantallas siguen la paleta del piloto y comparten una portada con ilustración generada, controles nativos y texto sobre una capa oscura. Las cuatro escenas JPEG de 960 × 540 suman 317 KiB.

![Tareas, Jiu Jitsu, Logros y Perfil en la simulación web](pantallas-modulos.jpg)

[Comparativa web de Tareas y Perfil antes y después](modulos-antes-despues.jpg). La versión anterior aparece a la izquierda en ambas filas.

- **Tareas** muestra el número de pendientes y abre la creación desde la portada. Las filas distinguen el estado, el contexto y el XP. El listado conserva los gestos de completar, no realizada, eliminar y anular, así como horarios fijos, hábitos y evidencia.
- **Jiu Jitsu** reúne registro y meta semanal, sesiones, horas de tatami, finalizaciones y bitácora. Las barras de técnicas representan frecuencia relativa a la técnica más practicada.
- **Logros** presenta el total de medallas y distingue las desbloqueadas del progreso pendiente. Los retos conservan el selector, sus plazos, el premio y el historial.
- **Perfil** abre con la identidad, el cinturón y el resumen del camino. El radar y el mapa de consistencia se adaptan al ancho. El botón de ajustes reúne la revisión, el registro automático, los lugares, los avisos, el respaldo y el estado de los widgets.
- **Simulación web** añade Jiu Jitsu y Logros como accesos de Hoy. Las tareas, las clases y el reto creados allí usan datos de prueba y viven solo durante la sesión del navegador.
- **Validación web** comprobó la creación de una tarea y la evidencia simulada, la meta y bitácora de Jiu Jitsu, los estados de medallas, el reto de prueba, el acceso de Perfil a los requisitos y el ancho de las vistas a 320, 390, 430, 450 y 1280 px.

## Búsqueda, bitácora y transiciones

- **Tareas** permite buscar por título o área y combinar la búsqueda con un estado. El listado general conserva el límite previo para el historial. Una búsqueda o un filtro de estado también alcanza las tareas antiguas. Los gestos de cada fila y el flujo de evidencia se mantienen. La simulación filtra los estados que reprodujo en su listado de prueba.
- **Jiu Jitsu** filtra la bitácora por tipo y busca por técnica, nota o nombre de la clase. Busca en todo el historial y muestra los resultados de veinte en veinte. Las estadísticas y la meta semanal siguen usando todas las clases.
- **Movimiento** suaviza las transiciones de filtros, cifras y barras. Reducir movimiento desactiva estas transiciones. Las búsquedas actualizan los resultados al escribir y la simulación conserva el foco del campo.

![Búsqueda de Tareas y filtros de la bitácora en la simulación](busqueda-y-bitacora.jpg)

Chromium verificó coincidencias sin distinguir tildes o mayúsculas, estados sin resultados, limpieza de filtros, tareas con evidencia, XP, paginación, Reducir movimiento y cinco anchos de pantalla.

## Filas compactas en Tareas

Las filas usan altura de contenido y agrupan el título y el XP en la cabecera. El área y el vencimiento van debajo. El estado de evidencia y los motivos siguen visibles donde corresponden. La fecha y el XP pueden bajar de línea con poco ancho o texto grande. La acción para completar mantiene un área de 44 × 44 puntos en iOS, y se conservan los gestos y los filtros.

![Filas de Tareas antes y después en la simulación](tareas-compactas-antes-despues.jpg)

En Chromium, las filas de muestra con fecha y título corto pasaron de 134 a 73 px a 390 px de ancho. Se verificaron títulos largos, tareas con y sin vencimiento, anchos de 320 a 1280 px, filtros y evidencia.

## Recuperar vencimientos y animación de XP

- **Vencimientos** pide confirmación antes de quitar una fila. Guarda una copia con su identificador, fechas y periodos cumplidos. En **+ → Recuperar vencimientos** se pueden seleccionar los quitados y los que todavía estén en una copia automática del teléfono o en la carpeta configurada. La recuperación añade solo los vencimientos elegidos. Las plantillas de Chile permiten volver a crear los que no estén disponibles en una copia.
- Las filas muestran su fecha pendiente o indican que hay que revisar la configuración. El calendario recurrente, el historial y los premios siguen usando sus reglas existentes.
- **Hoy** anima un reflejo sobre el borde del anillo mientras la vista está activa, incluso si no cambia el XP. El arco continúa indicando el progreso real y mantiene su celebración al llegar a la meta. El reflejo se desactiva con Reducir movimiento.
- Chromium verificó la confirmación, el estado vacío al quitar todos los vencimientos de prueba, la recuperación, el alta desde plantillas y el movimiento del reflejo. En la simulación, la recuperación usa registros de prueba en memoria. La búsqueda en copias reales corresponde a iPhone.

## Tiempo y Vencimientos

- **Tiempo** tiene una portada con las horas registradas hoy. La sesión activa incluye una esfera de segundos, un indicador pulsante y un reloj digital junto a la tasa de XP. Al iniciar o terminar, la tarjeta cambia con un fundido breve. Reducir movimiento deja la esfera y el indicador fijos mientras el tiempo transcurrido sigue actualizándose.
- **Vencimientos** muestra el número de atrasados y de próximos siete días según la categoría visible. Agrupa el listado en atrasados, próximos siete días, más adelante y sin fecha. Las filas conservan el vencimiento, el monto, la edición, la acción de marcar y el acceso a plantillas y recuperación.
- Las dos escenas son JPEG de 960 × 540 y suman unos 120 KiB. La simulación muestra las portadas, los movimientos y los flujos con datos de prueba.

![Tiempo y Vencimientos antes y después en la simulación](tiempo-y-vencimientos-antes-despues.jpg)

La comparación muestra el antes a la izquierda y el después a la derecha. Chromium verificó la animación, Reducir movimiento, el mínimo de sesión, la XP, los grupos de vencimientos, la recuperación, las plantillas y cinco anchos de pantalla.

## Ajuste directo a las referencias de Hoy y Logros

- **Hoy** usa una escena nueva con luz cálida, tatami y un practicante al fondo. La escena continúa tras el cinturón, el anillo, las estadísticas y las tres misiones. El aro metálico es una imagen transparente debajo del arco proporcional. El retrato del Sensei y una sugerencia aparecen inmediatamente después de las misiones. Los consejos completos se abren desde la tarjeta y las sugerencias del día se pueden desplegar ahí mismo.
- **Logros** muestra una medalla de dragón al centro, con el nombre y el requisito del logro destacado. La vitrina toma un logro ganado o muestra el primero pendiente si todavía no hay medallas. El detalle de cada medalla presenta su estado y su progreso. El historial y los retos siguen accesibles.
- Las tres imágenes se generaron como recursos independientes inspirados en las referencias. La escena es un JPEG de 900 × 1350 y el aro y el dragón son PNG transparentes. Los números, textos, botones, conteos y estados se construyen en la interfaz.

![Comparativa web de Hoy y Logros](fidelidad-hoy-y-logros.jpg)

La comparativa muestra el antes a la izquierda y el después a la derecha, con los mismos datos de prueba entre columnas. Chromium verificó el arco de XP parcial y completo, la celebración, Reducir movimiento, los requisitos del cinturón, los detalles de medallas, los retos y cinco anchos.

## Consumo de batería

- Los fondos de tatami se dibujan en reposo y dejaron de consultar el sensor de movimiento. En Hoy, el paralaje de la escena se activa al desplazar la pantalla.
- El reflejo y las partículas del anillo usan un solo ciclo de hasta 1,8 segundos a 20 fps cuando aparece el anillo o cambia la XP. En iOS 18 o posterior se detiene al sacar el anillo de pantalla. Ahorro de batería, Reducir movimiento y el segundo plano dejan el anillo estático.
- La ceremonia mantiene su entrada y estallido. Las partículas se retiran después de cuatro segundos. El indicador de sesión es fijo y el reloj digital sigue mostrando el tiempo real con Ahorro de batería.
- La simulación web deja el anillo quieto en reposo y desactiva sus efectos al ocultar la pestaña. El cronómetro de prueba actualiza la interfaz solo mientras está visible y recupera el tiempo transcurrido al volver.
