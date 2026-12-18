# Tempo · reconstrucción nativa iOS / SwiftUI + Firebase

Proyecto completo basado en el código de Tempo y el diseño propio de Google Stitch, más el Documento Maestro Tempo. Conserva la arquitectura, el esquema de Firestore y el proyecto Firebase existente. Esta versión reorganiza flujos y corrige problemas de las versiones anteriores.

## Abrir en Xcode
1. Descomprime el ZIP y abre **Tempo.xcodeproj** con Xcode compatible con iOS 26.2 o superior.
2. Elige esquema **Tempo**. Se mantiene Bundle ID com.apliccation.tempo y Firebase iOS SDK 13.2.0 fijado en Package.resolved.
3. Espera la resolución de Swift Package Manager. Si hace falta: File → Packages → Resolve Package Versions.
4. Elige simulador iPhone compatible. En dispositivo real, elige tu equipo de firma en Signing & Capabilities.
5. ⌘B para compilar, ⌘R para ejecutar, ⌘U para pruebas.
6. GoogleService-Info.plist está incluido y apunta a TurnoJusto; no lo sustituyas ni crees nueva base de datos.
7. Sigue BASE_DE_DATOS.md: añade los índices que falten, confirma reglas y revisa perfiles existentes. No se ha publicado ninguna regla ni modificado datos reales.

## Funciones incluidas
- Acceso empleado y administrador con ruta por rol de Firestore, recuperación de contraseña, cambio obligatorio y cuenta bloqueada.
- Registro del negocio y cinco etapas iniciales: negocio, geozona, reglas, primer colaborador y primer turno opcional. Reutiliza configuración, equipo y turnos.
- Panel por fecha, escucha de turnos y asistencia, indicadores reales, alertas, solicitudes pendientes y distinción de caché/servidor.
- Equipo con fotos existentes o iniciales, buscador, filtro, alta, ficha privada, ausencias, inactivación/reactivación atómica y auditoría.
- Calendario semanal, editor de horarios, validación, copiar semana, publicar borradores, cancelar y reasignar.
- Empleado: onboarding, turnos reales, entrada, inicio/fin de descanso y salida sin Face ID ni Touch ID (GPS o manual con motivo), historial, excepciones, perfil y disponibilidad.
- Solicitudes de cobertura e intercambio, respuesta del compañero, aprobación/rechazo del administrador, motivo y audio.
- Configuración geozona, reglas, tipos, feriados (alta, eliminación confirmada con auditoría y estimación de pago por horas), reportes CSV, auditoría, tardanzas.
- Caché persistente y outbox Core Data, avisos/recordatorios locales, diagnósticos de Firebase sin URL técnica en pantalla.

## Actualización: asistencia sin biometría, feriados y corrección de asistencia
- Ninguna de las cuatro marcaciones solicita Face ID ni Touch ID; todas conservan sesión activa, turno y validación GPS. Si es manual, requiere un motivo y se conserva el registro para revisión. Se retiró el servicio biométrico y el permiso iOS. El campo biometriaConfirmada permanece por compatibilidad con el historial y la cola offline, y se guarda false en las nuevas marcaciones.
- Administrador: se admite crear la asistencia cuando se omitió la entrada, con una justificación, fecha del turno y auditoría obligatoria en la misma transacción. La corrección de una marca existente conserva su hora original y se valida el orden.
- Feriados: el administrador puede eliminar el feriado confirmado y queda constancia en auditoría. No borra turnos ni asistencias. La estimación toma horas netas y tarifa en soles ingresadas manualmente y aplica el multiplicador configurado (1 o 2). No es una planilla legal ni calcula remuneraciones, descuentos o beneficios automáticamente.
- **Importante:** las reglas de Firestore deben actualizarse para esta versión. Respaldar las publicadas, comparar el archivo y probarlo en un emulador o proyecto de prueba antes de publicar. No se desplegaron reglas ni se modificó la base real. Consulta BASE_DE_DATOS.md.

## Correcciones anteriores
- Cuenta en Authentication sin documento usuarios: mensaje específico y guía de recuperación segura.
- Login confirma inicialmente el perfil en servidor; inactivo se dirige a pantalla de bloqueo. No se altera historial.
- Alta secundaria conserva sesión de administrador. Revierte una cuenta recién creada solo ante rechazo definitivo permissionDenied; si hay incertidumbre de red no la borra antes de revisar.
- Inactivación actualiza usuario y ficha, registra auditoría y marca turnos futuros por reasignar con incremento de versión. Reactivar devuelve acceso sin restaurar turnos.
- Se incorporan índices y mensajes para distinguir permiso, índice, documento ausente y conexión.
- ExcepcionesView conserva descomposición de expresión que ocasionaba error de type-check de Xcode.

## Contenido
- Tempo/ — código fuente, assets, Firebase.
- TempoTests/ — pruebas XCTest.
- firestore.rules, firestore.indexes.json, firebase.json — configuración local de backend.
- rules-tests/ — pruebas aisladas.
- DISEÑO_STITCH.md — mapa de pantallas de referencia a SwiftUI.
- Referencias/ — ZIP Stitch, documento maestro PDF y OCR auxiliar, fuera del target.
- BASE_DE_DATOS.md — índices, conexión y recuperación.
- AGENTS.md — instrucciones para Codex.
- VALIDACION.md — comprobaciones realizadas y pendientes.
- scripts/validar_mac.sh — verificación en Mac sin despliegue.

## Limitaciones y prueba real
Adaptación nativa al Stitch, no reproducción exacta píxel por píxel; algunas pantallas comparten implementación. La interfaz de iOS 26 puede variar visualmente. 
Este entorno no cuenta con Xcode ni SDK iOS, ni acceso autenticado a Firebase. No se certificó compilación, ejecución iPhone, reglas en emulador, seguridad de concurrencia, offline ni paridad visual completa. Sigue VALIDACION.md.
No hay push remotas, saldo anual automático de vacaciones, solicitud formal de vacaciones ni cámara directa; se conservan galería, ausencias y avisos locales. Para resistir clientes alterados, la ubicación requiere un backend confiable; quitar la biometría reduce la verificación de identidad por marcación. La consulta previa de turnos a inactivación puede competir con operaciones simultáneas; probar concurrencia antes de usar en producción.

## Actualización: selección de compañeros
- El selector consulta directamente el directorio público del negocio al abrirse, sin depender de una lista precargada por la pantalla padre. Usa nombre, cargo, estado e ID de documento, no exige disponibilidad, ausencias o teléfono para listar.
- Una ficha incompatible no oculta las demás. Se indica cuántas fichas necesitan revisión, si no existen otros activos o si la búsqueda no tiene coincidencias.
- Si Firestore devuelve un error, se muestra y se permite reintentar. En intercambio se indican los turnos elegibles dentro del horizonte actual de 60 días y con el plazo configurado. Se mantiene la validación de conflictos al aprobar.
- No cambian las reglas de Firestore, índices, datos, ni la retirada de biometría. Se usó como base la versión anterior sin Face ID. Si ya se publicaron sus reglas, no es necesario volver a publicarlas.
