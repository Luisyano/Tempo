# Validación de la reconstrucción de Tempo

## Realizado en este entorno
- Verificación estática: 136 archivos Swift en el target, 61 declaraciones de vistas, 1 único @main. No se detectaron nombres duplicados, referencias retiradas ni pantallas Feature sin llamada en el análisis heurístico.
- Se verificaron los archivos XML/plist/JSON, assets, los cuatro índices compuestos con sus nombres exactos, configuración Firebase y coincidencia de Bundle ID.
- GoogleService-Info.plist y Package.resolved conservan el contenido de la versión reconstruida anterior. Las reglas cambiaron únicamente en asistencias para las cuatro marcaciones sin biometría; se mantiene la creación administrativa auditada.
- Se comprobó la integridad del ZIP Stitch (55 capturas de referencia) y la presencia del documento maestro.
- Se verificó sintaxis JS de pruebas de reglas y sintaxis Bash del script de validación.
- Se mantuvieron 6 archivos XCTest, incluyendo secuencia con marcaciones no biométricas y cálculo estimado. Las pruebas de reglas incluyen las cuatro marcaciones GPS y manuales sin biometría, validación de geozona y motivo, creación administrativa auditada y eliminación de feriados.
- Comparación con el proyecto Firebase corregido anterior: 43 archivos Swift existentes modificados; se añadieron un helper de errores, nuevas pruebas, referencias y documentación.
- No se han hecho escrituras ni lecturas autenticadas contra el Firebase de producción.

## Pendiente, requiere Mac y entorno autorizado
- Compilar y ejecutar la app en Xcode con el SDK indicado y resolver dependencias.
- Ejecutar XCTest. Verificación automatizada en Mac:
  
      ./scripts/validar_mac.sh 'platform=iOS Simulator,name=iPhone 17 Pro'

  Cambiar destino si el nombre de simulador difiere. No realiza despliegue Firebase. Las pruebas unitarias no deben escribir en el servicio real.
- Ejecutar el emulador de reglas demo-tempo como indica BASE_DE_DATOS.md (no se encontraba Firebase CLI/emulador disponible).
- Verificar visualmente las pantallas en el simulador frente a las referencias de Stitch. Revisar tamaño de texto, accesibilidad, safe areas y navegación por tabs. No se hizo render del código SwiftUI en este entorno.
- Validar comportamiento de listeners y metadatos en la app, servidor y caché, y cierre de sesión.
- Probar alta del negocio, geozona, reglas, turno/empleado opcionales; registrar solo cuentas propias autorizadas.
- Probar login administrador, empleado, cuenta inactiva, perfil huérfano y cambio obligatorio.
- Verificar alta administrada, foto, filtro y cambio de estado: ambos perfiles se actualizan; un empleado no puede activarse solo ni operar en otro negocio; conservar historial y turnos por reasignar.
- Crear turno, publicar, comprobar asignación; confirmar validación de disponibilidad, reposo y ausencias.
- Verificar solicitudes de cobertura/intercambio, audio, aprobación y rechazo; probar concurrencia.
- Probar entrada, inicio/fin de descanso y salida sin Face ID/Touch ID con ubicación física/simulada, manual y offline, reconexión, duplicados, omisión administrativa y corrección, feriados, cálculo estimado, CSV y auditoría.
- Probar notificaciones locales y permisos. No se implementa push remoto.
- Para producción: verificar reglas actuales, índices habilitados, consistencia UID, respaldos, costos de consultas/listeners y permisos; evaluar backend confiable y App Check.

Resultado: las verificaciones estáticas pasaron. Compilación y ejecución iOS, emulador de reglas y paridad visual NO verificadas. No afirmar que las pruebas XCTest o Firestore se ejecutaron.

## Alcance de la actualización
Se conservó el mismo proyecto Firebase, identificador de aplicación y diseño base. No se agregaron vistas duplicadas ni librerías. No se realizó un cálculo legal de planilla. No se ejecutaron Xcode ni emulador de Firestore y no se publicó ninguna regla; se verificó sintaxis de JavaScript, estructura y referencias del proyecto, no ejecución de las pruebas.

## Selección de compañeros
- Se añadió una prueba XCTest de fichas válidas e incompatibles, búsqueda y exclusión de la propia cuenta/inactivos, y una prueba de reglas de lectura pública restringida al negocio.
- Las comprobaciones estáticas de fuentes, vistas y sintaxis de las pruebas JS pasaron. No se ejecutó Xcode, XCTest ni el emulador de Firestore. No se consultaron datos reales del negocio, por lo que no se puede confirmar cuál fue el error concreto de carga en el simulador del usuario.
