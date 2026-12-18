
import Foundation
import CoreData

enum TipoOperacionOutbox: String, Codable {
    case marcacionAsistencia
    case subidaMedia
}

struct OperacionPendienteDTO: Identifiable, Equatable {
    var id: String { operacionId }
    let operacionId: String
    let tipoOperacion: TipoOperacionOutbox
    let negocioId: String
    let entidadId: String
    let payloadJSON: Data
    let creadoEn: Date
    let intentos: Int
    let ultimoError: String?
}

final class SyncOutbox {
    private let persistence: PersistenceController

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    func encolar(
        operacionId: String = UUID().uuidString,
        tipo: TipoOperacionOutbox,
        negocioId: String,
        entidadId: String,
        payloadJSON: Data
    ) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let fetch: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "PendingOperation")
            fetch.predicate = NSPredicate(format: "operacionId == %@", operacionId)
            fetch.fetchLimit = 1

            let obj: NSManagedObject
            if let existente = try context.fetch(fetch).first {
                if (existente.value(forKey: "sincronizado") as? Bool) == false {
                    throw TempoError.datosInvalidos("Esta marcación ya está pendiente de sincronizar.")
                }
                obj = existente
            } else {
                guard let entity = NSEntityDescription.entity(forEntityName: "PendingOperation", in: context) else {
                    throw TempoError.datosInvalidos("No existe la entidad PendingOperation en Core Data.")
                }
                obj = NSManagedObject(entity: entity, insertInto: context)
                obj.setValue(operacionId, forKey: "operacionId")
                obj.setValue(Date(), forKey: "creadoEn")
                obj.setValue(0, forKey: "intentos")
            }

            obj.setValue(tipo.rawValue, forKey: "tipoOperacion")
            obj.setValue(negocioId, forKey: "negocioId")
            obj.setValue(entidadId, forKey: "entidadId")
            obj.setValue(payloadJSON, forKey: "payloadJSON")
            obj.setValue(false, forKey: "sincronizado")

            if context.hasChanges {
                try context.save()
            }
        }
    }

    func listarPendientes(negocioId: String? = nil) async throws -> [OperacionPendienteDTO] {
        let context = persistence.newBackgroundContext()
        return try await context.perform {
            let fetch: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "PendingOperation")
            if let negocioId {
                fetch.predicate = NSPredicate(format: "sincronizado == NO AND negocioId == %@", negocioId)
            } else {
                fetch.predicate = NSPredicate(format: "sincronizado == NO")
            }
            fetch.sortDescriptors = [NSSortDescriptor(key: "creadoEn", ascending: true)]

            let rows = try context.fetch(fetch)
            return rows.compactMap { row in
                guard
                    let operacionId = row.value(forKey: "operacionId") as? String,
                    let tipoRaw = row.value(forKey: "tipoOperacion") as? String,
                    let tipo = TipoOperacionOutbox(rawValue: tipoRaw),
                    let negocioId = row.value(forKey: "negocioId") as? String,
                    let entidadId = row.value(forKey: "entidadId") as? String,
                    let payload = row.value(forKey: "payloadJSON") as? Data,
                    let creadoEn = row.value(forKey: "creadoEn") as? Date
                else { return nil }

                return OperacionPendienteDTO(
                    operacionId: operacionId,
                    tipoOperacion: tipo,
                    negocioId: negocioId,
                    entidadId: entidadId,
                    payloadJSON: payload,
                    creadoEn: creadoEn,
                    intentos: (row.value(forKey: "intentos") as? Int) ?? 0,
                    ultimoError: row.value(forKey: "ultimoError") as? String
                )
            }
        }
    }

    func marcarSincronizado(operacionId: String) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let fetch: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "PendingOperation")
            fetch.predicate = NSPredicate(format: "operacionId == %@", operacionId)
            if let obj = try context.fetch(fetch).first {
                obj.setValue(true, forKey: "sincronizado")
                obj.setValue(nil, forKey: "ultimoError")
                if context.hasChanges {
                    try context.save()
                }
            }
        }
    }

    func registrarFallo(operacionId: String, mensajeError: String) async throws {
        let context = persistence.newBackgroundContext()
        try await context.perform {
            let fetch: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "PendingOperation")
            fetch.predicate = NSPredicate(format: "operacionId == %@", operacionId)
            if let obj = try context.fetch(fetch).first {
                let actuales = (obj.value(forKey: "intentos") as? Int) ?? 0
                obj.setValue(actuales + 1, forKey: "intentos")
                obj.setValue(mensajeError, forKey: "ultimoError")
                if context.hasChanges {
                    try context.save()
                }
            }
        }
    }
}
