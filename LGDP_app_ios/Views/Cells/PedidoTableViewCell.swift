//
//  PedidoTableViewCell.swift
//  LGDP_app_ios
//
//  Created by DAMII on 12/12/25.
//

import UIKit

class PedidoTableViewCell: UITableViewCell {
    
    @IBOutlet weak var imagen: UIImageView!
    @IBOutlet weak var nombre: UILabel!
    @IBOutlet weak var precio: UILabel!
    @IBOutlet weak var cantidadLabel: UILabel!
    @IBOutlet weak var stepper: UIStepper!
    @IBOutlet weak var especificacionTextField: UITextField!
    @IBOutlet weak var subtotal: UILabel!
    
    // Callback para refrescar el total en el ViewController
    var onUpdate: (() -> Void)?
    private var productoId: String?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        stepper.minimumValue = 0
    }
    
    func configurar(con item: CarritoItem) {
        self.productoId = item.productoId
        
        // Configuración de UI
        nombre.text = item.nombre
        precio.text = "S/. \(item.precio)"
        cantidadLabel.text = "\(item.cantidad)"
        stepper.value = Double(item.cantidad)
        especificacionTextField.text = item.comentario
        subtotal.text = String(format: "S/. %.2f", item.subtotal)
        
        // --- LÓGICA DE IMAGEN ACTUALIZADA ---
        
        // 1. Intentar cargar como imagen local
        if let imagenLocal = UIImage(named: item.imagen) {
            self.imagen.image = imagenLocal
        }
        // 2. Si es una URL de Firebase/Internet
        else if item.imagen.hasPrefix("http") {
            // Imagen temporal mientras descarga
            self.imagen.image = UIImage(systemName: "photo")
            self.imagen.tintColor = .systemGray4
            
            guard let url = URL(string: item.imagen) else { return }
            
            URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
                if let data = data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        // Validamos que la celda aún represente al mismo producto tras el scroll
                        if self?.productoId == item.productoId {
                            self?.imagen.image = image
                        }
                    }
                }
            }.resume()
        }
        // 3. Imagen por defecto si falla todo
        else {
            self.imagen.image = UIImage(systemName: "cart.fill")
            self.imagen.tintColor = .systemGray4
        }
    }
    
    @IBAction func stepperCambio(_ sender: UIStepper) {
        guard let id = productoId else { return }
        let nuevaCantidad = Int(sender.value)
        
        // Obtenemos la cantidad que había antes en el carrito
        guard let itemPrevio = CarritoManager.shared.items.first(where: { $0.productoId == id }) else { return }
        let cantidadAnterior = itemPrevio.cantidad
        
        if nuevaCantidad == 0 {
            // 1. Devolver todo el stock de este item
            ProductoService.shared.devolverStockLocal(productoId: id, cantidadASumar: cantidadAnterior)
            // 2. Eliminar del carrito
            CarritoManager.shared.eliminarProducto(productoId: id)
        } else if nuevaCantidad > cantidadAnterior {
            // Caso: El usuario sube la cantidad desde el resumen de pedido
            let diferencia = nuevaCantidad - cantidadAnterior
            let exito = ProductoService.shared.actualizarStockLocal(productoId: id, cantidadARestar: diferencia)
            if exito {
                CarritoManager.shared.actualizarCantidad(productoId: id, cantidad: nuevaCantidad)
            } else {
                // Si no hay stock, regresamos el stepper a su valor anterior
                sender.value = Double(cantidadAnterior)
                return
            }
        } else if nuevaCantidad < cantidadAnterior {
            // Caso: El usuario baja la cantidad (pero no a cero)
            let diferencia = cantidadAnterior - nuevaCantidad
            ProductoService.shared.devolverStockLocal(productoId: id, cantidadASumar: diferencia)
            CarritoManager.shared.actualizarCantidad(productoId: id, cantidad: nuevaCantidad)
        }
        
        // UI Update
        cantidadLabel.text = "\(nuevaCantidad)"
        onUpdate?() // Esto hará que el ViewController refresque la tabla y el total
    }
    
    @IBAction func especificacionEditada(_ sender: UITextField) {
        guard let id = productoId else { return }
        // Actualizamos el comentario en el manager
        if let index = CarritoManager.shared.items.firstIndex(where: { $0.productoId == id }) {
            CarritoManager.shared.items[index].comentario = sender.text ?? ""
        }
    }
}
