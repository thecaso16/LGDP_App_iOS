import Foundation
import CoreData
import FirebaseFirestore
import FirebaseAuth
import UIKit

class PedidoService {
    static let shared = PedidoService()
    
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    // MARK: - Finalizar Pedido (Local -> Firebase)
    func finalizarPedido(completion: @escaping (Bool) -> Void) {
        let carrito = CarritoManager.shared
        // Obtenemos el UID real de Firebase Auth para mayor seguridad
        let usuarioActualId = Auth.auth().currentUser?.uid ?? "desconocido"
        let pedidoId = UUID().uuidString
        let numPedido = generarNumeroPedidoDelDia()
        
        // 1. Crear el Pedido en Core Data
        let nuevoPedido = PedidoEntity(context: context)
        nuevoPedido.pedidoId = pedidoId
        nuevoPedido.numeroPedido = numPedido
        nuevoPedido.fecha = Date()
        nuevoPedido.total = carrito.total
        nuevoPedido.usuarioId = usuarioActualId
        nuevoPedido.estado = EstadoPedido.Pendiente.rawValue
        nuevoPedido.sincronizado = false
        nuevoPedido.nombreCliente = carrito.nombreCliente
        
        // 2. Crear y Vincular Detalles (con Array para Firebase)
        var detallesParaFirebase: [[String: Any]] = []
        
        for item in carrito.items {
            let detalle = PedidoDetalleEntity(context: context)
            detalle.productoId = item.productoId
            detalle.nombreProducto = item.nombre
            detalle.cantidad = Int32(item.cantidad)
            detalle.precioUnitario = item.precio
            detalle.comentario = item.comentario
            detalle.pedidoPadre = nuevoPedido // Establece la relación One-to-Many
            
            // Preparamos el diccionario para Firebase al mismo tiempo
            let dictDetalle: [String: Any] = [
                "productoId": item.productoId,
                "nombreProducto": item.nombre,
                "cantidad": item.cantidad,
                "precioUnitario": item.precio,
                "comentario": item.comentario ?? ""
            ]
            detallesParaFirebase.append(dictDetalle)
        }
        
        // 3. Datos finales para Firebase
        let pedidoData: [String: Any] = [
            "pedidoId": pedidoId,
            "numeroPedido": Int(numPedido),
            "fecha": Timestamp(date: Date()), // Usar Timestamp de Firebase
            "total": carrito.total,
            "usuarioId": usuarioActualId,
            "estado": EstadoPedido.Pendiente.rawValue,
            "nombreCliente": carrito.nombreCliente ?? "",
            "detalles": detallesParaFirebase
        ]
        
        do {
            try context.save() // Guardar en Core Data primero
            
            // 4. Subir a Firebase
            let db = Firestore.firestore()
            db.collection("pedidos").document(pedidoId).setData(pedidoData) { error in
                if error == nil {
                    nuevoPedido.sincronizado = true
                    try? self.context.save()
                    print("DEBUG: Pedido subido inmediatamente.")
                } else {
                    print("DEBUG: Guardado solo local (sin conexión). Se subirá al recuperar red.")
                }
                // Siempre devolvemos true porque el pedido YA se guardó en Core Data con éxito
                completion(true)
            }
        } catch {
            completion(false)
        }
    }
    
    // Método para actualizar estado (Atendido/Cancelado)
    func actualizarEstadoPedido(pedidoId: String, nuevoEstado: EstadoPedido, completion: @escaping (Bool) -> Void) {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "pedidoId == %@", pedidoId)
        
