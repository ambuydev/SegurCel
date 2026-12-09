# CONTEXT_LOG.md - RESUMEN COMPLETO DE PROYECTO, ARQUITECTURA Y ESTADO PARA AGENTE IA

Este archivo contiene el contexto técnico y funcional completo de **SegurCel** para que cualquier nuevo agente IA comprenda la arquitectura del sistema, el estado de producción en Google Play Console, la configuración de la Bóveda Web, la extensión de navegador, la localización en 10 idiomas y los pasos inmediatos al iniciar una nueva sesión de chat.

---

## 1. 📌 INFORMACIÓN GENERAL Y RECURSOS DEL PROYECTO
- **Nombre Oficial de la App**: SegurCel - Bóveda & 2FA (`com.segurcel.segurcel`)
- **Versión Actual**: 1.0.3 (Build 4) (`1.0.3+4`)
- **Framework**: Flutter 3.41.8 / Dart 3.11.5 (Android & Web)
- **Dominio Oficial & Hosting**: `https://segurcel.app` (Proyecto Firebase: `segurcel-45c92`)
- **Dominio de Respaldo Directo**: `https://segurcel-45c92.web.app`
- **Usuario GitHub**: `ambuydev`
- **Repositorio Público GitHub**: `https://github.com/ambuydev/SegurCel.git`
- **Ramas Sincronizadas**: `master` y `feature/browser-extension`

---

## 2. 🛡️ ARQUITECTURA DE SEGURIDAD ZERO-KNOWLEDGE & UX DE CATEGORÍAS
- **Cifrado End-to-End (E2EE)**: Cifrado local en dispositivo usando **AES-256-GCM** y derivación de clave maestra con **PBKDF2WithHmacSHA256** (65.536 iteraciones).
- **Protección Anti-Fuerza Bruta**: Autodestrucción de datos locales tras 3 intentos fallidos de PIN de 4 dígitos.
- **Confirmación Obligatoria de Código de Recuperación**: Modal interactivo con temporizador de 10 segundos antes de finalizar la instalación inicial para evitar pérdida accidental del código.
- **Autenticador 2FA TOTP**: Generador integrado de códigos de 6 dígitos con temporizador circular de 30 segundos y copia en 1 toque.
- **Nuevo Selector Inteligente de Categorías (`AddEditEntrySheet`)**:
  - `DropdownButtonFormField` que reúne las categorías creadas por el usuario en su bóveda para evitar duplicidades accidentales ("Casa" vs "Hogar").
  - Opción fija `"+ Nueva categoría..."` traducida en los 10 idiomas oficiales que despliega automáticamente un campo de texto dedicado con autoenfoque.
- **Salud de la Bóveda**: Escáner inteligente de fortaleza global (0 al 100%) que detecta contraseñas débiles, repetidas o antiguas.
- **Límite Freemium Transparente**: 20 contraseñas y 2 cuentas 2FA TOTP en el plan gratuito. Ilimitado en planes PRO/Familiar.

---

## 3. 🌐 BÓVEDA WEB, NAVEGACIÓN Y TECLADO FÍSICO
- **Soporte de Teclado Físico en PC/Mac**:
  - **`LoginScreen`**: Tecla `Enter` en campos de texto de correo y contraseña envía el formulario e inicia sesión automáticamente.
  - **`PinScreen`**: `KeyboardListener` con `FocusNode` que permite la digitación de PIN numérico (`0`-`9` / Numpad), borrado de dígitos (`Backspace`) y confirmación de desbloqueo (`Enter`).
