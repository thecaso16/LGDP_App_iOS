//
//  Producto.swift
//  LGDP_app_ios
//
//  Created by DAMII on 15/12/25.
//

import Foundation

struct Producto {
    
    let id: String
    let imagen: String
    let nombre: String
    let descripcion: String
    let precio: Double
    var stock: Int
    let categoriaId: String
    let recomendado: Bool
    
    //Sincronización
    let sincronizado: Bool
    let ultimaActualizacion: Date?
    let operacionPendiente: String?
}
