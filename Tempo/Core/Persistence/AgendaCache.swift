import Foundation
import CoreData

final class AgendaCache {
    private let persistence: PersistenceController

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    func reemplazarTurnos(empleadoId: String, turnos: [Turno]) async throws {
        let context = persistence.newBackgroundContext()
        let viewContext = persistence.viewContext
        let encoder = JSONEncoder()

        try await context.perform {
            let deleteFetch: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "CachedTurno")
            deleteFetch.predicate = NSPredicate(format: "empleadoId == %@", empleadoId)
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: deleteFetch)
            deleteRequest.resultType = .resultTypeObjectIDs

            let batchResult = try context.execute(deleteRequest) as? NSBatchDeleteResult
            if let deletedIDs = batchResult?.result as? [NSManagedObjectID], !deletedIDs.isEmpty {
                let changes: [AnyHashable: Any] = [NSDeletedObjectsKey: deletedIDs]
                NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [context, viewContext])
            }

            for turno in turnos {
                guard let id = turno.id,
                      let entity = NSEntityDescription.entity(forEntityName: "CachedTurno", in: context)
                else { continue }

                let obj = NSManagedObject(entity: entity, insertInto: context)
                obj.setValue(id, forKey: "turnoId")
                obj.setValue(empleadoId, forKey: "empleadoId")
                obj.setValue(turno.negocioId, forKey: "negocioId")
                obj.setValue(turno.fechaInicio, forKey: "fechaInicio")
                obj.setValue(try encoder.encode(turno), forKey: "payloadJSON")
            }

            if context.hasChanges {
                try context.save()
            }
        }
    }

    func obtenerTurnos(empleadoId: String, desde: Date = Date()) async throws -> [Turno] {
        let context = persistence.newBackgroundContext()
        let decoder = JSONDecoder()

        return try await context.perform {
            let fetch: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CachedTurno")
            fetch.predicate = NSPredicate(format: "empleadoId == %@ AND fechaInicio >= %@", empleadoId, desde as NSDate)
            fetch.sortDescriptors = [NSSortDescriptor(key: "fechaInicio", ascending: true)]

            let rows = try context.fetch(fetch)
            return rows.compactMap { row in
                guard let data = row.value(forKey: "payloadJSON") as? Data else { return nil }
                return try? decoder.decode(Turno.self, from: data)
            }
        }
    }
}
