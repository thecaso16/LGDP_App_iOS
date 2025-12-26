//
//  LoginViewController.swift
//  LGDP_app_ios
//
//  Created by DAMII on 18/12/25.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore


class LoginViewController: UIViewController {
    
    @IBOutlet weak var emailText: UITextField!
    @IBOutlet weak var passwordText: UITextField!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        passwordText.isSecureTextEntry = true
    }
    
    @IBAction func loginAction(_ sender: Any) {
        let correo = emailText.text ?? ""
        let clave = passwordText.text ?? ""
        
        // 1. VALIDACIÓN DE CAMPOS VACÍOS
        if correo.isEmpty && clave.isEmpty {
            self.mostrarAlerta(titulo: "Campos Vacíos", mensaje: "Por favor, ingresa tu correo y contraseña.")
            return
        }
        
        if correo.isEmpty {
            self.mostrarAlerta(titulo: "Correo Requerido", mensaje: "Por favor, ingresa tu correo electrónico.")
            return
        }
        
        if clave.isEmpty {
            self.mostrarAlerta(titulo: "Contraseña Requerida", mensaje: "Por favor, ingresa tu contraseña.")
            return
        }
        
        Auth.auth().signIn(withEmail: correo, password: clave) { result, error in
            if let error = error {
                self.manejarErrorAuth(error)
                return
            }
            if let resultado = result {
                let uid = resultado.user.uid
                print("Login correcto: \(uid)")
                
                self.buscarUsuario(uid: uid)
            } else {
                self.showAlertError()
            }
        }
    }
    
    // Función para manejar errores de Firebase (Credenciales incorrectas, etc.)
    private func manejarErrorAuth(_ error: Error) {
        let errorCode = (error as NSError).code
        var mensaje = "Ocurrió un error al intentar iniciar sesión."
        
        // Firebase Auth Error Codes
        switch errorCode {
        case AuthErrorCode.invalidEmail.rawValue:
            mensaje = "El formato del correo electrónico no es válido."
        case AuthErrorCode.wrongPassword.rawValue, AuthErrorCode.userNotFound.rawValue:
            mensaje = "Credenciales incorrectas. Verifique su correo y contraseña."
        case AuthErrorCode.networkError.rawValue:
            mensaje = "Error de red. Verifique su conexión a internet."
        default:
            mensaje = "Verifique sus credenciales e intente nuevamente."
        }
        
        self.mostrarAlerta(titulo: "Error de Acceso", mensaje: mensaje)
    }
    
    @IBAction func forgotPasswordAction(_ sender: Any) {
        let alert = UIAlertController(title: "Restablecer Contraseña",
                                      message: "Ingresa tu correo para enviarte un enlace de recuperación.",
                                      preferredStyle: .alert)
        
        alert.addTextField { textField in
            textField.placeholder = "correo@ejemplo.com"
            textField.keyboardType = .emailAddress
        }
        
        let enviar = UIAlertAction(title: "Enviar", style: .default) { _ in
            guard let email = alert.textFields?.first?.text, !email.isEmpty else { return }
            
            Auth.auth().sendPasswordReset(withEmail: email) { error in
                if let error = error {
                    self.mostrarAlerta(titulo: "Error", mensaje: error.localizedDescription)
                } else {
                    self.mostrarAlerta(titulo: "Correo Enviado", mensaje: "Revisa tu bandeja de entrada.")
                }
            }
        }
        
        alert.addAction(enviar)
        alert.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        
        present(alert, animated: true)
    }
    
    
    private func buscarUsuario(uid: String) {
        let db = Firestore.firestore()
        db.collection("usuarios").document(uid).getDocument { (snapshot, error) in
            if let doc = snapshot, doc.exists {
                let data = doc.data()
                let estaActivo = data?["activo"] as? Bool ?? true
                
                if !estaActivo {
                    try? Auth.auth().signOut()
                    self.mostrarAlerta(titulo: "Acceso Denegado", mensaje: "Tu cuenta ha sido inhabilitada por el administrador.")
                    return
                }
                
                let usuario = Usuario(
                    uid: uid,
                    email: data?["email"] as? String ?? "",
                    nombres: data?["nombres"] as? String ?? "",
                    apellidos: data?["apellidos"] as? String ?? "",
                    dni: data?["dni"] as? String ?? "",
                    rol: RolUsuario(rawValue: data?["rol"] as? String ?? "") ?? .trabajador,
                    activo: true
                )
                
                SessionManager.shared.iniciarSesion(usuario)
                
                PedidoService.shared.sincronizarHistorialCompleto(usuarioId: uid)
                
                self.irAPantallaInicial()
            } else {
                print("El documento no existe")
            }
        }
    }
    
    private func irAPantallaInicial() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        let identifier = SessionManager.shared.esAdmin ? "AdministradorHome" : "TrabajadorHome"
        
        let nextVC = storyboard.instantiateViewController(withIdentifier: identifier)
        
        if let sceneDelegate = UIApplication.shared.connectedScenes.first?.delegate as? SceneDelegate {
            nextVC.modalPresentationStyle = .fullScreen
            sceneDelegate.window?.rootViewController = nextVC
            sceneDelegate.window?.makeKeyAndVisible()
            
            UIView.transition(with: sceneDelegate.window!,
                              duration: 0.3,
                              options: .transitionCrossDissolve,
                              animations: nil,
                              completion: nil)
        }
    }
    
    private func showAlertError() {
        let alert = UIAlertController(title: "Error", message: "Verifique sus credenciales", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Entiendo", style: .default))
        present(alert, animated: true)
    }
}
