//
//  ProductoPedidoTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 20/12/25.
//


import UIKit

class ProductoPedidoTableViewCell: UITableViewCell {
    @IBOutlet weak var lblNombreProd: UILabel!
    @IBOutlet weak var lblPrecioUnitario: UILabel!
    @IBOutlet weak var lblSubtotal: UILabel!
    @IBOutlet weak var lblEspecificaciones: UILabel!
    
    func configurar(con detalle: PedidoDetalleEntity) {
        lblNombreProd.text = "\(detalle.cantidad) x \(detalle.nombreProducto ?? "Producto")"
        lblPrecioUnitario.text = String(format: "S/. %.2f", detalle.precioUnitario)
        lblEspecificaciones.text = detalle.comentario ?? "Sin especificaciones"
        
        let subtotal = Double(detalle.cantidad) * detalle.precioUnitario
        lblSubtotal.text = String(format: "S/. %.2f", subtotal)
    }
}