        do {
            if let entity = try context.fetch(request).first {
                // Actualización Local
                entity.estado = nuevoEstado.rawValue
                entity.sincronizado = false
                try context.save()
                
                // Actualización Firebase (Estilo simple)
                let db = Firestore.firestore()
                db.collection("pedidos").document(pedidoId).updateData([
                    "estado": nuevoEstado.rawValue
                ]) { error in
                    if error == nil {
                        entity.sincronizado = true
                        try? self.context.save()
                    }
                    completion(error == nil)
                }
            }
        } catch {
            completion(false)
        }
    }
    
    // MARK: - Firebase Upload (Single)
    private func subirPedidoAFirebase(pedido: PedidoEntity, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        
        // CORRECCIÓN: Acceso seguro al Set de detalles
        let detallesSet = pedido.detalles as? Set<PedidoDetalleEntity> ?? []
        
        let detallesData = detallesSet.map { detalle -> [String: Any] in
            return [
                "productoId": detalle.productoId ?? "",
                "nombreProducto": detalle.nombreProducto ?? "",
                "cantidad": Int(detalle.cantidad),
                "precioUnitario": detalle.precioUnitario,
                "comentario": detalle.comentario ?? ""
            ]
        }
        
        let pedidoData: [String: Any] = [
            "pedidoId": pedido.pedidoId ?? "",
            "fecha": pedido.fecha ?? Date(),
            "total": pedido.total,
            "usuarioId": pedido.usuarioId ?? "desconocido",
            "estado": pedido.estado ?? "pendiente",
            "nombreCliente": pedido.nombreCliente ?? "",
            "detalles": detallesData
        ]
        
        db.collection("pedidos").document(pedido.pedidoId!).setData(pedidoData) { error in
            if let error = error {
                print("Error al sincronizar con Firebase: \(error.localizedDescription)")
                completion(false)
            } else {
                print("Pedido sincronizado exitosamente")
                pedido.sincronizado = true
                try? self.context.save()
                completion(true)
            }
        }
    }
    
    // MARK: - Sincronizar Pendientes (Subida Offline)
    func sincronizarPedidosPendientes() {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "sincronizado == %@", NSNumber(value: false))
        
        do {
            let pendientes = try context.fetch(request)
            for pedido in pendientes {
                subirPedidoAFirebase(pedido: pedido) { _ in }
            }
        } catch {
            print("Error al buscar pedidos pendientes: \(error)")
        }
    }
    
    // MARK: - Sincronizar Recientes (Bajada desde Firebase)
    func sincronizarPedidosRecientes(usuarioId: String, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        let hace24Horas = Calendar.current.date(byAdding: .hour, value: -24, to: Date()) ?? Date()
        
        db.collection("pedidos")
            .whereField("fecha", isGreaterThan: hace24Horas)
            .getDocuments { snapshot, error in
                guard let docs = snapshot?.documents else {
                    completion(false)
                    return
                }
                
                for doc in docs {
                    let data = doc.data()
                    let id = doc.documentID
                    
                    if !self.existePedidoEnCoreData(id: id) {
                        let nuevo = PedidoEntity(context: self.context)
                        nuevo.pedidoId = id
                        nuevo.total = data["total"] as? Double ?? 0.0
                        nuevo.estado = data["estado"] as? String ?? "pendiente"
                        nuevo.fecha = (data["fecha"] as? Timestamp)?.dateValue()
                        nuevo.usuarioId = data["usuarioId"] as? String
                        nuevo.nombreCliente = data["nombreCliente"] as? String
                        nuevo.sincronizado = true
                        
                        // --- AQUÍ SE INCLUYE LA RECONSTRUCCIÓN DE DETALLES ---
                        if let detallesArray = data["detalles"] as? [[String: Any]] {
                            for detData in detallesArray {
                                let detalle = PedidoDetalleEntity(context: self.context)
                                detalle.productoId = detData["productoId"] as? String
                                detalle.nombreProducto = detData["nombreProducto"] as? String
                                detalle.cantidad = Int32(detData["cantidad"] as? Int ?? 0)
                                detalle.precioUnitario = detData["precioUnitario"] as? Double ?? 0.0
                                detalle.comentario = detData["comentario"] as? String
                                
                                // Vincular el detalle al pedido padre (Relación Core Data)
                                detalle.pedidoPadre = nuevo
                            }
                        }
                    }
                }
                try? self.context.save()
                completion(true)
            }
    }
    
    private func generarNumeroPedidoDelDia() -> Int32 {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        
        // Filtramos por el inicio del día de hoy
        let calendar = Calendar.current
        let hoy = calendar.startOfDay(for: Date())
        request.predicate = NSPredicate(format: "fecha >= %@", hoy as NSDate)
        
        do {
            let pedidosHoy = try context.fetch(request)
            let maxNumero = pedidosHoy.map { $0.numeroPedido }.max() ?? 0
            return maxNumero + 1
        } catch {
            return 1
        }
    }
    
    private func existePedidoEnCoreData(id: String) -> Bool {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "pedidoId == %@", id)
        let count = try? context.count(for: request)
        return (count ?? 0) > 0
    }
    
    func cambiarEstadoPedido(pedido: PedidoEntity, nuevoEstado: EstadoPedido, completion: @escaping (Bool) -> Void) {
        pedido.estado = nuevoEstado.rawValue
        pedido.sincronizado = false // Para que se vuelva a subir con el nuevo estado
        
        do {
            try context.save()
            // Actualizar en Firebase inmediatamente
            subirPedidoAFirebase(pedido: pedido) { exito in
                completion(exito)
            }
        } catch {
            completion(false)
        }
    }
    
    // Escucha cambios en Firebase y actualiza Core Data automáticamente
    func escucharPedidosEnTiempoReal() {
        let db = Firestore.firestore()
        let hoy = Calendar.current.startOfDay(for: Date())
        
        // Escuchamos solo los pedidos de hoy
        db.collection("pedidos")
            .whereField("fecha", isGreaterThan: Timestamp(date: hoy))
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else { return }
                
                for doc in documents {
                    let data = doc.data()
                    let id = doc.documentID
                    // Reutilizamos tu lógica de actualizar o crear para mantener Core Data al día
                    self.sincronizarPedidoIndividual(id: id, data: data)
                }
                
                // Avisamos a la UI que hay data nueva
                NotificationCenter.default.post(name: NSNotification.Name("PedidosActualizados"), object: nil)
            }
    }
    
    private func sincronizarPedidoIndividual(id: String, data: [String: Any]) {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "pedidoId == %@", id)
        
        let entity = (try? context.fetch(request).first) ?? PedidoEntity(context: context)
        
        // Datos de cabecera (ya lo tienes)
        entity.pedidoId = id
        entity.estado = data["estado"] as? String ?? "pendiente"
        entity.total = data["total"] as? Double ?? 0.0
        entity.nombreCliente = data["nombreCliente"] as? String
        entity.numeroPedido = Int32(data["numeroPedido"] as? Int ?? 0)
        entity.fecha = (data["fecha"] as? Timestamp)?.dateValue()
        entity.sincronizado = true
        
        // --- AÑADE ESTO: Sincronizar Detalles ---
        if let detallesFirebase = data["detalles"] as? [[String: Any]] {
            // Opcional: Limpiar detalles viejos para evitar duplicados al actualizar
            if let detallesViejos = entity.detalles as? Set<PedidoDetalleEntity> {
                for det in detallesViejos { context.delete(det) }
            }
            
            for detData in detallesFirebase {
                let nuevoDetalle = PedidoDetalleEntity(context: context)
                nuevoDetalle.nombreProducto = detData["nombreProducto"] as? String
                nuevoDetalle.cantidad = Int32(detData["cantidad"] as? Int ?? 0)
                nuevoDetalle.precioUnitario = detData["precioUnitario"] as? Double ?? 0.0
                nuevoDetalle.comentario = detData["comentario"] as? String
                nuevoDetalle.pedidoPadre = entity // Vínculo vital
            }
        }
        
        try? context.save()
    }
    
    // MARK: - Sincronizar Todo el Historial (Bajada desde Firebase)
    func sincronizarHistorialCompleto(usuarioId: String) {
        let db = Firestore.firestore()
        
        // Consultamos todos los pedidos del usuario actual
        db.collection("pedidos")
            .whereField("usuarioId", isEqualTo: usuarioId)
            .getDocuments { snapshot, error in
                
                guard let docs = snapshot?.documents else {
                    print("DEBUG: Error al bajar historial: \(error?.localizedDescription ?? "Sin datos")")
                    return
                }
                
                print("DEBUG: Sincronizando \(docs.count) pedidos desde Firebase...")
                
                for doc in docs {
                    let data = doc.data()
                    let id = doc.documentID
                    
                    // 1. Buscamos si el pedido ya existe en Core Data
                    let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
                    request.predicate = NSPredicate(format: "pedidoId == %@", id)
                    
                    let entity: PedidoEntity
                    if let existente = try? self.context.fetch(request).first {
                        entity = existente
                    } else {
                        entity = PedidoEntity(context: self.context)
                    }
                    
                    // 2. Actualizar Cabecera
                    entity.pedidoId = id
                    entity.estado = data["estado"] as? String ?? "Pendiente"
                    entity.total = data["total"] as? Double ?? 0.0
                    entity.nombreCliente = data["nombreCliente"] as? String
                    entity.numeroPedido = Int32(data["numeroPedido"] as? Int ?? 0)
                    entity.usuarioId = data["usuarioId"] as? String
                    entity.sincronizado = true
                    
                    if let ts = data["fecha"] as? Timestamp {
                        entity.fecha = ts.dateValue()
                    }
                    
                    // 3. Reconstruir Detalles (Para que los reportes y detalles funcionen)
                    if let detallesArray = data["detalles"] as? [[String: Any]] {
                        // Limpiamos detalles previos para evitar duplicados en la relación
                        if let detallesViejos = entity.detalles as? Set<PedidoDetalleEntity> {
                            for det in detallesViejos { self.context.delete(det) }
                        }
                        
                        for detData in detallesArray {
                            let nuevoDetalle = PedidoDetalleEntity(context: self.context)
                            nuevoDetalle.nombreProducto = detData["nombreProducto"] as? String
                            nuevoDetalle.cantidad = Int32(detData["cantidad"] as? Int ?? 0)
                            nuevoDetalle.precioUnitario = detData["precioUnitario"] as? Double ?? 0.0
                            nuevoDetalle.comentario = detData["comentario"] as? String
                            nuevoDetalle.pedidoPadre = entity
                        }
                    }
                }
                
                // 4. Guardar cambios y notificar a la UI (OrdenViewController y ReporteViewController)
                do {
                    try self.context.save()
                    DispatchQueue.main.async {
                        NotificationCenter.default.post(name: NSNotification.Name("PedidosActualizados"), object: nil)
                    }
                    print("DEBUG: Historial guardado localmente con éxito.")
                } catch {
                    print("DEBUG: Error al guardar Core Data: \(error)")
                }
            }
    }
}
