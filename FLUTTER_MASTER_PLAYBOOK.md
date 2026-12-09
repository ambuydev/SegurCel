# 📘 FLUTTER MASTER PLAYBOOK: Guía de Arquitectura y Despliegue
*Bitácora de Know-How y Lecciones Aprendidas (Basado en la experiencia SegurCel)*

Este documento es una plantilla de conocimiento y una hoja de ruta para **futuros proyectos** en Flutter (FinanCel, Gymcel, etc.). El objetivo es estandarizar la calidad, evitar los mismos rechazos en las tiendas y acelerar el desarrollo.

---

## 🏗️ 1. ARQUITECTURA Y SEGURIDAD BÁSICA (Día Cero)
- [ ] **Almacenamiento Local Seguro**: Nunca usar `shared_preferences` para datos sensibles. Usar siempre `flutter_secure_storage`.
- [ ] **Criptografía**: Para E2EE (Cifrado Extremo a Extremo), usar `cryptography` (AES-256-GCM) y derivar contraseñas con PBKDF2 (min 65.536 iteraciones).
- [ ] **Biometría (`local_auth`)**: Implementar fallback a PIN/Contraseña. Los datos biométricos pueden cambiar o fallar en el dispositivo del usuario.
- [ ] **Ciclo de Vida (AppLifecycleState)**: Bloquear datos sensibles inmediatamente cuando la app pasa a `paused` o `inactive` (background/pantalla apagada).

---

## 💻 2. ADAPTACIÓN WEB Y DE ESCRITORIO
- [ ] **Clean URLs (Firebase Hosting)**: En `firebase.json`, establecer `"cleanUrls": true` para que las rutas no muestren `.html` (ej: `/vault` en vez de `/vault.html`) y evitar bucles de redirección.
- [ ] **Navegación Web (Sincronización de URL)**: Usar `window.history.replaceState` en Web para que los cambios de estado (ej: cambiar idioma `?lang=es`) se reflejen en la barra del navegador sin recargar la página.
- [ ] **Soporte de Teclado (UX PC)**: Enviar formularios con la tecla `Enter`. Usar `FocusNode` y `KeyboardListener` (especialmente en pantallas de Login o PIN).
- [ ] **Caché en Memoria**: Si se ejecuta en `kIsWeb`, la lectura/escritura de archivos a veces falla. Usar caché de variables locales o IndexedDB (`flutter_secure_storage` lo hace nativo en web).

---

## 💰 3. MONETIZACIÓN, PAYWALLS Y PROMOCIONES
- [ ] **Ocultar Códigos Promocionales en iOS**: **REGLA DE ORO.** Apple rechaza apps que tengan un botón de "Ingresar Código" si ese código desbloquea funciones premium por fuera del sistema de pagos de Apple. Ocultarlo si `Platform.isIOS`.
- [ ] **EULA y Privacidad en el Paywall**: La pantalla donde se ofrecen suscripciones **DEBE** tener enlaces clickeables a los Términos de Uso (EULA) y Política de Privacidad. Sin esto, Apple rechaza la app.
- [ ] **Pruebas de In-App Purchases (IAP)**: Las suscripciones de Apple **no** funcionan en el Simulador de iOS. Deben probarse en un dispositivo físico con un usuario de Sandbox.
- [ ] **Localización de Precios**: Nunca "quemar" (hardcodear) precios con el símbolo `$` en los textos de suscripción. Dejar que Google Play/App Store convierta la moneda local automáticamente.

---

## 🍎 4. PUBLICACIÓN EN APPLE APP STORE (ASO y Revisiones)
- [ ] **Directriz 2.3.10 (Metadata / Capturas de Pantalla)**: 
  - **PROHIBIDO** incluir la barra de estado de Android (Wifi, Batería, Hora estilo Material) o los botones de navegación (Triángulo, Círculo, Cuadrado).
  - Recortar las capturas o tomarlas directamente en un emulador/dispositivo iOS.
- [ ] **Dimensiones Obligatorias (Tolerancia Cero)**:
  - **6.5" (iPhone Pro Max)**: Exactamente `1284 x 2778 px`.
  - **13" (iPad Pro)**: Exactamente `2048 x 2732 px`.
- [ ] **Proporciones de iPad**: Para que las capturas de iPad no tengan "franjas negras" o se vean estiradas, compilar la app en Chrome (`flutter run -d chrome`), ajustar la ventana a una proporción 3:4, y tomar la captura allí.
- [ ] **CI/CD sin Mac**: Usar GitHub Actions (`build_ios.yml`) para compilar el `.ipa` en la nube, evitando la necesidad de poseer una computadora Mac de alto rendimiento local.

---

## 🤖 5. PUBLICACIÓN EN GOOGLE PLAY CONSOLE
- [ ] **Testing Cerrado Obligatorio (14 Días)**: Toda cuenta nueva de desarrollador exige probar la app con 20 usuarios durante 14 días.
  - *Lección*: Los correos de los testers deben estar dados de alta en la consola **antes** de que abran el enlace de "Convertirse en tester" (opt-in).
- [ ] **Inactividad de Cuentas (Políticas)**: Si la app tiene cuentas de usuario, debe haber una opción clara para "Eliminar Cuenta". Si es un servicio en la nube, es buena práctica implementar un Cron Job o Política de Retención (ej: borrar inactivos tras 180 días) y detallarlo en la Política de Privacidad.

---

## 🧹 6. MANTENIMIENTO DEL ENTORNO DE TRABAJO
El desarrollo móvil devora el disco duro (cientos de Gigabytes en cachés). Para liberar espacio de forma segura sin romper el proyecto, realizar periódicamente:
1. `flutter clean` (Elimina `build/`).
2. Borrar `.dart_tool/`.
3. Borrar carpetas de CocoaPods de iOS/macOS: `ios/Pods/` y `macos/Pods/`.
4. Borrar cachés de Gradle en Android: `android/.gradle/`.
*Todo esto se regenera automáticamente y de forma segura al volver a compilar.*
