# Tempo — conexión y base de datos

## Tu base existente se conserva
La app usa el mismo GoogleService-Info.plist de la última versión, con PROJECT_ID **turnojusto** y Bundle ID **com.apliccation.tempo**. No se ha exportado, copiado, editado ni borrado información del servidor. Los datos siguen almacenados en tu Firebase. El ZIP contiene configuración, reglas, índices, cliente y mapa de colecciones, no contraseñas ni una exportación de datos reales.

## Rutas de Firestore (nombres preservados)
| Ruta | Finalidad |
|---|---|
| usuarios/{uid} | Perfil de acceso; ID idéntico a UID de Authentication |
| negocios/{negocioId} | Datos del negocio, administradorId, zonaHoraria, geozona, configuración, tiposTurno |
| negocios/{negocioId}/empleados/{uid} | Ficha, cargo, estado, disponibilidad, ausencias |
| negocios/{negocioId}/empleadosPrivado/{uid} | Correo y edad, restringidos |
| negocios/{negocioId}/turnos/{turnoId} | empleadoId, tipo, fechaInicio Timestamp, duración, fechaFin, estado, version |
| negocios/{negocioId}/feriados/{id} | Días feriados |
| negocios/{negocioId}/solicitudes/{id} | Cobertura/intercambio, participantes, vencimiento y decisión |
| negocios/{negocioId}/asistencias/{turnoId} | Marcaciones por turno, puntualidad y correcciones |
| negocios/{negocioId}/incidencias/{id} | Intentos rechazados e incidencias |
| negocios/{negocioId}/auditoria/{id} | Registro de cambios |
| negocios/{negocioId}/fotos/{uid} | JPEG comprimido |
| negocios/{negocioId}/audios/{solicitudId} | Nota de voz hasta 60 s; participantes/admin |

Authentication gestiona correo, identidad y credenciales. Nunca guardar contraseñas en Firestore.

## Índices — importante para panel e inactivación
Cloud Firestore → Índices → Manuales → Agregar índice. Crea solo los que falten; espera que queden habilitados. Todos con alcance **Colección**, no Grupo de colección.

| Colección | Campo 1 | Campo 2 |
|---|---|---|
| turnos | estado ↑ | fechaInicio ↑ |
| turnos | empleadoId ↑ | fechaInicio ↑ |
| turnos | empleadoId ↑ | estado ↑ |
| auditoria | accion ↑ | fechaHora ↓ |

Respeta mayúsculas de fechaInicio, empleadoId y fechaHora. Firestore añade __name__ automáticamente. Se pueden conservar los índices existentes. El cuarto índice sirve para el filtro de auditoría. El archivo firestore.indexes.json contiene las cuatro definiciones.

Alternativa Firebase CLI, solo tras revisar el proyecto y los índices existentes:

    firebase deploy --only firestore:indexes --project turnojusto

Si la CLI propone borrar índices que no estén en el archivo, rechaza la eliminación. No se ha ejecutado este comando; para principiantes se recomienda crear los índices manualmente.

## Reglas
**Esta actualización sí requiere revisar y publicar reglas nuevas.** Se conserva el control de acceso y las colecciones de la versión anterior; los únicos cambios de reglas son en asistencias. Las cuatro marcaciones propias: no exigen biometría. El booleano biometriaConfirmada se conserva para compatibilidad; se acepta true o false y las nuevas marcas de esta app guardan false. No se modifican documentos anteriores. Creación administrativa de una primera entrada omitida: requiere un administrador activo del negocio, turno publicado/editado que ya empezó, datos coherentes y una auditoría nueva `omision_entrada_{turnoId}` en la misma transacción. Las cuatro marcaciones del empleado conservan validación de sesión, turno, secuencia, hora y GPS o motivo manual; las correcciones de registros existentes y la eliminación de feriados ya eran operaciones autorizadas al administrador.

1. En TurnoJusto → Firestore → Reglas, guarda una copia del contenido actualmente publicado.
2. Compara con firestore.rules. Si las reglas publicadas coinciden con la versión reconstruida anterior, el nuevo archivo reemplaza las anteriores conservando los otros bloques. Si se han personalizado, integra solo los cambios del bloque asistencias; no sobreescribas cambios propios sin revisarlos.
3. Prueba las reglas en el emulador aislado antes de publicar. Después de confirmar el resultado, publica en el proyecto correcto y ejecuta la versión nueva de Xcode.
4. No uses reglas de acceso público. No elimines datos, cuentas, índices ni documentos para aplicar esta actualización. Las reglas anteriores con create/update false en usuarios bloqueaban altas y cambios de estado.

La auditoría de la primera entrada administrativa se exige en reglas mediante getAfter. La auditoría de correcciones existentes y de eliminación de feriados se escribe atómicamente desde la app; las reglas de administrador ya existentes no obligan a crear una auditoría para todas las actualizaciones o borrados de un cliente alterado.

Pruebas en emulador aislado con Node, Java y Firebase CLI (no modifica Firebase real):

    cd rules-tests
    npm install
    cd ..
    ./rules-tests/node_modules/.bin/firebase emulators:exec --project demo-tempo --only firestore "npm --prefix rules-tests test"

