//
//  AdminReportesViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 26/12/25.
//

import UIKit

class AdminReportesViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UICollectionViewDataSource, UICollectionViewDelegate {
    
    @IBOutlet weak var collectionViewCategorias: UICollectionView!
    @IBOutlet weak var tablaDetalle: UITableView!
    
    @IBOutlet weak var lblVentasTotales: UILabel!
    @IBOutlet weak var lblPedidosPendientes: UILabel!
    @IBOutlet weak var lblStockAlerta: UILabel!
    
    var listaCategorias: [Categoria] = []
    var todosLosPedidos: [Pedido] = []
    var productosFiltrados: [Producto] = []
    var categoriaSeleccionada: String? = nil
    var volumenDeVentas: [String: Int] = [:]
    var conteoProductosPorCat: [String: Int] = [:]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configurarDelegados()
        cargarCategorias()
        cargarDatosDeVentas()
        NotificationCenter.default.addObserver(self, selector: #selector(recargarTodo), name: NSNotification.Name("CatalogUpdated"), object: nil)
        
    }
    
    
    @objc func recargarTodo() {
        self.calcularProductosPorCategoria()
        self.actualizarKPIs()
        self.procesarTabla()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refrescar conteos de productos y KPIs que dependan de Core Data (Stock)
        self.calcularProductosPorCategoria()
        self.actualizarKPIs()
        self.procesarTabla()
    }
    
    private func configurarDelegados() {
        tablaDetalle.dataSource = self
        tablaDetalle.delegate = self
        collectionViewCategorias.dataSource = self
        collectionViewCategorias.delegate = self
    }
    
    private func cargarCategorias() {
        AdminService.shared.obtenerCategorias { [weak self] cats in
            self?.listaCategorias = cats
            self?.calcularProductosPorCategoria()
            DispatchQueue.main.async { self?.collectionViewCategorias.reloadData() }
        }
    }
    
    private func calcularProductosPorCategoria() {
        let productos = AdminService.shared.obtenerTodosLosProductos()
        conteoProductosPorCat.removeAll()
        for prod in productos {
            conteoProductosPorCat[prod.categoriaId, default: 0] += 1
        }
    }
    
    private func cargarDatosDeVentas() {
        // Ahora usamos el observer que creamos en el Service
        AdminService.shared.observarTodosLosPedidos { [weak self] pedidos in
            guard let self = self else { return }
            self.todosLosPedidos = pedidos
            self.calcularVolumenVentas()
            self.actualizarKPIs()
            self.procesarTabla()
        }
    }
    
    private func calcularVolumenVentas() {
        volumenDeVentas.removeAll()
        for pedido in todosLosPedidos where pedido.estado == .Atendido {
            for detalle in pedido.detalles {
                volumenDeVentas[detalle.productoId, default: 0] += detalle.cantidad
            }
        }
    }
    
    private func procesarTabla() {
        var productos = AdminService.shared.obtenerTodosLosProductos()
        if let catId = categoriaSeleccionada {
            productos = productos.filter { $0.categoriaId == catId }
            productos.sort { (volumenDeVentas[$0.id] ?? 0) > (volumenDeVentas[$1.id] ?? 0) }
            self.productosFiltrados = Array(productos.prefix(5))
        } else {
            productos.sort { (volumenDeVentas[$0.id] ?? 0) > (volumenDeVentas[$1.id] ?? 0) }
            self.productosFiltrados = Array(productos.prefix(5))
        }
        DispatchQueue.main.async { self.tablaDetalle.reloadData() }
    }
    
    private func actualizarKPIs() {
        let total = todosLosPedidos.filter { $0.estado == .Atendido }.reduce(0) { $0 + $1.total }
        let hoy = Date()
        let calendario = Calendar.current
        
        let pedidosHoy = todosLosPedidos.filter { pedido in
            // Comparamos si la fecha del pedido es el mismo día que 'hoy'
            return calendario.isDate(pedido.fecha, inSameDayAs: hoy)
        }.count
        let criticos = AdminService.shared.obtenerTodosLosProductos().filter { $0.stock < 10 }.count
        
        DispatchQueue.main.async {
            self.lblVentasTotales.text = String(format: "S/ %.2f", total)
            self.lblPedidosPendientes.text = "\(pedidosHoy)"
            self.lblStockAlerta.text = "\(criticos)"
        }
    }
    
    // MARK: - Collection View (Categorías)
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return listaCategorias.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "catReporteCell", for: indexPath) as! CategoriaReporteCell
        let cat = listaCategorias[indexPath.row]
        let numProds = conteoProductosPorCat[cat.id] ?? 0
        
        // Uso de la función configurar de tu clase CategoriaReporteCell
        cell.configurar(nombre: cat.nombre,
                        esSeleccionada: cat.id == categoriaSeleccionada,
                        numProductos: numProds)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let cat = listaCategorias[indexPath.row]
        categoriaSeleccionada = (categoriaSeleccionada == cat.id) ? nil : cat.id
        collectionView.reloadData()
        procesarTabla()
    }
    
    // MARK: - Table View (Ranking)
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return productosFiltrados.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "reporteCell", for: indexPath) as! ProductosVendidosTableViewCell
        
        let prod = productosFiltrados[indexPath.row]
        let cantidadVendida = volumenDeVentas[prod.id] ?? 0
        let ranking = indexPath.row + 1
        
        cell.configurar(ranking: ranking, nombre: prod.nombre, ventas: cantidadVendida)
        
        return cell
    }
    @IBAction func logout(_ sender: Any) {
        cerrarSesionYVolverAlLogin()
    }
}
