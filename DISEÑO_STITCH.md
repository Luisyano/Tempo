# Tempo · Integración iOS del modelo Stitch

Base: último proyecto Tempo Firebase corregido (derivado de Tempo 5), documento maestro y ZIP `stitch_tempo_ios_app_design.zip`. Se inspeccionaron los 54 diseños de pantalla/estilo y el logo. Se mantiene SwiftUI nativo, los colores azul/cian/violeta, el logo entregado, tarjetas, estados y tab bars únicos por rol. Sin importar HTML ni generar vistas de demostración paralelas.

## Mapa de referencia → destino único
| Referencia Stitch | Vista SwiftUI / destino |
|---|---|
| 01 Admin login/registro | LoginAdminView + RegistroNegocioView |
| 02 Guía de estilo | TempoColors, TempoTypography, TempoMetrics, StitchComponents y componentes compartidos |
| 03 Panel en vivo | PanelAdminView (tarjetas de indicadores, fecha, asistencias reales) |
| 04 Splash | TempoSplashView (logo local) |
| 05 Onboarding negocio | RegistroNegocioView, paso 1 de 5 |
| 06 Onboarding geozona | NegocioConfigView paso 2 + GeozonaPickerView |
| 07 Onboarding reglas | NegocioConfigView paso 3; mismas reglas editables desde Más |
| 08 Primer empleado | EmpleadosListView paso 4 + EmpleadoFormView, misma alta desde Equipo |
| 09 Primer turno opcional | AdminCalendarioView paso 5 + TurnoEditorSheet, mismo editor de Turnos |
| 10 Calendario semanal admin | AdminCalendarioView, cuadrícula y selección por día |
| 11–13 Onboarding empleado | EmpleadoOnboardingView, 3 pasos ilustrativos, una vez por cuenta/dispositivo |
| 14 Crear/editar turno | TurnoEditorSheet, con validación del repositorio |
| 15 Login empleado | LoginView |
| 16 Aprobaciones admin | SolicitudesView(esAdmin: true) |
| 17 Inicio empleado | InicioEmpleadoView, hero y progreso |
| 18 Equipo | EmpleadosListView |
| 19 Mis turnos | MisTurnosView |
| 20 Alta de empleado | EmpleadoFormView |
| 21 Marcar asistencia | MarcarAsistenciaView (GPS para todas las marcaciones, sin biometría) |
| 22–23 Respaldo manual y motivo | MarcacionManualSheet (causa, justificación en una vista) |
| 24 Ficha de empleado | EmpleadoDetalleView + AusenciasView |
| 25 Entrada registrada | EntradaRegistradaView (datos de marcación reales, también sirve para salida/descanso) |
| 26 Asistencia del día/excepciones admin | PanelAdminView (sin segundo panel duplicado) |
| 27 Solicitudes empleado | SolicitudesView(esAdmin: false) |
| 28 Reportes | ReportesView |
| 29 Nueva solicitud | NuevaSolicitudView (cobertura/intercambio; audio opcional) |
| 30 Publicar semana | PublicarSheet |
| 31 Compañeros | CompanerosDisponiblesSheet |
| 32 Configuración | NegocioConfigView |
| 33 Disponibilidad | DisponibilidadView |
| 34 Auditoría | AuditoriaView |
| 35 Historial asistencia | HistorialAsistenciaView (empleado y admin autorizado) |
| 36 Configurar mapa | GeozonaPickerView (mismo mapa inicial y posterior) |
| 37 Perfil | PerfilView |
| 38 Tipos de turno | TiposTurnoView |
| 39 Notificaciones | NotificacionesView (avisos entregados por iOS) |
| 40 Tardanzas | TardanzasView |
| 41 Salida olvidada | CorreccionSheet (solo administrador; conserva auditoría) |
| 42 Copiar semana | CopiarSemanaSheet |
| 43 Excepciones empleado | ExcepcionesView (registros manuales, correcciones, incidencias propias) |
| 44 Feriados | FeriadosView |
| 45 Cambio contraseña | CambiarPasswordView (obligatorio o voluntario, misma vista) |
| 46 Cuenta bloqueada | CuentaBloqueadaView |
| 47 Ausencias | AusenciasView (lectura empleado, registro admin) |
| 48 Selector foto | FotoPicker (galería, compresión JPEG, compartido por alta y perfil) |
| 49 Permiso avisos | NotificacionesPermisoView |
| 50 Reproductor | AudioPlayerView |
| 51 Grabador | AudioRecorderView, máximo 60 segundos |
| 52 Mis solicitudes (otra variante) | SolicitudesView(esAdmin: false), filtros recibidas/enviadas |
| 53 Detalle solicitud | SolicitudDetalleView |
| 54 Detalle turno | TurnoDetalleView, compartida entre roles |
| 55 Logo | Assets.xcassets/TempoLogo.imageset |

