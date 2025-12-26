//
//  ReporteViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 13/12/25.
//

import UIKit
import CoreData

struct Reporte {
    var cliente: String
    var estado: String
    var total: Int
}

class ReporteViewController: UIViewController, UITableViewDataSource {
    
    @IBOutlet weak var datePicker: UIDatePicker!
    @IBOutlet weak var lblVentas: UILabel!
    @IBOutlet weak var reporteTableView: UITableView!
    
    var pedidosReporte: [PedidoEntity] = []
    
    private var context: NSManagedObjectContext {
        return (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        reporteTableView.dataSource = self
        datePicker.addTarget(self, action: #selector(fechaCambiada), for: .valueChanged)
        
        // Escuchar cuando se sincronicen pedidos (Atendidos/Cancelados)
        NotificationCenter.default.addObserver(self, selector: #selector(refrescarReporte), name: NSNotification.Name("PedidosActualizados"), object: nil)
        
        cargarReportes(para: Date())
    }
    
    @objc func refrescarReporte() {
        DispatchQueue.main.async {
            self.cargarReportes(para: self.datePicker.date)
        }
    }
    
    @objc func fechaCambiada() {
        // Cada vez que el usuario toque un día en el calendario, se dispara esto
        cargarReportes(para: datePicker.date)
    }
    
    func cargarReportes(para fecha: Date) {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        
        let inicioDia = calendar.startOfDay(for: fecha)
        let finDia = calendar.date(byAdding: .day, value: 1, to: inicioDia)!
        
        let request: NSFetchRequest<PedidoEntity> = PedidoEntity.fetchRequest()
        
        // Filtro: Pedidos entre el inicio y fin del día seleccionado + que NO sean pendientes
        request.predicate = NSPredicate(format: "fecha >= %@ AND fecha < %@ AND estado != %@",
                                        inicioDia as NSDate,
                                        finDia as NSDate,
                                        "Pendiente")
        
        request.sortDescriptors = [NSSortDescriptor(key: "fecha", ascending: false)]
        
        do {
            pedidosReporte = try context.fetch(request)
            reporteTableView.reloadData()
            calcularTotalVentas()
            print("DEBUG: Buscando entre \(inicioDia) y \(finDia)")
        } catch {
            print("Error: \(error)")
        }
    }
    
    func calcularTotalVentas() {
        let total = pedidosReporte
            .filter { $0.estado == "Atendido" }
            .reduce(0.0) { $0 + $1.total }
        
        lblVentas.text = String(format: "Ventas: S/. %.2f", total)
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return pedidosReporte.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "reporteCell", for: indexPath) as! ReporteTableViewCell
        let p = pedidosReporte[indexPath.row]
        
        cell.numPedidoLabel.text = "#\(p.numeroPedido)"
        cell.clienteLabel.text = p.nombreCliente ?? "Cliente"
        cell.estadoLabel.text = p.estado
        cell.totalPedidoLabel.text = String(format: "S/. %.2f", p.total)
        
        // Colores según estado
        if p.estado == "Atendido" {
            cell.estadoLabel.textColor = .systemGreen
        } else {
            cell.estadoLabel.textColor = .systemRed
        }
        
        return cell
    }
    
}
