//
//  DetallePedidoViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 22/12/25.
//

import UIKit

class DetallePedidoViewController: UIViewController, UITableViewDataSource {
    
    @IBOutlet weak var lblNumPedido: UILabel!
    @IBOutlet weak var lblFechaHora: UILabel!
    @IBOutlet weak var lblCliente: UILabel!
    @IBOutlet weak var tblProductosPedPendiente: UITableView!
    @IBOutlet weak var lblTotal: UILabel!
    
    var pedido: PedidoEntity?
    var detallesArray: [PedidoDetalleEntity] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tblProductosPedPendiente.dataSource = self
        setupUI()
    }
    
    private func setupUI() {
        guard let p = pedido else { return }
        
        lblNumPedido.text = "Orden #\(p.numeroPedido)"
        lblCliente.text = p.nombreCliente ?? "Sin nombre"
        lblTotal.text = String(format: "Total: S/. %.2f", p.total)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy - hh:mm a"
        lblFechaHora.text = formatter.string(from: p.fecha ?? Date())
        
        // --- CAMBIO AQUÍ: Intenta acceder a la relación directamente ---
        if let detallesRelacion = p.value(forKey: "detalles") as? NSSet {
            let set = detallesRelacion as? Set<PedidoDetalleEntity> ?? []
            print("DEBUG: Encontrados \(set.count) productos para este pedido")
            detallesArray = Array(set).sorted { ($0.nombreProducto ?? "") < ($1.nombreProducto ?? "") }
        } else {
            print("DEBUG: La relación 'detalles' es nula o no es un NSSet")
        }
        
        tblProductosPedPendiente.reloadData()
    }
    
    // MARK: - Acciones de Botones
    @IBAction func btnAtendido(_ sender: Any) {
        actualizarEstado(nuevo: .Atendido)
    }
    
    @IBAction func btnCancelado(_ sender: Any) {
        actualizarEstado(nuevo: .Cancelado)
    }
    
    private func actualizarEstado(nuevo: EstadoPedido) {
        guard let id = pedido?.pedidoId else { return }
        
        PedidoService.shared.actualizarEstadoPedido(pedidoId: id, nuevoEstado: nuevo) { exito in
            DispatchQueue.main.async {
                if exito {
                    self.navigationController?.popViewController(animated: true)
                }
            }
        }
    }
    
    // MARK: - TableView de Productos
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return detallesArray.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "productoPedidoCell", for: indexPath) as! ProductoPedidoTableViewCell
        cell.configurar(con: detallesArray[indexPath.row])
        return cell
    }
}
