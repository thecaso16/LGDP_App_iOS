//
//  Pedido.swift
//  LGDP_app_ios
//
//  Created by DAMII on 15/12/25.
//

import Foundation

struct Pedido {
    
    let pedidoId: String
    let numeroPedido: Int
    let fecha: Date
    let estado: EstadoPedido
    let nombreCliente: String
    let total: Double
    let usuarioId: String
    let sincronizado: Bool
    let detalles: [PedidoDetalle]
}