- **Traducción Integral de `MyDevicesScreen`**: Título (`my_devices_title`) y elementos de rastreo de emergencia de Google y Apple 100% localizados en los 10 idiomas oficiales (`lib/services/localization_service.dart`).
- **Extensión para Navegadores (PC/Mac)**: Ubicada en `extension/` (Manifest V3, Web Crypto API y Firebase REST API). Empaquetada en `web/segurcel-extension.zip`.
- **Módulo JavaScript Reutilizable (`web/navbar.js`)**: Encabezado compartido, banderas HD (`https://flagcdn.com`), selector desplegable de 10 idiomas, traducción de `btnBack` y footer multilingüe.
- **Rutas Limpias Nativas (*Clean URLs*)**: Todos los enlaces utilizan rutas sin `.html` (`/`, `/guide`, `/privacy`, `/vault`) compatibles con `"cleanUrls": true` de Firebase Hosting para prevenir errores `ERR_TOO_MANY_REDIRECTS`.
- **Sincronización de Parámetros URL**: `SegurCelNav.selectLanguage()` actualiza la barra de direcciones con `window.history.replaceState(null, '', '?lang=' + lang)`.

---

## 4. 🖼️ DISEÑO Y ESTÉTICA DE LA LANDING PAGE (`https://segurcel.app`)
- **Infografía Nativa Cibersegura CSS3/HTML**:
  - **Escudo Central Imponente (`250px x 250px`)**: Muestra la imagen oficial `assets/html/logo_circuitos.jpeg` con esquinas de `46px`, superpuesta en la capa superior (`z-index: 10; position: relative;`) con animación de pulso y doble resplandor neón cian/púrpura.
  - **8 Conectores Convergentes**: Conectores cian y púrpura pulsantes inclinados a 35° (200px de longitud) que convergen directamente hacia los bordes del escudo central.
  - **Agrupamiento Semántico de Tarjetas por Colores**:
    - *Columna Izquierda (Cian `#00F0FF` — Seguridad Core):* Cifrado Zero-Knowledge, Auditoría de Salud, 3-Strike Autodestrucción y Autenticador 2FA TOTP.
    - *Columna Derecha (Púrpura `#AB47BC` — Herramientas Interactivas del Usuario):* Tarjetas & Notas Seguras, Importar / Exportar Fácil, Extensión para Navegador y Rastreo de Emergencia.
  - **Estética Ultra Limpia:** Sin íconos de emojis distractores en tarjetas, botones o badges.
- **Carruseles de Demostración Paralelos (Mobile First & PC)**:
  - **Carrusel Móvil**: Primero en secuencia, marcos HD de 220px en rotación circular de plano paralelo (`ingreso_pin.png`, `pantalla_principal.png`, `auditoria_boveda.png`, `agregar_elementos.png`).
  - **Carrusel PC Desktop**: Segundo en secuencia, marcos PC HD de 590px x 395px (`ingreso_pc.png`, `pantalla_principal_pc.png`, `settings_pc.png`, `my_devices_pc.png`).
- **Re-orientación de Botones Android para Pruebas Cerradas**:
  - **Botón Hero Destacado**: Redirige al enlace de invitación web oficial de la prueba cerrada (`https://play.google.com/apps/testing/com.segurcel.segurcel`).
  - **Botón CTA Inferior**: Conserva únicamente el acceso directo a la Bóveda Web (`/vault`).
- **Sección de Planes PRO Estandarizada en los 10 Idiomas**:
  - Eliminados todos los precios rígidos en dólares ($1.99, $10.99, $24.99) para permitir la conversión automática en moneda local por la Google Play Store.
  - Eliminadas las referencias obsoletas a "Licencia Vitalicia".
  - Formato ortográfico *Sentence Case*: *"Planes flexibles: mensual, anual, plan familiar y rescate de emergencia (6 meses)"* traducido fielmente en `es`, `en`, `pt`, `zh`, `fr`, `hi`, `de`, `ja`, `ko`, `ru`.

---

