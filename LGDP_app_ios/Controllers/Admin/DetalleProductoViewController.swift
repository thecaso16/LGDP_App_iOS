//
//  DetalleProductoViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 23/12/25.
//

import UIKit

class DetalleProductoViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var txtNombre: UITextField!
    @IBOutlet weak var txtDescripcion: UITextField!
    @IBOutlet weak var txtPrecio: UITextField!
    @IBOutlet weak var txtStock: UITextField!
    @IBOutlet weak var categoriaSelect: UIButton!
    @IBOutlet weak var txtImg: UITextField!
    @IBOutlet weak var switchRecomendado: UISwitch!
    @IBOutlet weak var btnAccion: UIButton!
    
    var productoAEditar: Producto?
    var categoriaSeleccionada: String = ""
    var listaCategorias: [Categoria] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        cargarCategoriasYConfigurarMenu()
    }
    
    private func setupUI() {
        if let prod = productoAEditar {
            self.title = "ID: \(prod.id)"
            txtNombre.text = prod.nombre
            txtDescripcion.text = prod.descripcion
            txtPrecio.text = "\(prod.precio)"
            txtStock.text = "\(prod.stock)"
            txtImg.text = prod.imagen
            
            // Configurar el Switch
            switchRecomendado.isOn = prod.recomendado
            categoriaSeleccionada = prod.categoriaId
            btnAccion.setTitle("Actualizar Producto", for: .normal)
        } else {
            self.title = "Nuevo Producto"
            switchRecomendado.isOn = false
            btnAccion.setTitle("Guardar Producto", for: .normal)
        }
    }
    
    private func cargarCategoriasYConfigurarMenu() {
        AdminService.shared.obtenerCategorias { [weak self] categoriasObtenidas in
            DispatchQueue.main.async {
                self?.listaCategorias = categoriasObtenidas
                self?.configurarPopUpCategorias()
            }
        }
    }
    
    private func configurarPopUpCategorias() {
        let acciones = listaCategorias.map { cat in
            // El estado .on marca cuál aparecerá seleccionado en la lista al abrirla
            UIAction(title: cat.nombre, state: cat.id == self.categoriaSeleccionada ? .on : .off) { _ in
                self.categoriaSeleccionada = cat.id
            }
        }
        
        if acciones.isEmpty {
            categoriaSelect.setTitle("Cargando categorías...", for: .normal)
            return
        }
        
        // Configuración del menú
        categoriaSelect.menu = UIMenu(title: "Seleccionar Categoría", children: acciones)
        categoriaSelect.showsMenuAsPrimaryAction = true
        categoriaSelect.changesSelectionAsPrimaryAction = true
        
        // Lógica para el título inicial
        if let catActual = listaCategorias.first(where: { $0.id == categoriaSeleccionada }) {
            categoriaSelect.setTitle(catActual.nombre, for: .normal)
        } else {
            // Esto se mostrará cuando sea un "Nuevo Producto"
            categoriaSelect.setTitle("Seleccione una Categoría", for: .normal)
        }
    }
    
    @IBAction func btnAdd(_ sender: Any) {
        
        let nombre = txtNombre.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let descripcion = txtDescripcion.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let precioStr = txtPrecio.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let stockStr = txtStock.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let imagenUrl = txtImg.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // 1. Validar Nombre (No vacío)
        guard let nombre = txtNombre.text, !nombre.isEmpty else {
            mostrarAlerta(titulo: "Campo Obligatorio", mensaje: "Por favor, ingrese el nombre del producto.")
            return
        }
        if nombre.count < 3 {
                mostrarAlerta(titulo: "Nombre Inválido", mensaje: "El nombre del producto debe tener al menos 3 caracteres.")
                return
            }
        
        if descripcion.isEmpty {
                mostrarAlerta(titulo: "Campo Obligatorio", mensaje: "Por favor, ingrese una descripción.")
                return
            }
        if descripcion.count < 15 {
                mostrarAlerta(titulo: "Nombre Inválido", mensaje: "La descripción del producto debe tener al menos 15 caracteres.")
                return
            }
        
        
        // 2. Validar Precio (Debe ser Double válido y positivo)
        let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            
            guard let precioNum = formatter.number(from: precioStr),
                  let precio = Double(exactly: precioNum), precio > 0 else {
                mostrarAlerta(titulo: "Precio Inválido", mensaje: "Ingrese un precio mayor a 0. Use el formato correcto (ej: 10.50).")
                return
            }
        
        // 3. Validar Stock (Debe ser Int válido y positivo)
        guard let stockStr = txtStock.text, let stock = Int(stockStr), stock >= 0 else {
            mostrarAlerta(titulo: "Stock Inválido", mensaje: "Ingrese un número entero válido para el stock.")
            return
        }
        
        // 4. Validar Categoría (Solución al problema visual)
        // Si la variable está vacía, significa que el usuario no ha tocado el menú desplegable.
        if categoriaSeleccionada.isEmpty {
                mostrarAlerta(titulo: "Categoría Requerida", mensaje: "Por favor, seleccione una categoría de la lista.")
                return
            }
        
        // 5. Validar Imagen (Opcional pero recomendado)
        let imagen = txtImg.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? txtImg.text! : "cup.and.saucer.fill"
        
        // Si todas las validaciones pasan, preparamos el diccionario
        let datos: [String: Any] = [
            "nombre": nombre,
            "descripcion": txtDescripcion.text ?? "",
            "precio": precio, // Se guarda como Double
            "stock": stock,   // Se guarda como Int
            "imagen": imagen,
            "categoriaId": categoriaSeleccionada,
            "recomendado": switchRecomendado.isOn,
            "activo": true
        ]
        
        // Ejecutar lógica de guardado
        procesarGuardado(datos: datos)
    }
    
    // Función auxiliar para no repetir código de guardado
    private func procesarGuardado(datos: [String: Any]) {
        if let prodExistente = productoAEditar {
            AdminService.shared.guardarOActualizarProducto(producto: datos, idAUsar: prodExistente.id) { exito in
                self.finalizarRegistro(exito: exito)
            }
        } else {
            AdminService.shared.generarSiguienteID { nuevoID in
                AdminService.shared.guardarOActualizarProducto(producto: datos, idAUsar: nuevoID) { exito in
                    self.finalizarRegistro(exito: exito)
                }
            }
        }
    }
    
    private func finalizarRegistro(exito: Bool) {
        if exito {
            DispatchQueue.main.async {
                self.navigationController?.popViewController(animated: true)
            }
        } else {
            self.mostrarAlerta(titulo: "Error", mensaje: "No se pudo guardar.")
        }
    }
}
