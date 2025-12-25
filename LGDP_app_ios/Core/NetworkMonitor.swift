import Network
import Foundation

class NetworkMonitor {
    static let shared = NetworkMonitor()
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    
    var isConnected: Bool = false
    
    func startMonitoring() {
        monitor.pathUpdateHandler = { path in
            self.isConnected = path.status == .satisfied
            
            if self.isConnected {
                DispatchQueue.main.async {
                    print("Conexión recuperada. Sincronizando...")
                    ProductoService.shared.subirCambiosPendientes()
                    ProductoService.shared.sincronizarCatalogo { _ in }
                    
                    PedidoService.shared.sincronizarPedidosPendientes()
                }
            }
        }
        monitor.start(queue: queue)
    }
}