## 5. 📜 POLÍTICA DE PURGA POR INACTIVIDAD (180 DÍAS) & GOOGLE PLAY
- **Seguimiento de Actividad**: `VaultService.fetchUserProfile()` registra automáticamente `last_login_at: FieldValue.serverTimestamp()` en Firestore en cada uso de la app o Bóveda Web.
- **Sección 4 de la Política de Privacidad (`https://segurcel.app/privacy`)**:
  - *Eliminación Autónoma:* Exclusiva dentro de la sesión autenticada en la App o Bóveda Web (`https://segurcel.app/vault`).
  - *Purga Automática por Inactividad (180 Días):* Notificación de advertencia previa al correo registrado tras 180 días sin logins y eliminación definitiva automática si no se reconfirma el uso activo.
  - *Cláusula Google Play Billing:* Procesa suscripciones únicamente por el sistema de Google sin almacenar datos bancarios.
- **Traducida en 10 Idiomas**: `es`, `en`, `pt`, `zh`, `fr`, `hi`, `de`, `ja`, `ko`, `ru`.

---

## 6. 🚀 ESTADO EN GOOGLE PLAY CONSOLE (VERSIÓN 3 1.0.2+3 PUBLICADA EN PRUEBAS CERRADAS)
- **Cuenta de Desarrollador**: Verificación de identidad **APROBADA** en Google Play Console (`ID: 7478631796851696861`).
- **Estado de Publicación**: **VERSIÓN 3 (1.0.2+3) PUBLICADA EN PISTA ALPHA**. "Cambios listos para publicarse".
- **Paquete Firmado Oficial de Producción**: `build/app/outputs/bundle/release/app-release.aab` (60.0 MB) versión `1.0.2+3` firmado con `upload-keystore.jks` (configurado en `android/key.properties` y `android/app/build.gradle.kts`).
- **Credenciales de Revisor de Google**:  
  - Email: `google.reviewer@segurcel.app`  
  - Contraseña: `ReviewerPass2026!`  
  - PIN Maestro de Prueba: `1234`
- **Mecanismo de Opt-In para Testers (Brasil / LATAM)**:
  - Enlace de invitación oficial: `https://play.google.com/apps/testing/com.segurcel.segurcel`
  - Requisito: Los correos Gmail de los testers deben agregarse previamente en Google Play Console para que puedan presionar **"Convertirse en probador"** e iniciar el contador obligatorio de **14 días**.

---

## 7. 🛠️ CÓDIGO REFACTORIZADO Y COMPONENTES
- `lib/screens/settings_screen.dart` equipado con opciones de **Calificar en Google Play Store** (`rate_app`), **Compartir SegurCel** (`share_app` con `share_plus`), respuesta háptica suave táctil (`HapticFeedback.lightImpact()`), e importación/exportación.
- `lib/widgets/home/password_generator_sheet.dart` equipado con chips de longitud rápida (`12`, `16`, `24`, `32` caracteres) y vibración háptica al copiar.
- `lib/widgets/home/add_edit_entry_sheet.dart` refactorizado con selector desplegable de categorías inteligente, entrada para nueva categoría y margen inferior dinámico `MediaQuery.viewPadding.bottom` + `useSafeArea: true` para evitar superposición con la barra de navegación de Android de 3 botones.
- `lib/screens/setup_screen.dart` refactorizado en componentes modulares (`lib/widgets/pin_creation_form.dart`, `recovery_code_card.dart`, `recovery_confirmation_dialog.dart`).
- `lib/screens/home_screen.dart` refactorizado de 2087 a 360 líneas en componentes modulares en `lib/widgets/home/`.
- `lib/screens/my_devices_screen.dart` adaptado para traducción dinámica mediante `LocalizationService`.
- `lib/screens/login_screen.dart` & `lib/screens/pin_screen.dart` equipados con manejadores de eventos de teclado físico.

---

