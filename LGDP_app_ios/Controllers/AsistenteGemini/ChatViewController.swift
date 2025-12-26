import UIKit

class ChatViewController: UIViewController {
    
    @IBOutlet weak var textField: UITextField!
    @IBOutlet weak var tableView: UITableView!
    
    let chatService = ChatService()
    var mensajes: [(autor: String, texto: String)] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Configuración necesaria para la tabla
        tableView.dataSource = self
        tableView.delegate = self
        
        // Permite que las celdas crezcan según el contenido
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 44
    }
    
    @IBAction func btnEnviarPresionado(_ sender: UIButton) {
        enviarMensaje()
    }
    
    // Función centralizada para enviar mensajes
    func enviarMensaje() {
        guard let texto = textField.text, !texto.isEmpty else { return }
        
        // 1. Mostrar mensaje del trabajador
        mensajes.append((autor: "Trabajador", texto: texto))
        textField.text = ""
        actualizarUI()
        
        // 2. Consultar a la IA
        Task {
            let respuestaIA = await chatService.enviarPregunta(texto)
            
            // 3. Mostrar respuesta en el hilo principal
            DispatchQueue.main.async {
                self.mensajes.append((autor: "Asistente", texto: respuestaIA))
                self.actualizarUI()
            }
        }
    }
    
    @IBAction func btnPreguntaSugeridaTap(_ sender: UIButton) {
        // Toma el texto del botón presionado y lo envía
        if let pregunta = sender.titleLabel?.text {
            textField.text = pregunta
            enviarMensaje()
        }
    }
    
    func actualizarUI() {
        tableView.reloadData()
        
        // Hace scroll hacia abajo para ver el último mensaje
        if mensajes.count > 0 {
            let indexPath = IndexPath(row: mensajes.count - 1, section: 0)
            tableView.scrollToRow(at: indexPath, at: .bottom, animated: true)
        }
    }
}

// MARK: - Extensiones de Tabla
extension ChatViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return mensajes.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CeldaChat", for: indexPath)
        let mensaje = mensajes[indexPath.row]
        
        // Configuración de la celda
        cell.textLabel?.numberOfLines = 0
        cell.textLabel?.text = "\(mensaje.autor): \(mensaje.texto)"
        
        // Estilo visual diferenciado
        if mensaje.autor == "Asistente" {
            cell.textLabel?.textColor = .systemBlue
            cell.backgroundColor = UIColor.systemGray6
        } else {
            cell.textLabel?.textColor = .black
            cell.backgroundColor = .white
        }
        
        return cell
    }
}
