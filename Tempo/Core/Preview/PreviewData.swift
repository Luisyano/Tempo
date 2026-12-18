import Foundation
import FirebaseFirestore

enum PreviewData {
    
    // MARK: - Empleados de Prueba
    static let empleadoJuan = Empleado(
        id: "77777777-7777-7777-7777-777777777777",
        negocioId: "11111111-1111-1111-1111-111111111111",
        nombre: "Juan Pérez",
        cargo: "Mesero",
        telefono: "912345678",
        estado: .activo,
        notasDisponibilidad: "Solo mañanas",
        fechaAlta: Date(),
        fechaInactivacion: nil,
        updatedAt: Date(),
        disponibilidad: [],
        ausencias: []
    )
    
    static let empleadoMaria = Empleado(
        id: "88888888-8888-8888-8888-888888888888",
        negocioId: "11111111-1111-1111-1111-111111111111",
        nombre: "María López",
        cargo: "Cocina",
        telefono: "923456789",
        estado: .activo,
        notasDisponibilidad: "Solo tardes",
        fechaAlta: Date(),
        fechaInactivacion: nil,
        updatedAt: Date(),
        disponibilidad: [],
        ausencias: []
    )
    
    // MARK: - Turnos de Prueba
    static let turnoManana = Turno(
        id: "aaaaaaaa-0000-0000-0000-000000000001",
        negocioId: "11111111-1111-1111-1111-111111111111",
        empleadoId: "77777777-7777-7777-7777-777777777777",
        tipoTurnoId: "33333333-3333-3333-3333-333333333333",
        tipoNombre: "Mañana",
        fechaInicio: Calendar.current.date(byAdding: .day, value: 1, to: Date())!,
        duracionHoras: 6.0,
        fechaFin: Calendar.current.date(byAdding: .hour, value: 6, to: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)!,
        estado: .publicado,
        version: 1,
        creadoPor: "66666666-6666-6666-6666-666666666666",
        fechaPublicacion: Date(),
        updatedAt: Date()
    )
    
    static let turnoTarde = Turno(
        id: "aaaaaaaa-0000-0000-0000-000000000002",
        negocioId: "11111111-1111-1111-1111-111111111111",
        empleadoId: "77777777-7777-7777-7777-777777777777",
        tipoTurnoId: "44444444-4444-4444-4444-444444444444",
        tipoNombre: "Tarde",
        fechaInicio: Calendar.current.date(byAdding: .day, value: 2, to: Date())!,
        duracionHoras: 6.0,
        fechaFin: Calendar.current.date(byAdding: .hour, value: 6, to: Calendar.current.date(byAdding: .day, value: 2, to: Date())!)!,
        estado: .publicado,
        version: 1,
        creadoPor: "66666666-6666-6666-6666-666666666666",
        fechaPublicacion: Date(),
        updatedAt: Date()
    )
    
    static let turnosMock = [turnoManana, turnoTarde]
    
    // MARK: - Configuración y Negocio
    static let geozonaMock = Geozona(
        latitud: -12.1219,
        longitud: -77.0297,
        nombre: "Sede Principal",
        radioMetros: 200.0
    )
    
    static let configuracionMock = ConfiguracionNegocio(
        descansoHabilitado: true,
        descansoMinimoHoras: 8.0,
        horasAnticipacionSolicitud: 24,
        nombreDescanso: "Almuerzo",
        toleranciaMinutos: 10
    )
    
    static let negocioMock = Negocio(
        id: "11111111-1111-1111-1111-111111111111",
        nombre: "Restaurante El Buen Sabor",
        direccion: "Av. Larco 123, Miraflores",
        telefono: "987654321",
        administradorId: "66666666-6666-6666-6666-666666666666",
        zonaHoraria: "America/Lima",
        configuracionCompleta: true,
        createdAt: Date(),
        updatedAt: Date(),
        configuracion: configuracionMock,
        geozona: geozonaMock,
        tiposTurno: []
    )
    
    // MARK: - Asistencias de Prueba
    static let marcacionMock = Marcacion(
        fechaHoraDispositivo: Date(),
        fechaRecepcionServidor: Date(),
        registradoOffline: false,
        metodo: .ubicacion,
        latitud: -12.1219,
        longitud: -77.0297,
        distanciaMetros: 38.0,
        dentroGeozona: true,
        biometriaConfirmada: false,
        motivoManual: nil,
        sospechosa: false,
        correccion: nil
    )
    
    static let asistenciaMock = Asistencia(
        id: "dddddddd-0000-0000-0000-000000000001",
        empleadoId: "77777777-7777-7777-7777-777777777777",
        estado: .enCurso,
        puntual: true,
        minutosTardanza: 0,
        toleranciaAplicada: 10,
        puntualCorregido: nil,
        minutosTardanzaCorregido: nil,
        marcaciones: MarcacionesJornada(entrada: marcacionMock, inicioDescanso: nil, finDescanso: nil, salida: nil)
    )
    
    // MARK: - Solicitudes de Prueba
    static let solicitudMock = Solicitud(
        id: "solicitud_1",
        negocioId: "11111111-1111-1111-1111-111111111111",
        tipo: .cobertura,
        solicitanteId: "77777777-7777-7777-7777-777777777777",
        companeroId: "88888888-8888-8888-8888-888888888888",
        participantesIds: ["77777777-7777-7777-7777-777777777777", "88888888-8888-8888-8888-888888888888"],
        reasignaciones: [],
        motivoTexto: "Tengo una cita médica de emergencia y no podré asistir.",
        tieneAudio: true,
        estado: .pendienteCompanero,
        fechaCreacion: Date(),
        fechaLimite: Calendar.current.date(byAdding: .hour, value: 24, to: Date())!,
        fechaRespuestaCompanero: nil,
        fechaDecisionAdmin: nil,
        fechaCancelacion: nil,
        fechaVencimiento: nil,
        decididoPor: nil,
        justificacionRechazo: nil
    )
    
    // MARK: - Usuario / Cuenta de Prueba
    static let usuarioMock = UsuarioCuenta(
        id: "77777777-7777-7777-7777-777777777777",
        negocioId: "11111111-1111-1111-1111-111111111111",
        email: "juan@buensabor.com",
        rol: .empleado,
        estado: .activo,
        debeCambiarPassword: false,
        creadoPor: "66666666-6666-6666-6666-666666666666",
        createdAt: Date()
    )
}