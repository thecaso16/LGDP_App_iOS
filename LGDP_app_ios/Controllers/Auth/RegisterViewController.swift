//
//  RegisterViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 19/12/25.
//


import UIKit
import FirebaseAuth
import Firebase

class RegisterViewController: UIViewController {
    
    var usuarioAEditar: Usuario?
    
    @IBOutlet weak var nombreText: UITextField!
    @IBOutlet weak var apellidosText: UITextField!
    @IBOutlet weak var dniText: UITextField!
    @IBOutlet weak var emailText: UITextField!
    @IBOutlet weak var lblPassword: UILabel!
    @IBOutlet weak var passwordText: UITextField!
    @IBOutlet weak var lblActivo: UILabel!
    @IBOutlet weak var switchActivo: UISwitch!
    @IBOutlet weak var btnAccion: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        passwordText.isSecureTextEntry = true
        configurarVistaModo()
    }
    
    private func configurarVistaModo() {
        if let user = usuarioAEditar {
            // MODO EDICIÓN
            self.title = "Editar Perfil"
            
            // Llenar datos
            nombreText.text = user.nombres
            apellidosText.text = user.apellidos
            dniText.text = user.dni
            emailText.text = user.email
            switchActivo.isOn = user.activo
            
            // Visibilidad: Ocultamos lo que no sirve al editar
            lblPassword.isHidden = true
            passwordText.isHidden = true
            
            // Bloqueamos el email y dni (identificador único)
            emailText.isEnabled = false
            emailText.alpha = 0.6
            dniText.isEnabled = false
            dniText.alpha = 0.6
            
            // Mostramos controles de estado
            lblActivo.isHidden = false
            switchActivo.isHidden = false
            
            btnAccion.setTitle("Actualizar Datos", for: .normal)
        } else {
            // MODO REGISTRO NUEVO
            self.title = "Nuevo Trabajador"
            
            // Ocultamos el switch de activo (por defecto es true al crear)
            lblActivo.isHidden = true
            switchActivo.isHidden = true
            
            // Mostramos password
            lblPassword.isHidden = false
            passwordText.isHidden = false
            
            btnAccion.setTitle("Registrar Trabajador", for: .normal)
        }
    }
    
    @IBAction func registrar(_ sender: Any) {
        let nombre = nombreText.text ?? ""
        let apellidos = apellidosText.text ?? ""
        let dni = dniText.text ?? ""
        let email = emailText.text ?? ""
        let password = passwordText.text ?? ""
        
        // --- VALIDACIONES LOCALES INDEPENDIENTES ---
        
        if nombre.isEmpty {
            mostrarAlerta(titulo: "Campo Obligatorio", mensaje: "El nombre es necesario.")
            return
        }
        
        if apellidos.isEmpty {
            mostrarAlerta(titulo: "Campo Obligatorio", mensaje: "Los apellidos son necesarios.")
            return
        }
        
        if dni.count != 8 || Int(dni) == nil{ // Asumiendo DNI de 8 dígitos
            mostrarAlerta(titulo: "DNI Inválido", mensaje: "El DNI debe tener exactamente 8 dígitos numéricos.")
            return
        }
        
        if !validarEmailFormato(email) {
            mostrarAlerta(titulo: "Email Inválido", mensaje: "Por favor, ingresa un correo electrónico real.")
            return
        }
        
        // Validación de contraseña solo para nuevos registros
        if usuarioAEditar == nil {
            if password.isEmpty {
                mostrarAlerta(titulo: "Error", mensaje: "La contraseña es obligatoria para nuevos registros")
                return
            }
            if usuarioAEditar == nil {
                if password.count < 6 {
                    mostrarAlerta(titulo: "Seguridad", mensaje: "La contraseña debe tener al menos 6 caracteres.")
                    return
                }
                
                // Validación de complejidad (Opcional, pero recomendada)
                let passwordRegex = "^(?=.*[A-Za-z])(?=.*\\d).{6,}$"
                let passwordPred = NSPredicate(format: "SELF MATCHES %@", passwordRegex)
                if !passwordPred.evaluate(with: password) {
                    mostrarAlerta(titulo: "Contraseña Débil", mensaje: "La contraseña debe incluir letras y números.")
                    return
                }
            }
        }
        
        if let user = usuarioAEditar {
            actualizarUsuarioFirestore(uid: user.uid, nombre: nombre, apellidos: apellidos, dni: dni)
        } else {
            verificarUnicidad(email: email, dni: dni) { errorMensaje in
                if let error = errorMensaje {
                    self.mostrarAlerta(titulo: "Dato duplicado", mensaje: error)
                } else {
                    self.registerAuth(email: email, password: password, nombre: nombre, apellidos: apellidos, dni: dni)
                }
            }
        }
    }
    
    private func actualizarUsuarioFirestore(uid: String, nombre: String, apellidos: String, dni: String) {
        let db = Firestore.firestore()
        
        let datos: [String: Any] = [
            "nombres": nombre,
            "apellidos": apellidos,
            "dni": dni,
            "activo": switchActivo.isOn, // El switch que agregamos
            "ultimaModificacion": Timestamp()
        ]
        
        db.collection("usuarios").document(uid).updateData(datos) { error in
            if let error = error {
                self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
            } else {
                // Notificar a la lista que hubo cambios (opcional)
                self.navigationController?.popViewController(animated: true)
            }
        }
    }
    
    private func validarEmailFormato(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    private func verificarUnicidad(email: String, dni: String, completion: @escaping (String?) -> Void) {
        let db = Firestore.firestore()
        
        db.collection("usuarios").whereField("email", isEqualTo: email).getDocuments { snapshot, _ in
            if let docs = snapshot?.documents, !docs.isEmpty {
                completion("El correo electrónico ya está registrado.")
                return
            }
            
            db.collection("usuarios").whereField("dni", isEqualTo: dni).getDocuments { snapshot, _ in
                if let docs = snapshot?.documents, !docs.isEmpty {
                    completion("El DNI ya se encuentra registrado.")
                    return
                }
                completion(nil) // Todo OK
            }
        }
    }
    
    private func registerAuth(email: String, password: String, nombre: String, apellidos: String, dni: String) {
        guard let defaultApp = FirebaseApp.app() else { return }
        let secondaryApp: FirebaseApp
        
        if let app = FirebaseApp.app(name: "SecondaryApp") {
            secondaryApp = app
        } else {
            FirebaseApp.configure(name: "SecondaryApp", options: defaultApp.options)
            secondaryApp = FirebaseApp.app(name: "SecondaryApp")!
        }
        
        let secondaryAuth = Auth.auth(app: secondaryApp)
        
        secondaryAuth.createUser(withEmail: email, password: password) { result, error in
            if let error = error {
                self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                return
            }
            
            if let uid = result?.user.uid {
                self.registerFirestore(uid: uid, nombre: nombre, apellidos: apellidos, dni: dni, email: email)
                try? secondaryAuth.signOut()
            }
        }
    }
    
    private func registerFirestore(uid: String, nombre: String, apellidos: String, dni: String, email: String) {
        let db = Firestore.firestore()
        
        let datos: [String: Any] = [
            "nombres": nombre,
            "apellidos": apellidos,
            "dni": dni,
            "email": email,
            "activo": true,
            "rol": RolUsuario.trabajador.rawValue,
            "creadoEn": Timestamp()
        ]
        
        db.collection("usuarios").document(uid).setData(datos) { error in
            if let error = error {
                self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
            } else {
                self.mostrarAlerta(titulo: "Éxito", mensaje: "Trabajador registrado correctamente")
                self.limpiarCampos()
            }
        }
    }
    
    @IBAction func logout(_ sender: Any) {
        cerrarSesionYVolverAlLogin()
    }
    
    private func limpiarCampos() {
        [nombreText, apellidosText, dniText, emailText, passwordText].forEach { $0?.text = "" }
    }
}
