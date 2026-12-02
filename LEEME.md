# Dojo — compilar en la nube e instalar desde Windows

Una app de iPhone no se puede compilar en Windows: Apple solo lo permite en un Mac. La solución es que un Mac de GitHub la compile gratis por ti, y que tu PC con Windows solo la instale en el iPhone.

## Descargar desde GitHub

Abre [las compilaciones de `codex/visual`](https://github.com/r4guirrech4vez-ship-it/dojo/actions/workflows/compilar.yml?query=branch%3Acodex%2Fvisual) e inicia sesión en GitHub. Selecciona la ejecución exitosa del commit que quieras probar. En **Artifacts**, descarga **Dojo-ipa** y descomprime el archivo. Adentro encontrarás `Dojo-sin-firmar.ipa`.

GitHub conserva el artefacto 30 días. El IPA requiere firma antes de instalarse en un iPhone.

## Parte 2 — Instalar en el iPhone (PC con Windows)

1. Instala **iTunes** y **iCloud** descargados desde apple.com (no desde Microsoft Store).
2. Instala **Sideloadly** desde https://sideloadly.io
3. Conecta el iPhone por cable y toca **Confiar** en el teléfono.
4. En el iPhone: **Ajustes > Privacidad y seguridad > Modo de desarrollador**, actívalo y reinicia.
5. Abre Sideloadly, arrastra `Dojo-sin-firmar.ipa`, escribe tu Apple ID y presiona **Start**. La clave se envía solo a Apple.
6. En el iPhone: **Ajustes > General > VPN y gestión de dispositivos**, toca tu Apple ID y **Confiar**.

## Cada 7 días

Con Apple ID gratuito la app vence a la semana. Conecta el iPhone y repite el paso 5 con el mismo `Dojo-sin-firmar.ipa` y el mismo Apple ID. **No borres la app del teléfono** o perderás los datos. Con la cuenta de desarrollador de Apple (US$99 al año) dura un año.

## Siri

Después de abrir la app una vez: "Oye Siri, agregar tarea en Dojo" y "Oye Siri, registrar tiempo en Dojo".

## Reglas de tiempo

Lo medido con el cronómetro en vivo vale la XP completa. Lo anotado a mano (o dictado a Siri) vale el 25%. El flojeo siempre resta completo.
