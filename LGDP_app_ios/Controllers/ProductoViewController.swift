//
//  ProductoViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 16/12/25.
//

import UIKit
struct CategoriaSection {
    let categoria: Categoria
    var productos: [Producto]
    var isExpanded: Bool
}

class ProductoViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate {
    
    @IBOutlet weak var productoTableView: UITableView!
    @IBOutlet weak var searchBar: UISearchBar!
    
    var sections: [CategoriaSection] = []
    var filteredSections: [CategoriaSection] = []
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        productoTableView.dataSource = self
        productoTableView.delegate = self
        searchBar.delegate = self
        
        // Estética de la tabla
        productoTableView.backgroundColor = .systemGray6
        productoTableView.separatorStyle = .none
        
        NotificationCenter.default.addObserver(self, selector: #selector(recargarDatos), name: NSNotification.Name("CatalogUpdated"), object: nil)
        
        self.recargarDatos()
    }
    
    @objc func recargarDatos() {
        DispatchQueue.main.async {
            self.sections = ProductoService.shared.obtenerSeccionesPorCategoria()
            self.filteredSections = self.sections
            self.productoTableView.reloadData()
        }
    }
    
    // MARK: - Lógica de Búsqueda
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        if searchText.isEmpty {
            filteredSections = sections
        } else {
            filteredSections = sections.map { section in
                var filtered = section
                filtered.productos = section.productos.filter { $0.nombre.lowercased().contains(searchText.lowercased()) }
                return filtered
            }.filter { !$0.productos.isEmpty }
        }
        productoTableView.reloadData()
    }
    
    // MARK: - TableView Methods
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return filteredSections.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Si hay búsqueda, mostramos todo. Si no, respetamos el colapso.
        let isSearching = !(searchBar.text?.isEmpty ?? true)
        if isSearching { return filteredSections[section].productos.count }
        
        return filteredSections[section].isExpanded ? filteredSections[section].productos.count : 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ProductoCell", for: indexPath) as! ProductoTableViewCell
        let producto = filteredSections[indexPath.section].productos[indexPath.row]
        cell.delegate = self
        cell.configurar(con: producto)
        return cell
    }
    
    // MARK: - Header usando la celda del Storyboard
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        // 1. Dequeue de la celda del Storyboard
        let headerCell = tableView.dequeueReusableCell(withIdentifier: "CategoriaHeaderCell") as! CategoriaHeaderCell
        
        // 2. Configurar datos
        let categoria = filteredSections[section].categoria
        headerCell.nombreLabel.text = categoria.nombre.uppercased()
        
        // 3. MUY IMPORTANTE: Asignar el tag para saber qué sección se tocó
        headerCell.contentView.tag = section
        
        // 4. Configurar la flecha
        headerCell.flechaImagen.transform = filteredSections[section].isExpanded ?
        CGAffineTransform(rotationAngle: .pi / 2) : .identity
        
        // 5. Configurar el gesto de toque directamente en el contentView
        let tap = UITapGestureRecognizer(target: self, action: #selector(toggleSection(_:)))
        headerCell.contentView.addGestureRecognizer(tap)
        headerCell.contentView.isUserInteractionEnabled = true
        
        return headerCell.contentView
    }
    
    // Si falta este método, el header no se ve ni se puede tocar
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return 55
    }
    
    @objc private func toggleSection(_ sender: UITapGestureRecognizer) {
        // Buscamos el tag del contentView que fue tocado
        guard let section = sender.view?.tag else { return }
        
        // Si hay texto en la barra de búsqueda, mejor no colapsar/expandir
        // para evitar que los resultados desaparezcan
        if let text = searchBar.text, !text.isEmpty { return }
        
        // Cambiar el estado
        filteredSections[section].isExpanded.toggle()
        
        // Sincronizar con el array original (sections)
        let catId = filteredSections[section].categoria.id
        if let index = sections.firstIndex(where: { $0.categoria.id == catId }) {
            sections[index].isExpanded = filteredSections[section].isExpanded
        }
        
        // Animación de recarga de sección
        productoTableView.reloadSections(IndexSet(integer: section), with: .automatic)
    }
    
    private func buscarIndexPath(para productoId: String) -> IndexPath? {
        for (sIndex, section) in filteredSections.enumerated() {
            if let pIndex = section.productos.firstIndex(where: { $0.id == productoId }) {
                return IndexPath(row: pIndex, section: sIndex)
            }
        }
        return nil
    }
}

// MARK: - Extension de Stock
extension ProductoViewController: ProductoCellDelegate {
    func agregarProducto(_ producto: Producto, cantidad: Int) {
        let exitoStock = ProductoService.shared.actualizarStockLocal(productoId: producto.id, cantidadARestar: cantidad)
        
        guard let indexPath = buscarIndexPath(para: producto.id) else { return }
        let cell = productoTableView.cellForRow(at: indexPath) as? ProductoTableViewCell
        
        if exitoStock {
            CarritoManager.shared.agregar(producto: producto, cantidad: cantidad)
            
            // Actualizar stock localmente
            filteredSections[indexPath.section].productos[indexPath.row].stock -= cantidad
            
            // Sincronizar con array principal
            if let sIdx = sections.firstIndex(where: { $0.categoria.id == filteredSections[indexPath.section].categoria.id }),
               let pIdx = sections[sIdx].productos.firstIndex(where: { $0.id == producto.id }) {
                sections[sIdx].productos[pIdx].stock -= cantidad
            }
            
            productoTableView.reloadRows(at: [indexPath], with: .none)
            cell?.resetearCantidad()
            mostrarAlerta(titulo: "Agregado", mensaje: "\(producto.nombre) añadido.")
        } else {
            cell?.resetearCantidad()
            mostrarAlerta(titulo: "Sin Stock", mensaje: "No hay suficiente stock.")
        }
    }
}
