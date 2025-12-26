//
//  TrabajadorViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 12/12/25.
//

import UIKit

class TrabajadorViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var recomendadoTableView: UITableView!
    
    var productos: [Producto] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        recomendadoTableView.dataSource = self
        recomendadoTableView.delegate = self
        
        NotificationCenter.default.addObserver(self, selector: #selector(recargarDatos), name: NSNotification.Name("CatalogUpdated"), object: nil)
        
        recargarDatos()
    }
    
    @objc func recargarDatos() {
        DispatchQueue.main.async {
            self.productos = ProductoService.shared.obtenerProductosRecomendados()
            self.recomendadoTableView.reloadData()
        }
    }
    
    func tableView(_ tableView :UITableView, numberOfRowsInSection section: Int) -> Int {
        return productos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let cell = tableView.dequeueReusableCell(withIdentifier: "ProductoCell",for: indexPath
        ) as! ProductoTableViewCell
        
        let producto = productos[indexPath.row]
        
        cell.delegate = self
        cell.configurar(con: producto)
        
        return cell
    }
    @IBAction func logout(_ sender: Any) {
        cerrarSesionYVolverAlLogin()
    }
    
}

extension TrabajadorViewController: ProductoCellDelegate {
    func agregarProducto(_ producto: Producto, cantidad: Int) {
        let exitoStock = ProductoService.shared.actualizarStockLocal(productoId: producto.id, cantidadARestar: cantidad)
        
        guard let index = productos.firstIndex(where: { $0.id == producto.id }) else { return }
        let indexPath = IndexPath(row: index, section: 0)
        let cell = recomendadoTableView.cellForRow(at: indexPath) as? ProductoTableViewCell
        
        if exitoStock {
            CarritoManager.shared.agregar(producto: producto, cantidad: cantidad)
            
            productos[index].stock -= cantidad
            recomendadoTableView.reloadRows(at: [indexPath], with: .none)
            
            cell?.resetearCantidad()
            mostrarAlerta(titulo: "Agregado", mensaje: "\(producto.nombre) añadido.")
        } else {
            // NUEVO: Reseteamos el stepper aunque falle para que vuelva a 1
            cell?.resetearCantidad()
            mostrarAlerta(titulo: "Sin Stock", mensaje: "No hay unidades suficientes.")
        }
    }
}
