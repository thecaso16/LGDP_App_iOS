    import Foundation

    class CarritoManager {
        static let shared = CarritoManager()
        private init() {}
        
        var items: [CarritoItem] = []
        var nombreCliente: String?
        
        func actualizarCantidad(productoId: String, cantidad: Int) {
            if let index = items.firstIndex(where: { $0.productoId == productoId }) {
                items[index].cantidad = cantidad
            }
        }
        
        // NUEVO: Para que el stepper pueda borrar si llega a 0
        func eliminarProducto(productoId: String) {
            items.removeAll { $0.productoId == productoId }
        }
        
        func agregar(producto: Producto, cantidad: Int) {
            if let index = items.firstIndex(where: { $0.productoId == producto.id }) {
                items[index].cantidad += cantidad
            } else {
                let nuevoItem = CarritoItem(
                    productoId: producto.id,
                    nombre: producto.nombre,
                    imagen: producto.imagen,
                    cantidad: cantidad,
                    precio: producto.precio,
                    comentario: nil
                )
                items.append(nuevoItem)
            }
        }
        
        var total: Double {
            items.reduce(0) { $0 + $1.subtotal }
        }
        
        func limpiarCarrito() {
            self.items.removeAll()
            self.nombreCliente = nil
        }
    }
