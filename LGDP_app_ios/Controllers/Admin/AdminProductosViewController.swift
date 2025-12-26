//
//  AdminProductosViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//

import UIKit

class AdminProductosViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {
    
    // MARK: - Outlets
    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var tablaProductos: UITableView!
    
    // MARK: - Variables de Datos
    var productos: [Producto] = []            // Todos los productos (Fuente de verdad)
    var productosFiltrados: [Producto] = []   // Lo que se muestra actualmente
    
    // MARK: - Ciclo de Vida
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Configurar delegados
        tablaProductos.dataSource = self
        tablaProductos.delegate = self
        searchBar.delegate = self
        
        // Estética
        searchBar.placeholder = "Buscar por nombre o ID"
        
        setupNavigationBar()
        cargarDatos()
        
        // Observador para actualizaciones externas (CRUD)
        NotificationCenter.default.addObserver(self, selector: #selector(cargarDatos), name: NSNotification.Name("CatalogUpdated"), object: nil)
    }
    
    private func setupNavigationBar() {
        self.title = "Administrador"
        let addBtn = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(btnNuevoProducto))
        self.navigationItem.rightBarButtonItem = addBtn
    }
    
    @objc func cargarDatos() {
        // Obtenemos los productos actualizados del servicio
        self.productos = AdminService.shared.obtenerTodosLosProductos()
        
        // Sincronizar la lista filtrada
        if let texto = searchBar.text, !texto.isEmpty {
            aplicarFiltro(texto)
        } else {
            self.productosFiltrados = self.productos
        }
        
        // Refrescar la tabla en el hilo principal
        DispatchQueue.main.async {
            self.tablaProductos.reloadData()
        }
    }
    
    // MARK: - Lógica de Búsqueda (UISearchBarDelegate)
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        aplicarFiltro(searchText)
    }
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder() // Ocultar teclado al presionar Buscar
    }
    
    private func aplicarFiltro(_ searchText: String) {
        if searchText.isEmpty {
            productosFiltrados = productos
        } else {
            productosFiltrados = productos.filter { prod in
                let nombreCoincide = prod.nombre.lowercased().contains(searchText.lowercased())
                let idCoincide = prod.id.lowercased().contains(searchText.lowercased())
                return nombreCoincide || idCoincide
            }
        }
        tablaProductos.reloadData()
    }
    
    // MARK: - Navegación
    
    private func navegarADetalle(con producto: Producto? = nil) {
        if let detalleVC = storyboard?.instantiateViewController(withIdentifier: "DetalleProductoViewController") as? DetalleProductoViewController {
            detalleVC.productoAEditar = producto
            navigationController?.pushViewController(detalleVC, animated: true)
        }
    }
    
    @objc func btnNuevoProducto() {
        navegarADetalle() // Ir a crear nuevo
    }
    
    @IBAction func btnAgregar(_ sender: Any) {
        navegarADetalle() // Acción desde botón en el diseño si existe
    }
    
    // MARK: - TableView Data Source & Delegate
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return productosFiltrados.count // Usamos siempre el array filtrado
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "productosList", for: indexPath) as! ProductosTableViewCell
        let prod = productosFiltrados[indexPath.row]
        
        cell.configurar(con: prod) // Usando el método de configuración de la celda
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let productoSeleccionado = productosFiltrados[indexPath.row]
        navegarADetalle(con: productoSeleccionado) // Ir a editar
        tableView.deselectRow(at: indexPath, animated: true)
    }
    
    // MARK: - CRUD: Eliminar
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let productoAEliminar = productosFiltrados[indexPath.row]
            confirmarEliminacion(producto: productoAEliminar, index: indexPath.row)
        }
    }
    
    func confirmarEliminacion(producto: Producto, index: Int) {
        let alert = UIAlertController(title: "Eliminar Producto",
                                      message: "¿Seguro que deseas eliminar \(producto.nombre)?",
                                      preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alert.addAction(UIAlertAction(title: "Eliminar", style: .destructive, handler: { _ in
            
            AdminService.shared.eliminarProducto(id: producto.id) { exito in
                if exito {
                    DispatchQueue.main.async {
                        // 1. Eliminar del array principal (fuente de verdad)
                        self.productos.removeAll { $0.id == producto.id }
                        
                        // 2. Eliminar de la lista visual filtrada
                        self.productosFiltrados.remove(at: index)
                        
                        // 3. Eliminar fila con animación
                        self.tablaProductos.deleteRows(at: [IndexPath(row: index, section: 0)], with: .fade)
                    }
                }
            }
        }))
        
        present(alert, animated: true)
    }
}
