import Foundation
import FirebaseFirestore

enum FirestorePaths {
    static func db() -> Firestore {
        FirebaseSetup.configurarSiHaceFalta()
        return Firestore.firestore()
    }

    // Colecciones raíz
    static func usuarios() -> CollectionReference {
        db().collection("usuarios")
    }

    static func usuario(uid: String) -> DocumentReference {
        usuarios().document(uid)
    }

    static func negocios() -> CollectionReference {
        db().collection("negocios")
    }

    static func negocio(negocioId: String) -> DocumentReference {
        negocios().document(negocioId)
    }

    // Subcolecciones por negocio
    static func empleados(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("empleados")
    }

    static func empleado(negocioId: String, empleadoId: String) -> DocumentReference {
        empleados(negocioId: negocioId).document(empleadoId)
    }

    static func empleadosPrivado(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("empleadosPrivado")
    }

    static func empleadoPrivado(negocioId: String, empleadoId: String) -> DocumentReference {
        empleadosPrivado(negocioId: negocioId).document(empleadoId)
    }

    static func turnos(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("turnos")
    }

    static func turno(negocioId: String, turnoId: String) -> DocumentReference {
        turnos(negocioId: negocioId).document(turnoId)
    }

    static func solicitudes(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("solicitudes")
    }

    static func solicitud(negocioId: String, solicitudId: String) -> DocumentReference {
        solicitudes(negocioId: negocioId).document(solicitudId)
    }

    static func asistencias(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("asistencias")
    }

    static func asistencia(negocioId: String, turnoId: String) -> DocumentReference {
        asistencias(negocioId: negocioId).document(turnoId)
    }

    static func incidencias(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("incidencias")
    }

    static func feriados(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("feriados")
    }

    static func auditoria(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("auditoria")
    }

    static func fotos(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("fotos")
    }

    static func foto(negocioId: String, empleadoId: String) -> DocumentReference {
        fotos(negocioId: negocioId).document(empleadoId)
    }

    static func audios(negocioId: String) -> CollectionReference {
        negocio(negocioId: negocioId).collection("audios")
    }

    static func audio(negocioId: String, solicitudId: String) -> DocumentReference {
        audios(negocioId: negocioId).document(solicitudId)
    }
}
