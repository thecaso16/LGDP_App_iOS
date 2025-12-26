import Foundation
import GoogleGenerativeAI

class ChatService {
    // Nombre del modelo corregido para evitar error 404
    private let model = GenerativeModel(
        name: "gemini-2.0-flash",
        apiKey: "AIzaSyB-YjoBtBtKev5ICb4ZIxmjM6Rs8axXJ-I"
    )
    
    private let instruccionesApp = """
    Eres el asistente virtual de la app 'Las Galletas de Pau'. Ayudas a los trabajadores.
    Información importante:
    1. Tomar orden: Pantalla 'Productos' -> seleccionar categoría -> añadir al carrito.
    2. Editar pedido: Pantalla 'Pedido Actual' -> cambiar cantidades o eliminar.
    3. Finalizar: Pantalla 'Pedidos Pendientes' -> marcar como 'Atendido' o 'Cancelado'.
    4. Reportes: Pantalla 'Reporte de pedidos' para ver ventas del turno.
    Responde siempre de forma amable, corta y en español.
    """
    
    func enviarPregunta(_ mensajeUsuario: String) async -> String {
        let prompt = "\(instruccionesApp)\n\nPregunta del trabajador: \(mensajeUsuario)"
        
        do {
            let response = try await model.generateContent(prompt)
            // Verificamos que el texto no sea nulo
            guard let textoRespuesta = response.text else {
                return "No recibí una respuesta clara. Intenta reformular tu pregunta."
            }
            return textoRespuesta
        } catch {
            print("DEBUG: Error detallado de Gemini: \(error)")
            // Mensaje amigable para el trabajador
            return "Lo siento, tuve un problema de conexión. ¿Puedes intentar de nuevo?"
        }
    }
}
