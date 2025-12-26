//
//  OrdenViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 13/12/25.
//

import UIKit
import CoreData

class OrdenViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var ordenTableView: UITableView!
    var pedidos: [PedidoEntity] = []
    
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        ordenTableView.dataSource = self
        ordenTableView.delegate = self
        
        // Escuchar cuando Firebase descargue nuevos pedidos
        NotificationCenter.default.addObserver(self, selector: #selector(recargarDatos), name: NSNotification.Name("PedidosActualizados"), object: nil)
        
        cargarPedidosDeHoy()
    }
    
    @objc func recargarDatos() {
        DispatchQueue.main.async {
            self.cargarPedidosDeHoy() // Este método ya tiene el fetch y el reloadData
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarPedidosDeHoy()
    }
    
    private func cargarPedidosDeHoy() {
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        let calendar = Calendar.current
        let hoy = calendar.startOfDay(for: Date())
        
        // CAMBIO: Filtramos por fecha Y por estado "pendiente"
        // Nota: Asegúrate que el string coincida con el rawValue de tu enum (ej: "pendiente")
        request.predicate = NSPredicate(format: "fecha >= %@ AND estado == %@", hoy as NSDate, "Pendiente")
        request.sortDescriptors = [NSSortDescriptor(key: "numeroPedido", ascending: false)]
        
        do {
            pedidos = try context.fetch(request)
            ordenTableView.reloadData()
        } catch {
            print("Error al cargar órdenes: \(error)")
        }
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pedidos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ordenCell", for: indexPath) as! OrdenTableViewCell
        let pedido = pedidos[indexPath.row]
        
        // Configuración simple: solo etiquetas principales
        cell.lblNum.text = "Pedido #\(pedido.numeroPedido)"
        cell.lblCliente.text = pedido.nombreCliente
        cell.lblEstado.text = pedido.estado
        cell.lblTotal.text = String(format: "S/. %.2f",pedido.total)
        
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy - hh:mm a"
        if let fechaPedido = pedido.fecha {
            cell.lblHora.text = formatter.string(from: fechaPedido)
        }
        
        
        // Color por estado
        switch pedido.estado {
        case "Atendido":
            cell.lblNum.textColor = .systemGreen
            cell.lblEstado.textColor = .systemGreen
        case "Cancelado":
            cell.lblNum.textColor = .systemRed
            cell.lblEstado.textColor = .systemRed
        default:
            cell.lblNum.textColor = .systemOrange
            cell.lblEstado.textColor = .systemOrange
        }
        
        return cell
    }
    
    // LÓGICA DE NAVEGACIÓN (Como en tu ejemplo de Contactos)
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let pedidoSeleccionado = pedidos[indexPath.row]
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        if let vc = storyboard.instantiateViewController(withIdentifier: "detallePedidoView") as? DetallePedidoViewController {
            vc.pedido = pedidoSeleccionado // Pasamos el objeto completo de Core Data
            navigationController?.pushViewController(vc, animated: true)
        }
    }
}
