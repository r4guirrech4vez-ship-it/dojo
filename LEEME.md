# Dojo — compilar en la nube e instalar desde Windows

Una app de iPhone no se puede compilar en Windows: Apple solo lo permite en un Mac. La solución es que un Mac de GitHub la compile gratis por ti, y que tu PC con Windows solo la instale en el iPhone.

## Parte 1 — Compilar (solo navegador, sirve cualquier computador)

1. Crea una cuenta gratis en https://github.com
2. Botón **+** arriba a la derecha > **New repository**. Nombre: `dojo`. Déjalo **Public** (los repositorios públicos compilan gratis sin límite; el código no contiene datos tuyos). Clic en **Create repository**.
3. En la página del repositorio, clic en **uploading an existing file**.
4. Descomprime `Dojo.zip`, abre la carpeta `Dojo` y arrastra **todo su contenido** a la página: las carpetas `.github`, `Dojo` y `Dojo.xcodeproj`, y el archivo `LEEME.md`. Clic en **Commit changes**.
   - Si la carpeta `.github` no sube: pestaña **Actions** > **set up a workflow yourself**, pega el contenido de `.github/workflows/compilar.yml` y guarda.
5. Abre la pestaña **Actions**. Verás "Compilar Dojo" en curso (demora unos 5 minutos).
   - **Verde:** entra a la ejecución y, abajo en **Artifacts**, descarga `Dojo-ipa`. Adentro viene `Dojo.ipa`.
   - **Rojo:** entra, abre el paso "Compilar sin firma", copia las líneas que dicen `error:` y pégaselas a Claude para corregirlas.

## Parte 2 — Instalar en el iPhone (PC con Windows)

1. Instala **iTunes** y **iCloud** descargados desde apple.com (no desde Microsoft Store).
2. Instala **Sideloadly** desde https://sideloadly.io
3. Conecta el iPhone por cable y toca **Confiar** en el teléfono.
4. En el iPhone: **Ajustes > Privacidad y seguridad > Modo de desarrollador**, actívalo y reinicia.
5. Abre Sideloadly, arrastra `Dojo.ipa`, escribe tu Apple ID y presiona **Start**. La clave se envía solo a Apple.
6. En el iPhone: **Ajustes > General > VPN y gestión de dispositivos**, toca tu Apple ID y **Confiar**.

## Cada 7 días

Con Apple ID gratuito la app vence a la semana. Conecta el iPhone y repite el paso 5 con el mismo `Dojo.ipa` y el mismo Apple ID. **No borres la app del teléfono** o perderás los datos. Con la cuenta de desarrollador de Apple (US$99 al año) dura un año.

## Siri

Después de abrir la app una vez: "Oye Siri, agregar tarea en Dojo" y "Oye Siri, registrar tiempo en Dojo".

## Reglas de tiempo

Lo medido con el cronómetro en vivo vale la XP completa. Lo anotado a mano (o dictado a Siri) vale el 25%. El flojeo siempre resta completo.
