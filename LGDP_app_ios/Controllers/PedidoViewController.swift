//
//  PedidoViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 19/12/25.
//


import UIKit

class PedidoViewController: UIViewController, UITableViewDataSource {
    
    @IBOutlet weak var pedidoTableView: UITableView!
    @IBOutlet weak var totalLabel: UILabel! // Conecta el label que dice "Total:"
    @IBOutlet weak var clienteTextField: UITextField! // El campo "Nombre del Cliente"
    
    // Obtenemos los items directamente del Manager
    private var items: [CarritoItem] {
        return CarritoManager.shared.items
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        pedidoTableView.dataSource = self
        // Evita que las celdas se encimen
        pedidoTableView.rowHeight = UITableView.automaticDimension
        pedidoTableView.estimatedRowHeight = 120
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        actualizarInterfaz()
    }
    
    private func cargarItems() {
        pedidoTableView.reloadData()
    }
    
    func actualizarInterfaz() {
        cargarItems()
        totalLabel.text = String(format: "Total: S/. %.2f", CarritoManager.shared.total)
    }
    
    // MARK: - TableView DataSource
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "PedidoItemCell", for: indexPath) as! PedidoTableViewCell
        
        let item = items[indexPath.row]
        cell.configurar(con: item)
        
        // Este bloque se ejecuta cuando el Stepper cambia dentro de la celda
        cell.onUpdate = { [weak self] in
            self?.actualizarInterfaz()
        }
        
        return cell
    }
    
    @IBAction func btnGuardarPedido(_ sender: UIButton) {
        
        view.endEditing(true)
        
        // 1. Validar nombre del cliente
        guard let nombre = clienteTextField.text, !nombre.isEmpty else {
            mostrarAlerta(titulo: "Dato requerido", mensaje: "Por favor, ingresa el nombre del cliente.")
            return
        }
        
        if items.isEmpty {
            mostrarAlerta(titulo: "Carrito vacío", mensaje: "Agrega productos antes de guardar.")
            return
        }
        
        // 2. Guardar el nombre en el Manager
        CarritoManager.shared.nombreCliente = nombre
        
        // Bloquear el botón para evitar duplicados
        sender.isEnabled = false
        
        PedidoService.shared.finalizarPedido { [weak self] exito in
            DispatchQueue.main.async {
                sender.isEnabled = true
                if exito {
                    // 1. Limpiar el TextField
                    self?.clienteTextField.text = ""
                    
                    // 2. Limpiar el Carrito (Manager)
                    CarritoManager.shared.limpiarCarrito()
                    
                    // 3. Refrescar la tabla (se verá vacía)
                    self?.pedidoTableView.reloadData()
                    self?.actualizarInterfaz()
                    
                    // 4. Alerta de éxito y salida
                    let alerta = UIAlertController(title: "¡Éxito!", message: "Pedido de \(nombre) guardado correctamente.", preferredStyle: .alert)
                    alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in
                        // Volver a la pantalla anterior (TrabajadorHome)
                        self?.navigationController?.popViewController(animated: true)
                    })
                    self?.present(alerta, animated: true)
                } else {
                    self?.mostrarAlerta(titulo: "Error", mensaje: "No se pudo sincronizar el pedido.")
                }
            }
        }
    }
}
