//
//  SessionManager.swift
//  LGDP_app_ios
//
//  Created by DAMII on 18/12/25.
//

import Foundation
import CoreData
import UIKit
import FirebaseAuth

final class SessionManager {
    static let shared = SessionManager()
    
    var usuarioActual: Usuario?
    
    // Referencia al contexto de Core Data (desde AppDelegate)
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    private init() {
        self.usuarioActual = cargarSesionDesdeCoreData()
    }
    
    // MARK: - Propiedades de Verificación
    var esAdmin: Bool {
        return usuarioActual?.rol == .admin
    }
    
    var esTrabajador: Bool {
        return usuarioActual?.rol == .trabajador
    }
    
    // MARK: - Lógica de Sesión
    
    func iniciarSesion(_ usuario: Usuario) {
        self.usuarioActual = usuario
        UserDefaults.standard.set(true, forKey: "login")
        UserDefaults.standard.synchronize()
        guardarEnCoreData(usuario)
    }
    
    func cerrarSesion() {
        self.usuarioActual = nil
        
        UserDefaults.standard.set(false, forKey: "login")
        UserDefaults.standard.synchronize()
        
        borrarDeCoreData()
    }
    
    // MARK: - Métodos Privados de Core Data
    
    private func guardarEnCoreData(_ usuario: Usuario) {
        borrarDeCoreData()
        
        let entity = UsuarioEntity(context: context)
        entity.uid = usuario.uid
        entity.email = usuario.email
        entity.nombres = usuario.nombres
        entity.apellidos = usuario.apellidos
        entity.dni = usuario.dni
        entity.rol = usuario.rol.rawValue
        entity.activo = usuario.activo
        
        do {
            try context.save()
            print(" Sesión guardada en Core Data correctamente")
        } catch {
            print(" Error al guardar en Core Data: \(error.localizedDescription)")
        }
    }
    
    private func cargarSesionDesdeCoreData() -> Usuario? {
        let request: NSFetchRequest<UsuarioEntity> = UsuarioEntity.fetchRequest()
        
        do {
            let resultados = try context.fetch(request)
            if let entity = resultados.first {
                return Usuario(
                    uid: entity.uid ?? "",
                    email: entity.email ?? "",
                    nombres: entity.nombres ?? "",
                    apellidos: entity.apellidos ?? "",
                    dni: entity.dni ?? "",
                    rol: RolUsuario(rawValue: entity.rol ?? "") ?? .trabajador,
                    activo: entity.activo
                )
            }
        } catch {
            print(" Error al cargar de Core Data: \(error)")
        }
        return nil
    }
    
    private func borrarDeCoreData() {
        let fetchRequest: NSFetchRequest<NSFetchRequestResult> = UsuarioEntity.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
        
        do {
            try context.execute(deleteRequest)
            try context.save()
            print(" Core Data limpiado")
        } catch {
            print(" Error al borrar Core Data: \(error)")
        }
    }
}
