# Tempo iOS — instrucciones para continuar con Codex

App nativa SwiftUI para gestionar negocios, colaboradores, turnos, asistencia y solicitudes. Usa el diseño propio de Stitch y el documento maestro. No crear una segunda app ni vistas duplicadas.

- Abrir Tempo.xcodeproj, esquema Tempo, iOS 26.2, Swift 5 y Firebase iOS SDK fijado en Package.resolved.
- Tempo/App y Tempo/Core: arranque, sesión, rutas, servicios, modelos y tokens. Tempo/Features: vistas, repositorios y ViewModels por dominio. Reutilizar la vista canónica de DISEÑO_STITCH.md.
- Referencias/Stitch_original.zip: diseños, HTML y guía visual originales; no usar HTML en runtime.
- Referencias/Documento_maestro_Tempo.pdf: especificación. OCR auxiliar no es fuente definitiva.

## Datos y seguridad
- La asistencia nunca solicita Face ID, Touch ID ni autenticación del dispositivo; mantener GPS o respaldo manual con motivo para las cuatro marcaciones. Conservar el booleano biometriaConfirmada por compatibilidad e historial, escribir false en marcas nuevas.
- Mantener PROJECT_ID turnojusto y Bundle ID com.apliccation.tempo. No sustituir GoogleService-Info.plist por una configuración ficticia.
- Obtener negocioId y uid del perfil autenticado. No codificar IDs, contraseñas ni datos reales en Swift.
- Conservar nombres camelCase, roles administrador/empleado y estados activo/inactivo. Mesero es cargo laboral.
- No desplegar reglas, crear índices, importar datos, resetear cuentas o borrar documentos en producción sin instrucción expresa y respaldo verificado. No usar reglas públicas.
- Altas y cambios de estado requieren batch coherente, mantener historial/auditoría. Si falla la red, examinar Authentication y Firestore antes de reintentar. No dejar que el cliente conceda roles para arreglar cuentas huérfanas.
- No imprimir contraseñas, tokens ni datos personales. Datos de muestra solo en pruebas o previews.
- Al modificar consultas, revisar firestore.indexes.json. Errores de UI: FirebaseMensaje.explicar; mantener diagnóstico en consola Debug.

## Verificación
1. python3 scripts/verificar_proyecto.py y python3 scripts/verificar_vistas.py.
2. En Mac: scripts/validar_mac.sh; después simulador y pruebas de integración en un proyecto de prueba autorizado.
3. Compilar reglas en emulador demo-tempo (BASE_DE_DATOS.md). No usar turnojusto en pruebas destructivas.
4. Revisar estados cargando, vacío, error, sin conexión y autenticación. No declarar compilado/probado lo que no se haya ejecutado.
