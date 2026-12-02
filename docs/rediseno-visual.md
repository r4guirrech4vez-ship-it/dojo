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
