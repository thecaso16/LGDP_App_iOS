//
//  AdminService.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//


import Foundation
import CoreData
import FirebaseFirestore
import UIKit

final class AdminService {
    static let shared = AdminService()
    
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    // Obtener TODOS los productos sin agrupar por categoría
    func obtenerTodosLosProductos() -> [Producto] {
        let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
        
        do {
            let entidades = try context.fetch(request)
            let productos = entidades.map { mapEntityToProducto($0) }
            
            // Ordenamiento por el número después del "_"
            return productos.sorted { (p1, p2) -> Bool in
                // Extraemos el número de "prod_01" -> "01"
                let n1 = Int(p1.id.components(separatedBy: "_").last ?? "0") ?? 0
                let n2 = Int(p2.id.components(separatedBy: "_").last ?? "0") ?? 0
                return n1 < n2
            }
        } catch {
            print("Error al cargar productos para admin: \(error)")
            return []
        }
    }
    
    // Eliminar producto de Firebase y Core Data
    func eliminarProducto(id: String, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        
        // 1. Eliminar de Firebase
        db.collection("productos").document(id).delete { error in
            if let error = error {
                print("Error al borrar en Firebase: \(error)")
                completion(false)
                return
            }
            
            // 2. Eliminar de Core Data
            let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
            request.predicate = NSPredicate(format: "productoId == %@", id)
            
            do {
                if let entity = try self.context.fetch(request).first {
                    self.context.delete(entity)
                    try self.context.save()
                    completion(true)
                }
            } catch {
                print("Error al borrar en Core Data: \(error)")
                completion(false)
            }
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
    
    // Método para generar el siguiente ID
    func generarSiguienteID(completion: @escaping (String) -> Void) {
        let db = Firestore.firestore()
        db.collection("productos").getDocuments { snapshot, error in
            guard let docs = snapshot?.documents, !docs.isEmpty else {
                completion("prod_01") // Si no hay nada, empezamos en 1
                return
            }
            
            // Buscamos el número más alto existente
            let IDs = docs.map { doc -> Int in
                let idString = doc.documentID
                return Int(idString.components(separatedBy: "_").last ?? "0") ?? 0
            }
            
            let maxID = IDs.max() ?? 0
            let nuevoID = String(format: "prod_%02d", maxID + 1)
            completion(nuevoID)
        }
    }
    
    // Actualizamos el método de guardar para que acepte el ID generado
    func guardarOActualizarProducto(producto: [String: Any], idAUsar: String, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        
        // 1. Guardar en Firebase con el ID proporcionado
        db.collection("productos").document(idAUsar).setData(producto, merge: true) { error in
            if let error = error {
                print("Error Firebase: \(error)")
                completion(false)
                return
            }
            
            // 2. Sincronizar con Core Data local
            let request: NSFetchRequest<ProductoEntity> = ProductoEntity.fetchRequest()
            request.predicate = NSPredicate(format: "productoId == %@", idAUsar)
            
            do {
                let resultados = try self.context.fetch(request)
                let entity = resultados.first ?? ProductoEntity(context: self.context)
                
                entity.productoId = idAUsar
                entity.nombre = producto["nombre"] as? String ?? ""
                entity.descripcion = producto["descripcion"] as? String ?? ""
                entity.precio = producto["precio"] as? Double ?? 0.0
                entity.stock = Int32(producto["stock"] as? Int ?? 0)
                entity.categoriaId = producto["categoriaId"] as? String ?? ""
                entity.recomendado = producto["recomendado"] as? Bool ?? false
                entity.imagen = producto["imagen"] as? String ?? ""
                entity.sincronizado = true
                
                try self.context.save()
                NotificationCenter.default.post(name: NSNotification.Name("CatalogUpdated"), object: nil)
                completion(true)
            } catch {
                completion(false)
            }
        }
    }
    
    
    // Agrega esto a tu AdminService.swift o crea CategoriaService.swift
    func obtenerCategorias(completion: @escaping ([Categoria]) -> Void) {
        let db = Firestore.firestore()
        db.collection("categorias").getDocuments { snapshot, error in
            guard let docs = snapshot?.documents else {
                completion([])
                return
            }
            
            let lista = docs.map { doc in
                Categoria(id: doc.documentID, nombre: doc.data()["nombre"] as? String ?? "Sin nombre")
            }
            completion(lista)
        }
    }
    // READ: Obtener todos los usuarios
    func obtenerUsuarios(completion: @escaping ([Usuario]) -> Void) {
        let db = Firestore.firestore()
        db.collection("usuarios").order(by: "creadoEn", descending: true).addSnapshotListener { snapshot, error in
            guard let docs = snapshot?.documents else {
                completion([])
                return
            }
            
            let usuarios = docs.map { doc in
                let data = doc.data()
                return Usuario(
                    uid: doc.documentID,
                    email: data["email"] as? String ?? "",
                    nombres: data["nombres"] as? String ?? "",
                    apellidos: data["apellidos"] as? String ?? "",
                    dni: data["dni"] as? String ?? "",
                    rol: RolUsuario(rawValue: data["rol"] as? String ?? "") ?? .trabajador,
                    activo: data["activo"] as? Bool ?? true
                )
            }
            completion(usuarios)
        }
    }
    
    // UPDATE: Cambiar estado activo/inactivo
    func alternarEstadoUsuario(uid: String, nuevoEstado: Bool, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        db.collection("usuarios").document(uid).updateData(["activo": nuevoEstado]) { error in
            completion(error == nil)
        }
    }
    
    // UPDATE: Editar datos básicos
    func actualizarDatosUsuario(uid: String, nombres: String, apellidos: String, completion: @escaping (Bool) -> Void) {
        let db = Firestore.firestore()
        db.collection("usuarios").document(uid).updateData([
            "nombres": nombres,
            "apellidos": apellidos
        ]) { error in
            completion(error == nil)
        }
    }
    
    func observarTodosLosPedidos(completion: @escaping ([Pedido]) -> Void) {
        let db = Firestore.firestore()
        // Usamos addSnapshotListener en lugar de getDocuments
        db.collection("pedidos").addSnapshotListener { snapshot, error in
            guard let docs = snapshot?.documents else {
                completion([])
                return
            }
            
            let pedidos = docs.map { doc -> Pedido in
                let data = doc.data()
                let detallesData = data["detalles"] as? [[String: Any]] ?? []
                let detalles = detallesData.map { d in
                    PedidoDetalle(
                        pedidoId: doc.documentID,
                        productoId: d["productoId"] as? String ?? "",
                        nombreProducto: d["nombreProducto"] as? String ?? "",
                        cantidad: d["cantidad"] as? Int ?? 0,
                        precioUnitario: d["precioUnitario"] as? Double ?? 0.0,
                        comentario: d["comentario"] as? String
                    )
                }
                
                return Pedido(
                    pedidoId: doc.documentID,
                    numeroPedido: data["numeroPedido"] as? Int ?? 0,
                    fecha: (data["fecha"] as? Timestamp)?.dateValue() ?? Date(),
                    estado: EstadoPedido(rawValue: data["estado"] as? String ?? "") ?? .Pendiente,
                    nombreCliente: data["nombreCliente"] as? String ?? "",
                    total: data["total"] as? Double ?? 0.0,
                    usuarioId: data["usuarioId"] as? String ?? "",
                    sincronizado: data["sincronizado"] as? Bool ?? true,
                    detalles: detalles
                )
            }
            completion(pedidos)
        }
    }
}
