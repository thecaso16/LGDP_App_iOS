import UIKit

extension UIImageView {
    func configurarImagen(nombre: String) {
        // 1. Limpieza inicial para evitar que se vea la imagen anterior al hacer scroll
        self.image = nil
        self.tintColor = .systemGray // Color base para iconos
        
        // 2. Prioridad: SF Symbol (Apple)
        // Intentamos ver si el nombre corresponde a un icono de sistema
        if let systemImage = UIImage(systemName: nombre) {
            self.image = systemImage
            self.contentMode = .scaleAspectFit
            return
        }
        
        // 3. Segunda opción: Imagen en Assets locales
        if let localImage = UIImage(named: nombre) {
            self.image = localImage
            self.contentMode = .scaleAspectFill
            return
        }
        
        // 4. Tercera opción: Descarga desde URL (Firebase/Internet)
        if nombre.hasPrefix("http"), let url = URL(string: nombre) {
            self.image = UIImage(systemName: "photo") // Placeholder mientras descarga
            
            URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
                if let data = data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        self?.image = image
                        self?.contentMode = .scaleAspectFill
                    }
                }
            }.resume()
            return
        }
        
        // 5. Fallback Final: Si no hay nada, mostrar la taza por defecto
        self.image = UIImage(systemName: "cup.and.saucer.fill")
        self.contentMode = .scaleAspectFit
    }
}
