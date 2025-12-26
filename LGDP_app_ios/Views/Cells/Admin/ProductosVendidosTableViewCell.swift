//
//  ProductosVendidosTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 26/12/25.
//

import UIKit

class ProductosVendidosTableViewCell: UITableViewCell {
    
    @IBOutlet weak var numOrden: UILabel!
    @IBOutlet weak var NombreProducto: UILabel!
    @IBOutlet weak var CantidadVentas: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        numOrden.textColor = .systemBlue
    }
    
    // Método para llenar los datos desde el ViewController
    func configurar(ranking: Int, nombre: String, ventas: Int) {
        numOrden.text = "\(ranking)°"
        NombreProducto.text = nombre
        CantidadVentas.text = "\(ventas) vendidos"
    }
}
