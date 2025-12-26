//
//  CarritoItem.swift
//  LGDP_app_ios
//
//  Created by DAMII on 15/12/25.
//

struct CarritoItem {
    let productoId: String
    let nombre: String
    let imagen: String
    var cantidad: Int
    let precio: Double
    var comentario: String?
    
    var subtotal: Double {
        Double(cantidad) * precio
    }
}