## 8. 🗺️ HOJA DE RUTA (ROADMAP) Y PRÓXIMOS PASOS
1. **[COMPLETADO] Hito #2 - Versión 1.0.4+5 (Publicado):**
   - Guía interactiva de onboarding de 3 pasos para nuevos usuarios (`OnboardingSheet`).
   - Selector de Tema Adaptativo (Modo Oscuro, Modo Claro y Tema del Sistema - `ThemeService`).
   - Temporizador configurable de auto-bloqueo por inactividad (1 min, 5 min, 15 min, Nunca).
   - Detección dinámica de la tienda de aplicaciones para el botón de "Calificar SegurCel" (`App Store` en iOS, `Google Play` en Android, `segurcel.app` en Web).
   - Lanzamiento oficial del 11º idioma: **Italiano (🇮🇹 Italiano)** en app móvil y Bóveda Web.
   - Binarios re-compilados: `app-release.aab` (57.5 MB) y `app-release.apk` (68.1 MB).
   - Bóveda Web re-desplegada en vivo en Firebase Hosting (`https://segurcel.app`).
2. **[COMPLETADO] Configuración e Inscripción en Apple Developer Program (iOS):**
   - Inscripción completada y pago de US$99/año procesado para la cuenta `amb.uy.dev@gmail.com` (Alejandro Martínez Briao).
   - Ficha creada en App Store Connect: **`SegurCel - Bóveda & 2FA`** (`🟡 iOS 1.0 En preparación para el envío`).
   - Carpeta `ios/Runner/Info.plist` 100% configurada con Face ID, Cámara QR y 11 idiomas declarados.
   - Flujo CI/CD automatizado creado en `.github/workflows/build_ios.yml` para compilación `.ipa` sin necesidad de Mac física.
3. **[EN PROGRESO] Reclutamiento y Ejecución de Pruebas Cerradas (14 Días):**
   - Monitorear el período obligatorio de 14 días consecutivos (8 de 14 días completados con 12 testers activos).
4. **[PRÓXIMO PASO] Hito #3 - Versión 1.0.5 + ASO:**
   - Importación y Exportación de Respaldos Cifrados Locales (`.segurcel` Gratuito / `.json` PRO).
   - Actualización de Ficha de la Tienda de Google Play Console con Descripciones ASO y Galería de Capturas de Pantalla Marqueadas.

Agregando entrada sobre la resolución de capturas iOS...

## 9. ?? LECCIONES APRENDIDAS Y REQUISITOS ESTRICTOS DE APPLE APP STORE
- **Directriz 2.3.10 (Accurate Metadata)**: Apple rechaza tajantemente capturas de pantalla que contengan la barra de estado de Android (iconos de bater�a, wifi, hora) o los botones de navegaci�n inferiores.
- **Resoluciones Obligatorias para App Store Connect**:
  - **iPhone (6.5\")**: Exigen 1284 x 2778 px obligatoriamente.
  - **iPad (13\")**: Exigen 2048 x 2732 px obligatoriamente.
  - Las capturas para iPad deben tomarse idealmente ejecutando el c�digo en Chrome Web con proporciones adaptadas (3:4) para evitar que Apple rechace las im�genes por tener un dise�o de tel�fono rodeado de franjas negras.
- **C�digos Promocionales**: Se debe ocultar cualquier campo de entrada de c�digos promocionales en iOS para evitar rechazos por evadir el sistema de pagos de Apple.
- **EULA**: Es obligatorio incluir enlaces expl�citos a los T�rminos de Uso (EULA) y Pol�ticas de Privacidad en cualquier pantalla de suscripci�n (Paywall).
- **Simulador vs Real**: Las compras In-App y Suscripciones In-App de Apple no se pueden probar correctamente en los simuladores de iOS.

## 10. ?? MANTENIMIENTO DEL ENTORNO DE DESARROLLO (FLUTTER)
- **Cach�s de Compilaci�n:** Las carpetas uild/, .dart_tool/, ios/Pods y macos/Pods pueden llegar a ocupar m�ltiples Gigabytes por cada proyecto. Se pueden limpiar peri�dicamente usando lutter clean y eliminando los Pods sin riesgo de p�rdida de c�digo (se regeneran en la pr�xima compilaci�n).
