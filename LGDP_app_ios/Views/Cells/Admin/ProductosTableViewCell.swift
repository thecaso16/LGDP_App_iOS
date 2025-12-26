//
//  ProductosTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//

import UIKit

class ProductosTableViewCell: UITableViewCell {
    
    @IBOutlet weak var imgProducto: UIImageView!
    @IBOutlet weak var lblIdProd: UILabel!
    @IBOutlet weak var lblDescripcion: UILabel!
    @IBOutlet weak var lblPrecio: UILabel!
    @IBOutlet weak var lblStock: UILabel!
    @IBOutlet weak var lblNombre: UILabel!
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        imgProducto.layer.cornerRadius = 8
        imgProducto.clipsToBounds = true
    }
    
    // Método para llenar la celda desde el ViewController
        func configurar(con prod: Producto) {
            lblNombre.text = prod.nombre
            lblIdProd.text = "ID: \(prod.id)"
            lblPrecio.text = String(format: "S/ %.2f", prod.precio)
            lblStock.text = "Stock: \(prod.stock)"
            lblDescripcion.text = prod.descripcion
            
            imgProducto.configurarImagen(nombre: prod.imagen)
        }
        
        // Limpieza al reutilizar la celda para evitar parpadeos de imágenes viejas
        override func prepareForReuse() {
            super.prepareForReuse()
            imgProducto.image = nil
        }
}
