//
//  CategoriaReporteCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 26/12/25.
//

import UIKit

class CategoriaReporteCell: UICollectionViewCell {
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var viewFondo: UIView!
    @IBOutlet weak var numProductosxCat: UILabel!
    
    func configurar(nombre: String, esSeleccionada: Bool, numProductos: Int) {
        lblNombre.text = nombre
        numProductosxCat.text = "\(numProductos) Productos"
        viewFondo.layer.cornerRadius = 12
        
        if esSeleccionada {
            viewFondo.backgroundColor = .systemBlue
            lblNombre.textColor = .white
            numProductosxCat.textColor = .white.withAlphaComponent(0.8)
        } else {
            viewFondo.backgroundColor = .systemGray6
            lblNombre.textColor = .label
            numProductosxCat.textColor = .secondaryLabel
        }
    }
}
