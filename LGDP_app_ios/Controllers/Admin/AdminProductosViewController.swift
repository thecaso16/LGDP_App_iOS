//
//  AdminProductosViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//

import UIKit

class AdminProductosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var tablaProductos: UITableView!
    var productos: [Producto] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tablaProductos.dataSource = self
        tablaProductos.delegate = self
        
        setupNavigationBar()
        cargarDatos()
        
        NotificationCenter.default.addObserver(self, selector: #selector(cargarDatos), name: NSNotification.Name("CatalogUpdated"), object: nil)
    }
    
    private func setupNavigationBar() {
        self.title = "Gestión de Productos"
        // Cambiamos la acción para que use el método nuevo que no usa segues
        let addBtn = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(btnNuevoProducto))
        self.navigationItem.rightBarButtonItem = addBtn
    }
    
    @objc func cargarDatos() {
        self.productos = AdminService.shared.obtenerTodosLosProductos()
        self.tablaProductos.reloadData()
    }
    
    // Método centralizado para navegar sin Segues
    private func navegarADetalle(con producto: Producto? = nil) {
        if let detalleVC = storyboard?.instantiateViewController(withIdentifier: "DetalleProductoViewController") as? DetalleProductoViewController {
            // Pasamos el producto directamente antes de hacer el push
            detalleVC.productoAEditar = producto
            navigationController?.pushViewController(detalleVC, animated: true)
        }
    }
    
    @objc func btnNuevoProducto() {
        // Navegar para crear nuevo (producto es nil)
        navegarADetalle()
    }
    
    // Si tienes este botón en la vista también puedes usarlo
    @IBAction func btnAgregar(_ sender: Any) {
        navegarADetalle()
    }
    
    // MARK: - TableView Methods
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return productos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "productosList", for: indexPath) as! ProductosTableViewCell
        let prod = productos[indexPath.row]
        
        cell.lblNombre.text = prod.nombre
        cell.lblIdProd.text = "ID: \(prod.id)"
        cell.lblPrecio.text = String(format: "S/ %.2f", prod.precio)
        cell.lblStock.text = "Stock: \(prod.stock)"
        cell.lblDescripcion.text = prod.descripcion
        
        if let image = UIImage(named: prod.imagen) {
            cell.imgProducto.image = image
        }
        
        return cell
    }
    
    // Al tocar una celda, ir a editar usando instanciación manual
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let productoSeleccionado = productos[indexPath.row]
        navegarADetalle(con: productoSeleccionado)
    }
    
    // MARK: - CRUD: Eliminar
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let producto = productos[indexPath.row]
            confirmarEliminacion(producto: producto, index: indexPath.row)
        }
    }
    
    func confirmarEliminacion(producto: Producto, index: Int) {
        let alert = UIAlertController(title: "Eliminar", message: "¿Seguro que quieres borrar \(producto.nombre)?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive, handler: { _ in
            AdminService.shared.eliminarProducto(id: producto.id) { exito in
                if exito {
                    self.productos.remove(at: index)
                    self.tablaProductos.deleteRows(at: [IndexPath(row: index, section: 0)], with: .fade)
                }
            }
        }))
        present(alert, animated: true)
    }

}
