//
//  ProductoService.swift
//  LGDP_app_ios
//
//  Created by DAMII on 19/12/25.
//


import Foundation
import CoreData
import UIKit
import FirebaseFirestore

final class ProductoService {
    static let shared = ProductoService()
    
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    // MARK: - Obtener para la Vista de Trabajador (Recomendados)
    func obtenerProductosRecomendados() -> [Producto] {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "recomendado == %@", NSNumber(value: true))
        
        do {
            let entidades = try context.fetch(request)
            return entidades.map { mapEntityToProducto($0) }
        } catch {
            print("Error al cargar recomendados: \(error)")
            return []
        }
    }
    
    // MARK: - Obtener para ProductoViewController (Agrupado por Categoría)
    func obtenerSeccionesPorCategoria() -> [CategoriaSection] {
        let catRequest: NSFetchRequest<CategoriaEntity> = CategoriaEntity.fetchRequest()
        
        do {
            let catEntidades = try context.fetch(catRequest)
            var secciones: [CategoriaSection] = []
            
            for cat in catEntidades {
                let categoria = Categoria(id: cat.id ?? "", nombre: cat.nombre ?? "")
                
                let prodRequest: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
                prodRequest.predicate = NSPredicate(format: "categoriaId == %@", categoria.id)
                
                let prodEntidades = try context.fetch(prodRequest)
                let productos = prodEntidades.map { mapEntityToProducto($0) }
                
                if !productos.isEmpty {
                    secciones.append(CategoriaSection(categoria: categoria, productos: productos, isExpanded: false))
                }
            }
            return secciones
        } catch {
            return []
        }
    }
    
    func subirCambiosPendientes() {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "sincronizado == %@", NSNumber(value: false))
        
        do {
            let pendientes = try context.fetch(request)
            let db = Firestore.firestore()
            
            for entity in pendientes {
                guard let id = entity.productoId else { continue }
                
                // CAMPOS COMPLETOS PARA FIREBASE
                let data: [String: Any] = [
                    "nombre": entity.nombre ?? "",
                    "descripcion": entity.descripcion ?? "",
                    "imagen": entity.imagen ?? "",
                    "precio": entity.precio,
                    "stock": entity.stock,
                    "categoriaId": entity.categoriaId ?? "",
                    "recomendado": entity.recomendado,
                    "ultimaActualizacion": Timestamp(date: Date()) // Firebase usa Timestamps
                ]
                
                db.collection("productos").document(id).setData(data, merge: true) { error in
                    if error == nil {
                        // Importante: Ejecutar cambios de Core Data en el hilo principal
                        DispatchQueue.main.async {
                            entity.sincronizado = true
                            entity.operacionPendiente = nil
                            try? self.context.save()
                        }
                    }
                }
            }
        } catch {
            print("Error al procesar subida: \(error)")
        }
    }
    
    // MARK: - Gestión de Stock Local (Mantenlo como está, pero el MergePolicy del AppDelegate ayudará aquí)
    func actualizarStockLocal(productoId: String, cantidadARestar: Int) -> Bool {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "productoId == %@", productoId)
        
        do {
            if let productoEntity = try context.fetch(request).first {
                let stockActual = Int(productoEntity.stock)
                if stockActual < cantidadARestar { return false }
                
                productoEntity.stock -= Int32(cantidadARestar)
                productoEntity.sincronizado = false // Esto permite que 'subirCambiosPendientes' lo envíe a Firebase
                
                try context.save()
                return true
            }
        } catch {
            print("Error al actualizar stock: \(error)")
        }
        return false
    }
    
    private func limpiarEntidad(_ nombreEntidad: String) {
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: nombreEntidad)
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        do {
            try context.execute(deleteRequest)
        } catch {
            print("Error al limpiar \(nombreEntidad): \(error)")
        }
    }
    
    private func mapEntityToProducto(_ entity: ProductoEntity) -> Producto {
        return Producto(
            id: entity.productoId ?? "",
            imagen: entity.imagen ?? "",
            nombre: entity.nombre ?? "",
            descripcion: entity.descripcion ?? "",
            precio: entity.precio,
            stock: Int(entity.stock),
            categoriaId: entity.categoriaId ?? "",
            recomendado: entity.recomendado,
            sincronizado: entity.sincronizado,
            ultimaActualizacion: entity.ultimaActualizacion,
            operacionPendiente: entity.operacionPendiente
        )
    }
    
    // MARK: - Sincronización de Bajada (Firebase -> Core Data)
    func sincronizarCatalogo(completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        let group = DispatchGroup()
        
        // 1. Sincronizar Categorías (Aquí sí podemos limpiar si son pocas, o usar la misma lógica de abajo)
        group.enter()
        db.collection("categorias").getDocuments { snapshot, error in
            if let docs = snapshot?.documents {
                self.limpiarEntidad("CategoriaEntity")
                for doc in docs {
                    let entity = CategoriaEntity(context: self.context)
                    entity.id = doc.documentID
                    entity.nombre = doc.data()["nombre"] as? String ?? ""
                }
            }
            group.leave()
        }
        
        // 2. Sincronizar Productos (Lógica de Actualizar o Crear para evitar conflictos)
        group.enter()
        db.collection("productos").getDocuments { snapshot, error in
            if let docs = snapshot?.documents {
                for doc in docs {
                    // LLAMADA AL NUEVO MÉTODO
                    self.actualizarOcrearProducto(data: doc.data(), id: doc.documentID)
                }
            }
            group.leave()
        }
        
        group.notify(queue: .main) {
            do {
                if self.context.hasChanges {
                    try self.context.save()
                }
                NotificationCenter.default.post(name: NSNotification.Name("CatalogUpdated"), object: nil)
                completion(true)
            } catch {
                print("Error al guardar en Core Data: \(error)")
                completion(false)
            }
        }
    }
    
    // NUEVO MÉTODO INTEGRADO
    private func actualizarOcrearProducto(data: [String: Any], id: String) {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "productoId == %@", id)
        
        do {
            let resultados = try context.fetch(request)
            // Si existe lo usa, si no, crea uno nuevo
            let entity = resultados.first ?? ProductoEntity(context: context)
            
            entity.productoId = id
            entity.nombre = data["nombre"] as? String ?? ""
            entity.descripcion = data["descripcion"] as? String ?? ""
            entity.imagen = data["imagen"] as? String ?? ""
            entity.categoriaId = data["categoriaId"] as? String ?? ""
            entity.precio = data["precio"] as? Double ?? 0.0
            entity.stock = Int32(data["stock"] as? Int ?? 0)
            entity.recomendado = data["recomendado"] as? Bool ?? false
            
            // Campos de sincronización vitales para evitar re-subidas innecesarias
            entity.sincronizado = true
            entity.ultimaActualizacion = Date()
            entity.operacionPendiente = nil
            
        } catch {
            print("Error al buscar producto \(id): \(error)")
        }
    }
    
    private var productosListener: ListenerRegistration?
    
    func escucharCambiosEnProductos() {
        let db = Firestore.firestore()
        
        // addSnapshotListener se activa cada vez que algo cambia en la colección de Firebase
        productosListener = db.collection("productos").addSnapshotListener { snapshot, error in
            guard let docs = snapshot?.documents else {
                print("Error escuchando productos: \(error?.localizedDescription ?? "")")
                return
            }
            
            print("DEBUG: Cambio detectado en Firebase Productos. Sincronizando...")
            
            for doc in docs {
                self.actualizarOcrearProducto(data: doc.data(), id: doc.documentID)
            }
            
            // Guardar y notificar a las pantallas (como ProductoViewController)
            try? self.context.save()
            NotificationCenter.default.post(name: NSNotification.Name("CatalogUpdated"), object: nil)
        }
    }
    
    // MARK: - Devolver Stock Local
    func devolverStockLocal(productoId: String, cantidadASumar: Int) {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "productoId == %@", productoId)
        
        do {
            if let productoEntity = try context.fetch(request).first {
                productoEntity.stock += Int32(cantidadASumar)
                productoEntity.sincronizado = false
                try context.save()
                // Notificamos para que las vistas de catálogo se refresquen
                NotificationCenter.default.post(name: NSNotification.Name("CatalogUpdated"), object: nil)
            }
        } catch {
            print("Error al devolver stock: \(error)")
        }
    }
}
