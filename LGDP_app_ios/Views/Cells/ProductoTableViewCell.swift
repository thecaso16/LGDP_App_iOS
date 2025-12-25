//
//  ProductoTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 12/12/25.
//

import UIKit

protocol ProductoCellDelegate: AnyObject {
    func agregarProducto(_ producto: Producto, cantidad: Int)
}

class ProductoTableViewCell: UITableViewCell {
    
    @IBOutlet weak var imagen: UIImageView!
    @IBOutlet weak var nombre: UILabel!
    @IBOutlet weak var descripcion: UILabel!
    @IBOutlet weak var precio: UILabel!
    @IBOutlet weak var stock: UILabel!
    @IBOutlet weak var cantidadLabel: UILabel!
    @IBOutlet weak var stepper: UIStepper!
    
    weak var delegate: ProductoCellDelegate?
    private var producto: Producto?
    
    private var cantidad = 1
    
    override func awakeFromNib() {
        super.awakeFromNib()
        stepper.minimumValue = 1
        stepper.value = 1
        cantidadLabel.text = "1"
    }
    
    func configurar(con producto: Producto) {
        self.producto = producto
        
        nombre.text = producto.nombre
        descripcion.text = producto.descripcion
        precio.text = "S/. \(producto.precio)"
        stock.text = "Stock: \(producto.stock)"
        
        if let imagenLocal = UIImage(named: producto.imagen) {
            self.imagen.image = imagenLocal
        }
        else if producto.imagen.hasPrefix("http") {
            self.imagen.image = UIImage(systemName: "photo")
            
            guard let url = URL(string: producto.imagen) else { return }
            
            URLSession.shared.dataTask(with: url) { data, response, error in
                if let data = data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        if self.producto?.id == producto.id {
                            self.imagen.image = image
                        }
                    }
                }
            }.resume()
        }
        else {
            self.imagen.image = UIImage(systemName: "cup.and.saucer.fill")
            self.imagen.tintColor = .systemGray4
        }
    }
    
    @IBAction func stepperCambio(_ sender: UIStepper) {
        cantidad = Int(sender.value)
        cantidadLabel.text = "\(cantidad)"
    }
    
    @IBAction func agregar(_ sender: UIButton) {
        guard let producto = producto else { return }
        delegate?.agregarProducto(producto, cantidad: cantidad)
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        // Limpia el estado cuando la celda se va a volver a usar en otra fila
        resetearCantidad()
    }

    func resetearCantidad() {
        self.cantidad = 1
        self.stepper.value = 1
        self.cantidadLabel.text = "1"
    }
}