Las pruebas cubren aislamiento, privacidad, turnos, alta atómica, cambio obligatorio, inactivación/reactivación, las cuatro marcaciones GPS y manuales sin biometría, rechazo por geozona o falta de motivo, omisión administrativa inicial con auditoría y eliminación de feriados. Deben ejecutarse antes de publicar. Solo se verificó sintaxis JS en este entorno, no las reglas en el emulador.

## Cuenta existente que no puede entrar
Si Authentication muestra la cuenta pero Firestore no tiene usuarios/{uid}, Tempo ahora indica que falta el perfil. No es un problema de correo ficticio. Las reglas no permiten que el usuario se conceda acceso.

1. Authentication → Usuarios: copia el UID exacto.
2. Firestore → Datos → usuarios: busca el documento con ese UID.
3. Identifica el negocio real en el perfil administrador y en negocios/{negocioId}/administradorId. Comprueba que el usuario corresponda a ese negocio.
4. Para un empleado, revisa también negocios/{negocioId}/empleados/{uid} y empleadosPrivado/{uid}.
5. Si los documentos están incompletos, recupera datos de un respaldo o corrige desde una administración autorizada. No inventar negocioId ni asignar rol administrador a un empleado. Si es una cuenta de prueba huérfana, y verificas que no tiene vínculo ni historial, puedes gestionarla desde Authentication y volver a registrar en Equipo. No elimines cuentas reales/vinculadas sin respaldo.
6. Perfil de empleado: email (string), negocioId (string), rol empleado (string), estado activo/inactivo (string), debeCambiarPassword (boolean). creadoPor y createdAt pueden estar ausentes/nulos en perfiles anteriores. Ficha pública necesita nombre, cargo, teléfono, estado, disponibilidad y ausencias (arrays); no alterar historial ni UID.
7. En Xcode Debug, FirebaseMensaje registra código/dominio y enlace del índice si falta. En el iPhone muestra un mensaje comprensible.
8. Inactivo permanece en Authentication pero no puede operar en Firestore. Reactivar desde Equipo → Inactivos → Reactivar. Los turnos por reasignar no se restauran solos.

Antes de presentar, prueba login, cambio obligatorio, alta, inactivación y reactivación, asignación/publicación, asistencia, solicitudes y permisos con un negocio de prueba autorizado.

## Pruebas de aceptación de esta actualización
1. Empleado activo: abre el turno publicado dentro de la geozona. Marca Entrada, Inicio de descanso, Fin de descanso y Salida. Todas deben guardarse sin Face ID ni Touch ID y con biometriaConfirmada=false. Comprueba el rechazo de GPS fuera de zona y la exigencia del motivo en el respaldo manual, para las cuatro acciones. Comprueba que no se pueda repetir o saltar una marcación; no está permitido salir con descanso abierto.
2. Admin: en Panel, selecciona un turno iniciado con entrada omitida → Corregir asistencia → Entrada. Indica hora real no futura y motivo (p. ej. «Empleado olvidó marcar; hora confirmada por supervisor»). Guarda. Debe aparecer asistencia en curso y registro de auditoría, sin GPS ni biometría simulados. Revisa también salida omitida con entrada existente, corrección de una marca existente, hora inválida y reintento.
3. Admin: Más → configuración del negocio → Días feriados. Crea un feriado de prueba; elige Eliminar feriado → Cancelar (debe quedar), luego Eliminar (debe desaparecer tras confirmación). Verifica auditoría. Reabre y confirma que no reaparece. No debe tocar turnos ni asistencias.
4. Estimación: crea feriado de prueba marcado con pago doble; elígelo, introduce 6 horas netas y tarifa S/ 10 por hora. Importe estimado S/ 120. Si la política es pago simple, S/ 60. No constituye cálculo de planilla ni modifica salarios.
5. Prueba con un empleado y otro negocio que no puedan realizar acciones administrativas.

## Comprobar selección de compañeros
1. Como administrador, entra a Equipo: verifica al menos dos empleados activos del mismo negocio y sus fichas completas. La cuenta que inicia la solicitud no aparece como su propio compañero.
2. En Turnos publica un turno futuro para cada empleado. Para intercambio, ambos turnos deben estar en los siguientes 60 días y superar el plazo de anticipación configurado (p. ej., 24 h). Para cobertura basta el turno del solicitante; la disponibilidad se verifica al aprobar.
3. Como empleado abre Mis solicitudes → Nueva solicitud → Intercambio → Mi turno → Compañero. Elige el otro colaborador y su turno, añade un motivo y envía. Después prueba aceptación del compañero y aprobación del administrador.
4. Si se muestra "fichas incompletas", revisa Firestore → Datos → negocios → ID real del negocio → empleados. El documento debe tener el UID correcto, nombre no vacío (string) y estado activo/inactivo (string). Si hay negocioId, debe coincidir con el negocio padre. Verifica también el documento usuarios/{uid} asociado, con rol empleado y estado activo. No cambies roles ni estados solo para evitar las reglas. Preferir reparar la ficha con la administración autorizada o respaldos.
5. Si hay error de permisos o conexión, no se oculta como lista vacía. Reintentar y revisar la consola Xcode. No conceder acceso general a usuarios ni a empleadosPrivado.

En esta actualización no se cambiaron firestore.rules ni firestore.indexes.json respecto a la versión sin Face ID.
