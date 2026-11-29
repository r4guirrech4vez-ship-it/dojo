# Dojo — contexto para continuar el proyecto

Este documento resume todo lo decidido hasta ahora para que otra sesión de Claude pueda continuar sin partir de cero. Léelo completo antes de tocar el código.

## Qué es

App personal de disciplina para iPhone (iPhone 17 Pro Max), tipo "RPG de la vida real". El usuario registra todo su día y gana o pierde experiencia (XP). Sube de nivel en dos sistemas combinados:

- **Cinturones de jiu jitsu** (blanco, azul, morado, café, negro; 4 grados cada uno; 25 rangos). Deben ser muy difíciles: negro toma 8 años como mínimo.
- **Atributos RPG** nivel 1 a 100 en siete áreas: Disciplina, Salud, Familia, Hogar, Trabajo, Finanzas, Mente.

## Lo que el usuario pidió, en orden de importancia

1. **Todo debe ser comprobable.** No quiere ganar XP con un clic. Cada registro debe llevar evidencia.
2. **Visualmente espectacular**, "que valga la pena abrirla". La referencia aprobada es `simulacion.html` (ábrela en un navegador).
3. Gratis. Acepta reinstalar cada 7 días con Apple ID gratuito.
4. Alcance final: tareas, calendario, alarmas, Siri, widgets, registro de horas (ocio, hogar, familia, flojeo, trabajo), vicios (no fumar, no tomar), deporte, finanzas (gastos e ingresos), inventario del hogar con escaneo y foto ligado a la lista del supermercado.
5. Idioma: español de Chile. Montos en pesos con punto de miles.

## Restricciones técnicas

- **No puede instalar Xcode** en su Mac (equipo de trabajo). No hay compilación local.
- Tiene un PC con Windows donde sí puede instalar programas.
- Ruta de compilación elegida: **GitHub Actions** compila un `.ipa` sin firma en un runner `macos-26` (ver `.github/workflows/compilar.yml`), y **Sideloadly** en Windows lo firma e instala con Apple ID gratuito.
- Consecuencia de la cuenta gratuita: sin notificaciones push (las locales sí funcionan), máximo 3 apps, vence a los 7 días. Los App Intents de Siri no requieren permisos especiales.
- **El código nunca se ha compilado.** Fue escrito en Linux sin toolchain de Swift. La primera compilación en GitHub Actions probablemente arroje errores: pedir al usuario el log del paso "Compilar sin firma" y corregir.

## Estado del código (carpeta `Dojo/`)

SwiftUI + SwiftData, iOS 17 mínimo, Swift 5, un solo target. El proyecto usa carpetas sincronizadas (objectVersion 77), así que cualquier `.swift` nuevo dentro de `Dojo/` entra solo a la compilación.

| Archivo | Contenido |
|---|---|
| `DojoApp.swift` | Entrada, TabView con 5 pestañas, permisos de avisos |
| `Models.swift` | Enums `Area`, `Dificultad`, `CategoriaTiempo`; modelos `TaskItem`, `TimeEntry`, `Vice`, `XPEvent`; `DataStore.container` |
| `Game.swift` | Reglas: `Cinturon`, `Rango`, `Progreso`, cálculo de XP, ascensos, acciones |
| `Visuales.swift` | Fondo animado, anillo de XP, radar, mapa de consistencia, gráfico (Swift Charts), sesión con cronómetro, ceremonia de ascenso |
| `Componentes.swift` | Tema, tarjeta de vidrio, cinturón con brillo, barras |
| `HoyView`, `TareasView`, `TiempoView`, `ViciosView`, `PerfilView` | Pantallas |
| `Notifier.swift` | Avisos locales |
| `Intents.swift` | Siri: agregar tarea, registrar tiempo |

### Hecho
- Tareas con área, dificultad, fecha y aviso.
- Registro de tiempo: cronómetro en vivo (XP completa) y anotación manual (25%).
- Vicios con contador de días, +15 XP por día limpio, −200 XP por recaída.
- Cinturones con tres requisitos simultáneos (XP, días mínimos, consistencia en 30 días).
- Atributos, radar, mapa de consistencia de 12 semanas, gráfico de 14 días.
- Diseño nuevo: fondo con luces, vidrio, anillo con gradiente, ceremonia de ascenso, hápticos.

### Pendiente, en el orden sugerido
1. **Lograr que compile** y verla instalada en el iPhone.
2. **Evidencia** (lo más importante para el usuario):
   - Foto con cámara en el momento al completar tareas (no galería). Requiere `INFOPLIST_KEY_NSCameraUsageDescription` en el `.pbxproj`.
   - Ubicación GPS al iniciar y terminar sesiones, con lugares guardados (casa, academia, oficina). Requiere `INFOPLIST_KEY_NSLocationWhenInUseUsageDescription`.
   - Tareas planificadas el día anterior valen 100%; creadas el mismo día, 50%; sin evidencia, 25%.
   - Bitácora inalterable: nada se edita ni borra; se anula con un asiento de corrección visible. Hoy `TiempoView` y `TareasView` permiten borrar y eso no devuelve la XP: hay que reemplazarlo por anulación.
   - Cierre diario: las 24 horas deben cuadrar; cada hora sin registrar resta 10 XP.
   - Examen de cinturón con testigo: el ascenso no es automático, lo aprueba otra persona con su clave tras revisar un informe de evidencia. El testigo también valida semanalmente los vicios. **El usuario aún no confirmó si quiere testigo o solo evidencia automática: preguntarle.**
   - Solo la XP comprobada cuenta para el examen; exigir más de 90% de evidencia.
3. Widgets (requiere un segundo target y App Group; verificar que funcione con cuenta gratuita).
4. Finanzas: gastos e ingresos con foto de boleta.
5. Inventario del hogar con escaneo de código y lista de supermercado.
6. Lectura de Salud / Apple Watch (HealthKit; verificar disponibilidad con cuenta gratuita).

## Reglas numéricas actuales

- Día cumplido: 100 XP o más.
- Tareas: fácil 10, media 25, difícil 50, épica 100.
- Tiempo por hora: deporte 40, estudio 35, familia 30, hogar 25, trabajo 10, ocio 5, sueño 0, flojeo −10.
- Nivel de atributo n: 50·(n−1)² XP.
- Cinturones (día mínimo / consistencia): blanco 0 / 50%, azul 365 / 60%, morado 1.095 / 70%, café 2.010 / 80%, negro 2.920 / 90%. XP requerida = días mínimos × 120.

Todos son propuestas; el usuario puede pedir ajustarlos.

## Cómo trabajar con este usuario

- Prefiere ver una simulación antes de construir. Reacciona a lo visual.
- No es programador: las instrucciones deben ser paso a paso y sin jerga.
- Ser claro sobre lo que no se ha probado y sobre los límites reales (ninguna app puede comprobar el 100%).