## Consolidación
- Se reemplazaron CorreccionRealView, HistorialRealView, PerfilRealView y ConfiguracionRealView por CorreccionSheet, HistorialAsistenciaView, PerfilView y NegocioConfigView respectivamente. Se eliminaron sus prototipos anteriores.
- MisSolicitudesView + SolicitudesAdminView + SolicitudesRealesView → SolicitudesView con parámetro de rol. NuevaSolicitudRealView → NuevaSolicitudView.
- EditorTurnoRealView → TurnoEditorSheet; ReporteRealView → ReportesView.
- MarcarSheet se eliminó: todas las marcaciones se abren en MarcarAsistenciaView. AsistenciaDiaView se consolidó con PanelAdminView. OnboardingFlowView se retiró y reutiliza el registro, configuración y alta originales. No se duplica cierre de sesión en pantalla bloqueada.
- Un tab bar para cada rol; la pantalla de solicitudes es compartida. Varias entradas a una misma vista (por ejemplo historial desde inicio y perfil) reutilizan el mismo tipo, no otra implementación.
- Las vistas didácticas del onboarding empleado están rotuladas como ilustrativas; las vistas operativas no muestran cifras de ejemplo.

## Alcance y comprobaciones pendientes
El diseño se adaptó a SwiftUI, no es una copia píxel por píxel de las capturas. En varios formularios se conservan controles nativos y otras pantallas se combinan en el mismo flujo. El onboarding del administrador tiene cinco etapas guiadas que reutilizan Más/Equipo/Turnos y sus propios formularios; no tiene cinco implementaciones paralelas. La corrección de salida se limita al administrador según el servicio y las reglas; no se añadieron permisos de escritura al empleado. No se calcula saldo anual de vacaciones, no hay solicitud formal de vacaciones por empleado, no se implementó cámara directa (galería sí). Los avisos son locales, no push remotos; el registro no constituye un buzón persistente. El ranking de tardanzas usa datos reales; la descarga CSV se hace desde Reportes. No se garantiza validación de todas las reglas de negocio o de concurrencia.
Se añadió grabación y audio con lote atómico y reglas para participantes, y lectura de incidencias propias; prueba en emulador antes de desplegar. No se modificaron datos de Firebase.
La verificación estática busca definiciones repetidas, referencias retiradas, un único @main y llamadas a pantallas; no demuestra que una sesión pueda llegar a todos los destinos en tiempo de ejecución. El entorno no tiene Xcode ni SDK de iOS. Compila, ejecuta y valida los permisos, audio, GPS y navegación en Mac antes de presentar.

## Reconstrucción actual
Registro, configuración, editor, equipo y panel se ajustaron a tokens y jerarquía visual de Stitch. El panel contiene solicitudes pendientes reales, fotos existentes e indicadores con estados de carga/caché. Equipo permite activar e inactivar. Referencias contiene el ZIP original y el documento maestro.
